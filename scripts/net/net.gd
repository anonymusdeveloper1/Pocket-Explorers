extends Node
## Host-authoritative LAN room (autoload "Net"). It begins with two places, and grows to four as soon as somebody third
## comes in, a friend or an AI. When only two are left it is small again.
##
## Finding the room: the guest works out the host's address from the code, sends
## it a small unicast UDP probe and waits for an answer. Playing: ENet, which is
## the same on Android, iOS and desktop.

signal room_opened(code: String)
signal join_progress(text: String)
signal join_failed(reason: String)
signal joined
signal lobby_changed
signal friend_connected(who: String) ## host: somebody came in, and plays this explorer
signal friend_lost(who: String) ## host: the phone of a friend is gone. For two: their place stays free for as long as it takes
signal heir_found ## host: the friend goes on without this phone and has the game now. It comes again and again
signal line_lost ## guest: the host's phone is gone. This phone looks for the room by itself until it is back
signal page_turned ## the owner looks at something else in the book, or the friend does
signal finger(zone: String, at: Vector2, down: bool) ## guest: where the owner's finger is in the book
signal room_closed(reason: String)
signal launch(world: String, seed_value: int)

const PROBE_TIMEOUT := 9.0
const KNOCK := 7.0 ## seconds for getting in again, once the room has been found
const VERSION := 17 ## raise when the phones could no longer play together
const AWAY := -1 ## "peer" of a friend who is lost and may come back

const AI := -7 ## "peer" of the companion. In a room for four there may be three: AI on place 1, AI - 1 on place 2, AI - 2 on place 3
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
## Lobby state, owned by the host and mirrored to the guests.
## size: how many places there are, 2 or 4. claims: explorer -> peer id. ready: peer id -> bool. done: peer id -> the challenges they
## have won. peers: how many places are taken, also by an AI. ai: the owner plays with nobody but the AI.
## book: the host has the challenges open, page: [challenge, picture] it looks at. eyes: guest -> what it looks at on
## its own, "" while it follows the host. wishes: guest -> what it would like to play.
## For two the explorers are the parts "orange" and "coral", and looks says which figure plays them (Cast). Both follow from who
## plays as whom, see _seat. For four each figure is an explorer of its own, and places says who stands where: a peer id,
## or 0 for nobody.
var lobby := EMPTY.duplicate(true)
const EMPTY := {"size": 2, "claims": {}, "ready": {}, "world": "", "peers": 1, "ai": false, "done": {}, "book": false, "page": ["", 0], "eyes": {}, "wishes": {}, "looks": {}, "places": []}
var _guests := {} ## host: the peers that have shown the right code -> {"ip": where they are, "since": when they came, "bye": they have said goodbye}
var _friend: int: ## host: the first of them, 0 when there is none
	get: return _guests.keys()[0] if not _guests.is_empty() else 0
var _patient := true
var _heard := {} ## peer id -> when it was last heard in the level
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
var _number := 0 ## guest: the one it had in this room...
var _was := "" ## ...and the figure it was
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
			if _guests.is_empty() and multiplayer.get_peers().is_empty():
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


## How many places this room has now.
func size() -> int: return lobby.get("size", 2)
func four() -> bool: return size() == 4
static func is_ai(peer: int) -> bool: return peer <= AI
## Host: the friends who are in.
func guests() -> Array: return _guests.keys()


## The room is full: nobody is missing. An AI counts too.
func friend_present() -> bool:
	return lobby.peers >= size()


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
	return lobby.get("done", {}).get(o, [])


## Everybody is here, and each of them is somebody.
func both_claimed() -> bool:
	return lobby.claims.size() == size() and friend_present()


# --- Room -------------------------------------------------------------------

## again: the code of a room that this phone had before, to open the same one once more. many: 2 or 4.
func host_room(again := "", many := 2) -> bool:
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
	lobby.size = many
	lobby.done[1] = Settings.finished.duplicate()
	if four(): # the owner stands in the camp at once
		lobby.places = [0, 0, 0, 0]
		_sit(0, 1, Settings.figure)
	else:
		_seat(_free(Settings.figure))
	room_opened.emit(code)
	lobby_changed.emit()
	return true


