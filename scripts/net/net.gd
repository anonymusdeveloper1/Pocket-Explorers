extends Node
## Host-authoritative two-player LAN room (autoload "Net").
##
## Finding the room: the guest works out the host's address from the code, sends
## it a small unicast UDP probe and waits for an answer. Playing: ENet, which is
## the same on Android, iOS and desktop.

signal room_opened(code: String)
signal join_progress(text: String)
signal join_failed(reason: String)
signal joined
signal lobby_changed
signal friend_connected
signal friend_lost ## host: the friend's phone is gone. Their place stays free for as long as it takes
signal heir_found ## host: the friend goes on without this phone and has the game now. It comes again and again
signal line_lost ## guest: the host's phone is gone. This phone looks for the room by itself until it is back
signal page_turned ## the owner looks at something else in the book, or the friend does
signal finger(zone: String, at: Vector2, down: bool) ## guest: where the owner's finger is in the book
signal room_closed(reason: String)
signal launch(world: String, seed_value: int)

const PROBE_TIMEOUT := 9.0
const KNOCK := 7.0 ## seconds for getting in again, once the room has been found
const VERSION := 14 ## raise when the two phones could no longer play together
const AWAY := -1 ## "peer" of a friend who is lost and may come back

const AI := -7 ## "peer" of the companion
const PATIENCE := 20000 ## milliseconds a phone may say nothing in the lobby and while it builds a challenge
const QUICK := 3500 ## and while both play, so a lost friend is noticed soon
const CALM := 3000 ## both must have played smoothly for so long before the quick limit counts

enum Mode { NONE, HOST, GUEST }

var game_port := 47719
var open_port := 47719 ## the one this room really got
var probe_port := 47720 ## tests move both ports to run side by side
var mode := Mode.NONE
var code := ""
var in_game := false
var online := true ## false when this device has no Wi-Fi or hotspot
## Lobby state, owned by the host and mirrored to the guest.
## claims: "orange"/"coral" -> peer id. ready: peer id -> bool. done: "host"/"guest" -> the challenges they have won.
## book: the host has the challenges open, page: [challenge, picture] it looks at. eyes: what the guest looks at on
## its own, "" while it follows the host. wish: what the guest would like to play. looks: "orange"/"coral" -> the figure
## that plays this part, when it is not the usual one (Cast).
var lobby := EMPTY.duplicate(true)
const EMPTY := {"claims": {}, "ready": {}, "world": "", "peers": 1, "done": {}, "book": false, "page": ["", 0], "eyes": "", "wish": "", "looks": {}}
var _friend := 0 ## host: the peer that has shown the right code
var _linked_at := 0
var _patient := true
var _heard := 0 ## when the friend was last heard in the level
var _last_frame := 0
var _patient_at := 0 ## since when it is patient
var _calm_since := 0

var _probe: PacketPeerUDP
var _search_left := 0.0
var _probe_wait := 0.0
var _probe_round := 0
var _connecting := false
var seeking := false ## guest: it was in this room, and looks for it again
var _sought := 0.0 ## for so many seconds
var _knocks := 0.0
var _full_at := -1.0 ## since when it is said to be full
var _host_ip := ""
var _inside := false ## guest: the host has let it in
var _number := 0 ## guest: the one it had in this room
var _bye := false ## host: the friend has said goodbye
var heir := false ## this phone was the guest and has taken the game over, because the host didn't come back
var heir_at := [] ## where the friend goes on with this phone's game: address and port
var _heir_seen := 0 ## when it answered last
var _friend_ip := "" ## where the friend was last time
var _scout: PacketPeerUDP ## looks for an heir
var _scout_code := ""
var _scout_wait := 0.0
var _scout_round := 0
var _stale := false ## host: the phone was put away. Its lines may be dead without anybody noticing
var _launch_data := {}
var _parting: MultiplayerPeer ## the line of the room just closed stays open a moment longer, so the goodbye arrives
var _parting_left := 0.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS # keep answering a rejoining friend while paused
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)
	Settings.changed.connect(_tell_done)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and mode != Mode.NONE:
		if mode == Mode.HOST:
			if _friend == 0 and multiplayer.get_peers().is_empty():
				renew.call_deferred()
			else:
				_stale = true
		if in_game: # find out soon whether the other one is still there
			be_patient(false)


