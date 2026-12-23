class_name Quality
extends RefCounted
## Placeholder with the names of the speed lane's quality.gd (branch speed): when that one is on main, take it and drop this.
## One function sets how good the picture is; options.gd calls it.

const LEVELS := ["auto", "low", "normal", "high"]


static func apply(game: Node3D, level: String) -> void:
	var i: int = {"low": 2, "normal": 1}.get(level, 0)
	var vp := game.get_viewport()
	if World.simple():  # what the browser can change while it runs
		i = {"low": 2, "high": 0}.get(level, 1)
		vp.scaling_3d_scale = [1.0, 1.0, 0.7][i]
		vp.msaa_3d = [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED][i]
		RenderingServer.directional_shadow_atlas_set_size([4096, 4096, 2048][i], false)
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if i == 0 else Viewport.SCALING_3D_MODE_FSR2
		vp.scaling_3d_scale = [1.0, 0.77, 0.59][i]
		vp.use_taa = i == 0
		RenderingServer.directional_shadow_atlas_set_size([8192, 4096, 2048][i], false)
	game.quality = i
	if game.world:
		game.set_look()
