extends SceneTree
## Writes NOTICES.txt: the licences every copy of the game must carry.
## Godot's MIT licence and its third-party notices come from the running engine,
## so they always match the Godot version that exports the build; the font
## licences come from assets/fonts/. tools/export.sh runs this and puts the file
## beside every build (and inside the .pck).
## godot --headless --path . -s tools/make_notices.gd            writes NOTICES.txt
## godot --headless --path . -s tools/make_notices.gd -- --check  fails if it is out of date

const OUT := "res://NOTICES.txt"
const FONTS := [
	["Luckiest Guy (assets/fonts/LuckiestGuy-Regular.ttf), Apache License 2.0", "res://assets/fonts/LuckiestGuy-LICENSE.txt"],
	["Nunito (assets/fonts/Nunito-ExtraBold.ttf, cut down for Moo), SIL Open Font License 1.1", "res://assets/fonts/Nunito-OFL.txt"],
]
const RULE := "================================================================================"


func _init() -> void:
	var text := build()
	if text.is_empty():
		quit(1)
		return
	if "--check" in OS.get_cmdline_user_args():
		if FileAccess.get_file_as_string(OUT) != text:
			printerr("NOTICES.txt is out of date: run tools/make_notices.gd and commit it")
			quit(1)
			return
		quit(0)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("wrote NOTICES.txt (%d KB)" % (text.length() / 1024))
	quit(0)


func build() -> String:
	var v := Engine.get_version_info()
	var parts: PackedStringArray = []
	parts.append("Moo: licences and notices\n\nThis file travels with every build of Moo. The art and audio, except the fonts, are (c) 2026 Elena Uvarova, licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/); their sources are listed in assets/ASSETS.md in the game's repository, https://github.com/elenuvarova/c9-moo.\n")

	parts.append(section("Moo, MIT License", FileAccess.get_file_as_string("res://LICENSE")))

	parts.append(section("Godot Engine %s (https://godotengine.org), MIT License" % v.string, Engine.get_license_text()))

	for pair in FONTS:
		var body := FileAccess.get_file_as_string(pair[1])
		if body.is_empty():
			printerr("missing licence file: " + pair[1])
			return ""
		parts.append(section(pair[0], body))

	# Godot's own third-party components, as the engine reports them.
	var lines: PackedStringArray = []
	for c in Engine.get_copyright_info():
		lines.append("- " + c.name)
		for p in c.parts:
			for who in p.copyright:
				lines.append("    Copyright " + who)
			lines.append("    License: " + p.license)
	parts.append(section("Third-party components in Godot Engine %s" % v.string, "\n".join(lines)))

	var info := Engine.get_license_info()
	var names := info.keys()
	names.sort()
	for n in names:
		parts.append(section("Licence text: " + n, info[n]))

	return "\n".join(parts).strip_edges() + "\n"


func section(title: String, body: String) -> String:
	return "%s\n%s\n%s\n\n%s\n" % [RULE, title, RULE, body.strip_edges()]