func is_host() -> bool:
	return mode == Mode.HOST


func my_id() -> int:
	if seeking: # without a line there is no number; it still is who it was
		return _number
	return multiplayer.get_unique_id() if mode != Mode.NONE else 1


func my_character() -> String:
	return character_of(my_id())


func character_of(peer: int) -> String:
	for who: String in lobby.claims:
		if lobby.claims[who] == peer:
			return who
	return ""


func friend_present() -> bool:
	return lobby.peers >= 2


## The friend was here and may come back: the place is kept.
func friend_away() -> bool:
	return lobby.peers < 2 and AWAY in lobby.claims.values()


## Whose explorer is it? 0: nobody's. In the camp the place of a lost friend can be taken.
func owner_of(who: String) -> int:
	var o: int = lobby.claims.get(who, 0)
	return 0 if o == AWAY and not in_game else o


## The challenges that whoever plays this explorer has won.
func done_by(who: String) -> Array:
	var o: int = lobby.claims.get(who, 0)
	if o == my_id() and mode != Mode.NONE or mode == Mode.NONE:
		return Settings.finished
	return [] if o in [0, AI] else lobby.get("done", {}).get("host" if o == 1 else "guest", [])


func both_claimed() -> bool:
	return lobby.claims.size() == 2 and friend_present()


# --- Room -------------------------------------------------------------------

## again: the code of a room that this phone had before, to open the same one once more.
func host_room(again := "") -> bool:
	leave()
	var addresses := RoomCode.local_addresses()
	if addresses.is_empty(): # no network: the companion can still play
		addresses = PackedStringArray(["127.0.0.1"])
	if not _open_line():
		join_failed.emit("Could not open a room. Close other copies of the game and try again.")
		return false
	mode = Mode.HOST
	online = addresses[0] != "127.0.0.1"
	code = again if again != "" else RoomCode.encode(addresses[0].get_slice(".", 3).to_int(), randi() % RoomCode.NONCES)
	_listen(addresses)
	lobby = EMPTY.duplicate(true)
	lobby.done.host = Settings.finished.duplicate()
	room_opened.emit(code)
	lobby_changed.emit()
	return true


func _open_line() -> bool:
	for i in 6: # another room on this device may already use the first port
		var enet := ENetMultiplayerPeer.new()
		open_port = game_port + i * 2
		if enet.create_server(open_port, 3) == OK:
			multiplayer.multiplayer_peer = enet
			return true
	return false


func _listen(addresses: PackedStringArray) -> void:
	_probe = PacketPeerUDP.new()
	if _probe.bind(probe_port) != OK: # friends would find the other room here
		addresses[0] = "127.0.0.1"
	# Sending one packet now makes iOS show its local network prompt while the
	# host looks at the code, not in the middle of a friend joining.
	_probe.set_dest_address(addresses[0].get_slice(".", 0) + "." + addresses[0].get_slice(".", 1) + "." + addresses[0].get_slice(".", 2) + ".1", probe_port)
	_probe.put_packet("PXHI".to_utf8_buffer())


## Host: opens the same room with fresh lines. A phone that was put away may have lost them without a word.
func renew() -> void:
	_stale = false
	if mode != Mode.HOST or not multiplayer.get_peers().is_empty():
		return
	multiplayer.multiplayer_peer.close()
	if _probe:
		_probe.close()
	if not _open_line():
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	var addresses := RoomCode.local_addresses()
	online = not addresses.is_empty()
	_listen(addresses if online else PackedStringArray(["127.0.0.1"]))


