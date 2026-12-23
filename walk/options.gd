class_name Options
extends RefCounted
## What the player set: sound, music, mouse, picture. The browser version keeps it where its start screen reads and writes
## the same (tools-src/menu/menu.js), the PC version in a file. Tests start with the usual values and keep nothing.

const KEY := "border-command"
const FILE := "user://options.json"
const USUAL := {"volume": 1.0, "music": true, "mouse": 1.0, "invert": false, "picture": "auto", "sway": 0.7, "effects": 0.85}

var game: Node3D
var now := USUAL.duplicate()
var _picture := ""


func _init(g: Node3D) -> void:
	game = g


func read() -> void:
	if not game.auto:
		var text := ""
		if OS.has_feature("web"):
			text = str(JavaScriptBridge.eval("(()=>{try{return localStorage.getItem('%s')||''}catch{return ''}})()" % KEY, true))
		elif FileAccess.file_exists(FILE):
			text = FileAccess.get_file_as_string(FILE)
		var kept: Variant = JSON.parse_string(text) if text else null
		if kept is Dictionary:
			for k: String in USUAL:
				if typeof(kept.get(k)) == typeof(USUAL[k]):
					now[k] = kept[k]
	apply()


func change(k: String, to: Variant) -> void:
	now[k] = to
	apply()
	if game.auto:
		return
	var text := JSON.stringify(now)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(()=>{try{localStorage.setItem('%s',%s)}catch{}window.borderMenu?.changed()})()" % [KEY, JSON.stringify(text)], true)
	else:
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		if f:
			f.store_string(text)


## For --trace: what is really in force.
func trace() -> Dictionary:
	return {"mouse": game.mouse, "up": game.upside, "quality": game.quality, "db": snappedf(AudioServer.get_bus_volume_db(0), 0.01), "scale": game.get_viewport().scaling_3d_scale}


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(now.volume, 0.0001, 1.0)))
	AudioServer.set_bus_mute(0, now.volume <= 0.0)
	game.mouse = clampf(now.mouse, 0.2, 3.0)
	game.upside = -1.0 if now.invert else 1.0
	game.sway = clampf(now.sway, 0.0, 1.3)
	game.effects = clampf(now.effects, 0.0, 1.2)
	if now.picture != _picture and now.picture in Quality.LEVELS:
		_picture = now.picture
		Quality.apply(game, _picture)
