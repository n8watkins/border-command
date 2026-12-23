class_name Start
extends CanvasLayer
## Before the first day, right after the start screen and in its lettering: how hard it should be.
## One line for each row of Mode.LEVELS, and the border waits until you choose.

const LEFT := 84.0  # where the start screen (tools-src/menu/menu.css) has its own left edge
const DARK := Color(0.07, 0.055, 0.047)

var game: Node3D


func build(g: Node3D) -> void:
	game = g
	layer = 4
	visible = false
	var shade := TextureRect.new()  # dark on the left, like there, and the country still shows on the right
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fade.colors = PackedColorArray([Color(DARK, 0.96), Color(DARK, 0.90), Color(DARK, 0.55)])
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var mid := VBoxContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	mid.offset_left = LEFT
	mid.offset_right = LEFT + 900
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 6)
	shade.add_child(mid)
	var look: PauseMenu = game.hud.pause
	mid.add_child(look.head("How hard should it be?", 84))
	mid.add_child(_words("%d days at the border. The first one starts when you choose." % Stakes.TERM))
	for i in Mode.LEVELS.size():
		var key: String = Mode.LEVELS.keys()[i]
		var gap := Control.new()
		gap.custom_minimum_size.y = 18
		mid.add_child(gap)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		mid.add_child(row)
		var cap: Control = game.hud.key_cap(str(i + 1))
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cap)
		var b := look.line(Mode.of(key).name, choose.bind(key), 48)
		b.name = key
		if key == Mode.FIRST:
			b.add_theme_color_override("font_color", Hud.AMBER)
		row.add_child(b)
		mid.add_child(_words(Mode.of(key).say))


func _words(text: String) -> Label:
	var l: Label = game.hud.label(18)
	l.text = text
	return l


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
