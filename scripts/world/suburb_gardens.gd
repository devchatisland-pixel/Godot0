class_name SuburbGardens
extends RefCounted
## The plants of the suburbs: shrubs on the lawns round the houses, a few small trees where there is
## room for one. Sparse on purpose, most of the grass stays grass.
## Planned once, when the models are loaded: a lawn is what the house really drawn on a lot leaves of
## it, so the outlines of the models are needed (ForestSites, which plants whole cells, has none).
## Fills CityData.gardens; `place_chunk` draws the plants of one chunk, safe on worker threads.

const Zone := CityTypes.Zone
const Kind := CityTypes.Kind

## Kinds that leave a lawn round their model; the lot of any other building stays as it is.
const WITH_LAWN: Array[int] = [Kind.HOUSE, Kind.SHOP, Kind.APARTMENT]
## Kinds with nothing drawn on their lot.
const BARE: Array[int] = [Kind.EMPTY, Kind.GARDEN, Kind.PLAZA]
## Places tried per cell and side.
const TRIES := 2
## Smallest and biggest scale of a plant, free room its middle needs round it, distance to the
## next plant of its sort, share of the good places that are used.
const TREE_SIZE := Vector2(0.55, 0.72)
const TREE_ROOM := 0.42
const TREE_GAP := 3.5
const TREE_SHARE := 0.7
const SHRUB_SIZE := Vector2(0.6, 0.95)
const SHRUB_ROOM := 0.24
const SHRUB_GAP := 1.5
const SHRUB_SHARE := 0.3
## A shrub keeps this far from the middle of a tree.
const UNDER_TREE := 0.6
## Width of the way left free from a house to its street, and the room round a parked vehicle or prop.
const DOORWAY := 0.5
const PROP_ROOM := 0.9
## How far obstacles are looked for.
const REACH := 0.5

var _d: CityData
var _walls := {} # cell index -> [Rect2] of what stands within REACH of the cell


## Plants the suburbs. Returns {"trees": n, "shrubs": n}.
static func plan(data: CityData, lib: ModelLibrary) -> Dictionary:
	var g := SuburbGardens.new()
	g._d = data
	data.gardens.clear()
	g._find_walls(lib)
	return g._plant()


static func place_chunk(data: CityData, lib: ModelLibrary, key: Vector2i, batch: InstanceBatch, far: bool) -> void:
	for p: Array in data.gardens.get(key, []):
		batch.add(lib.named_id("flora_" + FloraMeshes.NAMES[p[0] - 1] + ("_far" if far else "")), p[1])


## True on the ground of the suburbs where something may grow.
static func is_lawn(data: CityData, x: int, y: int) -> bool:
	var i := data.idx(x, y)
	return data.zone[i] == Zone.SUBURBAN and data.terrain[i] == CityTypes.Terrain.LAND \
			and data.road[i] == 0 and data.deco[i] == 0


## What of building `b` no plant may touch: the house and the way to its door, or the whole lot.
static func walls_of(data: CityData, lib: ModelLibrary, b: int) -> Array[Rect2]:
	var kind: int = data.b_kind[b]
	if BARE.has(kind):
		return []
	var lot := Rect2(data.building_rect(b))
	var pick := BuildingPlacer.pick_for(data, lib, b)
	if pick.is_empty() or lib.is_removed(pick["id"]):
		return [lot]
	var box: AABB = (pick["xform"] as Transform3D) * lib.bounds[pick["id"]]
	var house := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	if not WITH_LAWN.has(kind):
		return [lot.merge(house)]
	var out := Vector2(CityTypes.FACING_OFFSETS[data.b_facing[b]])
	var door := Rect2(house.get_center() - Vector2.ONE * DOORWAY * 0.5, Vector2.ONE * DOORWAY)
	door = door.merge(Rect2(door.position + out * (lot.size.x + lot.size.y) * 0.5, door.size))
	return [house, door.intersection(lot.merge(house))]


func _find_walls(lib: ModelLibrary) -> void:
	for b in _d.building_count():
		if _touches_suburb(_d.building_rect(b).grow(1)):
			for r in walls_of(_d, lib, b):
				_add_wall(r)
	for v: Array in MapExtras.VEHICLES + MapExtras.LATE_VEHICLES + MapExtras.LAST_VEHICLES + MapExtras.FINAL_VEHICLES:
		_add_prop(v[1])
	for m: Array in MapExtras.MODELS + MapExtras.LAST_MODELS:
		if not m.is_empty():
			_add_prop(m[2])
	for p in ScenicProps.plan(_d):
		_add_prop(Vector2(p["at"].x, p["at"].z))


