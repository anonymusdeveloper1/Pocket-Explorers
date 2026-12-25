extends Node
## Loads every script and says which ones do not compile. Takes a few seconds; run it first.
## godot --headless --path . res://tools/compile_test.tscn


func _ready() -> void:
	var bad := 0
	var n := 0
	var todo := ["res://scripts", "res://tools"]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			todo.append(d + "/" + sub)
		for f: String in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				n += 1
				var s := load(d + "/" + f) as GDScript
				if s == null or not s.can_instantiate() and not s.is_abstract():
					bad += 1
					print("BAD ", d, "/", f)
	print("COMPILE-TEST %s, %d scripts" % ["ok" if bad == 0 else "%d BAD" % bad, n])
	get_tree().quit(1 if bad else 0)
