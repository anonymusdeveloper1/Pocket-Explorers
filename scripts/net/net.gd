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
signal friend_lost(can_rejoin: bool)
signal room_closed(reason: String)
signal launch(world: String, seed_value: int)

const PROBE_TIMEOUT := 9.0
const REJOIN_GRACE := 45.0
const VERSION := 12 ## raise when the two phones could no longer play together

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
## claims: "orange"/"coral" -> peer id. ready: peer id -> bool.
var lobby := {"claims": {}, "ready": {}, "world": "", "peers": 1}
var _friend := 0 ## host: the peer that has shown the right code
var _linked_at := 0
var _patient := true
var _heard := 0 ## when the friend's explorer last said where it is
var _last_frame := 0
var _calm_since := 0

var _probe: PacketPeerUDP
var _search_left := 0.0
var _probe_wait := 0.0
var _probe_round := 0
var _connecting := false
var _grace_left := 0.0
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


func is_host() -> bool:
	return mode == Mode.HOST


func my_id() -> int:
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


func both_claimed() -> bool:
	return lobby.claims.size() == 2 and friend_present()


# --- Room -------------------------------------------------------------------

func host_room() -> bool:
	leave()
	var addresses := RoomCode.local_addresses()
	if addresses.is_empty(): # no network: the companion can still play
		addresses = PackedStringArray(["127.0.0.1"])
	var enet: ENetMultiplayerPeer
	var opened := false
	for i in 6: # another room on this device may already use the first port
		enet = ENetMultiplayerPeer.new()
		open_port = game_port + i * 2
		if enet.create_server(open_port, 3) == OK:
			opened = true
			break
	if not opened:
		join_failed.emit("Could not open a room. Close other copies of the game and try again.")
		return false
	multiplayer.multiplayer_peer = enet
	mode = Mode.HOST
	online = addresses[0] != "127.0.0.1"
	code = RoomCode.encode(addresses[0].get_slice(".", 3).to_int(), randi() % RoomCode.NONCES)
	_probe = PacketPeerUDP.new()
	if _probe.bind(probe_port) != OK: # friends would find the other room here
		addresses[0] = "127.0.0.1"
	# Sending one packet now makes iOS show its local network prompt while the
	# host looks at the code, not in the middle of a friend joining.
	_probe.set_dest_address(addresses[0].get_slice(".", 0) + "." + addresses[0].get_slice(".", 1) + "." + addresses[0].get_slice(".", 2) + ".1", probe_port)
	_probe.put_packet("PXHI".to_utf8_buffer())
	lobby = {"claims": {}, "ready": {}, "world": "", "peers": 1}
	room_opened.emit(code)
	lobby_changed.emit()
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
	_probe = PacketPeerUDP.new()
	_probe.bind(0)
	_search_left = PROBE_TIMEOUT
	_probe_wait = 0.0
	_probe_round = 0
	_connecting = false
	join_progress.emit("Looking for your friend…")


func leave() -> void:
	var line := multiplayer.multiplayer_peer
	if line and not (line is OfflineMultiplayerPeer):
		if mode == Mode.HOST and not multiplayer.get_peers().is_empty():
			_farewell.rpc()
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
	_grace_left = 0.0
	_friend = 0
	_patient = true
	lobby = {"claims": {}, "ready": {}, "world": "", "peers": 1}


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
		if _grace_left > 0.0:
			_grace_left -= delta
			if _grace_left <= 0.0 and in_game:
				in_game = false
				friend_lost.emit(false)
	elif mode == Mode.GUEST and _probe and not _connecting:
		_search(delta)
	_watch_line()


func _answer_probes() -> void:
	while _probe and _probe.get_available_packet_count() > 0:
		var parts := _probe.get_packet().get_string_from_utf8().split("|")
		var ip := _probe.get_packet_ip()
		var port := _probe.get_packet_port()
		if parts.size() != 3 or parts[0] != "PXQ" or parts[1] != code:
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
			"FULL":
				_fail("That room is already full.")
			_:
				_fail("You and your friend have different game versions.")
		return
	_search_left -= delta
	if _search_left <= 0.0:
		_fail("No room with that code here. Use the same Wi-Fi as your friend.")
		return
	_probe_wait -= delta
	if _probe_wait <= 0.0:
		_probe_wait = 0.4
		_send_probes()
		_probe_round += 1


