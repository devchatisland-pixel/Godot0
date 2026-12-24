class_name ScenicProps
extends RefCounted
## A few single props put by hand on the finished map (drawn by MapVehicles):
##   - on the beach between a lighthouse and the north watchtower: two deck chairs and a beach
##     ball;
##   - one deck chair on a beach near the north-east lighthouse (not on its own sand strip);
##   - deck chairs and a beach ball on a few lonely beaches, far from the lighthouses and from
##     everything else;
##   - a billboard on the border of the central park, by a downtown tower.
## Pure data in, a list of placements out: {"file", "title", "at": Vector3, "yaw", "length"}
## (`length`: longest side of the model, in cells; the model stands on the ground at `at`).

const Kind := CityTypes.Kind
const Zone := CityTypes.Zone

const BALL := "res://props/beach/beach_ball.glb"
const CHAIR := "res://props/beach/deck_chair.glb"
const BILLBOARD := "res://props/park/park_billboard.glb"

## The beach between these two (top-left cells of their lots): lighthouse, watchtower.
const BEACH_FROM := Vector2i(118, 94)
const BEACH_TO := Vector2i(150, 78)
## The lighthouse near which one more deck chair stands, on another beach than its own zone.
const LONE_CHAIR_NEAR := Vector2i(279, 96)
const LONE_CHAIR_REACH := 30
## The downtown tower the park billboard stands next to (top-left cell of its lot).
const BILLBOARD_NEAR := Vector2i(179, 165)
const BILLBOARD_WIDTH := 4.5

## Sizes in cells (a little bigger than life, so they can be seen).
const BALL_LEN := 0.16
const CHAIR_LEN := 0.45

## Turned by hand once everything is placed: [spot of the chair, the way the sitter looks].
const TURNED := [
	[Vector2(130.70, 84.14), Vector2(0, -1)], [Vector2(130.16, 84.28), Vector2(0, -1)],  # P-000, P-001
	[Vector2(102.32, 116.71), Vector2(0, -1)], [Vector2(102.68, 116.29), Vector2(-1, 0)], # P-004, P-005
	[Vector2(300.70, 128.99), Vector2(0, 1)], [Vector2(300.50, 129.50), Vector2(1, 0)],  # P-013, P-014
	[Vector2(300.30, 130.01), Vector2(1, 0)],                                          # P-015
	[Vector2(149.96, 63.61), Vector2(0, -1)], [Vector2(150.50, 63.50), Vector2(0, -1)],  # P-017, P-018
	[Vector2(151.04, 63.39), Vector2(0, -1)],                                          # P-019
	[Vector2(97.68, 244.02), Vector2(-1, 0)], [Vector2(97.50, 243.50), Vector2(-1, 0)],  # P-021, P-022
	[Vector2(97.32, 242.98), Vector2(-1, 0)],                                          # P-023
]
## The set of the beach taken away (P-010 to P-012): listed as "gone", so no number moves.
const DELETED_SET := Rect2(225, 55, 1, 1)
const HAND_REACH := 0.1

## Lonely beaches: how many get chairs and a ball, how far they keep from each other, from
## the lighthouses, and from any building, road or other prop (cells).
const LONELY_SETS := 6
const LONELY_APART := 34.0
## When the map has too few beaches that far apart (since the island was stretched), the last
## sets may stand this close to the others (the first ones keep their places).
const LONELY_APART_MIN := 20.0
const LONELY_FROM_LIGHTHOUSE := 26.0
const LONELY_CLEAR := 12


var out: Array[Dictionary] = []
var _d: CityData
var _taken := PackedByteArray()


static func plan(data: CityData) -> Array[Dictionary]:
	if not data.scenic_props.is_empty():
		return data.scenic_props
	var s := ScenicProps.new()
	s._d = data
	s._taken.resize(data.size * data.size)
	for b in data.building_count():
		if data.b_kind[b] == Kind.EMPTY:
			continue
		var r := data.building_rect(b)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if data.in_bounds(x, y):
					s._taken[data.idx(x, y)] = 1
	s._beach_set()
	s._lone_chair()
	s._lonely_beaches()
	s._park_billboard()
	s._by_hand()
	data.scenic_props = s.out
	return s.out


## Yaw of a deck chair whose sitter looks along `dir` (x, z): the model looks along its +X.
static func chair_yaw(dir: Vector2) -> float:
	return atan2(-dir.y, dir.x)


func _by_hand() -> void:
	for t in TURNED:
		var found := false
		for p in out:
			if p["file"] == CHAIR and Vector2(p["at"].x, p["at"].z).distance_to(t[0]) < HAND_REACH:
				p["yaw"] = chair_yaw(t[1])
				found = true
		if not found:
			push_warning("[Props] no deck chair at %s to turn" % t[0])
	for p in out:
		if DELETED_SET.has_point(Vector2(p["at"].x, p["at"].z)):
			p["gone"] = true