func _open_line() -> bool:
	for i in 6: # another room on this device may already use the first port
		var enet := ENetMultiplayerPeer.new()
		open_port = game_port + i * 2
		if enet.create_server(open_port, 6) == OK:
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
## the same code. For four the AIs play for them until they do.
func reopen(room: String, who: String, world: String, seed_value: int, looks := {}, many := 2) -> bool:
	if not host_room(room, many):
		return false
	if four():
		lobby.claims = {}
		_sit(0, 1, who)
		for p in range(1, 4):
			_sit(p, _robot(p))
		_count()
	else:
		lobby.claims = {who: 1, Cast.other(who): AWAY}
		lobby.looks = looks.duplicate()
	in_game = true
	lobby.world = world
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
	_was = ""
	heir = false
	stop_scout()
	_stale = false
	_guests = {}
	_heard = {}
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


## So many friends can be in. In the camp the room grows, in a challenge nobody can come in who has no explorer there.
func _most() -> int: return size() - 1 if in_game else 3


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
		elif multiplayer.get_peers().size() >= _most() and not _is_back(ip):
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
	if four() or not is_host() or on and not multiplayer.get_peers().is_empty():
		return
	lobby.ai = on
	lobby.peers = 2 if on or not multiplayer.get_peers().is_empty() else 1
	if on:
		_seat(figure_of(1), AI, _free("", figure_of(1)))
	else:
		_seat(figure_of(1))
	_push_lobby()


## Host: one AI more. As the third one it makes the room grow.
func add_robot(place := -1) -> void:
	if not is_host() or in_game:
		return
	if not four():
		if not friend_present():
			set_ai(true)
			return
		_resize(4)
	if place < 0:
		place = lobby.places.find(0)
	if place > 0 and lobby.places[place] == 0:
		_sit(place, _robot(place))
		_count()
		_push_lobby()


## Host, with four places: this AI goes. A friend who comes takes a free place, or else that of an AI.
func drop_robot(place: int) -> void:
	if is_host() and not in_game and four() and is_ai(lobby.places[place]):
		_stand_up(place)
		_count()
		_push_lobby()


static func _robot(place: int) -> int: return AI + 1 - place


# --- Places and figures ---------------------------------------------------------

## In the camp everybody has a place of their own: the owner of the room on the left (0), the friends or the AIs beside them.
## Who comes stands there at once, as the figure they had last time or the first one that is free, and may pick any
## other. In a room for two nobody chooses a part: the part follows the figure.

## The explorer that is played by whoever stands on a place, "" when nobody is there.
func part_at(place: int) -> String:
	if four():
		return character_of(lobby.places[place]) if lobby.places[place] != 0 else ""
	for who: String in lobby.claims:
		var o := owner_of(who)
		if o != 0 and (o == 1) == (place == 0):
			return who
	return ""


func figure_of(peer: int) -> String:
	var who := character_of(peer)
	return Cast.figure(who) if who != "" else ""


## The figure somebody would like, if nobody else is it, or else the first free one.
func _free(likes: String, taken := "") -> String:
	if Cast.FIGURES.has(likes) and likes != taken:
		return likes
	return Cast.FIGURES.keys().filter(func(f): return f != taken)[0]


## Host: the owner plays as `mine`, and `peer` as `theirs`. Rusty is always the orange one and Coral the coral one, so their
## clothes fit. Between Cobalt and Violet the owner is the orange one.
func _seat(mine: String, peer := 0, theirs := "") -> void:
	var part := "coral" if mine == "coral" or theirs == "orange" else "orange"
	lobby.claims = {part: 1}
	lobby.looks = {part: mine}
	if peer != 0:
		lobby.claims[Cast.other(part)] = peer
		lobby.looks[Cast.other(part)] = theirs
	lobby.ready = {AI: true} if peer == AI else {}


## Host, for four: somebody stands on a place from now on. In the camp as the figure they like, also when an AI has it, or as
## the first free one; in a challenge as the one who is there already. Whoever stood there before gives way.
func _sit(place: int, peer: int, likes := "") -> void:
	var there: String = part_at(place)
	lobby.places[place] = peer
	if in_game:
		lobby.claims[there] = peer
		return
	lobby.claims.erase(there)
	var spare: String = Cast.FIGURES.keys().filter(func(f): return not lobby.claims.has(f))[0]
	var has: int = lobby.claims.get(likes, 0)
	if Cast.FIGURES.has(likes) and (has == 0 or is_ai(has)):
		lobby.claims[likes] = peer
		if has != 0:
			lobby.claims[spare] = has
	else:
		lobby.claims[spare] = peer


func _stand_up(place: int) -> void:
	lobby.claims.erase(part_at(place))
	lobby.places[place] = 0


