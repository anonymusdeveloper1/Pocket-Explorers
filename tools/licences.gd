extends SceneTree
## Writes the licence texts that have to come along with the app: the Godot Engine and what it contains, the
## fonts, the sounds. godot --headless --path . -s tools/licences.gd -- build/LICENSES.txt


func _init() -> void:
	var out := "LICENCES OF WHAT POCKET EXPLORERS IS MADE WITH\n\n1. Godot Engine\n===============\n" + Engine.get_license_text() + "\n\n2. Software that is part of the Godot Engine\n============================================\n"
	for c: Dictionary in Engine.get_copyright_info():
		out += "\n- %s\n" % c.name
		for p: Dictionary in c.parts:
			for who: String in p.copyright:
				out += "    Copyright %s\n" % who
			out += "    Licence: %s\n" % p.license
	out += "\n\nTexts of these licences\n-----------------------\n"
	var texts := Engine.get_license_info()
	for n: String in texts:
		out += "\n### %s\n\n%s\n" % [n, texts[n]]
	out += "\n\n3. Fonts\n========\n" + FileAccess.get_file_as_string("res://assets/fonts/LICENSE.txt") + "\n\n4. Sounds\n=========\n" + FileAccess.get_file_as_string("res://assets/audio/CREDITS.txt")
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(out.replace("\r\n", "\n"))
	f.close()
	print("written ", out.length())
	quit()