# --- Beach ---------------------------------------------------------------------------------------
## Two deck chairs facing the sea and a ball, on the beach cell nearest to the middle
## of BEACH_FROM - BEACH_TO.
func _beach_set() -> void:
	var a := _anchor(Kind.LIGHTHOUSE, BEACH_FROM)
	var b := _anchor(Kind.WATCHTOWER, BEACH_TO)
	var mid := (a + b) * 0.5
	var c := _beach_cell(mid, int(a.distance_to(b) * 0.6), -1)
	if c.x < 0:
		push_warning("[Props] no beach between %s and %s" % [BEACH_FROM, BEACH_TO])
		return
	var p := Vector3(c.x + 0.5, 0, c.y + 0.5)
	var sea := _to_sea(c)
	var side := Vector3(-sea.z, 0, sea.x)
	var face := chair_yaw(Vector2(sea.x, sea.z))
	_add(CHAIR, "Deck chair", p + side * 0.28 + sea * 0.3, face, CHAIR_LEN)
	_add(CHAIR, "Deck chair", p - side * 0.28 + sea * 0.3, face, CHAIR_LEN)
	_add(BALL, "Beach ball", p + sea * 0.7 + side * 0.45, 0.0, BALL_LEN)


## One deck chair on the beach nearest to the lighthouse at LONE_CHAIR_NEAR whose zone is not
## the lighthouse's own.
func _lone_chair() -> void:
	var at := _anchor(Kind.LIGHTHOUSE, LONE_CHAIR_NEAR)
	var own := _d.zone_at(int(at.x), int(at.y))
	var c := _beach_cell(at, LONE_CHAIR_REACH, own)
	if c.x < 0:
		push_warning("[Props] no other beach near %s" % LONE_CHAIR_NEAR)
		return
	var sea := _to_sea(c)
	_add(CHAIR, "Deck chair", Vector3(c.x + 0.5, 0, c.y + 0.5), chair_yaw(Vector2(sea.x, sea.z)), CHAIR_LEN)


## Free sand cell (with free sand all round it) nearest to `at` within `reach`, whose zone is not
## `not_zone`; (-1, -1) when there is none.
func _beach_cell(at: Vector2, reach: int, not_zone: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for y in range(int(at.y) - reach, int(at.y) + reach + 1):
		for x in range(int(at.x) - reach, int(at.x) + reach + 1):
			if not _sand(x, y) or _d.zone_at(x, y) == not_zone:
				continue
			var room := true
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not _sand(x + o.x, y + o.y) and _d.is_land(x + o.x, y + o.y):
					room = false
			if not room:
				continue
			var d := Vector2(x, y).distance_to(at)
			if d < best_d:
				best_d = d
				best = Vector2i(x, y)
	return best


func _sand(x: int, y: int) -> bool:
	if not _d.in_bounds(x, y):
		return false
	var i := _d.idx(x, y)
	return _d.terrain[i] == CityTypes.Terrain.BEACH and _d.rocky[i] == 0 and _d.road[i] == 0 \
			and _taken[i] == 0 and _d.deco[i] == 0


## Unit vector (x, z) from cell `c` towards the nearest water.
func _to_sea(c: Vector2i) -> Vector3:
	var sum := Vector2.ZERO
	for y in range(c.y - 4, c.y + 5):
		for x in range(c.x - 4, c.x + 5):
			if _d.in_bounds(x, y) and not _d.is_land(x, y):
				sum += Vector2(x - c.x, y - c.y)
	if sum == Vector2.ZERO:
		return Vector3(0, 0, 1)
	sum = sum.normalized()
	return Vector3(sum.x, 0, sum.y)


## Deck chairs facing the sea and a beach ball on LONELY_SETS beaches of the main island with
## nothing around: no lighthouse within LONELY_FROM_LIGHTHOUSE cells, no building, road or
## prop within LONELY_CLEAR. Two or three chairs, by the hash of the cell.
func _lonely_beaches() -> void:
	var lights: Array[Vector2] = []
	for b in _d.building_count():
		if _d.b_kind[b] == Kind.LIGHTHOUSE:
			lights.append(Vector2(_d.building_rect(b).get_center()))
	var cands: Array[Vector2i] = []
	for y in range(LONELY_CLEAR, _d.size - LONELY_CLEAR):
		for x in range(LONELY_CLEAR, _d.size - LONELY_CLEAR):
			if _sand(x, y) and _d.zone_at(x, y) != Zone.DEV and _lonely(x, y, lights):
				cands.append(Vector2i(x, y))
	cands.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return CityTypes.hash2(a.x, a.y, 83) < CityTypes.hash2(b.x, b.y, 83))
	var sets: Array[Vector2i] = []
	for gap: float in [LONELY_APART, LONELY_APART_MIN]:
		for c in cands:
			if sets.size() >= LONELY_SETS:
				break
			var apart := true
			for o in sets:
				if Vector2(o).distance_to(Vector2(c)) < gap:
					apart = false
					break
			if apart:
				sets.append(c)
	for c in sets:
		var p := Vector3(c.x + 0.5, 0, c.y + 0.5)
		var sea := _to_sea(c)
		var side := Vector3(-sea.z, 0, sea.x)
		var face := chair_yaw(Vector2(sea.x, sea.z))
		var chairs := 2 + (CityTypes.hash2(c.x, c.y, 89) & 1)
		for k in chairs:
			_add(CHAIR, "Deck chair", p + side * (float(k) - float(chairs - 1) * 0.5) * 0.55, face, CHAIR_LEN)
		_add(BALL, "Beach ball", p + sea * 0.45 + side * 0.2, 0.0, BALL_LEN)
	if sets.size() < LONELY_SETS:
		push_warning("[Props] only %d lonely beaches" % sets.size())