## Host, for four: who is there now? Whoever was ready has to look again. In the camp two don't need four places.
func _count() -> void:
	lobby.peers = lobby.places.filter(func(o): return o != 0).size()
	lobby.ai = lobby.places.slice(1).all(is_ai)
	lobby.ready = _robots_ready()
	if lobby.peers < 3 and not in_game:
		_resize(2)


func _robots_ready() -> Dictionary:
	return lobby.claims.values().filter(is_ai).reduce(func(all, o): all[o] = true; return all, {})


## Host: so many places from now on, 2 or 4. Whoever is here stays who they are.
func _resize(many: int) -> void:
	var mine := figure_of(1)
	var here: Array = lobby.claims.values().filter(func(o): return o != 1 and o != AWAY)
	var mate: int = 0 if here.is_empty() else (AI if is_ai(here[0]) else here[0])
	var theirs := figure_of(here[0]) if mate != 0 else ""
	lobby.size = many
	lobby.claims = {}
	lobby.looks = {}
	lobby.places = []
	lobby.world = "" # there are other challenges for so many
	lobby.wishes = {}
	lobby.eyes = {}
	lobby.book = false
	if four():
		lobby.places = [0, 0, 0, 0]
		_sit(0, 1, mine)
		if mate != 0:
			_sit(1, mate, theirs)
	else:
		_seat(mine, mate, theirs)
		lobby.ai = mate == AI
		lobby.peers = 1 if mate == 0 else 2


## Is somebody else already this figure? For four an AI swaps with you.
func is_taken(figure: String, peer: int) -> bool:
	if four():
		return not lobby.claims.get(figure, 0) in [0, peer] and not is_ai(lobby.claims[figure])
	return lobby.claims.values().any(func(o: int): return o != peer and o != AWAY and figure_of(o) == figure)


## May this phone say who somebody plays as? Everybody for themselves, and in a room for two the owner also for the AI. For
## four it takes whoever is left.
func may_pick(peer: int) -> bool:
	return not in_game and peer != 0 and character_of(peer) != "" and (peer == my_id() or peer == AI and is_host() and not four())


## Play as another figure. The host decides, so two who tap at the same moment can never both get it.
func pick(figure: String, peer := 0) -> void:
	peer = my_id() if peer == 0 else peer
	if not may_pick(peer) or is_taken(figure, peer):
		return
	if peer == my_id():
		Settings.figure = figure
		Settings.save()
	if is_host():
		_pick(peer, figure)
	else:
		_ask_pick.rpc_id(1, figure)


@rpc("any_peer", "call_remote", "reliable")
func _ask_pick(figure: String) -> void:
	if is_host():
		_pick(multiplayer.get_remote_sender_id(), figure)


func _pick(peer: int, figure: String) -> void:
	if in_game or character_of(peer) == "" or not Cast.FIGURES.has(figure) or is_taken(figure, peer):
		return
	if four():
		var has: int = lobby.claims.get(figure, 0)
		var was := figure_of(peer)
		if figure != was:
			lobby.claims.erase(was)
			if has != 0: # the AI
				lobby.claims[was] = has
			lobby.claims[figure] = peer
	elif peer != 1:
		_seat(figure_of(1), peer, figure)
	else:
		var others: Array = lobby.claims.values().filter(func(o): return o != 1)
		if others.is_empty():
			_seat(figure)
		else: # a friend who is away gives the figure up
			_seat(figure, others[0], _free(figure_of(others[0]), figure))
	_push_lobby()


## Tests: the owner plays this part, whoever it is played by. mine, theirs: the figures, "" for the usual ones.
func force_part(part: String, mine := "", theirs := "") -> void:
	var others: Array = lobby.claims.values().filter(func(o): return o != 1)
	lobby.claims = {part: 1}
	lobby.looks = {part: mine if mine != "" else part, Cast.other(part): theirs if theirs != "" else Cast.other(part)}
	if not others.is_empty():
		lobby.claims[Cast.other(part)] = others[0]
	_push_lobby()


# --- Connection events --------------------------------------------------------

func _on_connected() -> void:
	if _probe:
		_probe.close()
		_probe = null
	_hello.rpc_id(1, code, Settings.finished, _was if _was != "" else Settings.figure)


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


## A friend leaves on purpose, so nobody has to wait for them.
@rpc("any_peer", "call_remote", "reliable")
func _goodbye() -> void:
	if is_host() and _guests.has(multiplayer.get_remote_sender_id()):
		_guests[multiplayer.get_remote_sender_id()].bye = true


