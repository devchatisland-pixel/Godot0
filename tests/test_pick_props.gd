extends SceneTree
## Checks that the vehicles and the roadblock pieces are clickable: they are all
## registered with the BuildingPicker, and a tap on a roadblock piece selects it.
## Run: godot --headless --script res://tests/test_pick_props.gd

var _fails := 0


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	var data := CityGenerator.new(cfg).generate()
	var lib := ModelLibrary.new()
	lib.begin(cfg)
	while lib.load_next(40) < 1.0:
		pass

	var holder := Node3D.new()
	root.add_child(holder)
	var cam := IsoCamera.new()
	holder.add_child(cam)
	cam.current = true
	var roadblocks := Roadblocks.new()
	holder.add_child(roadblocks)
	roadblocks.build(data, lib)
	var vehicles := MapVehicles.new()
	holder.add_child(vehicles)
	vehicles.build(data, lib)

	var picker := BuildingPicker.new()
	holder.add_child(picker)
	picker.setup(cam, data, lib)
	var nv := picker.add_props(vehicles)
	var nr := picker.add_props(roadblocks)
	# The blockade of the Golden Gate: every vehicle and tent (its glows and crews are not pieces).
	var blockade := BridgeBlockade.new()
	holder.add_child(blockade)
	blockade.build(lib, data)
	var ng := picker.add_props(blockade)
	var wanted := BridgeBlockade.ARMY.size() + BridgeBlockade.RESCUE.size()
	print("[Test] clickable: %d of %d pieces of the blockade" % [ng, wanted])
	if ng != wanted:
		_fail("a piece of the blockade is missing or not clickable")
	for c in blockade.get_children():
		if c.has_meta("pick"):
			var p: Vector3 = c.transform * c.mesh.get_aabb().get_center()
			if data.terrain[data.idx(int(p.x), int(p.z))] != CityTypes.Terrain.LAND:
				_fail("%s of the blockade is not on land" % c.name)
	var meshes := 0
	for n in [vehicles, roadblocks]:
		for c in n.get_children():
			if c is MeshInstance3D:
				meshes += 1
	print("[Test] clickable: %d vehicles, %d roadblock pieces (%d meshes)" % [nv, nr, meshes])
	if nv + nr != meshes:
		_fail("some meshes are not clickable")
	if nr == 0:
		_fail("missing clickable things")

	# Tap on the first roadblock piece, through the camera.
	var shop := roadblocks.get_child(0) as MeshInstance3D
	var c := (shop.transform * shop.mesh.get_aabb()).get_center()
	await process_frame # the camera reads its global transform: it must be inside the tree
	cam.setup(cfg, data.size, c, 30.0)
	await process_frame
	await process_frame
	var screen := cam.unproject_position(c)
	picker._on_tap(screen)
	print("[Test] tap on %s -> selected_prop %d" % [shop.name, picker.selected_prop])
	if picker.selected_prop < 0:
		_fail("a tap on a roadblock piece selects nothing")
	else:
		var info: Dictionary = picker._props[picker.selected_prop]["info"]
		print("[Test] info: %s" % BuildingInfo.to_text(info))
		if String(info["uid"]).is_empty():
			_fail("the tap selected a prop without an id")
	print("[Test] %s" % ("FAILED: %d" % _fails if _fails > 0 else "all pick checks passed"))
	quit(1 if _fails > 0 else 0)


func _fail(msg: String) -> void:
	_fails += 1
	push_error("[Test] " + msg)
	print("[Test] FAIL: ", msg)
