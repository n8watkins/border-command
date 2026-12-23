class_name Front
extends Node
## Between the game and the start screen of the browser version (tools-src/menu/menu.js), which is part of the web page.
## The page shows itself while the game loads; the game then stands by without drawing until Start is pressed. Also the music:
## on the country map, quietly. The page plays it in a browser, this node on the PC.

const LOUD := 0.5  # on the country map, next to the start screen

var game: Node3D
var page: JavaScriptObject  # null on the PC
var _go: JavaScriptObject
var _start := false
var _level := -1.0
var _bed: AudioStreamPlayer


func build(g: Node3D) -> void:
	game = g
	if g.auto:
		return
	if OS.has_feature("web"):
		page = JavaScriptBridge.get_interface("borderMenu")
	else:
		_bed = AudioStreamPlayer.new()
		_bed.stream = load("res://audio/bed.ogg")
		_bed.volume_db = -60
		add_child(_bed)


## Tells the page what is being made ready.
func step(what: String) -> void:
	if page and what:
		page.step(what)


## Everything is ready: wait behind the page until Start is pressed.
func entrance() -> void:
	if not page:
		return
	_go = JavaScriptBridge.create_callback(func(_a: Array) -> void: _start = true)
	RenderingServer.render_loop_enabled = false  # nobody sees it yet, and the film runs smoother
	page.ready(_go)
	while not _start:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	game.options.read()
	_open()


## The page fades once the first pictures are really there.
func _open() -> void:
	for i in 4:
		await get_tree().process_frame
	page.shown()


func tick() -> void:
	var level := 1.0 if game.start.visible else LOUD if game.mode == "map" else 0.0
	if _bed:
		var want: float = level * 0.8 if game.options.now.music else 0.0
		_bed.volume_db = linear_to_db(maxf(0.001, lerpf(db_to_linear(_bed.volume_db), want, 0.02)))
		if want > 0.0 and not _bed.playing:
			_bed.play()
		elif want == 0.0 and _bed.volume_db < -50.0 and _bed.playing:
			_bed.stop()
	elif page and level != _level:  # only when it changes
		_level = level
		page.music(level)
