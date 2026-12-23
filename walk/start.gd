class_name Start
extends CanvasLayer
## Before the first day: how hard it should be. One line for each row of Mode.LEVELS, and the border waits until you choose.

var game: Node3D


func build(g: Node3D) -> void:
	game = g
	layer = 4
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.01, 0.02, 0.80)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(mid)
	var box: PanelContainer = game.desk._box(0.96)
	mid.add_child(box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	box.add_child(rows)
	rows.add_child(game.desk._title("%d days at the border. How hard should it be?" % Stakes.TERM, 24))
	for i in Mode.LEVELS.size():
		var key: String = Mode.LEVELS.keys()[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		rows.add_child(row)
		var b: Button = game.desk._button("%d  %s" % [i + 1, Mode.of(key).name], choose.bind(key), 18)
		b.name = key
		b.custom_minimum_size = Vector2(150, 46)
		game.desk._style(b, key == Mode.FIRST)
		row.add_child(b)
		var say: Label = game.hud.label(16)
		say.text = Mode.of(key).say
		say.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		say.size_flags_vertical = Control.SIZE_FILL
		row.add_child(say)


func open() -> void:
	visible = true
	game.desk.lay_map(0.0, "")  # the country behind it, which stands still until you choose
	game.desk.tick(0.2)
	game.hud.tick(0.0)
	game.set_mouse()


## 1 or 2 for a row, Enter for the first.
func key(k: int) -> void:
	var i := 0 if k == KEY_ENTER else k - KEY_1
	if i >= 0 and i < Mode.LEVELS.size():
		choose(Mode.LEVELS.keys()[i])


func choose(mode: String) -> void:
	visible = false
	game.begin(mode)