## Host: a game that was cut off, because the phone had closed it. The friend's place is free, and they find it with
## the same code.
func reopen(room: String, who: String, world: String, seed_value: int, looks := {}) -> bool:
	if not host_room(room):
		return false
	in_game = true
	lobby.claims = {who: 1, ("coral" if who == "orange" else "orange"): AWAY}
	lobby.world = world
	lobby.looks = looks.duplicate()
	_launch_data = {"world": world, "seed": seed_value}
	return true


func join_room(room_code: String) -> void:
	leave()
	if RoomCode.decode_octet(room_code) < 0:
		join_failed.emit("That code is not valid. Check the six digits.")
		return
	if RoomCode.local_addresses().is_empty():
		join_failed.emit("Connect to the same Wi-Fi as your friend first.")
		return
	mode = Mode.GUEST
	code = room_code
	_look_out()
	_search_left = PROBE_TIMEOUT
	_probe_round = 0
	_connecting = false
	join_progress.emit("Looking for your friend…")


# --- The guest goes on without the host -------------------------------------------------

## The guest can take the game over, with the AI in the host's place (main._carry_on). It then has a room with the same
## code. A host who comes back must not wait there for ever: it asks around with PXS whether somebody has inherited its
## game, and only an heir answers that.
func scout(room: String) -> void:
	stop_scout()
	_scout_code = room
	_scout = PacketPeerUDP.new()
	_scout.bind(0)
	_scout_wait = 0.0
	_scout_round = 0


func stop_scout() -> void:
	if _scout:
		_scout.close()
		_scout = null
	heir_at = []


func _look_for_heir(delta: float) -> void:
	while _scout.get_available_packet_count() > 0:
		var parts := _scout.get_packet().get_string_from_utf8().split("|")
		if parts.size() == 4 and parts[0] == "PXR" and parts[1] == _scout_code and parts[2] == "OK":
			var ip := _scout.get_packet_ip()
			if mode == Mode.HOST and parts[3].to_int() == open_port and ip in RoomCode.local_addresses(): # that was this phone itself
				continue
			heir_at = [ip, parts[3].to_int()]
			_heir_seen = Time.get_ticks_msec()
			heir_found.emit()
			return
	_scout_wait -= delta
	if _scout_wait > 0.0:
		return
	_scout_wait = 0.5 if _scout_round < 20 else 1.0
	if _scout_round % 12 == 11: # this phone's own Wi-Fi may have been away
		_scout.close()
		_scout.bind(0)
	var msg := ("PXS|%s|%d" % [_scout_code, VERSION]).to_utf8_buffer()
	var to := PackedStringArray([_friend_ip] if _friend_ip != "" else [])
	if _scout_round % 6 == 1: # it may have another address by now
		for addr in RoomCode.local_addresses():
			for host in range(1, 255):
				to.append("%s.%d" % [addr.substr(0, addr.rfind(".")), host])
	for ip in to:
		_scout.set_dest_address(ip, probe_port)
		_scout.put_packet(msg)
	_scout_round += 1


## Is somebody there who goes on with this game?
func heir_ready() -> bool: return not heir_at.is_empty() and Time.get_ticks_msec() - _heir_seen < 3500


## The host becomes the guest of its friend, who has its game now.
func join_heir() -> void:
	var at := heir_at.duplicate()
	come_back(_scout_code)
	_connect_to(at[0], at[1])


func _look_out() -> void:
	if _probe:
		_probe.close()
	_probe = PacketPeerUDP.new()
	_probe.bind(0)
	_probe_wait = 0.0


## Guest: looks for a room it has been in, until it is there again or somebody calls leave().
func come_back(room_code: String) -> void:
	leave()
	mode = Mode.GUEST
	code = room_code
	_sought = 0.0
	_probe_round = 0
	_seek()


func _seek() -> void:
	var line := multiplayer.multiplayer_peer
	if line and not (line is OfflineMultiplayerPeer):
		line.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	seeking = true
	_inside = false
	_connecting = false
	_full_at = -1.0
	_look_out()


