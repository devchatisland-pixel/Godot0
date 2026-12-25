extends SceneTree
## Every neon of VegasNeons stands once in Las Vegas, on a building of its own, and is drawn (but
## those taken down by hand, TAKEN_DOWN).
##   godot --headless --path . --script res://tests/test_vegas_neons.gd

var _fails := 0


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	var data := CityGenerator.new(cfg).generate()
	var lib := ModelLibrary.new()
	lib.begin(cfg)
	while lib.load_next(40) < 1.0:
		pass
	var all := VegasNeons.neons()
	_check(all.size() == 96, "96 neons in the list (%d)" % all.size())
	var seen := {}
	for b: int in data.b_neon:
		var neon: String = data.b_neon[b]
		var r := data.building_rect(b)
		_check(not seen.has(neon), neon + " only once")
		seen[neon] = b
		_check(all.has(neon), neon + " is in the list")
		_check(data.zone_at(r.position.x, r.position.y) == CityTypes.Zone.ENTERTAINMENT, neon + " in Las Vegas")
		_check(data.b_facing[b] == 1 or data.b_facing[b] == 2, neon + " faces the camera")
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				_check(data.is_land(x, y) and not data.is_road(x, y), neon + " on free ground")
		for o in data.building_count():
			if o != b and data.b_kind[o] != CityTypes.Kind.EMPTY and data.building_rect(o).intersects(r):
				_check(false, "%s stands on building %d" % [neon, o])
		var pick := BuildingPlacer.pick_for(data, lib, b)
		_check(not pick.is_empty(), neon + " has its building")
		var id := lib.named_id(VegasNeons.mesh_name(neon))
		_check(id >= 0 and not lib.is_removed(id) and lib.meshes[id].get_surface_count() > 0, neon + " has its model")
		if pick.is_empty() or id < 0:
			continue
		var batch := InstanceBatch.new()
		BuildingPlacer.place(data, lib, b, batch, false)
		var drawn: PackedFloat32Array = batch.transforms.get(id, PackedFloat32Array())
		_check(drawn.size() == 12, neon + " is drawn once")
		var shape := VegasNeons.board_for(all[neon])
		var box := lib.bounds[id].size
		_check(absf(box.x / box.y - all[neon]) < 0.03 * all[neon] + 0.01, "%s: width / height %.2f, listed %.2f" % [neon, box.x / box.y, all[neon]])
		_check(String(data.b_model[b]).ends_with("_" + shape), neon + " on a board of its shape")
	for neon: String in all:
		_check(seen.has(neon) != VegasNeons.TAKEN_DOWN.has(neon), neon + (" was taken down" if seen.has(neon) else " is on the map"))
	print("[Test] %d neons on the map" % seen.size())
	print("[Test] " + ("OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("[Test] FAIL: ", what)
