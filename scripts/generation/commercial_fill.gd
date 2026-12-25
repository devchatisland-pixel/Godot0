class_name CommercialFill
extends RefCounted
## Leaves no bare ground in the commercial zone: the last step on the map, once every building
## stands and the streets are final.
##   - What counts as bare: the cells of the zone with no street, no ground detail and nothing drawn
##     on them (cleared lots, plazas and gardens draw nothing), and the plots of a public service
##     beside it (Zone.CIVIC) that lost their building.
##   - The back of the lots of the small shops of ZoneFill counts too: they fill only the row along
##     their street, so their lot is cut to it and the shop stays where it is.
##   - The ground two cells wide or more becomes small parks (PARKS, tools/make_city_parks.py), the
##     largest that fit first, the parks of a size taking turns.
##   - The strips one cell wide along a street get small shops with a planted cell now and then
##     (GREEN_EVERY); those away from the streets are planted.
## A lot cleared by hand only ever gets green, never a building. The stripe of column 153 stays
## empty (ModelEdits.clear_column, tests/test_column_stripe.gd).

const Kind := CityTypes.Kind
const Zone := CityTypes.Zone

## Lot of a park (its short side first) -> the models of that size (nodes of city_parks.glb).
## They are modelled with their short side along X and their front on +Z.
const PARKS := {
	Vector2i(4, 4): ["park_4x4_a"],
	Vector2i(3, 4): ["park_3x4_a", "park_3x4_b"],
	Vector2i(3, 3): ["park_3x3_a", "park_3x3_b", "park_3x3_c"],
	Vector2i(2, 4): ["park_2x4_a"],
	Vector2i(2, 3): ["park_2x3_a", "park_2x3_b"],
	Vector2i(2, 2): ["park_2x2_a", "park_2x2_b", "park_2x2_c"],
	Vector2i(1, 3): ["park_1x3_a", "park_1x3_b"],
	Vector2i(1, 2): ["park_1x2_a", "park_1x2_b"],
	Vector2i(1, 1): ["park_1x1_a", "park_1x1_b"],
}
## The lots that have a park of their own, like no other (nodes of own_parks.glb,
## tools/make_own_parks.py): first cell of the lot -> model.
const OWN_PARKS := {
	Vector2i(155, 201): "park_4x4_formal",
	Vector2i(182, 204): "park_4x4_woodland",
	Vector2i(161, 191): "park_3x4_water",
	Vector2i(176, 204): "park_3x4_play",
	Vector2i(168, 197): "park_4x4_oak",
	Vector2i(169, 189): "park_3x3_flowers",
	Vector2i(189, 198): "park_3x4_japanese",
	Vector2i(155, 211): "park_3x3_lavender",
	Vector2i(158, 208): "park_3x4_kitchen",
}
## One cell in this many of a strip along a street is planted, the others get a shop.
const GREEN_EVERY := 3
const EMPTY_STRIPE_X := 153

var _d: CityData
var _free := PackedByteArray()
## 1 on the cells of a lot cleared by hand.
var _by_hand := PackedByteArray()
var _turn := {}


## Every shared park model, in the order of PARKS (OWN_PARKS has the others).
static func models() -> Array[String]:
	var out: Array[String] = []
	for size: Vector2i in PARKS:
		for m: String in PARKS[size]:
			out.append(m)
	return out


## Returns {"lots_cut": n, "bare": cells found, "parks": n, "planted": 1-wide parks, "shops": n, "left": cells still bare}.
static func apply(data: CityData) -> Dictionary:
	var f := CommercialFill.new()
	f._d = data
	var cut := f._trim_lots()
	f._find_bare()
	var n := {"lots_cut": cut, "bare": f._free.count(1), "parks": 0, "planted": 0, "shops": 0}
	for size: Vector2i in PARKS:
		if size.x > 1:
			n["parks"] += f._lay(size)
	n["shops"] = f._shops()
	for size: Vector2i in PARKS:
		if size.x == 1:
			n["planted"] += f._lay(size)
	n["left"] = f._free.count(1)
	return n


## Cuts the lots of the shops that name a model of ZoneFill to the one row it stands on (not those
## placed by hand round the city hall, MapPlacements.CITY_HALL_FILL).
func _trim_lots() -> int:
	var depth := {}
	for m: Array in ZoneFill.COMMERCIAL_MODELS:
		depth[m[0]] = m[2]
	var by_hand := {}
	for a: Array in MapPlacements.CITY_HALL_FILL:
		by_hand[a[1]] = true
	var n := 0
	for b in _d.building_count():
		var r := _d.building_rect(b)
		if by_hand.has(r.position) or _d.b_kind[b] != Kind.SHOP or _d.zone_at(r.position.x, r.position.y) != Zone.COMMERCIAL:
			continue
		var facing: int = _d.b_facing[b]
		var deep := r.size.y if facing % 2 == 0 else r.size.x
		if deep < 2 or not depth.has(_d.b_model.get(b, "")) or 0.94 / float(depth[_d.b_model[b]]) < 0.93:
			continue
		match facing:
			0:
				r.size.y = 1
			1:
				r = Rect2i(r.end.x - 1, r.position.y, 1, r.size.y)
			2:
				r = Rect2i(r.position.x, r.end.y - 1, r.size.x, 1)
			3:
				r.size.x = 1
		_d.set_building_rect(b, r)
		n += 1
	return n