func leave() -> void:
	var line := multiplayer.multiplayer_peer
	if line and not (line is OfflineMultiplayerPeer):
		if not multiplayer.get_peers().is_empty() and (mode == Mode.HOST or _inside):
			if mode == Mode.HOST:
				_farewell.rpc()
			else:
				_goodbye.rpc_id(1)
			_hang_up()
			_parting = line
			_parting_left = 0.3
		else:
			line.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _probe:
		_probe.close()
		_probe = null
	mode = Mode.NONE
	code = ""
	in_game = false
	_connecting = false
	seeking = false
	_inside = false
	_number = 0
	heir = false
	stop_scout()
	_bye = false
	_stale = false
	_friend = 0
	_patient = true
	lobby = EMPTY.duplicate(true)


## Closes the line of the room before this one.
func _hang_up() -> void:
	if _parting:
		_parting.close()
		_parting = null


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.01) # a room waits in real seconds, also when a test plays five times as fast
	if _parting:
		_parting.poll()
		_parting_left -= delta
		if _parting_left <= 0.0:
			_hang_up()
	if mode == Mode.HOST:
		_answer_probes()
		if _scout == null and in_game and friend_away():
			scout(code)
		elif _scout and not friend_away():
			stop_scout()
	if _scout:
		_look_for_heir(delta)
	if mode == Mode.GUEST:
		if seeking:
			_sought += delta
			_knocks -= delta
			if _connecting and _knocks <= 0.0: # nobody opens: look for it again
				_seek()
		if _probe and not _connecting:
			_search(delta)
	_watch_line()


func _answer_probes() -> void:
	while _probe and _probe.get_available_packet_count() > 0:
		var parts := _probe.get_packet().get_string_from_utf8().split("|")
		var ip := _probe.get_packet_ip()
		var port := _probe.get_packet_port()
		if parts.size() != 3 or parts[1] != code or parts[0] != "PXQ" and not (parts[0] == "PXS" and heir):
			continue
		var status := "OK"
		if parts[2].to_int() != VERSION:
			status = "VERSION"
		elif multiplayer.get_peers().size() >= 1 and not _is_back(ip):
			status = "FULL"
		_probe.set_dest_address(ip, port)
		_probe.put_packet(("PXR|%s|%s|%d" % [code, status, open_port]).to_utf8_buffer())


func _search(delta: float) -> void:
	while _probe.get_available_packet_count() > 0:
		var parts := _probe.get_packet().get_string_from_utf8().split("|")
		if parts.size() != 4 or parts[0] != "PXR" or parts[1] != code:
			continue
		match parts[2]:
			"OK":
				_connect_to(_probe.get_packet_ip(), parts[3].to_int())
			"FULL": # the host may still wait for this phone's old line
				if seeking:
					_full_at = _full_at if _full_at >= 0.0 else _sought
					if _sought - _full_at < 30.0:
						continue
				_fail("That room is already full.")
			_:
				_fail("You and your friend have different game versions.")
		return
	_search_left -= delta
	if _search_left <= 0.0 and not seeking:
		_fail("No room with that code here. Use the same Wi-Fi as your friend.")
		return
	_probe_wait -= delta
	if _probe_wait <= 0.0:
		if seeking and _probe_round % 12 == 11: # this phone's own Wi-Fi may have been away
			_look_out()
		_probe_wait = 0.4 if not seeking or _sought < 20.0 else 1.0 # who waits for long doesn't have to hurry
		_send_probes()
		_probe_round += 1


## Repeats until the timeout, because iOS drops packets until the player answers
## the local network prompt. Later rounds widen the search for big networks.
func _send_probes() -> void:
	var msg := ("PXQ|%s|%d" % [code, VERSION]).to_utf8_buffer()
	var octet := RoomCode.decode_octet(code)
	if _host_ip != "": # there it was last time
		_send(_host_ip, msg)
	for addr in RoomCode.local_addresses():
		var p := addr.split(".")
		var prefix := "%s.%s.%s." % [p[0], p[1], p[2]]
		_send(prefix + str(octet), msg)
		_send(prefix + "1", msg) # the host may be the hotspot itself
		if _probe_round % 6 == 3:
			for host in range(2, 255):
				_send(prefix + str(host), msg)
		elif _probe_round % 6 == 5:
			for net in 256:
				_send("%s.%s.%d.%d" % [p[0], p[1], net, octet], msg)


