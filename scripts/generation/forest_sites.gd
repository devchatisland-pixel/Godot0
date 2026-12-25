class_name ForestSites
extends RefCounted
## The woods of the nature zone and the palms of its beaches: the last step of the generation, so
## that they grow round everything that stands (buildings, streets, footpaths, props) and up the
## slopes of the mountains. Writes
## CityData.flora, and CityData.forest again: the shade of the ground under the woods.
## Woods with clearings and soft edges, some lone trees and bushes in the meadows. The city, the
## desert, the fields and the other islands get none.

const Zone := CityTypes.Zone
const Terrain := CityTypes.Terrain
const Kind := CityTypes.Kind

## Cells left free round a building: the camera looks from the south-east, so more on that side.
const CLEAR_FRONT := 2
const CLEAR_BACK := 1
## Free cells round a street and round a prop that is no building (parked cars, deck chairs).
const CLEAR_ROAD := 1
const CLEAR_PROP := 2
## The checkpoint of the Golden Gate (BridgeBlockade), from the bridge head.
const CHECKPOINT := Rect2i(-28, -9, 36, 19)
## A piece of meadow smaller than this (cells) is a green strip of the city: no wood on it.
const MIN_MEADOW := 150
## How far the old forest shade is averaged, so that its ruled borders are not seen.
const BLUR := 7
## Below the first value of the density there is meadow, above the second one deep wood.
const EDGE := Vector2(0.44, 0.58)
const FULLEST := 0.86
const LONE_TREE := 0.018
const LONE_BUSH := 0.02
const EDGE_BUSH := 0.12
## The forest is thick round the mountains and the watchtowers, within this many cells.
const THICK_REACH := 13.0
## Slope of a mountain (rise per cell) from which the trees thin out, and where none can stand.
const STEEP := Vector2(1.5, 2.4)
## How far from the beaches the pines begin (cells).
const NO_PINES := 5
## Palms per cell of beach, in a grove and between the groves, and the lowest sand they stand on
## (elevation, 128 = the waterline).
const PALM_GROVE := 0.62
const PALM_ALONE := 0.2
const PALM_SAND := 131
## The cabin B-01144 stands alone in the middle of a deep wood: middle, radius, width of its soft edge.
const LONELY_CABIN := Vector2(129, 116)
const LONELY_REACH := 21.0
const LONELY_EDGE := 5.0
## Ground kept free of trees: room for the forest fire truck B-02583 to drive off to the south.
const CLEARINGS := [Rect2i(270, 131, 7, 8)]
## Palms of the islands asked by hand: middle, reach, share of the free cells with a palm in a grove
## and between the groves. The prison island, the islets of the lighthouse club and of the pirate grave.
const PALM_ISLANDS := [
	[Vector2(47, 53), 30.0, 0.75, 0.5],
	[MapPlacements.ISLET_AT, 14.0, 0.36, 0.14],
	[MapPlacements.GRAVE_ISLET_AT, 14.0, 0.34, 0.12],
]
## Free ground in front of the lighthouse club and of the grave, towards the camera.
const ISLAND_VIEWS := [Rect2i(95, 352, 9, 8), Rect2i(209, 363, 6, 6)]
## Value of _blocked on the rough grass of the islands: no wood there, but palms may.
const GRASS := 2

var _d: CityData
var _seed := 0
var _blocked := PackedByteArray()


## Returns {"trees": n, "bushes": n, "palms": n}.
static func apply(data: CityData, city_seed: int) -> Dictionary:
	var f := ForestSites.new()
	f._d = data
	f._seed = city_seed
	f._block()
	var n := {"trees": 0, "bushes": 0, "palms": 0}
	f._plant_woods(n)
	f._plant_palms(n)
	f._plant_islands(n)
	return n


