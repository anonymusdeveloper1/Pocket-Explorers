extends Node
## Two-process LAN test. Host: --host file. Guest: --guest file.
## The guest is only given the six digits, never an address.

var t := 0.0
var role := ""
var path := ""
var step := 0
var done_at := -1.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	role = a[0]
	path = a[1]
	if role == "--host":
		var bad := 0
		for o in 256:
			for n in [0, 1, 777, 3905]:
				if RoomCode.decode_octet(RoomCode.encode(o, n)) != o:
					bad += 1
		print("CODE roundtrip errors=", bad, " addresses=", RoomCode.local_addresses())
		Net.host_room()
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(Net.code)
		f.close()
		print("HOST code=", Net.code)
		Net.friend_connected.connect(func(): print("HOST friend joined at ", snappedf(t, 0.01)); Net.toggle_claim("orange"))
		Net.friend_lost.connect(func(r): print("HOST friend lost rejoin=", r))
		Net.launch.connect(func(w, s): print("HOST launch ", w, " ", s))
	else:
		Net.join_failed.connect(func(r): print("GUEST failed: ", r); step += 1)
		Net.joined.connect(func(): print("GUEST joined after ", snappedf(t, 0.01), "s"))
		Net.launch.connect(func(w, s): print("GUEST launch ", w, " ", s))
		Net.join_room("abc")
		Net.join_room(FileAccess.get_file_as_string(path))
		t = 0.0
	Net.lobby_changed.connect(_lobby)


func _lobby() -> void:
	print(role, " lobby claims=", Net.lobby.claims.keys(), " peers=", Net.lobby.peers, " ready=", Net.lobby.ready.size())
	if role == "--guest" and Net.lobby.claims.has("orange") and step == 1:
		step = 2
		Net.toggle_claim("orange") # must be refused: already taken
		Net.toggle_claim("coral")
	if role == "--host" and Net.both_claimed() and step == 0:
		step = 1
		Net.choose_world("creek")
		Net.set_ready(true)
	if role == "--guest" and Net.lobby.world == "creek" and step == 2:
		step = 3
		Net.set_ready(true)
	if role == "--host" and Net.can_start() and step == 1:
		step = 2
		Net.start_game()


func _process(d: float) -> void:
	t += d
	if Net.in_game and done_at < 0.0:
		done_at = t
	if t > 12.0 or (done_at >= 0.0 and t > done_at + (0.4 if role == "--guest" else 1.0)):
		print(role, " END claims_ok=", Net.both_claimed(), " in_game=", Net.in_game, " me=", Net.my_character())
		get_tree().quit()