func _send(ip: String, msg: PackedByteArray) -> void:
	_probe.set_dest_address(ip, probe_port)
	_probe.put_packet(msg)


func _connect_to(ip: String, port: int) -> void:
	_connecting = true
	_knocks = KNOCK
	_host_ip = ip
	join_progress.emit("Found it! Joining…")
	var enet := ENetMultiplayerPeer.new()
	if enet.create_client(ip, port) != OK:
		if not seeking: # else it is tried again
			_fail("Could not connect to the room.")
		return
	multiplayer.multiplayer_peer = enet


func _fail(reason: String) -> void:
	leave()
	join_failed.emit(reason)


# --- Companion ------------------------------------------------------------------

func has_ai() -> bool:
	return lobby.get("ai", false)


## Host: play with the companion until a friend joins.
func set_ai(on: bool) -> void:
	if not is_host() or on and not multiplayer.get_peers().is_empty():
		return
	lobby.ai = on
	_forget_friend()
	lobby.peers = 2 if on or not multiplayer.get_peers().is_empty() else 1
	if on:
		_seat_ai()
	else:
		for who: String in lobby.claims.keys():
			if lobby.claims[who] == AI:
				lobby.claims.erase(who)
		lobby.ready = {}
	_push_lobby()


## Host: whoever was lost is not waited for any more, their explorer is free.
func _forget_friend() -> void:
	for who: String in lobby.claims.keys():
		if lobby.claims[who] == AWAY:
			lobby.claims.erase(who)


## The companion takes whichever explorer you do not.
func _seat_ai() -> void:
	for who: String in lobby.claims.keys():
		if lobby.claims[who] == AI:
			lobby.claims.erase(who)
	for who: String in ["orange", "coral"]:
		if not lobby.claims.has(who) and lobby.claims.has("coral" if who == "orange" else "orange"):
			lobby.claims[who] = AI
	lobby.ready[AI] = true


# --- Connection events --------------------------------------------------------

func _on_connected() -> void:
	if _probe:
		_probe.close()
		_probe = null
	_hello.rpc_id(1, code, Settings.finished)


func _on_connection_failed() -> void:
	if seeking:
		_seek()
	else:
		_fail("Could not connect to the room.")


## The line is dead. Perhaps one of the phones was only put away for a moment: this one looks for the room until it
## is there again.
func _on_server_gone() -> void:
	if seeking: # it was in for a moment only
		_seek()
	elif mode == Mode.GUEST and _inside:
		_sought = 0.0
		_probe_round = 0
		lobby.peers = 1 # until it is in again and gets the true one
		_seek()
		line_lost.emit()
	else:
		var was := mode
		leave()
		if was == Mode.GUEST:
			room_closed.emit("The connection was lost.")


## The friend has closed the room on purpose, so nobody has to look for it.
@rpc("authority", "call_remote", "reliable")
func _farewell() -> void:
	(func():
		if mode == Mode.GUEST:
			leave()
			room_closed.emit("Your friend closed the room.")).call_deferred()


## The friend leaves on purpose, so nobody has to wait for them.
@rpc("any_peer", "call_remote", "reliable")
func _goodbye() -> void:
	if is_host() and multiplayer.get_remote_sender_id() == _friend:
		_bye = true


func _on_peer_connected(id: int) -> void:
	_linked_at = Time.get_ticks_msec()
	be_patient(true)
	# The room admits one friend; the hello below checks the code.
	if is_host() and multiplayer.get_peers().size() > 1:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)


