class_name CentralPark
extends Node3D
## The central park: one landscape made for its 30 x 24 cells (tools/make_central_park.py), with a
## lake and a temple on its island, a hill with a waterfall, a palm house, a maze, an open-air
## theatre, tulips under a mill. A little train goes round it and through the hill, boats and
## swans go round the lake, the carousel and the sails turn. Every attraction is clickable.
## Drawn at all zooms, one MeshInstance3D (one draw call) per part.

const PACK := "res://FREEMODELS/curated/central_park.glb"
const SIZE := Vector2i(30, 24)

## Parts that stand still: node of the pack, name shown when clicked, note.
const PLACES := [
	["ground", "Central Park", "lawns, lake and the miniature railway"],
	["hill", "Lookout Hill", "a waterfall, a round tower, the railway tunnel"],
	["temple", "Island Temple", "on its island in the lake"],
	["bridge", "Stone Bridge", "the way to the temple"],
	["boathouse", "Boathouse", "rowing boats for hire"],
	["palm_house", "Palm House", "a glasshouse and its scroll garden"],
	["maze", "Hedge Maze", "a golden sundial in the middle"],
	["theatre", "Shell Theatre", "open-air stage"],
	["floral_clock", "Floral Clock", "ten past ten, in flowers"],
	["mill", "Tulip Mill", "beside its tulips"],
	["carousel_base", "", ""],
	["station", "Park Station", "stop of the miniature railway"],
	["chess", "Giant Chess", "a game under way"],
	["gates", "", ""],
]
const CAROUSEL_AT := Vector3(2.5, 0.0, 7.6)
const CAROUSEL_SPEED := 0.55
## The hub of the sails, on the south-east side of the mill, and the way they look.
const SAILS_AT := Vector3(4.93, 1.8, -8.22)
const SAILS_YAW := PI / 4.0
const SAILS_SPEED := 0.5

## The railway line: half sizes and corner radius (TRACK in tools/make_central_park.py).
const TRACK_HALF := Vector2(13.9, 10.9)
const TRACK_RADIUS := 3.0
## The train: its cars and how far each one is behind the front one (cells).
const TRAIN := [["engine", 0.0], ["coach_a", 0.72], ["coach_b", 1.40], ["coach_c", 2.08]]
const TRAIN_SPEED := 1.15
## It stops at the station: place of the engine on the line (x on the south side), and how long.
const STATION_X := 5.0
const STATION_STOP := 5.0
const BRAKE := 2.2

## Boats and swans: node, middle and half sizes of the oval it goes round, seconds for a turn, start.
const WATER_Y := 0.064
const BOATS := [
	["boat_a", Vector2(-2.6, -1.4), Vector2(1.8, 0.8), 46.0, 0.1],
	["boat_b", Vector2(4.7, -0.7), Vector2(1.0, 1.2), -40.0, 0.6],
	["swan", Vector2(-1.9, 1.35), Vector2(1.0, 0.45), 38.0, 0.0],
	["swan", Vector2(-1.9, 1.35), Vector2(1.0, 0.45), 38.0, 0.09],
	["swan", Vector2(3.6, 1.6), Vector2(0.9, 0.4), -34.0, 0.4],
]

var _middle := Transform3D.IDENTITY
var _count := 0
var _time := 0.0
var _train: Array[MeshInstance3D] = []
var _train_at := 0.0
var _waiting := 0.0
var _boats: Array[MeshInstance3D] = []
var _carousel: MeshInstance3D
var _sails: MeshInstance3D


func build(data: CityData, lib: ModelLibrary) -> void:
	var park := data.central_park
	if park.size.x <= 0:
		return
	if park.size != SIZE:
		push_warning("[Park] the central park is %s cells, its model %s" % [park.size, SIZE])
		return
	# The middle of the park is in the place of every part, not of this node: BuildingPicker reads those.
	_middle.origin = Vector3(park.position.x + SIZE.x * 0.5, 0.0, park.position.y + SIZE.y * 0.5)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.9
	for p in PLACES:
		_add(lib, paint, p[0], p[1], p[2])
	_carousel = _add(lib, paint, "carousel", "Carousel", "eight wooden horses", Transform3D(Basis(), CAROUSEL_AT))
	_sails = _add(lib, paint, "sails", "", "", Transform3D(Basis(), SAILS_AT))
	for car in TRAIN:
		_train.append(_add(lib, paint, car[0], "", ""))
	for b in BOATS:
		_boats.append(_add(lib, paint, b[0], "", ""))
	_train_at = length_to_station()
	_move(0.0)
	print("[Park] central park: %d parts placed" % _count)