# --- What must stay free --------------------------------------------------------------------------
func _block() -> void:
	_blocked.resize(_d.size * _d.size)
	_d.mountains.clear()
	_d.flora_lift.clear()
	for b in _d.building_count():
		if _d.b_kind[b] == Kind.MOUNTAIN:
			var middle := _d.building_rect(b).get_center()
			_d.mountains.append(Vector3(middle.x, middle.y, MountainMeshes.variant(_d.b_seed[b])))
		elif _d.b_kind[b] != Kind.EMPTY:
			var r := _d.building_rect(b)
			_stamp(Rect2i(r.position - Vector2i.ONE * CLEAR_BACK, r.size + Vector2i.ONE * (CLEAR_BACK + CLEAR_FRONT)))
	for y in _d.size:
		for x in _d.size:
			var i := _d.idx(x, y)
			if _d.road[i] != 0:
				_stamp(Rect2i(x, y, 1, 1).grow(CLEAR_ROAD))
			elif _d.deco[i] != 0 and _blocked[i] == 0:
				_blocked[i] = GRASS if _d.deco[i] == AmenitiesPlanner.LAWN else 1
	for p in ScenicProps.plan(_d):
		_stamp_prop(Vector2(p["at"].x, p["at"].z))
	for v: Array in MapExtras.VEHICLES + MapExtras.LATE_VEHICLES + MapExtras.LAST_VEHICLES + MapExtras.FINAL_VEHICLES:
		_stamp_prop(v[1])
	for m: Array in MapExtras.MODELS + MapExtras.LAST_MODELS:
		if not m.is_empty(): # taken away, only its number is kept
			_stamp_prop(m[2])
	for r: Rect2i in CLEARINGS:
		_stamp(r)
	if _d.bridge.x >= 0:
		_stamp(Rect2i(CHECKPOINT.position + _d.bridge, CHECKPOINT.size))


func _stamp_prop(at: Vector2) -> void:
	_stamp(Rect2i(Vector2i(at.floor()), Vector2i.ONE).grow(CLEAR_PROP))


func _stamp(r: Rect2i) -> void:
	r = r.intersection(Rect2i(0, 0, _d.size, _d.size))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_blocked[_d.idx(x, y)] = 1


# --- Woods ----------------------------------------------------------------------------------------
func _plant_woods(n: Dictionary) -> void:
	var size := _d.size
	var land := _big_pieces(false)
	var meadow := _big_pieces(true)
	var base := _blurred()
	var shape := _noise(501, 0.035, 3)
	var kinds := _noise(502, 0.05, 2)
	var thick: Array[Vector2] = []
	for b in _d.building_count():
		if _d.b_kind[b] == Kind.MOUNTAIN or _d.b_kind[b] == Kind.WATCHTOWER:
			thick.append(Vector2(_d.building_rect(b).get_center()))
	for y in size:
		for x in size:
			var i := y * size + x
			if _d.zone[i] != Zone.NATURE or _d.terrain[i] != Terrain.LAND:
				continue
			if land[i] == 0:
				_d.forest[i] = 0
				continue
			var near := 0.0
			for t in thick:
				near = maxf(near, 1.0 - Vector2(x, y).distance_to(t) / THICK_REACH)
			var deep := clampf((LONELY_REACH - Vector2(x, y).distance_to(LONELY_CABIN)) / LONELY_EDGE, 0.0, 1.0)
			var density := base[i] * 0.55 + 0.25 + shape.get_noise_2d(x, y) * 0.6 + maxf(near * 0.6, deep)
			var wood := smoothstep(EDGE.x, EDGE.y, density)
			_d.forest[i] = int(wood * 255.0)
			if meadow[i] == 0:
				continue
			var roll := CityTypes.hashf(x, y, 5101)
			var pick := CityTypes.hashf(x, y, 5102)
			var at := FloraPlacer.spot(x, y).origin
			var m := MountainMeshes.at(_d, at.x, at.z)
			if m.z >= 0.0 and MountainMeshes.height(int(m.z), m.x, m.y) > 0.0:
				_plant_slope(i, m, roll, pick, shape.get_noise_2d(x * 2.0, y * 2.0), n)
				continue
			if roll < maxf(wood * FULLEST, LONE_TREE):
				_d.flora[i] = _species(pick, -1.0 if _by_the_sea(x, y) else kinds.get_noise_2d(x, y) + near * 0.5, wood)
				n["trees"] += 1
			elif roll > 1.0 - (EDGE_BUSH if density > EDGE.x - 0.08 else LONE_BUSH):
				_d.flora[i] = FloraMeshes.BUSH
				n["bushes"] += 1