func _on_peer_disconnected(id: int) -> void:
	if not is_host() or id != _friend: # a stranger, or the dead line of a friend who is back already
		return
	_friend = 0
	lobby.peers = 1
	lobby.ready = {}
	var who := character_of(id)
	if who != "": # their explorer waits for them, also in the camp
		if _bye and not in_game:
			lobby.claims.erase(who)
		else:
			lobby.claims[who] = AWAY
	lobby.eyes = ""
	if _bye:
		lobby.wish = ""
	_bye = false
	if not in_game:
		lobby.world = "" # this is decided again when both are here
	friend_lost.emit()
	_push_lobby()
	if _stale:
		renew.call_deferred()


@rpc("any_peer", "call_remote", "reliable")
func _hello(their_code: String, finished: Array) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if their_code != code:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)
		return
	_friend = id
	_friend_ip = (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id).get_remote_address()
	_stale = false
	heir = false # from now on it is a room like any other
	lobby.peers = 2
	lobby.done = {"host": Settings.finished.duplicate(), "guest": _names(finished)}
	if has_ai(): # a real friend takes over from the companion
		lobby.ai = false
		for who: String in lobby.claims.keys():
			if lobby.claims[who] == AI:
				if in_game:
					lobby.claims[who] = id
				else:
					lobby.claims.erase(who)
		lobby.ready = {}
	_welcome.rpc_id(id, in_game)
	for who: String in lobby.claims:
		if lobby.claims[who] == AWAY:
			lobby.claims[who] = id
	_push_lobby()
	if in_game:
		_launch.rpc_id(id, _launch_data.world, _launch_data.seed)
	friend_connected.emit()


@rpc("authority", "call_remote", "reliable")
func _welcome(playing: bool) -> void:
	seeking = false
	_connecting = false
	_inside = true
	_number = multiplayer.get_unique_id()
	in_game = playing
	joined.emit()


# --- What both have won ---------------------------------------------------------------

## Only names, and not too many: this comes from another phone.
func _names(list: Array) -> Array:
	return list.filter(func(n): return n is String and n.length() < 24).slice(0, 64)


## Something was won on this phone: the friend sees it too.
func _tell_done() -> void:
	if mode == Mode.HOST:
		if lobby.get("done", {}).get("host", []) != Settings.finished:
			lobby.get_or_add("done", {}).host = Settings.finished.duplicate()
			_push_lobby()
	elif mode == Mode.GUEST and _inside and lobby.get("done", {}).get("guest", []) != Settings.finished:
		_i_have_done.rpc_id(1, Settings.finished)


@rpc("any_peer", "call_remote", "reliable")
func _i_have_done(finished: Array) -> void:
	if is_host() and multiplayer.get_remote_sender_id() == _friend:
		lobby.get_or_add("done", {}).guest = _names(finished)
		_push_lobby()


# --- Picking a challenge together ------------------------------------------------------

## Host: opens or closes the book of challenges, for both.
func open_book(on: bool) -> void:
	if is_host() and lobby.get("book", false) != on:
		lobby.book = on
		_push_lobby()


## Host: this is what I look at.
func turn_page(world: String, picture: int) -> void:
	if is_host() and lobby.get("page", []) != [world, picture]:
		lobby.page = [world, picture]
		_page.rpc(world, picture)


@rpc("authority", "call_remote", "reliable")
func _page(world: String, picture: int) -> void:
	lobby.page = [world, picture]
	page_turned.emit()


## Host: my finger is here. The friend sees a hand there.
func show_finger(zone: String, at: Vector2, down: bool) -> void:
	if is_host() and not multiplayer.get_peers().is_empty():
		_finger.rpc(zone, at, down)


@rpc("authority", "call_remote", "unreliable_ordered")
func _finger(zone: String, at: Vector2, down: bool) -> void:
	finger.emit(zone, at, down)


## Guest: I look at this one on my own, or "" for: I follow you.
func look_at_page(world: String) -> void:
	if mode == Mode.GUEST and _inside and lobby.get("eyes", "") != world:
		lobby.eyes = world
		_ask_eyes.rpc_id(1, world)