func _on_peer_connected(id: int) -> void:
	be_patient(true)
	# The room admits one friend, or three; the hello below checks the code.
	if is_host() and multiplayer.get_peers().size() > _most():
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)


func _on_peer_disconnected(id: int) -> void:
	if not is_host() or not _guests.has(id): # a stranger, or the dead line of a friend who is back already
		return
	var bye: bool = _guests[id].bye
	_guests.erase(id)
	_heard.erase(id)
	var who := character_of(id)
	lobby.eyes.erase(id)
	if four(): # three others go on: in a challenge an AI steps in at once, in the camp the place is free again
		lobby.done.erase(id)
		lobby.wishes.erase(id)
		var place: int = lobby.places.find(id)
		if in_game:
			_sit(place, _robot(place))
		else:
			_stand_up(place)
		_count()
	else:
		lobby.peers = 1
		lobby.ready = {}
		for of: Dictionary in [lobby.done, lobby.wishes]: # it is still theirs when they come back
			if of.has(id):
				of[AWAY] = of[id]
				of.erase(id)
		if bye:
			lobby.wishes = {}
		if who != "": # their explorer waits for them, also in the camp
			if bye and not in_game:
				_seat(figure_of(1))
			else:
				lobby.claims[who] = AWAY
	if not in_game:
		lobby.world = "" # this is decided again when all are here
	_push_lobby()
	friend_lost.emit(who)
	if _stale:
		renew.call_deferred()


## likes: the figure the friend was in this room a moment ago, or else the one they played as last time.
@rpc("any_peer", "call_remote", "reliable")
func _hello(their_code: String, finished: Array, likes: String) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if their_code != code:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)
		return
	var ip := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id).get_remote_address()
	await _drop_dead(ip)
	if not is_host() or not id in multiplayer.get_peers(): # gone meanwhile
		return
	if _guests.size() >= _most(): # a game has just begun without them
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)
		return
	_friend_ip = ip
	_guests[id] = {"ip": _friend_ip, "since": Time.get_ticks_msec(), "bye": false}
	_stale = false
	heir = false # from now on it is a room like any other
	lobby.done[1] = Settings.finished.duplicate()
	lobby.done[id] = _names(finished)
	if not in_game and not four() and _guests.size() > 1: # the third one
		_resize(4)
	if four():
		_sit(_place_for(likes), id, likes)
		_count()
		_let_in(id)
		return
	lobby.peers = 2
	lobby.done.erase(AWAY)
	if lobby.wishes.has(AWAY):
		lobby.wishes = {id: lobby.wishes[AWAY]}
	if in_game: # a friend comes back, or takes over from the companion: as the figure that is already in the level
		for who: String in lobby.claims:
			if lobby.claims[who] in [AI, AWAY]:
				lobby.claims[who] = id
		if has_ai():
			lobby.ready = {}
	else:
		_seat(figure_of(1), id, _free(likes if likes != "" else figure_of(AWAY), figure_of(1)))
	lobby.ai = false
	_let_in(id)


## Host: a friend whose game ended without a goodbye comes back from the same phone. Nobody has noticed yet that their old
## line is dead, and they would stand here twice. So whoever is here from that phone is asked whether they still are.
func _drop_dead(ip: String) -> void:
	var same := _guests.keys().filter(func(o): return _guests[o].ip == ip)
	if same.is_empty():
		return
	var from := Time.get_ticks_msec()
	for o: int in same:
		if o in multiplayer.get_peers():
			_still_there.rpc_id(o)
	var silent := func(o): return _guests.has(o) and _guests[o].get("there", 0) < from
	while is_host() and Time.get_ticks_msec() - from < 1500 and same.any(silent):
		await get_tree().process_frame
	for o: int in same.filter(silent) if is_host() else []:
		if o in multiplayer.get_peers():
			(multiplayer as SceneMultiplayer).disconnect_peer(o)
		_on_peer_disconnected(o)


@rpc("authority", "call_remote", "reliable")
func _still_there() -> void:
	_i_am.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _i_am() -> void:
	if is_host() and _guests.has(multiplayer.get_remote_sender_id()):
		_guests[multiplayer.get_remote_sender_id()].there = Time.get_ticks_msec()


func _let_in(id: int) -> void:
	_welcome.rpc_id(id, in_game)
	_push_lobby()
	if in_game:
		_launch.rpc_id(id, _launch_data.world, _launch_data.seed)
	friend_connected.emit(character_of(id))


