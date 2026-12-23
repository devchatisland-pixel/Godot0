extends SceneTree
## Renders the whole city as one very large isometric picture, cut in square blocks (PNG), for the
## main page of the Chat City web app (chat-city-app/scripts/build-city-tiles.mjs makes the tiles).
## Needs a window (not --headless); tools/render_tiles.ps1 runs it:
##   godot --path . --script res://tools/render_tiles.gd -- --out=<dir> [--ppu=48] [--block=2048]
##         [--lights=day,night] [--only=3_1] [--box=left,top,width,height]
## It starts the real game in a viewport, so the picture is the city as it is played. Every chunk is
## loaded in full detail. --box is the part of the camera plane to draw (world units, v downwards);
## the default holds all the islands with some sea around, an empty one takes the whole map square.

const LIGHTS := {"day": 0.3, "night": 0.78}   # DayNight phases
const SUPERSAMPLE := 2
const CAMERA_BACK := 1500.0

var _opt := {"out": "", "ppu": "48", "block": "2048", "lights": "day,night", "only": "", "box": "-215,0,480,278"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			_opt[kv[0]] = kv[1]
	_run()


func _run() -> void:
	var ppu := float(_opt["ppu"])
	var block := int(_opt["block"])
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.mesh_lod_threshold = 0.0
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var game: Node3D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	vp.add_child(game)
	await process_frame
	game.cfg.near_lod_size = 1.0e9
	game.cfg.max_near_chunks = 100000
	game.cfg.applies_per_frame = 50
	while game._phase != 2:   # RUNNING
		await process_frame
	game.set_process(false)
	# Every chunk at once: a tower may stand in a chunk below the block it shows in.
	var n := float(game.data.size)
	var all := PackedVector2Array([Vector2.ZERO, Vector2(n, 0), Vector2(n, n), Vector2(0, n)])
	var streamer = game.streamer
	while true:
		streamer.update_view(all, 1.0)
		var missing := 0
		for key in streamer._visible_keys:
			missing += int(streamer._chunks[key].near_node == null)
		if missing == 0:
			break
		await process_frame
	streamer.update_view(all, 1.0)
	print("[Tiles] chunks in full detail: ", streamer.loaded_counts())
	# The clock, the fog and everything that moves stand still: they would show as seams.
	Engine.time_scale = 0.0
	for c in game.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	# Highlights depend on where the camera stands, which changes with every block.
	game._sun.light_specular = 0.0

	vp.size = Vector2i(block, block) * SUPERSAMPLE
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var cam: Camera3D = game.camera
	cam.set_process(false)
	cam.far = CAMERA_BACK * 2.0
	cam.size = block / ppu
	var b := cam.global_transform.basis
	var box := Rect2()
	if _opt["box"] != "":
		var k: PackedFloat64Array = _opt["box"].split_floats(",")
		box = Rect2(k[0], k[1], k[2], k[3])
	else:
		var far_x: float = game.data.fog.origin.x + FogIslandShaper.SIZE
		var first := true
		for c in [Vector3.ZERO, Vector3(far_x, 0, 0), Vector3(0, 0, n), Vector3(far_x, 0, n)]:
			var p := Vector2(b.x.dot(c), -b.y.dot(c))
			box = Rect2(p, Vector2.ZERO) if first else box.expand(p)
			first = false
	var size := Vector2i((box.size * ppu).ceil())
	var grid := Vector2i((Vector2(size) / block).ceil())
	print("[Tiles] box %s, picture %s px, %s blocks" % [box, size, grid])

	for light: String in _opt["lights"].split(","):
		game.day_night.set_phase(LIGHTS[light])
		var dir: String = _opt["out"].path_join(light)
		DirAccess.make_dir_recursive_absolute(dir)
		for y in grid.y:
			for x in grid.x:
				if _opt["only"] != "" and not ("%d_%d" % [x, y]) in _opt["only"].split(","):
					continue
				var u := box.position.x + (x + 0.5) * block / ppu
				var v := -(box.position.y + (y + 0.5) * block / ppu)
				cam.global_position = b.x * u + b.y * v + b.z * CAMERA_BACK
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				img.resize(block, block, Image.INTERPOLATE_BILINEAR)
				img.save_png(dir.path_join("%d_%d.png" % [x, y]))
			print("[Tiles] %s row %d/%d" % [light, y + 1, grid.y])
	var f := FileAccess.open(_opt["out"].path_join("picture.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"width": size.x, "height": size.y, "block": block, "cols": grid.x, "rows": grid.y}))
	f.close()
	quit()