## On a mountain (`m` = MountainMeshes.at): the wood of the foot turns into pines, which thin out
## towards the tree line and leave the steep rock bare.
func _plant_slope(i: int, m: Vector3, roll: float, pick: float, uneven: float, n: Dictionary) -> void:
	var v := int(m.z)
	var h := MountainMeshes.height(v, m.x, m.y)
	var slope := MountainMeshes.slope(v, m.x, m.y)
	var up := h / MountainMeshes.TREE_LINE[v] + uneven * 0.35
	var wood := (1.0 - smoothstep(0.55, 1.1, up)) * (1.0 - smoothstep(STEEP.x, STEEP.y, slope))
	if roll < wood * FULLEST:
		_d.flora[i] = _species(pick, 0.08 + up * 0.8, wood)
		n["trees"] += 1
	elif roll > 1.0 - EDGE_BUSH and wood > 0.05:
		_d.flora[i] = FloraMeshes.BUSH
		n["bushes"] += 1
	else:
		return
	_d.flora_lift[i] = maxf(h - 0.07 * slope, 0.0) # a bit deeper where it is steep


## Pines stand together where `cold` is high, birches on the edges of the woods, oaks and elms
## everywhere.
func _species(pick: float, cold: float, wood: float) -> int:
	var pines := smoothstep(0.02, 0.4, cold) * 0.85 + 0.03
	if pick < pines:
		return FloraMeshes.PINE
	pick = (pick - pines) / (1.0 - pines)
	var birches := lerpf(0.35, 0.1, wood)
	if pick < birches:
		return FloraMeshes.BIRCH
	return FloraMeshes.OAK if (pick - birches) / (1.0 - birches) < 0.55 else FloraMeshes.ELM


## True near a beach, where the palms stand: no pines there.
func _by_the_sea(x: int, y: int) -> bool:
	for dy in range(-NO_PINES, NO_PINES + 1, NO_PINES):
		for dx in range(-NO_PINES, NO_PINES + 1, NO_PINES):
			if _d.terrain[_d.idx(x + dx, y + dy)] != Terrain.LAND or _d.zone[_d.idx(x + dx, y + dy)] == Zone.SAND:
				return true
	return false


## 1 on the nature cells (`free`: only those where something may grow) that lie together by
## MIN_MEADOW or more; the strips and corners left in the city stay plain grass.
func _big_pieces(free: bool) -> PackedByteArray:
	var size := _d.size
	var out := PackedByteArray()
	out.resize(size * size)
	for start in size * size:
		if out[start] != 0 or not _nature(start, free):
			continue
		var cells := PackedInt32Array([start])
		out[start] = 1
		var at := 0
		while at < cells.size():
			var c := cells[at]
			at += 1
			for next: int in [c - 1, c + 1, c - size, c + size]: # the map ends in the sea
				if out[next] == 0 and _nature(next, free):
					out[next] = 1
					cells.append(next)
		if cells.size() < MIN_MEADOW:
			for c in cells:
				out[c] = 2
	for i in out.size():
		if out[i] == 2:
			out[i] = 0
	return out


func _nature(i: int, free: bool) -> bool:
	return _d.zone[i] == Zone.NATURE and _d.terrain[i] == Terrain.LAND and not (free and _blocked[i] != 0)


