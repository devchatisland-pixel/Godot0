extends SceneTree
## The plants of the suburbs (SuburbGardens): only on the lawns of that zone, none in a house, before
## its door, on a street, on the lot of a public building or on a parked vehicle; a few of them in
## every part of the zone, and most of the grass left free.
##   godot --headless --path . --script res://tests/test_suburb_gardens.gd

const PART := 24 # side of the squares the zone is looked at by (cells)
var _fails := 0


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	var data := CityGenerator.new(cfg).generate()
	var lib := ModelLibrary.new()
	lib.begin(cfg)
	while lib.load_next(50) < 1.0:
		pass
	ServiceMeshes.build_all(lib)
	PublicMeshes.build_all(lib)
	ParkMeshes.build_all(lib)
	FloraMeshes.build_all(lib)
	SiteMeshes.build_all(lib)
	MapPlacements.turn_quarters(data, lib)
	var t0 := Time.get_ticks_msec()
	var n := SuburbGardens.plan(data, lib)
	var ms := Time.get_ticks_msec() - t0
	print("[Test] %s, planned in %d ms" % [n, ms])
	t0 = Time.get_ticks_msec()
	for b in data.building_count():
		SuburbGardens.walls_of(data, lib, b)
	print("[Test] outlines of all buildings alone: %d ms" % (Time.get_ticks_msec() - t0))
	var again := data.gardens.duplicate(true)
	SuburbGardens.plan(data, lib)
	if data.gardens != again:
		_fail("the plan is not the same twice")

	var walls: Array[Rect2] = []
	for b in data.building_count():
		walls.append_array(SuburbGardens.walls_of(data, lib, b))
	for v: Array in MapExtras.VEHICLES + MapExtras.LAST_VEHICLES + MapExtras.FINAL_VEHICLES:
		walls.append(Rect2(v[1], Vector2.ZERO).grow(0.5))
	var parts := {} # square -> [cells of the zone that are no street, plants]
	var lawn := 0
	for y in data.size:
		for x in data.size:
			if data.zone[data.idx(x, y)] == CityTypes.Zone.SUBURBAN and data.road[data.idx(x, y)] == 0:
				lawn += 1
				_count(parts, Vector2i(x, y) / PART, 0)
	var total := 0
	for key: Vector2i in data.gardens:
		for p: Array in data.gardens[key]:
			total += 1
			var at := Vector2(p[1].origin.x, p[1].origin.z)
			_count(parts, Vector2i(at) / PART, 1)
			if not SuburbGardens.is_lawn(data, int(at.x), int(at.y)):
				_fail("a plant off the lawns at %s" % at)
			if Vector2i(at / data.chunk_size) != key:
				_fail("a plant in the wrong chunk at %s" % at)
			for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var side := Vector2i((at + o * 0.2).floor())
				if data.is_road(side.x, side.y):
					_fail("a plant on the street at %s" % at)
			for r in walls:
				if at.distance_to(at.clamp(r.position, r.end)) < 0.2:
					_fail("a plant in a house, a doorway or a car at %s" % at)
	print("[Test] %d plants on %d cells" % [total, lawn])
	if total < lawn * 0.08 or total > lawn * 0.3:
		_fail("too few or too many plants")
	if n["trees"] * 2 > n["shrubs"]:
		_fail("more trees than a suburb needs")
	for key: Vector2i in parts:
		if parts[key][0] >= 120 and parts[key][1] < 5:
			_fail("a bare part round %s" % ((key * PART) + Vector2i.ONE * (PART / 2)))
	var near := InstanceBatch.new()
	var far := InstanceBatch.new()
	for key: Vector2i in data.gardens:
		SuburbGardens.place_chunk(data, lib, key, near, false)
		SuburbGardens.place_chunk(data, lib, key, far, true)
	for batch: InstanceBatch in [near, far]:
		var drawn := 0
		for id: int in batch.transforms:
			drawn += batch.transforms[id].size() / 12
		if drawn != total:
			_fail("%d plants drawn of %d" % [drawn, total])
	print("[Test] %s" % ("FAILED: %d" % _fails if _fails > 0 else "all suburb checks passed"))
	quit(1 if _fails > 0 else 0)


func _count(parts: Dictionary, key: Vector2i, what: int) -> void:
	if not parts.has(key):
		parts[key] = [0, 0]
	parts[key][what] += 1


func _fail(msg: String) -> void:
	_fails += 1
	if _fails < 30:
		print("[Test] FAIL: ", msg)