@rpc("any_peer", "call_remote", "reliable")
func _ask_eyes(world: String) -> void:
	if is_host() and world.length() < 24:
		lobby.eyes = world
		page_turned.emit()


## Guest: I would like to play this one. The host decides. "" takes it back.
func make_wish(world: String) -> void:
	if mode == Mode.GUEST and _inside:
		lobby.wish = world # at once, the host confirms it
		_ask_wish.rpc_id(1, world)
		lobby_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _ask_wish(world: String) -> void:
	if is_host() and world.length() < 24 and not in_game:
		lobby.wish = world
		_push_lobby()


## Guest: not this one after all, let us choose again.
func choose_again() -> void:
	if is_host():
		choose_world("")
	else:
		_ask_again.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _ask_again() -> void:
	if is_host() and not in_game:
		choose_world("")


# --- A slow phone is not a lost phone ---------------------------------------------

## A phone says nothing while it builds a challenge. So the line may stay silent for long in the lobby and
## while loading, and only for a moment once both really play. Each side decides this for itself.
func be_patient(on: bool) -> void:
	_patient = on
	_calm_since = Time.get_ticks_msec()
	if on:
		_patient_at = _calm_since
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null or mode == Mode.NONE:
		return
	for id in multiplayer.get_peers():
		if is_host() or id == 1:
			enet.get_peer(id).set_timeout(0, PATIENCE if on else 2000, PATIENCE if on else QUICK)
	if on and enet.host: # what was just said goes out before this phone falls silent itself
		enet.host.flush()


## The friend is in the same level and plays.
func hear_friend() -> void:
	_heard = Time.get_ticks_msec()


## Real time on purpose: the game's own clock can run faster or slower.
func _watch_line() -> void:
	var now := Time.get_ticks_msec()
	if in_game and now - _last_frame > 2500 and _heard > _patient_at: # this phone was put away while both played: is the friend still there?
		be_patient(false)
	if not in_game or now - _heard > 1200 or now - _last_frame > 500:
		_calm_since = now
	elif _patient and now - _calm_since > CALM:
		be_patient(false)
	_last_frame = now