## The forest density of the nature cells (0..1), averaged over BLUR cells on every side.
func _blurred() -> PackedFloat32Array:
	var n := _d.size * _d.size
	var sum := PackedFloat32Array()
	var weight := PackedFloat32Array()
	sum.resize(n)
	weight.resize(n)
	for i in n:
		if _d.zone[i] == Zone.NATURE and _d.terrain[i] == Terrain.LAND:
			sum[i] = float(_d.forest[i]) / 255.0
			weight[i] = 1.0
	for step: int in [1, _d.size]:
		sum = _averaged(sum, step)
		weight = _averaged(weight, step)
	for i in n:
		sum[i] = sum[i] / maxf(weight[i], 0.0001)
	return sum


func _averaged(v: PackedFloat32Array, step: int) -> PackedFloat32Array:
	var size := _d.size
	var out := PackedFloat32Array()
	out.resize(v.size())
	for line in size:
		var first := line * (size if step == 1 else 1)
		var run := 0.0
		for k in size + BLUR:
			if k < size:
				run += v[first + k * step]
			if k > BLUR * 2:
				run -= v[first + (k - BLUR * 2 - 1) * step]
			if k >= BLUR:
				out[first + (k - BLUR) * step] = run
	return out


func _noise(offset: int, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = _seed + offset
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = octaves
	noise.frequency = frequency
	return noise


# --- Palms ----------------------------------------------------------------------------------------
func _plant_palms(n: Dictionary) -> void:
	var groves := _noise(503, 0.09, 1)
	for y in range(1, _d.size - 1):
		for x in range(1, _d.size - 1):
			var i := _d.idx(x, y)
			if _blocked[i] != 0 or not is_beach(_d, i) or _d.elevation[i] < PALM_SAND or not _dry(x, y):
				continue
			if CityTypes.hashf(x, y, 5103) < (PALM_GROVE if groves.get_noise_2d(x, y) > -0.05 else PALM_ALONE):
				_d.flora[i] = FloraMeshes.PALM + CityTypes.hash2(x, y, 5104) % 3
				n["palms"] += 1


## Sand of the nature zone: its beaches, and the wide strip of sand of the north-east forest.
static func is_beach(data: CityData, i: int) -> bool:
	return data.zone[i] == Zone.SAND or (data.zone[i] == Zone.NATURE and data.terrain[i] == Terrain.BEACH)


## No rock and no water on the cell nor on the four beside it.
func _dry(x: int, y: int) -> bool:
	for o: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not _d.is_land(x + o.x, y + o.y) or _d.rocky[_d.idx(x + o.x, y + o.y)] != 0:
			return false
	return true


## The palms of PALM_ISLANDS, on their grass and their dry sand, round what stands there.
func _plant_islands(n: Dictionary) -> void:
	for b in _d.building_count():
		if _d.b_kind[b] == Kind.PRISON:
			var walls := PrisonCompound.square(_d, _d.building_rect(b)).grow(1.0)
			_stamp(Rect2i(Vector2i(walls.position.floor()), Vector2i(walls.size.ceil())))
	for r: Rect2i in ISLAND_VIEWS:
		_stamp(r)
	var groves := _noise(504, 0.11, 1)
	for isle: Array in PALM_ISLANDS:
		var at: Vector2 = isle[0]
		var reach := int(isle[1])
		for y in range(maxi(int(at.y) - reach, 1), mini(int(at.y) + reach, _d.size - 1)):
			for x in range(maxi(int(at.x) - reach, 1), mini(int(at.x) + reach, _d.size - 1)):
				var i := _d.idx(x, y)
				if _blocked[i] == 1 or not is_palm_island(_d, i) or _d.elevation[i] < PALM_SAND or not _dry(x, y):
					continue
				if CityTypes.hashf(x, y, 5105) < (isle[2] if groves.get_noise_2d(x, y) > 0.0 else isle[3]):
					_d.flora[i] = FloraMeshes.PALM + CityTypes.hash2(x, y, 5106) % 3
					n["palms"] += 1


static func is_palm_island(data: CityData, i: int) -> bool:
	return data.zone[i] == Zone.PRISON or data.zone[i] == Zone.ISLET
