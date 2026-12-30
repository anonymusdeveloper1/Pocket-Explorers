class_name SavedGame
## The game that is going on with a friend, kept on this phone. When Android or iOS closes the app, or its battery is
## empty, both can go on where they were: the host with everything in the level, the guest with the code of the room.
## It is gone as soon as the game is over, or somebody goes back to the camp.

const DAY := 86400
const HOME := "user://game.dat"

static var path := HOME ## a test that wants to try it takes a file of its own
static var _writing := -1 ## the task that is still at it


## Tests leave the player's game alone.
static func on() -> bool: return Settings.keep or path != HOME


## at_once: the phone may close the app any moment. Otherwise it is written beside the game, so that nothing stutters.
static func keep(game: Dictionary, at_once := true) -> void:
	if not on():
		return
	_wait()
	game.time = int(Time.get_unix_time_from_system())
	game.version = _version()
	if at_once:
		_write(game)
	else:
		_writing = WorkerThreadPool.add_task(_write.bind(game))


static func _wait() -> void:
	if _writing >= 0:
		WorkerThreadPool.wait_for_task_completion(_writing)
		_writing = -1


static func _write(game: Dictionary) -> void:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE) # first beside it: an app can be closed in the middle of writing
	if f == null:
		return
	f.store_var(game)
	f.close()
	DirAccess.rename_absolute(path + ".new", path)


## The game that was cut off, {} if there is none.
static func waiting() -> Dictionary:
	_wait()
	if not on() or not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var g: Variant = f.get_var() if f else null
	if not g is Dictionary or not g.has_all(["role", "code", "who", "world", "seed", "time", "version"]) or g.role == "host" and not g.has("level"):
		return {}
	var age: int = int(Time.get_unix_time_from_system()) - int(g.time)
	return g if g.version == _version() and age >= -DAY and age < DAY else {} # another version may build another level


static func drop() -> void:
	_wait()
	if on() and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _version() -> String:
	return "%s/%d" % [ProjectSettings.get_setting("application/config/version", ""), Net.VERSION]
