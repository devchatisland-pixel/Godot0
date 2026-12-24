class_name AmenitiesPlanner
extends RefCounted
## Ground details added once the whole map is built, written into two layers of CityData:
##   deco  the central park (one landscape, drawn by CentralPark) and the boardwalk of the red
##         district;
##   edge  how close a cell is to the border between desert and meadow, so the colours
##         blend and dry tufts and rocks can be scattered there.
## Nothing here moves a building: only free cells are used.

const Zone := CityTypes.Zone
const Kind := CityTypes.Kind
const Terrain := CityTypes.Terrain

## Values of CityData.deco.
const PATH := 1
const BOARD := 7
const BOARD_LAMP := 8
const MUD := 11         # sand of the concert camp (ConcertSite)
const LAWN := 13        # rough grass of the prison and antenna islands (MapPlacements)
const LANDSCAPE := 14   # the central park: all of it is the model of CentralPark
const TRAIL := 12       # the footpath from the concert camp to the nearest street

## Cells of the park (from its north-west corner) left free for the billboard of ScenicProps, beside
## the hill and next to the downtown tower.
const BILLBOARD_SPOT := Rect2i(6, 0, 5, 1)
## Boardwalk: width in cells inland of the sand, how far from the red district it goes,
## and a lamp every this many cells (a hash picks them).
const BOARD_WIDTH := 2
const BOARD_REACH := 14
const LAMP_EVERY := 7
## Biome border: how many cells the blend reaches on each side.
const EDGE_REACH_MEADOW := 4
const EDGE_REACH_DESERT := 3

var _data: CityData
var _taken := PackedByteArray()


static func apply(data: CityData) -> void:
	var p := AmenitiesPlanner.new()
	p._data = data
	p._run()


func _run() -> void:
	_taken.resize(_data.size * _data.size)
	for b in _data.building_count():
		if _data.b_kind[b] == Kind.EMPTY:
			continue
		var r := _data.building_rect(b)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				_taken[_data.idx(x, y)] = 1
	_park()
	_boardwalk()
	_biome_edge()


# --- Central park ---------------------------------------------------------------------------
func _park() -> void:
	var lake := Rect2i()
	for b in _data.building_count():
		if _data.b_kind[b] == Kind.POND:
			lake = _data.building_rect(b)
	if lake.size.x <= 0:
		return
	# The park: everything round the lake up to the streets.
	var park := lake
	var c := lake.get_center()
	while park.position.x > 0 and _data.road[_data.idx(park.position.x - 1, c.y)] == 0:
		park = park.grow_individual(1, 0, 0, 0)
	while park.end.x < _data.size and _data.road[_data.idx(park.end.x, c.y)] == 0:
		park = park.grow_individual(0, 0, 1, 0)
	while park.position.y > 0 and _data.road[_data.idx(c.x, park.position.y - 1)] == 0:
		park = park.grow_individual(0, 1, 0, 0)
	while park.end.y < _data.size and _data.road[_data.idx(c.x, park.end.y)] == 0:
		park = park.grow_individual(0, 0, 0, 1)
	_data.central_park = park
	var billboard := Rect2i(park.position + BILLBOARD_SPOT.position, BILLBOARD_SPOT.size)
	for y in range(park.position.y, park.end.y):
		for x in range(park.position.x, park.end.x):
			if not billboard.has_point(Vector2i(x, y)):
				_data.deco[_data.idx(x, y)] = LANDSCAPE


# --- Boardwalk of the red district --------------------------------------------------------------
func _boardwalk() -> void:
	var quarter := Rect2i()
	var found := false
	for y in _data.size:
		for x in _data.size:
			if _data.zone[_data.idx(x, y)] == Zone.QUARTER:
				quarter = Rect2i(x, y, 1, 1) if not found else quarter.expand(Vector2i(x, y))
				found = true
	if not found:
		return
	var area := quarter.grow(BOARD_REACH)
	for y in range(maxi(area.position.y, 1), mini(area.end.y, _data.size - 1)):
		for x in range(maxi(area.position.x, 1), mini(area.end.x, _data.size - 1)):
			var i := _data.idx(x, y)
			if _data.terrain[i] != Terrain.LAND or _data.road[i] != 0 or _taken[i] == 1 \
					or _data.deco[i] != 0:
				continue
			var z := _data.zone[i]
			if z != Zone.QUARTER and z != Zone.NATURE and z != Zone.SAND:
				continue
			if _near_beach(x, y, BOARD_WIDTH):
				_data.deco[i] = BOARD_LAMP if CityTypes.hash2(x, y, 31) % LAMP_EVERY == 0 else BOARD


## True when a sandy (not rocky) beach cell is within `dist` cells.
func _near_beach(x: int, y: int, dist: int) -> bool:
	for dy in range(-dist, dist + 1):
		for dx in range(-dist, dist + 1):
			if _data.in_bounds(x + dx, y + dy):
				var j := _data.idx(x + dx, y + dy)
				if _data.terrain[j] == Terrain.BEACH and _data.rocky[j] == 0:
					return true
	return false


# --- Border between the desert and the meadows -------------------------------------------------
## Breadth first from the border cells: edge = 4 at the border, 1 at the farthest cell.
func _biome_edge() -> void:
	var n := _data.size * _data.size
	var queue := PackedInt32Array()
	var dist := PackedByteArray()
	dist.resize(n)
	for y in range(1, _data.size - 1):
		for x in range(1, _data.size - 1):
			var i := _data.idx(x, y)
			var z := _data.zone[i]
			if _data.terrain[i] != Terrain.LAND or (z != Zone.DESERT and z != Zone.NATURE):
				continue
			for o in CityTypes.FACING_OFFSETS:
				var zn := _data.zone[_data.idx(x + o.x, y + o.y)]
				if (z == Zone.DESERT and zn == Zone.NATURE) or (z == Zone.NATURE and zn == Zone.DESERT):
					dist[i] = 1
					queue.append(i)
					break
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var d := dist[i]
		var desert := _data.zone[i] == Zone.DESERT
		var reach := EDGE_REACH_DESERT if desert else EDGE_REACH_MEADOW
		if d >= reach:
			continue
		var x := i % _data.size
		var y := i / _data.size
		for o in CityTypes.FACING_OFFSETS:
			if not _data.in_bounds(x + o.x, y + o.y):
				continue
			var j := _data.idx(x + o.x, y + o.y)
			if dist[j] == 0 and _data.zone[j] == _data.zone[i] and _data.terrain[j] == Terrain.LAND:
				dist[j] = d + 1
				queue.append(j)
	for i in n:
		if dist[i] != 0:
			var reach := EDGE_REACH_DESERT if _data.zone[i] == Zone.DESERT else EDGE_REACH_MEADOW
			var closeness := reach + 1 - dist[i]
			_data.edge[i] = closeness | (0x80 if _data.zone[i] == Zone.DESERT else 0)


# --- Secret base ground plan --------------------------------------------------------------------------
## The ring round the secret base (no fence is drawn any more; the tanks and the bunker keep to
## it): the lot of the airbase grown by 3 cells, with a gate in the middle of the west side and
## one in the middle of the south side.
static func base_fence(base: Rect2i) -> Dictionary:
	var ring := base.grow(3)
	var west := Vector2i(ring.position.x, ring.get_center().y)
	var south := Vector2i(ring.get_center().x, ring.end.y - 1)
	return {"rect": ring, "gates": [west, south]}