## True when sand cell (x, y) has sand or sea all round it, no lighthouse near and nothing
## built or placed within LONELY_CLEAR cells.
func _lonely(x: int, y: int, lights: Array[Vector2]) -> bool:
	for l in lights:
		if l.distance_to(Vector2(x, y)) < LONELY_FROM_LIGHTHOUSE:
			return false
	for dy in range(-LONELY_CLEAR, LONELY_CLEAR + 1):
		for dx in range(-LONELY_CLEAR, LONELY_CLEAR + 1):
			var i := _d.idx(x + dx, y + dy)
			if _taken[i] != 0 or _d.road[i] != 0 or _d.deco[i] != 0:
				return false
			if maxi(absi(dx), absi(dy)) <= 1 and _d.is_land(x + dx, y + dy) and not _sand(x + dx, y + dy):
				return false
	return true


# --- Park billboard -----------------------------------------------------------------------------
## The billboard stands on park ground of the central park, on the free run of cells along X
## nearest to the tower at BILLBOARD_NEAR, its face towards the tower.
func _park_billboard() -> void:
	var park := _d.central_park
	if park.size.x <= 0:
		return
	var tower := _anchor(Kind.SKYSCRAPER, BILLBOARD_NEAR)
	var w := int(ceil(BILLBOARD_WIDTH))
	var best := Vector2i(-1, -1)
	var best_d := INF
	for y in range(park.position.y, park.end.y):
		for x in range(park.position.x, park.end.x - w + 1):
			var ok := true
			for k in w:
				if not _park_free(x + k, y):
					ok = false
					break
			if not ok:
				continue
			var d := Vector2(x + w * 0.5, y + 0.5).distance_to(tower)
			if d < best_d:
				best_d = d
				best = Vector2i(x, y)
	if best.x < 0:
		push_warning("[Props] no room for the park billboard")
		return
	var p := Vector3(best.x + w * 0.5, 0, best.y + 0.5)
	var face := 0.0 if tower.y > p.z else PI
	_add(BILLBOARD, "Billboard (central park)", p, face, BILLBOARD_WIDTH)


func _park_free(x: int, y: int) -> bool:
	if not _d.in_bounds(x, y):
		return false
	var i := _d.idx(x, y)
	return _d.zone[i] == Zone.PARK and _d.road[i] == 0 and _taken[i] == 0 and _d.deco[i] == 0


# --- Helpers -----------------------------------------------------------------------------------
## Centre (cells) of the building of `kind` whose lot starts nearest to `cell`; `cell` itself
## when there is none.
func _anchor(kind: int, cell: Vector2i) -> Vector2:
	var best := Vector2(cell) + Vector2(0.5, 0.5)
	var best_d := INF
	for b in _d.building_count():
		if _d.b_kind[b] != kind:
			continue
		var r := _d.building_rect(b)
		var d := Vector2(r.position).distance_to(Vector2(cell))
		if d < best_d:
			best_d = d
			best = Vector2(r.position) + Vector2(r.size) * 0.5
	return best


func _add(file: String, title: String, at: Vector3, yaw: float, length: float) -> void:
	out.append({"file": file, "title": title, "at": at, "yaw": yaw, "length": length})
	var c := Vector2i(int(floor(at.x)), int(floor(at.z)))
	if _d.in_bounds(c.x, c.y):
		_taken[_d.idx(c.x, c.y)] = 1
