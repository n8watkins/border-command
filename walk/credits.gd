class_name Credits
extends RefCounted
## Who made what is in the game, and under which license. The start screen and the page under Esc both show data/credits.json;
## a new asset goes there. The full texts are the files named there, and Godot's own notices, which it knows by itself.


static func all() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json"))


## Every license in full, as one long text.
static func texts() -> String:
	var out := PackedStringArray()
	for q: Dictionary in all().texts:
		out.append_array([_head(q.title), FileAccess.get_file_as_string("res://" + q.file).strip_edges(), ""])
	out.append_array([_head("Godot Engine"), Engine.get_license_text().strip_edges(), "", _head("Parts of Godot by others")])
	for c: Dictionary in Engine.get_copyright_info():
		out.append(c.name)
		for p: Dictionary in c.parts:
			for who: String in p.copyright:
				out.append("    Copyright (c) " + who)
			out.append("    License: " + p.license)
		out.append("")
	var kinds := Engine.get_license_info()
	for k: String in kinds:
		out.append_array([_head("License: " + k), String(kinds[k]).strip_edges(), ""])
	return "\n".join(out)


static func _head(text: String) -> String:
	return "%s\n%s\n" % [text, "-".repeat(text.length())]
