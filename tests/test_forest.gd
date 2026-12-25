extends SceneTree
## The woods and palms (ForestSites): trees only on the meadows of the nature zone, palms only on its
## sand and on the islands that were given some, none on or against a building, a street, a footpath or a prop, the ground dark under the
## woods, and every plant has its near and far model of one surface.
##   godot --headless --path . --script res://tests/test_forest.gd

const Zone := CityTypes.Zone
var _fails := 0


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	var data := CityGenerator.new(cfg).generate()
	var trees := 0
	var palms := 0
	var pines := 0
	for y in data.size:
		for x in data.size:
			var i := data.idx(x, y)
			var plant: int = data.flora[i]
			if plant == 0:
				continue
			if plant > FloraMeshes.NAMES.size():
				_fail("unknown plant %d at %d,%d" % [plant, x, y])
			if plant >= FloraMeshes.PALM:
				palms += 1
				if not (ForestSites.is_beach(data, i) or ForestSites.is_palm_island(data, i)) or data.rocky[i] != 0:
					_fail("a palm off the sand at %d,%d" % [x, y])
			else:
				trees += int(plant != FloraMeshes.BUSH)
				pines += int(plant == FloraMeshes.PINE)
				if data.zone[i] != Zone.NATURE or data.terrain[i] != CityTypes.Terrain.LAND:
					_fail("a tree outside the nature zone at %d,%d" % [x, y])
			if data.deco[i] != 0 and data.deco[i] != AmenitiesPlanner.LAWN:
				_fail("a plant on a footpath at %d,%d" % [x, y])
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if data.is_road(x + dx, y + dy):
						_fail("a plant beside the street at %d,%d" % [x, y])
	for b in data.building_count():
		if data.b_kind[b] == CityTypes.Kind.EMPTY or data.b_kind[b] == CityTypes.Kind.MOUNTAIN:
			continue
		var r := data.building_rect(b).grow(1).intersection(Rect2i(0, 0, data.size, data.size))
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if data.flora[data.idx(x, y)] != 0:
					_fail("a plant against B-%05d at %d,%d" % [b, x, y])
	for p in ScenicProps.plan(data):
		if data.flora[data.idx(int(p["at"].x), int(p["at"].z))] != 0:
			_fail("a plant on the prop at %s" % p["at"])
	_check_mountains(data)
	print("[Test] %d trees (%d pines), %d palms" % [trees, pines, palms])
	if trees < 6000 or trees > 11000:
		_fail("%d trees" % trees)
	if palms < 300 or palms > 1500:
		_fail("%d palms" % palms)

	var lib := ModelLibrary.new()
	FloraMeshes.build_all(lib)
	for plant in FloraMeshes.NAMES:
		var size := [0, 0]
		for k in 2:
			var id := lib.named_id("flora_" + plant + ["", "_far"][k])
			if id < 0:
				_fail("no model for " + plant)
				continue
			if lib.meshes[id].get_surface_count() != 1:
				_fail("%s has more than one surface" % plant)
			size[k] = lib.meshes[id].get_faces().size() / 3
		if size[1] >= size[0]:
			_fail("the far %s is not lighter" % plant)
	var drawn := [0, 0]
	for cy in data.chunks_per_side():
		for cx in data.chunks_per_side():
			for far in 2:
				var batch := InstanceBatch.new()
				FloraPlacer.place_cells(data, lib, data.chunk_rect(cx, cy), batch, far == 1)
				for id in batch.transforms:
					drawn[far] += batch.transforms[id].size() / 12 * lib.meshes[id].get_faces().size() / 3
	print("[Test] triangles of the whole map: %d near, %d far" % drawn)
	if drawn[0] > 2000000 or drawn[1] > 250000:
		_fail("too many triangles")
	print("[Test] %s" % ("FAILED: %d" % _fails if _fails > 0 else "all forest checks passed"))
	quit(1 if _fails > 0 else 0)


## The mountains carry the trees of the map: enough of them on every slope, each one standing on the
## surface of the mesh, none in the snow.
func _check_mountains(data: CityData) -> void:
	if data.mountains.size() != 3:
		_fail("%d mountains" % data.mountains.size())
	var lib := ModelLibrary.new()
	MountainMeshes.build_all(lib)
	for m in data.mountains:
		var v := int(m.z)
		var faces := lib.meshes[lib.named_id(MountainMeshes.NAMES[v])].get_faces()
		var on_it := 0
		for y in range(int(m.y) - 14, int(m.y) + 14):
			for x in range(int(m.x) - 14, int(m.x) + 14):
				if data.flora[data.idx(x, y)] == 0:
					continue
				var at := FloraPlacer.spot(x, y).origin
				var h := MountainMeshes.height_at(data, at.x, at.z)
				if h <= 0.0 or MountainMeshes.at(data, at.x, at.z).z != m.z:
					continue
				on_it += 1
				if absf(data.flora_lift.get(data.idx(x, y), -9.0) - h) > 0.25:
					_fail("a tree not lifted to its slope at %d,%d" % [x, y])
				if h > MountainMeshes.SNOW_LINE[v]:
					_fail("a tree in the snow at %d,%d" % [x, y])
				if on_it % 10 == 0:
					var from := Vector3(at.x - m.x + 0.0013, 50.0, at.z - m.y + 0.0007) # off the edges of the triangles
					var seen := -1.0
					for f in range(0, faces.size(), 3):
						var hit = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, faces[f], faces[f + 1], faces[f + 2])
						if hit != null:
							seen = hit.y
					if absf(seen - h) > 0.02:
						_fail("a tree off the slope at %d,%d: %.2f, the slope is at %.2f" % [x, y, h, seen])
		print("[Test] %s: %d plants on its slopes, %d triangles" % [MountainMeshes.NAMES[v], on_it, faces.size() / 3])
		if on_it < 50:
			_fail("a bare mountain")


func _fail(msg: String) -> void:
	_fails += 1
	if _fails < 30:
		print("[Test] FAIL: ", msg)
