extends SceneTree
## Checks the central park: its ground is the landscape of CentralPark and nothing else stands on it
## but the billboard by the downtown tower, every part loads, the train stays on its line, the boats
## stay on the water, the attractions are clickable.
## Run: godot --headless --script res://tests/test_central_park.gd

var _fails := 0


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	var data := CityGenerator.new(cfg).generate()
	var park := data.central_park
	print("[Test] central park: %s" % park)
	if park.size != CentralPark.SIZE:
		_fail("the park is not the size of its model")
	_check_ground(data, park)
	_check_moves()

	var lib := ModelLibrary.new()
	var node := CentralPark.new()
	root.add_child(node)
	node.build(data, lib)
	var parts := CentralPark.PLACES.size() + 2 + CentralPark.TRAIN.size() + CentralPark.BOATS.size()
	if node.get_child_count() != parts:
		_fail("%d parts of the park instead of %d" % [node.get_child_count(), parts])
	var area := AABB(Vector3(park.position.x, -1.0, park.position.y), Vector3(park.size.x, 10.0, park.size.y))
	var named := 0
	for c: MeshInstance3D in node.get_children():
		if not area.encloses(c.transform * c.mesh.get_aabb()):
			_fail("%s sticks out of the park" % c.name)
		if c.mesh.get_surface_count() != 1:
			_fail("%s has %d surfaces" % [c.name, c.mesh.get_surface_count()])
		named += int(c.has_meta("pick"))
	var picker := BuildingPicker.new()
	root.add_child(picker)
	picker._data = data
	var clickable := picker.add_props(node)
	print("[Test] %d parts, %d clickable" % [node.get_child_count(), clickable])
	if clickable != named or named < 12:
		_fail("attractions that cannot be clicked")
	print("[Test] %s" % ("FAILED: %d" % _fails if _fails > 0 else "all central park checks passed"))
	quit(1 if _fails > 0 else 0)


func _check_ground(data: CityData, park: Rect2i) -> void:
	var free := 0
	for y in range(park.position.y, park.end.y):
		for x in range(park.position.x, park.end.x):
			var i := data.idx(x, y)
			if data.road[i] != 0:
				_fail("a street in the park at %d,%d" % [x, y])
			if data.deco[i] == 0:
				free += 1
			elif data.deco[i] != AmenitiesPlanner.LANDSCAPE:
				_fail("something else on the ground of the park at %d,%d" % [x, y])
	if free != AmenitiesPlanner.BILLBOARD_SPOT.get_area():
		_fail("%d free cells in the park" % free)
	for b in data.building_count():
		var kind := data.b_kind[b]
		if kind != CityTypes.Kind.EMPTY and kind != CityTypes.Kind.POND and data.building_rect(b).intersects(park):
			_fail("building %d (%s) stands in the park" % [b, CityTypes.Kind.keys()[kind]])
	var props := 0
	for p in ScenicProps.plan(data):
		var at: Vector3 = p["at"]
		if park.has_point(Vector2i(int(at.x), int(at.z))):
			props += 1
			if p["file"] != ScenicProps.BILLBOARD:
				_fail("%s stands in the park" % p["file"])
	if props != 1:
		_fail("%d props in the park, only the billboard was expected" % props)


func _check_moves() -> void:
	# The line: even steps, closed, the nose always ahead.
	var line := CentralPark.track_length()
	var before := CentralPark.on_track(-0.1)
	for k in int(line / 0.1):
		var at := CentralPark.on_track(k * 0.1)
		var step := at.origin - before.origin
		if absf(step.length() - 0.1) > 0.003 or step.normalized().dot(before.basis.z) < 0.99:
			_fail("the train jumps or goes sideways at %.1f" % (k * 0.1))
			break
		before = at
	var station := CentralPark.on_track(CentralPark.length_to_station()).origin
	if station.distance_to(Vector3(CentralPark.STATION_X, 0.0, CentralPark.TRACK_HALF.y)) > 0.01:
		_fail("the train does not stop at the station but at %s" % station)
	# Boats: on the water (shore() of tools/make_central_park.py), clear of the island, the bridge, the boathouse.
	for i in CentralPark.BOATS.size():
		var reach := 0.42 if String(CentralPark.BOATS[i][0]).begins_with("boat") else 0.2
		for t in range(0, 48):
			var o := CentralPark.boat_at(i, float(t)).origin
			var p := Vector2(o.x, o.z)
			if not _in_lake(p, reach):
				_fail("%s %d runs aground at %s" % [CentralPark.BOATS[i][0], i, p])
				break
			if p.distance_to(Vector2(1.3, -1.0)) < 1.5 + reach or Rect2(0.9, 0.0, 0.8, 4.0).grow(reach).has_point(p) \
					or Rect2(-5.45, 0.6, 2.05, 1.4).grow(reach).has_point(p):
				_fail("%s %d hits something at %s" % [CentralPark.BOATS[i][0], i, p])
				break


func _in_lake(p: Vector2, reach: float) -> bool:
	var shore := PackedVector2Array()
	for k in 72:
		var a := TAU * k / 72.0
		shore.append(Vector2(0.2 + (6.6 + 0.55 * cos(2 * a + 0.5) + 0.4 * sin(3 * a) - reach) * cos(a),
				-0.5 + (3.55 + 0.5 * sin(2 * a) + 0.3 * cos(3 * a + 1.0) - reach) * sin(a)))
	return Geometry2D.is_point_in_polygon(p, shore)


func _fail(msg: String) -> void:
	_fails += 1
	print("[Test] FAIL: ", msg)