## Host: the friend's game ended without a goodbye and asks for the room again. The old line is dead, even if
## this phone would still wait for it.
func _is_back(ip: String) -> bool:
	if not _friend in multiplayer.get_peers() or Time.get_ticks_msec() - _linked_at < 3000:
		return false
	if (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(_friend).get_remote_address() != ip:
		return false
	var old := _friend
	(multiplayer as SceneMultiplayer).disconnect_peer(old)
	_on_peer_disconnected(old)
	return true


# --- Lobby ----------------------------------------------------------------------

func _push_lobby() -> void:
	for who: String in lobby.get("looks", {}).keys():
		if not lobby.claims.has(who): # nobody plays this part any more
			lobby.looks.erase(who)
	_set_lobby.rpc(lobby)
	lobby_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _set_lobby(state: Dictionary) -> void:
	lobby = state
	lobby_changed.emit()


## Select, deselect or switch explorer. The host decides, so two taps at the
## same moment can never both win.
func toggle_claim(who: String) -> void:
	if is_host():
		_claim(1, who, Settings.figure)
	else:
		_ask_claim.rpc_id(1, who, Settings.figure)


@rpc("any_peer", "call_remote", "reliable")
func _ask_claim(who: String, likes: String) -> void:
	if is_host():
		_claim(multiplayer.get_remote_sender_id(), who, likes)


## likes: the figure this player had last time, taken again if it is free.
func _claim(peer: int, who: String, likes := "") -> void:
	if who != "orange" and who != "coral" or in_game:
		return
	var owner_id: int = lobby.claims.get(who, 0)
	if owner_id in [AI, AWAY]: # you may always swap with the companion, and nobody has to wait for a lost friend here
		lobby.claims.erase(who)
		owner_id = 0
	if owner_id == peer:
		lobby.claims.erase(who)
	elif owner_id == 0:
		var old := character_of(peer)
		if old != "":
			lobby.claims.erase(old)
			_trade_looks() # the figure comes along
		elif may_look(who, likes):
			lobby.get_or_add("looks", {})[who] = likes
		lobby.claims[who] = peer
	else:
		return
	lobby.ready = {}
	if has_ai():
		_seat_ai()
	_push_lobby()


## Cobalt and Violet change the part together with whoever plays them. Orange and Coral stay what they are.
func _trade_looks() -> void:
	var was: Dictionary = lobby.get("looks", {})
	lobby.looks = {}
	for who: String in was:
		if was[who] in Cast.FREE:
			lobby.looks[Cast.other(who)] = was[who]


## Can this part look like that? Not when the other one does already.
func may_look(who: String, figure: String) -> bool:
	return figure in Cast.choices(who) and (figure == who or lobby.get("looks", {}).get(Cast.other(who), "") != figure)


## May this phone pick the figure of a part? Everybody their own, and the host also that of the AI.
func may_dress(who: String) -> bool:
	var o := owner_of(who)
	return not in_game and o != 0 and (o == my_id() or o == AI and is_host())


## Another figure for a part. The host decides, as with everything in the room.
func dress(who: String, figure: String) -> void:
	if not may_dress(who):
		return
	if owner_of(who) == my_id():
		Settings.figure = figure if figure in Cast.FREE else ""
		Settings.save()
	if is_host():
		_dress(who, figure)
	else:
		_ask_dress.rpc_id(1, who, figure)


@rpc("any_peer", "call_remote", "reliable")
func _ask_dress(who: String, figure: String) -> void:
	if is_host() and lobby.claims.get(who, 0) == multiplayer.get_remote_sender_id():
		_dress(who, figure)


func _dress(who: String, figure: String) -> void:
	if in_game or not may_look(who, figure):
		return
	lobby.get_or_add("looks", {})[who] = figure
	_push_lobby()


## Both have chosen, and now each takes the other one. The host does it for both at once.
func swap() -> void:
	if is_host():
		_swap_both()
	else:
		_ask_swap.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _ask_swap() -> void:
	if is_host():
		_swap_both()


func _swap_both() -> void:
	if in_game or has_ai() or not both_claimed():
		return
	lobby.claims = {"orange": lobby.claims.coral, "coral": lobby.claims.orange}
	_trade_looks()
	lobby.ready = {}
	_push_lobby()


func choose_world(world: String) -> void:
	if is_host():
		lobby.world = world
		lobby.ready = {AI: true} if has_ai() else {}
		_push_lobby()


func set_ready(value: bool) -> void:
	if is_host():
		_ready_up(1, value)
	else:
		_ask_ready.rpc_id(1, value)


@rpc("any_peer", "call_remote", "reliable")
func _ask_ready(value: bool) -> void:
	if is_host():
		_ready_up(multiplayer.get_remote_sender_id(), value)


func _ready_up(peer: int, value: bool) -> void:
	lobby.ready[peer] = value
	_push_lobby()


func can_start() -> bool:
	if not both_claimed() or lobby.world == "":
		return false
	for who: String in lobby.claims:
		if not lobby.ready.get(lobby.claims[who], false):
			return false
	return true


func start_game(seed_value := -1) -> void:
	if not is_host() or not can_start():
		return
	in_game = true
	lobby.book = false
	lobby.wish = ""
	lobby.eyes = ""
	_launch_data = {"world": lobby.world, "seed": seed_value if seed_value >= 0 else randi() % 100000}
	_push_lobby()
	_launch.rpc(_launch_data.world, _launch_data.seed)


@rpc("authority", "call_local", "reliable")
func _launch(world: String, seed_value: int) -> void:
	in_game = true
	launch.emit(world, seed_value)


func end_game() -> void:
	in_game = false
	be_patient(true)
	if is_host():
		lobby.ready = {AI: true} if has_ai() else {}
		lobby.world = ""
		_push_lobby()