## For four: the first free place, or else that of an AI. In a challenge that of the explorer they were, when an AI plays it.
func _place_for(likes: String) -> int:
	if in_game and is_ai(lobby.claims.get(likes, 0)):
		return lobby.places.find(lobby.claims[likes])
	var free: int = lobby.places.find(0)
	return free if free > 0 else range(1, 4).filter(func(p): return is_ai(lobby.places[p]))[0]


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
		if lobby.get_or_add("done", {}).get(1, []) != Settings.finished:
			lobby.done[1] = Settings.finished.duplicate()
			_push_lobby()
	elif mode == Mode.GUEST and _inside and lobby.get("done", {}).get(my_id(), []) != Settings.finished:
		_i_have_done.rpc_id(1, Settings.finished)


@rpc("any_peer", "call_remote", "reliable")
func _i_have_done(finished: Array) -> void:
	if is_host() and _guests.has(multiplayer.get_remote_sender_id()):
		lobby.done[multiplayer.get_remote_sender_id()] = _names(finished)
		_push_lobby()


# --- Picking a challenge together ------------------------------------------------------

## Host: opens or closes the book of challenges, for both.
func open_book(on: bool) -> void:
	if is_host() and lobby.get("book", false) != on:
		lobby.book = on
		_push_lobby()


## What somebody would like to play, and what they look at on their own.
func wish_of(who: String) -> String: return lobby.get("wishes", {}).get(lobby.claims.get(who, 0), "")
func eyes_of(who: String) -> String: return lobby.get("eyes", {}).get(lobby.claims.get(who, 0), "")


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
	if mode == Mode.GUEST and _inside and lobby.eyes.get(my_id(), "") != world:
		lobby.eyes[my_id()] = world
		_ask_eyes.rpc_id(1, world)


@rpc("any_peer", "call_remote", "reliable")
func _ask_eyes(world: String) -> void:
	if is_host() and world.length() < 24:
		lobby.eyes[multiplayer.get_remote_sender_id()] = world
		page_turned.emit()


## Guest: I would like to play this one. The host decides. "" takes it back.
func make_wish(world: String) -> void:
	if mode == Mode.GUEST and _inside:
		lobby.wishes[my_id()] = world # at once, the host confirms it
		_ask_wish.rpc_id(1, world)
		lobby_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _ask_wish(world: String) -> void:
	if is_host() and world.length() < 24 and not in_game:
		lobby.wishes[multiplayer.get_remote_sender_id()] = world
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


## This phone is in the same level and plays.
func hear_friend(id: int) -> void:
	_heard[id] = Time.get_ticks_msec()


## When the one was heard who has been silent for longest. A guest only needs the host.
func _all_heard() -> int:
	return (_guests.keys() if is_host() else [1]).map(func(id): return _heard.get(id, 0)).reduce(func(a, b): return mini(a, b), Time.get_ticks_msec())


## Real time on purpose: the game's own clock can run faster or slower.
func _watch_line() -> void:
	var now := Time.get_ticks_msec()
	var heard := _all_heard() if not _guests.is_empty() or not is_host() else 0
	if in_game and now - _last_frame > 2500 and heard > _patient_at: # this phone was put away while both played: is the friend still there?
		be_patient(false)
	if not in_game or now - heard > 1200 or now - _last_frame > 500:
		_calm_since = now
	elif _patient and now - _calm_since > CALM:
		be_patient(false)
	_last_frame = now


## Host: the game of a friend ended without a goodbye and asks for the room again. The old line is dead, even if
## this phone would still wait for it.
func _is_back(ip: String) -> bool:
	for old: int in _guests.keys():
		if old in multiplayer.get_peers() and _guests[old].ip == ip and Time.get_ticks_msec() - _guests[old].since >= 3000:
			(multiplayer as SceneMultiplayer).disconnect_peer(old)
			_on_peer_disconnected(old)
			return true
	return false


# --- Lobby ----------------------------------------------------------------------

func _push_lobby() -> void:
	_set_lobby.rpc(lobby)
	lobby_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _set_lobby(state: Dictionary) -> void:
	lobby = state
	_was = figure_of(my_id())
	lobby_changed.emit()


func choose_world(world: String) -> void:
	if is_host():
		lobby.world = world
		lobby.ready = _robots_ready()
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
	lobby.wishes = {}
	lobby.eyes = {}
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
		lobby.ready = _robots_ready()
		lobby.world = ""
		_push_lobby()