func _add(lib: ModelLibrary, paint: Material, node: String, title: String, note: String,
		xform := Transform3D.IDENTITY) -> MeshInstance3D:
	var mesh_name := "central_park:" + node
	if lib.named_id(mesh_name) < 0:
		var mesh := lib.load_node(PACK, node)
		if mesh == null:
			push_warning("[Park] could not load " + node)
			return null
		lib.add_named(mesh_name, one_surface(mesh, paint))
	var mi := MeshInstance3D.new()
	mi.name = "Park_%s_%d" % [node, _count]
	mi.mesh = lib.meshes[lib.named_id(mesh_name)]
	mi.transform = _middle * xform
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not title.is_empty():
		mi.set_meta("pick", {"uid": "CP-%02d" % _count, "number": _count, "title": title, "kind": "CENTRAL_PARK",
				"model": "central_park.glb: " + node, "category": "Central park", "note": note, "front": Vector3.BACK})
	add_child(mi)
	_count += 1
	return mi


## The mesh with the plain colours of its materials painted on its vertices: one surface, so one
## draw call instead of some thirty.
static func one_surface(mesh: Mesh, paint: Material) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		var part := PackedColorArray()
		if arrays[Mesh.ARRAY_INDEX] != null:
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var v2 := PackedVector3Array()
			var n2 := PackedVector3Array()
			v2.resize(index.size())
			n2.resize(index.size())
			for i in index.size():
				v2[i] = v[index[i]]
				n2[i] = n[index[i]]
			v = v2
			n = n2
		part.resize(v.size())
		part.fill(mat.albedo_color if mat != null else Color.WHITE)
		verts.append_array(v)
		normals.append_array(n)
		colors.append_array(part)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	made.surface_set_material(0, paint)
	return made


# --- Moving parts -------------------------------------------------------------------------------
func _process(delta: float) -> void:
	_move(minf(delta, 0.1))


func _move(delta: float) -> void:
	_time += delta
	if _carousel != null:
		_carousel.transform = _middle * Transform3D(Basis(Vector3.UP, -_time * CAROUSEL_SPEED), CAROUSEL_AT)
	if _sails != null:
		_sails.transform = _middle * Transform3D(Basis(Vector3.UP, SAILS_YAW) * Basis(Vector3.BACK, -_time * SAILS_SPEED), SAILS_AT)
	for i in _boats.size():
		if _boats[i] != null:
			_boats[i].transform = _middle * boat_at(i, _time)
	_drive(delta)
	for i in _train.size():
		if _train[i] != null:
			_train[i].transform = _middle * on_track(_train_at - float(TRAIN[i][1]))


## The train slows down before the station, waits there and leaves.
func _drive(delta: float) -> void:
	if _waiting > 0.0:
		_waiting -= delta
		return
	var line := track_length()
	var stop := length_to_station()
	var ahead := fposmod(stop - _train_at, line)
	var since := line - ahead
	var speed := TRAIN_SPEED * clampf(minf(ahead, since) / BRAKE, 0.12, 1.0)
	if delta > 0.0 and ahead > 0.0 and ahead <= speed * delta:
		_train_at = stop
		_waiting = STATION_STOP
		return
	_train_at = fposmod(_train_at + speed * delta, line)


static func track_length() -> float:
	var straight := (TRACK_HALF - Vector2.ONE * TRACK_RADIUS) * 2.0
	return (straight.x + straight.y) * 2.0 + TAU * TRACK_RADIUS


## How far along the line the engine is when it stands at the station (south side, going west).
static func length_to_station() -> float:
	var straight := (TRACK_HALF - Vector2.ONE * TRACK_RADIUS) * 2.0
	return straight.x + straight.y + PI * TRACK_RADIUS + (straight.x * 0.5 - STATION_X)


## The place on the line `s` cells after the start of the north side, going clockwise; +Z ahead.
static func on_track(s: float) -> Transform3D:
	var inner := TRACK_HALF - Vector2.ONE * TRACK_RADIUS
	s = fposmod(s, track_length())
	for side in 4:
		var angle := side * PI * 0.5
		var along := Vector2.from_angle(angle)
		var out := Vector2.from_angle(angle - PI * 0.5)
		var straight := (inner.x if side % 2 == 0 else inner.y) * 2.0
		var depth := inner.y if side % 2 == 0 else inner.x
		if s <= straight:
			return _facing(out * (depth + TRACK_RADIUS) + along * (s - straight * 0.5), along)
		s -= straight
		var bend := PI * 0.5 * TRACK_RADIUS
		if s <= bend:
			var turn := s / TRACK_RADIUS
			return _facing(out * depth + along * straight * 0.5 + out.rotated(turn) * TRACK_RADIUS, along.rotated(turn))
		s -= bend
	return _facing(Vector2(-inner.x, -TRACK_HALF.y), Vector2.RIGHT)


static func _facing(p: Vector2, ahead: Vector2, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.y)), Vector3(p.x, y, p.y))


## Where boat or swan `i` of BOATS is at `time`, its bow ahead.
static func boat_at(i: int, time: float) -> Transform3D:
	var b: Array = BOATS[i]
	var middle: Vector2 = b[1]
	var half: Vector2 = b[2]
	var turn: float = b[3]
	var a := (time / turn + float(b[4])) * TAU
	var ahead := Vector2(-sin(a) * half.x, cos(a) * half.y) * signf(turn)
	return _facing(middle + Vector2(cos(a) * half.x, sin(a) * half.y), ahead, WATER_Y)
