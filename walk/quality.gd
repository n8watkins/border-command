class_name Quality
extends RefCounted
## How good the picture is: one row for each level, and the only place that sets it. options.gd calls apply().
##
## scale: the size the 3D picture is drawn at, 1 as large as the window. Words and menus are always drawn at full size.
## smooth: how edges are smoothed. shadow: the width of the shadow picture.
## look: what main.gd leaves out, 0 and 1 nothing, 2 lit dust in the air and dark corners (which only the PC has).

const LEVELS := ["auto", "low", "normal", "high"]
const BROWSER := {
	"low": {"scale": 0.7, "smooth": Viewport.MSAA_DISABLED, "shadow": 2048, "look": 2},
	"normal": {"scale": 1.0, "smooth": Viewport.MSAA_2X, "shadow": 4096, "look": 1},
	"high": {"scale": 1.0, "smooth": Viewport.MSAA_4X, "shadow": 4096, "look": 0},
}
const PC := {  # "low" and "normal" are drawn smaller and sharpened, which needs no other smoothing
	"low": {"scale": 0.59, "shadow": 2048, "look": 2},
	"normal": {"scale": 0.77, "shadow": 4096, "look": 1},
	"high": {"scale": 1.0, "shadow": 8192, "look": 0},
}


## "auto" is normal in a browser, where pace.gd then changes the scale to what this PC can do, and high on the PC.
static func row(level: String) -> Dictionary:
	return BROWSER.get(level, BROWSER.normal) if World.simple() else PC.get(level, PC.high)


static func apply(game: Node3D, level: String) -> void:
	var r := row(level)
	var vp := game.get_viewport()
	vp.scaling_3d_scale = r.scale
	if World.simple():  # what the browser can change while it runs
		vp.msaa_3d = r.smooth
		Pace.start(game, level == "auto" and (not game.auto or game.args.has("pace")))
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if r.scale == 1.0 else Viewport.SCALING_3D_MODE_FSR2
		vp.use_taa = r.scale == 1.0
	RenderingServer.directional_shadow_atlas_set_size(r.shadow, false)
	game.quality = r.look
	if game.world:
		game.set_look()
