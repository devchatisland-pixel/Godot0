extends SceneTree
## The hand changes of FinalEdits (and of MapExtras with them) are on the map, and nothing they put
## there stands on a street, on water or on another building.
##   godot --headless --path . --script res://tests/test_final_edits.gd

const Kind := CityTypes.Kind
var _fails := 0
var _d: CityData


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	_d = CityGenerator.new(cfg).generate()
	var lib := ModelLibrary.new()
	lib.begin(cfg)
	while lib.load_next(40) < 1.0:
		pass
	SiteMeshes.build_all(lib)

	# The buildings keep their numbers.
	_is(2577, Kind.ADDED, "jeep_willys", Rect2i(119, 143, 1, 1))
	_is(2585, Kind.CASINO, FinalEdits.CASINO_MODEL, Rect2i(138, 172, 3, 3))
	_is(1739, Kind.NUCLEAR_PLANT, FinalEdits.PLANT_MODEL, FinalEdits.PLANT_LOT)
	_is(2700, Kind.PIER, SiteMeshes.PIER, FinalEdits.PRISON_PIER_LOT)
	for b: int in [1137, 1138, 1139]:
		_is(b, Kind.SAT_DISH, FinalEdits.DISH_MODEL, _d.building_rect(b))
	for b: int in [2677, 2675, 2631, 2628]:
		_check(not _d.b_neon.has(b) and String(_d.b_model[b]).ends_with(VegasNeons.PLAIN), "B-%05d has no neon and no board" % b)

	var made: Array[int] = [2577, 2585, 1739, 1137, 1138, 1139]
	for b in _d.building_count():
		if _d.b_model.get(b, "") == SiteMeshes.PARKING or _d.b_model.get(b, "") == SiteMeshes.HELIPAD \
				or FinalEdits.CINEMA_HOUSES.any(func(h): return h[1] == _d.building_rect(b).position and _d.b_kind[b] == Kind.HOUSE):
			made.append(b)
	_check(made.size() == 6 + 2 + FinalEdits.CINEMA_HOUSES.size(), "parking lot, landing zone and houses (%d)" % made.size())
	for b in made + [2700]:
		var r := _d.building_rect(b)
		_check(not BuildingPlacer.pick_for(_d, lib, b).is_empty(), "B-%05d has its model" % b)
		var ground: bool = b != 2700 # a pier stands in the sea
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				_check(not ground or (_d.is_land(x, y) and not _d.is_road(x, y)), "B-%05d on free ground" % b)
		for o in _d.building_count():
			_check(o == b or _d.b_kind[o] == Kind.EMPTY or not _d.building_rect(o).intersects(r), "B-%05d stands on B-%05d" % [b, o])
		var box: AABB = BuildingPlacer.pick_for(_d, lib, b)["xform"] * lib.bounds[BuildingPlacer.pick_for(_d, lib, b)["id"]]
		_check(Rect2(r).grow(0.2).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)), "B-%05d fits its lot: %s in %s" % [b, box, r])

	# The plant keeps its distance, and its street reaches the port.
	for o in _d.building_count():
		_check(o == 1739 or _d.b_kind[o] == Kind.EMPTY or not _d.building_rect(o).intersects(FinalEdits.PLANT_LOT.grow(2)), "B-%05d too near the plant" % o)
	_check(_d.is_road(109, 244) and _d.is_road(117, 246) and _d.is_road(118, 246), "the street of the plant")

	# The highway of the Golden Gate goes on as an avenue to Central Park (HighwayLink).
	for x in range(HighwayLink.PARK_AVENUE, HighwayLink.EAST_AVENUE + 4):
		_check((_d.road[_d.idx(x, HighwayLink.ROW)] & 3) == CityTypes.ROAD_AVENUE, "the avenue of the highway at column %d" % x)
	for l: Array in HighwayLink.LOTS:
		_check(_d.building_rect(l[0]) == l[2] and _d.b_kind[l[0]] != Kind.EMPTY, "B-%05d beside the avenue" % l[0])
	for x in range(HighwayLink.TOWERS_STREET, _d.west_bridge.y + 1):
		_check(MapAudit.is_highway_lane(_d, x, _d.west_bridge.z), "the highway of the tower island at column %d" % x)
	for l: Array in HighwayLink.TOWER_LOTS:
		_check(_d.building_rect(l[0]) == l[2] and _d.b_kind[l[0]] == Kind.SKYLINE_BLDG, "B-%05d beside the highway" % l[0])
	for b: int in HighwayLink.GONE:
		_check(_d.b_kind[b] == Kind.EMPTY, "B-%05d is out of the way" % b)

	# Woods and palms.
	var trees := 0
	var free := 0
	for y in range(104, 129):
		for x in range(117, 142):
			if Vector2(x, y).distance_to(ForestSites.LONELY_CABIN) < 12.0:
				free += 1
				trees += int(_d.flora[_d.idx(x, y)] != 0)
	_check(float(trees) / free > 0.75, "a deep wood round the cabin: %d plants on %d cells" % [trees, free])
	for r: Rect2i in ForestSites.CLEARINGS:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				_check(_d.flora[_d.idx(x, y)] == 0, "a tree in the way of the fire truck")
	for isle: Array in [[ForestSites.PALM_ISLANDS[0], 120], [ForestSites.PALM_ISLANDS[1], 12], [ForestSites.PALM_ISLANDS[2], 8]]:
		var at: Vector2 = isle[0][0]
		var palms := 0
		for y in range(int(at.y) - 14, int(at.y) + 15):
			for x in range(int(at.x) - 22, int(at.x) + 23):
				if _d.in_bounds(x, y):
					palms += int(_d.flora[_d.idx(x, y)] >= FloraMeshes.PALM)
		print("[Test] %d palms round %s" % [palms, at])
		_check(palms >= isle[1], "palms round %s" % at)

	# Vehicles and boats: numbers kept, catalog entries known.
	_check(MapExtras.LAST_MODELS.all(func(m): return m.is_empty()), "the boats X-047 and X-048 are gone")
	var camp := Rect2()
	for b in _d.building_count():
		if _d.b_kind[b] == Kind.CONCERT:
			camp = Rect2(_d.building_rect(b))
	for m: Array in MapExtras.MODELS:
		if not m.is_empty() and m[0] == "jet_cruiser":
			var hull := Rect2i(Vector2i((m[2] - Vector2(1, 2)).floor()), Vector2i(3, 5))
			for y in range(hull.position.y, hull.end.y):
				for x in range(hull.position.x, hull.end.x):
					_check(_d.terrain[_d.idx(x, y)] == CityTypes.Terrain.DEEP, "the jet cruiser is in deep water at %d,%d" % [x, y])
			var gap: float = m[2].distance_to(m[2].clamp(camp.position, camp.end))
			_check(gap > 8.0 and gap < 20.0, "the jet cruiser is near the concert camp, not beside it (%.1f)" % gap)
	var chair: Vector3 = ScenicProps.plan(_d)[1]["at"] # P-001
	for m: Array in MapExtras.FINAL_MODELS:
		var at: Vector2 = m[2]
		_check(not _d.is_land(int(at.x), int(at.y)), "%s is in the water" % m[6])
		_check(at.distance_to(Vector2(chair.x, chair.z)) < 7.0, "%s is near the deck chair P-001" % m[6])
	for name: String in ["jet_cruiser", "waldo"]:
		_check(lib.load_node(MapExtras.CURATED % name, name) != null, "the model %s loads" % name)
	for v: Array in MapExtras.FINAL_VEHICLES:
		_check(not MapVehicles.entry(v[0]).is_empty(), "%s is in the catalog" % v[0])
	var cars := SiteMeshes.parked_cars()
	print("[Test] %d cars in the parking lot" % cars.size())
	_check(cars.size() >= 15, "cars in the parking lot")
	for c in cars:
		_check(not MapVehicles.entry(c[2]).is_empty(), "%s is in the catalog" % c[2])
	print("[Test] " + ("OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _is(b: int, kind: int, model: String, lot: Rect2i) -> void:
	_check(_d.b_kind[b] == kind and _d.b_model.get(b, "") == model and _d.building_rect(b) == lot,
			"B-%05d is %s %s %s" % [b, Kind.keys()[_d.b_kind[b]], _d.b_model.get(b, ""), _d.building_rect(b)])


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		if _fails < 30:
			print("[Test] FAIL: ", what)