## Repeats until the timeout, because iOS drops packets until the player answers
## the local network prompt. Later rounds widen the search for big networks.
func _send_probes() -> void:
	var msg := ("PXQ|%s|%d" % [code, VERSION]).to_utf8_buffer()
	var octet := RoomCode.decode_octet(code)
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
	join_progress.emit("Found it! Joining…")
	var enet := ENetMultiplayerPeer.new()
	if enet.create_client(ip, port) != OK:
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
	lobby.peers = 2 if on or not multiplayer.get_peers().is_empty() else 1
	if on:
		_seat_ai()
	else:
		for who: String in lobby.claims.keys():
			if lobby.claims[who] == AI:
				lobby.claims.erase(who)
		lobby.ready = {}
	_push_lobby()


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
	_hello.rpc_id(1, code)


func _on_connection_failed() -> void:
	_fail("Could not connect to the room.")


## The line is dead. Perhaps only this phone was away for a moment, and the room is still there.
func _on_server_gone() -> void:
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
	if in_game:
		# Keep the friend's explorer reserved while they reconnect.
		var who := character_of(id)
		if who != "":
			lobby.claims[who] = -1
		_grace_left = REJOIN_GRACE
		friend_lost.emit(true)
	else:
		var who := character_of(id)
		if who != "":
			lobby.claims.erase(who)
		lobby.world = "" # who comes next chooses anew
		friend_lost.emit(false)
	_push_lobby()


@rpc("any_peer", "call_remote", "reliable")
func _hello(their_code: String) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if their_code != code:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)
		return
	_friend = id
	lobby.peers = 2
	if has_ai(): # a real friend takes over from the companion
		lobby.ai = false
		for who: String in lobby.claims.keys():
			if lobby.claims[who] == AI:
				if in_game:
					lobby.claims[who] = id
				else:
					lobby.claims.erase(who)
		lobby.ready = {}
	_welcome.rpc_id(id)
	if in_game:
		for who: String in lobby.claims:
			if lobby.claims[who] == -1:
				lobby.claims[who] = id
		_grace_left = 0.0
	_push_lobby()
	if in_game:
		_launch.rpc_id(id, _launch_data.world, _launch_data.seed)
	friend_connected.emit()


@rpc("authority", "call_remote", "reliable")
func _welcome() -> void:
	joined.emit()


# --- A slow phone is not a lost phone ---------------------------------------------

## A phone says nothing while it builds a challenge. So the line may stay silent for long in the lobby and
## while loading, and only for a moment once both really play. Each side decides this for itself.
func be_patient(on: bool) -> void:
	_patient = on
	_calm_since = Time.get_ticks_msec()
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null or mode == Mode.NONE:
		return
	for id in multiplayer.get_peers():
		if is_host() or id == 1:
			enet.get_peer(id).set_timeout(0, PATIENCE if on else 2000, PATIENCE if on else QUICK)
	if on and enet.host: # what was just said goes out before this phone falls silent itself
		enet.host.flush()


## The friend's explorer is in the same game and moves.
func hear_friend() -> void:
	_heard = Time.get_ticks_msec()


## Real time on purpose: the game's own clock can run faster or slower.
func _watch_line() -> void:
	var now := Time.get_ticks_msec()
	if not in_game or now - _heard > 500 or now - _last_frame > 500:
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
		_claim(1, who)
	else:
		_ask_claim.rpc_id(1, who)


@rpc("any_peer", "call_remote", "reliable")
func _ask_claim(who: String) -> void:
	if is_host():
		_claim(multiplayer.get_remote_sender_id(), who)


func _claim(peer: int, who: String) -> void:
	if who != "orange" and who != "coral" or in_game:
		return
	var owner_id: int = lobby.claims.get(who, 0)
	if owner_id == AI: # you may always swap with the companion
		lobby.claims.erase(who)
		owner_id = 0
	if owner_id == peer:
		lobby.claims.erase(who)
	elif owner_id == 0:
		var old := character_of(peer)
		if old != "":
			lobby.claims.erase(old)
		lobby.claims[who] = peer
	else:
		return
	lobby.ready = {}
	if has_ai():
		_seat_ai()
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
	_launch_data = {"world": lobby.world, "seed": seed_value if seed_value >= 0 else randi() % 100000}
	_launch.rpc(_launch_data.world, _launch_data.seed)


@rpc("authority", "call_local", "reliable")
func _launch(world: String, seed_value: int) -> void:
	in_game = true
	launch.emit(world, seed_value)


func end_game() -> void:
	in_game = false
	be_patient(true)
	_grace_left = 0.0
	if is_host():
		for who: String in lobby.claims.keys():
			if lobby.claims[who] == -1:
				lobby.claims.erase(who)
		lobby.ready = {AI: true} if has_ai() else {}
		lobby.world = ""
		_push_lobby()