func _touches_suburb(r: Rect2i) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if _d.zone_at(x, y) == Zone.SUBURBAN:
				return true
	return false


func _add_prop(at: Vector2) -> void:
	_add_wall(Rect2(at, Vector2.ZERO).grow(PROP_ROOM))


func _add_wall(r: Rect2) -> void:
	var near := r.grow(REACH)
	for y in range(floori(near.position.y), ceili(near.end.y)):
		for x in range(floori(near.position.x), ceili(near.end.x)):
			if _d.zone_at(x, y) == Zone.SUBURBAN:
				var i := _d.idx(x, y)
				if not _walls.has(i):
					_walls[i] = []
				_walls[i].append(r)


## Distance from `p` to the nearest wall or street, REACH at most; 0 as soon as it is no place for a
## shrub.
func _room(p: Vector2) -> float:
	var room := REACH
	var from := Vector2i((p - Vector2.ONE * REACH).floor())
	var to := Vector2i((p + Vector2.ONE * REACH).floor())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if _d.road[y * _d.size + x] != 0: # the suburbs are far from the edge of the map
				var at := Vector2(x, y)
				room = minf(room, p.distance_to(p.clamp(at, at + Vector2.ONE)))
	if room < SHRUB_ROOM:
		return 0.0
	for r: Rect2 in _walls.get(int(p.y) * _d.size + int(p.x), []):
		room = minf(room, p.distance_to(p.clamp(r.position, r.end)))
		if room < SHRUB_ROOM:
			return 0.0
	return room


func _plant() -> Dictionary:
	# Every place with room for a shrub, in an order drawn by lot: [order, place, room, seed].
	var places := []
	for i in _d.zone.size():
		if _d.zone[i] != Zone.SUBURBAN:
			continue
		var x := i % _d.size
		var y := i / _d.size
		if not is_lawn(_d, x, y):
			continue
		for k in TRIES * TRIES:
			var h := CityTypes.hash2(x, y, 8200 + k)
			var p := Vector2(x, y) + (Vector2(k % TRIES, k / TRIES)
					+ Vector2(h & 255, (h >> 8) & 255) / 255.0) / TRIES
			p = p.clamp(Vector2(x, y), Vector2(x, y) + Vector2.ONE * 0.999)
			var room := _room(p)
			if room >= SHRUB_ROOM:
				places.append([CityTypes.hash2(x, y, 8210 + k), p, room, 8220 + k * 4])
	places.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var trees := {} # cell -> [Vector2], and the same for the shrubs
	var shrubs := {}
	var n := {"trees": 0, "shrubs": 0}
	for place: Array in places:
		var p: Vector2 = place[1]
		if place[2] < TREE_ROOM or _roll(place, 0) > TREE_SHARE or _near(trees, p, TREE_GAP):
			continue
		_note(trees, p)
		var pick := _roll(place, 1)
		_add(FloraMeshes.OAK if pick < 0.3 else FloraMeshes.ELM if pick < 0.65 else FloraMeshes.BIRCH, p, place, TREE_SIZE)
		n["trees"] += 1
	for place: Array in places:
		var p: Vector2 = place[1]
		if _roll(place, 2) > SHRUB_SHARE or _near(trees, p, UNDER_TREE) or _near(shrubs, p, SHRUB_GAP):
			continue
		_note(shrubs, p)
		_add(FloraMeshes.BUSH, p, place, SHRUB_SIZE)
		n["shrubs"] += 1
	return n


static func _note(plants: Dictionary, p: Vector2) -> void:
	var c := Vector2i(p.floor())
	if not plants.has(c):
		plants[c] = []
	plants[c].append(p)


## True when one of `plants` is closer to `p` than `gap`.
static func _near(plants: Dictionary, p: Vector2, gap: float) -> bool:
	var c := Vector2i(p.floor())
	var reach := ceili(gap)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var cell := c + Vector2i(dx, dy)
			if plants.has(cell):
				for q: Vector2 in plants[cell]:
					if q.distance_to(p) < gap:
						return true
	return false


static func _roll(place: Array, n: int) -> float:
	var p: Vector2 = place[1]
	return CityTypes.hashf(int(p.x), int(p.y), int(place[3]) + n)


func _add(plant: int, p: Vector2, place: Array, sizes: Vector2) -> void:
	var s := lerpf(sizes.x, sizes.y, _roll(place, 3))
	var at := Transform3D(Basis(Vector3.UP, float(int(place[0]) & 63) / 64.0 * TAU).scaled(Vector3.ONE * s), Vector3(p.x, 0.0, p.y))
	var key := Vector2i(p / float(_d.chunk_size))
	if not _d.gardens.has(key):
		_d.gardens[key] = []
	_d.gardens[key].append([plant, at])