func _find_bare() -> void:
	var cells := _d.size * _d.size
	var built := PackedByteArray()
	built.resize(cells)
	_free.resize(cells)
	_by_hand.resize(cells)
	for b in _d.building_count():
		var r := _d.building_rect(b)
		if _d.zone_at(r.position.x, r.position.y) == Zone.COMMERCIAL \
				and (_d.b_kind[b] == Kind.PLAZA or _d.b_kind[b] == Kind.GARDEN):
			_d.b_kind[b] = Kind.EMPTY # nothing was drawn on it: its ground is free
		if _d.b_kind[b] == Kind.EMPTY:
			if not ZoneFill.keep_empty.has(b) and not ManualEdits.hand_deleted.has(b):
				continue
			_stamp(_by_hand, r)
		else:
			_stamp(built, r)
	for y in _d.size:
		for x in _d.size:
			if x != EMPTY_STRIPE_X and _d.zone_at(x, y) == Zone.COMMERCIAL and _is_bare(built, _d.idx(x, y)):
				_free[_d.idx(x, y)] = 1
	_find_civic(built)


func _stamp(grid: PackedByteArray, r: Rect2i) -> void:
	for y in range(maxi(r.position.y, 0), mini(r.end.y, _d.size)):
		for x in range(maxi(r.position.x, 0), mini(r.end.x, _d.size)):
			grid[_d.idx(x, y)] = 1


func _is_bare(built: PackedByteArray, i: int) -> bool:
	return built[i] == 0 and _d.road[i] == 0 and _d.deco[i] == 0 and _d.terrain[i] == CityTypes.Terrain.LAND


## The plots of public services that touch the commercial ground and have nothing left on them (a
## stray path of the central park may cross them).
func _find_civic(built: PackedByteArray) -> void:
	var seen := {}
	for y in _d.size:
		for x in _d.size:
			var start := Vector2i(x, y)
			if seen.has(start) or not _is_civic(start):
				continue
			var plot: Array[Vector2i] = [start]
			seen[start] = true
			var bare := true
			var beside := false
			var head := 0
			while head < plot.size():
				var c := plot[head]
				head += 1
				var i := _d.idx(c.x, c.y)
				bare = bare and built[i] == 0 and _d.terrain[i] == CityTypes.Terrain.LAND \
						and (_d.deco[i] == 0 or _d.deco[i] == AmenitiesPlanner.PATH)
				for o in CityTypes.FACING_OFFSETS:
					var q := c + o
					if _d.zone_at(q.x, q.y) == Zone.COMMERCIAL and not _d.is_road(q.x, q.y):
						beside = true
					elif not seen.has(q) and _is_civic(q):
						seen[q] = true
						plot.append(q)
			if bare and beside:
				for c in plot:
					_free[_d.idx(c.x, c.y)] = 1


func _is_civic(c: Vector2i) -> bool:
	return _d.zone_at(c.x, c.y) == Zone.CIVIC and not _d.is_road(c.x, c.y)


func _all_free(lot: Rect2i) -> bool:
	for y in range(lot.position.y, lot.end.y):
		for x in range(lot.position.x, lot.end.x):
			if not _d.in_bounds(x, y) or _free[_d.idx(x, y)] == 0:
				return false
	return true


## Parks of one size, either way round, wherever they fit.
func _lay(size: Vector2i) -> int:
	var n := 0
	var ways: Array[Vector2i] = [size]
	if size.x != size.y:
		ways.append(Vector2i(size.y, size.x))
	for y in _d.size:
		for x in _d.size:
			if _free[_d.idx(x, y)] == 0:
				continue
			for way in ways:
				var lot := Rect2i(Vector2i(x, y), way)
				if not _all_free(lot):
					continue
				var pool: Array = PARKS[size]
				var turn: int = _turn.get(size, 0)
				_turn[size] = turn + 1
				var b := _build(lot, Kind.CITY_PARK, _park_facing(lot), pool[turn % pool.size()])
				if OWN_PARKS.has(lot.position):
					_d.b_model[b] = OWN_PARKS[lot.position]
				_d.b_scale[b] = -1.0 # the models are made to the size of their lots
				n += 1
				break
	return n


## The front of a park is on a short side: the one with the most street, else the one the camera sees.
func _park_facing(lot: Rect2i) -> int:
	var sides := [2, 1, 3, 0]
	if lot.size.x < lot.size.y:
		sides = [2, 0]
	elif lot.size.x > lot.size.y:
		sides = [1, 3]
	var best: int = sides[0]
	for s: int in sides:
		if ZoneFill._road_cells(_d, lot, s) > ZoneFill._road_cells(_d, lot, best):
			best = s
	return best


## Shops of the zone on the free cells beside a street.
func _shops() -> int:
	var n := 0
	var turn := 0
	for y in _d.size:
		for x in _d.size:
			var i := _d.idx(x, y)
			if _free[i] == 0 or _by_hand[i] == 1 or _d.zone[i] != Zone.COMMERCIAL or (x + y) % GREEN_EVERY == 0:
				continue
			var lot := Rect2i(x, y, 1, 1)
			var facing := ZoneFill._front(_d, lot)
			if facing < 0:
				continue
			var pick := ZoneFill._next_model(ZoneFill.COMMERCIAL_MODELS, lot, facing, turn)
			if pick < 0:
				continue
			turn = pick + 1
			_build(lot, Kind.SHOP, facing, ZoneFill.COMMERCIAL_MODELS[pick][0])
			n += 1
	return n


func _build(lot: Rect2i, kind: int, facing: int, model: String) -> int:
	var b := _d.add_building(lot, kind, facing, CityTypes.hash2(lot.position.x, lot.position.y, 1225), 0.5)
	_d.b_model[b] = model
	for y in range(lot.position.y, lot.end.y):
		for x in range(lot.position.x, lot.end.x):
			_free[_d.idx(x, y)] = 0
			_d.forest[_d.idx(x, y)] = 0
			_d.deco[_d.idx(x, y)] = 0
	return b
