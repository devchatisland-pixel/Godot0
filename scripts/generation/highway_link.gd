class_name HighwayLink
extends RefCounted
## The highway of the Golden Gate goes on into the city: an avenue in line with its middle lane, from
## the crossroads at its end to the avenue along Central Park. The houses on its way keep their place
## in their block on a smaller lot; only what stood right on it is gone. The crossroads itself is
## drawn by JunctionMeshes. Runs after FinalEdits: no number of the map moves.

const Kind := CityTypes.Kind
const Zone := CityTypes.Zone

## Middle row of the highway; the column of the avenue it ends on; the avenue along Central Park.
const ROW := 191
const EAST_AVENUE := 251
const PARK_AVENUE := 205
## New lots of the houses on its way: [building, lot it had, lot, facing (-1 = as it was)].
const LOTS := [
	[631, Rect2i(213, 189, 3, 3), Rect2i(213, 189, 3, 2), 2],
	[633, Rect2i(216, 189, 3, 3), Rect2i(216, 189, 3, 2), 2],
	[2049, Rect2i(220, 193, 2, 3), Rect2i(220, 194, 2, 2), -1],
	[666, Rect2i(220, 191, 2, 2), Rect2i(220, 192, 2, 2), -1],
	[2038, Rect2i(223, 191, 4, 3), Rect2i(223, 192, 4, 2), -1],
	[2037, Rect2i(228, 191, 3, 3), Rect2i(228, 192, 3, 2), -1],
	[717, Rect2i(235, 185, 3, 3), Rect2i(235, 184, 3, 3), -1],
	[718, Rect2i(235, 188, 3, 2), Rect2i(235, 187, 3, 2), -1],
	[2023, Rect2i(233, 190, 5, 3), Rect2i(235, 189, 3, 2), 2],
	[721, Rect2i(239, 185, 3, 3), Rect2i(239, 185, 3, 2), -1],
	[722, Rect2i(239, 188, 3, 2), Rect2i(239, 187, 3, 2), -1],
	[2022, Rect2i(239, 190, 3, 3), Rect2i(239, 189, 3, 2), 2],
	[751, Rect2i(243, 189, 2, 3), Rect2i(243, 189, 2, 2), 2],
	[2003, Rect2i(245, 189, 2, 3), Rect2i(245, 189, 2, 2), 2],
	[754, Rect2i(248, 189, 3, 3), Rect2i(248, 189, 3, 2), 2],
]
## Right on its way, between Central Park and the houses: an office, a shop and a garden of one cell.
const GONE := {572: Rect2i(207, 190, 3, 3), 2748: Rect2i(206, 191, 1, 1), 2875: Rect2i(211, 191, 1, 1)}
## Planted strips on what is left of the lot of the office, on both sides of the avenue.
const STRIPS := [[Rect2i(207, 190, 3, 1), "park_1x3_a"], [Rect2i(207, 192, 3, 1), "park_1x3_b"]]


static func apply(data: CityData) -> int:
	for b: int in GONE:
		if _is(data, b, GONE[b]):
			MapChanges._clear(data, b)
	for l: Array in LOTS:
		if _is(data, l[0], l[1]):
			data.set_building_rect(l[0], l[2])
			if l[3] >= 0:
				data.b_facing[l[0]] = l[3]
	for s: Array in STRIPS:
		var lot: Rect2i = s[0]
		var b := data.add_building(lot, Kind.CITY_PARK, 1, CityTypes.hash2(lot.position.x, lot.position.y, 28), 0.5)
		data.b_model[b] = s[1]
		data.b_scale[b] = -1.0
	var laid := 0
	for x in range(PARK_AVENUE + 1, EAST_AVENUE):
		var i := data.idx(x, ROW)
		laid += int(data.road[i] == 0)
		data.road[i] = CityTypes.ROAD_AVENUE
		data.forest[i] = 0
		data.deco[i] = 0
	return laid


static func _is(data: CityData, b: int, lot: Rect2i) -> bool:
	if b < data.building_count() and data.b_kind[b] != Kind.EMPTY and data.building_rect(b) == lot:
		return true
	push_warning("[HighwayLink] B-%05d is not at %s any more" % [b, lot])
	return false


## True when the end of the highway of row `y` that starts at column `x` is drawn by JunctionMeshes.
static func is_junction(x: int, y: int) -> bool:
	return y == ROW and x == EAST_AVENUE
