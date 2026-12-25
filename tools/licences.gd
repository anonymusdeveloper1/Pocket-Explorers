extends SceneTree
## Writes the licence texts that have to come along with the app: the Godot Engine and what it contains, the
## fonts, the sounds. godot --headless --path . -s tools/licences.gd -- build/LICENSES.txt

const CREDITS := """Pocket Explorers is made with the Godot Engine 4.7.2. Its explorers and bosses were made with Meshy.

This software is based in part on the work of the FreeType Team. Portions of this software are copyright
(c) 1996-2025 The FreeType Project (https://freetype.org). All rights reserved.
This software is based in part on the work of the Independent JPEG Group.
It contains Mozilla's list of certificates (MPL-2.0). Its source, like all of Godot's, is at
https://github.com/godotengine/godot, tag 4.7.2-stable, folder thirdparty/certs.
The Android part contains AndroidX (The Android Open Source Project), Kotlin, kotlinx.coroutines and annotations
(JetBrains), JSpecify and ListenableFuture (Google), all Apache-2.0, and libc++ (LLVM Project), Apache-2.0 with the
LLVM exception.
The noise in two shaders comes from "Hash without Sine", (c) 2014 David Hoskins, MIT licence.
"""


func _init() -> void:
	var out := "LICENCES OF WHAT POCKET EXPLORERS IS MADE WITH\n\n" + CREDITS + "\n\n1. Godot Engine\n===============\n" + Engine.get_license_text() + "\n\n2. Software that is part of the Godot Engine\n============================================\n"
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
	f.store_string(out.replace("\r\n", "\n").replace("\u00c2\u00a9", "(c)"))
	f.close()
	print("written ", out.length())
	quit()
