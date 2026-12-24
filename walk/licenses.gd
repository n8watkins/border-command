extends SceneTree
## Writes every license in full into a file, for the start screen in the browser. Run by web.sh:
## godot --headless --path walk -s res://licenses.gd -- <file>


func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(Credits.texts())
	quit()
