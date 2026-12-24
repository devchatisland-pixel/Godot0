extends SceneTree
## Checks the central park: its ground is the landscape of CentralPark and nothing else stands on it
## but the billboard by the downtown tower, its two parts load and stay inside it, nothing moves, and
## the park is clickable.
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

	var lib := ModelLibrary.new()
	var node := CentralPark.new()
	root.add_child(node)
	node.build(data, lib)
	if node.get_child_count() != CentralPark.PARTS.size():
		_fail("%d parts of the park instead of %d" % [node.get_child_count(), CentralPark.PARTS.size()])
	if node.is_processing() or node.is_physics_processing():
		_fail("something moves in the park")
	var area := AABB(Vector3(park.position.x, -1.0, park.position.y), Vector3(park.size.x, 10.0, park.size.y))
	for c: MeshInstance3D in node.get_children():
		if not area.encloses(c.transform * c.mesh.get_aabb()):
			_fail("%s sticks out of the park" % c.name)
		if c.mesh.get_surface_count() != 1:
			_fail("%s has %d surfaces" % [c.name, c.mesh.get_surface_count()])
	var picker := BuildingPicker.new()
	root.add_child(picker)
	picker._data = data
	var clickable := picker.add_props(node)
	print("[Test] %d parts, %d clickable" % [node.get_child_count(), clickable])
	if clickable != 1:
		_fail("the park is not clickable, or not once")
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


func _fail(msg: String) -> void:
	_fails += 1
	print("[Test] FAIL: ", msg)
