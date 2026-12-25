class_name MapPlacements
extends RefCounted
## Models placed by hand on the finished map (cells as the information bubble shows them), and the
## few deletions, moves and replacements asked with them. Runs after every other step, so the
## building numbers of the map stay the same: the added buildings come at the end of the list.
## An added building is of the kind ADDED and draws the model it names, whatever ModelEdits took
## off the map (its mesh is loaded apart, ModelLibrary).

const Kind := CityTypes.Kind
const CURATED := "res://FREEMODELS/curated/%s.glb"

## Library name -> [file, node in the file] of every model placed here that is a building.
const PACK_MODELS := {
	"vegas_sign.glb: VegasSign": ["vegas_sign", "VegasSign"],
	"fog_market.glb: fog_market": ["fog_market", "fog_market"],
	"business.glb: burger": ["business", "burger"],
	"dish_real2.glb: dish_real2": ["dish_real2", "dish_real2"],
	"dish_real.glb: dish_real": ["dish_real", "dish_real"],
	"gas_station_night.glb: m11": ["gas_station_night", "m11"],
	"public_main.glb: gas_station": ["public_main", "gas_station"],
	"police_hq_night.glb: police_hq": ["police_hq_night", "police_hq"],
	"truck_ccf_night.glb: truck_ccf": ["truck_ccf_night", "truck_ccf"],
	"bank_minimalist_night.glb: bank_minimalist": ["bank_minimalist_night", "bank_minimalist"],
	"hotels.glb: hotel_tower": ["hotels", "hotel_tower"],
	"hungry.glb: burger_king": ["hungry", "burger_king"],
	"lighthouse_club.glb: lighthouse_club": ["lighthouse_club", "lighthouse_club"],
	"hotel_orange_night.glb: hotel_orange": ["hotel_orange_night", "hotel_orange"],
	"port_towers.glb: tower_silo": ["port_towers", "tower_silo"],
}
## Catalog vehicles placed here (drawn although every other vehicle is off the map).
const VEHICLES := ["p54_31_rv_class_a_beige", "jeep_willys", "p54_18_tanker_fuel"]
## How brightly the facade of an added building without its own night map is lit at night.
const NIGHT_GLOW := 0.45

## [model, top-left cell, lot size, facing (0 N, 1 E, 2 S, 3 W), scale]; scale 0 = the model's own
## size, shrunk when its lot is smaller.
const ADDED := [
	["p54_31_rv_class_a_beige", Vector2i(93, 201), Vector2i(2, 1), 1, 0.0],         # alone in the desert
	["vegas_sign.glb: VegasSign", Vector2i(122, 161), Vector2i(1, 3), 3, 0.0103],   # highway, near B-00012
	["jeep_willys", Vector2i(112, 143), Vector2i(1, 1), 1, 0.0],                    # FinalEdits parks it by the bunker
	["fog_market.glb: fog_market", Vector2i(257, 274), Vector2i(2, 5), 2, 0.0],     # by B-01164
	["port_towers.glb: tower_silo", Vector2i(253, 276), Vector2i(1, 1), 2, 2.5],    # by B-01164
	["p54_18_tanker_fuel", Vector2i(143, 270), Vector2i(1, 2), 2, 0.0],             # by B-01796
	["police_hq_night.glb: police_hq", Vector2i(143, 185), Vector2i(4, 3), 1, 1.5], # by B-00076
	["lighthouse_club.glb: lighthouse_club", ISLET_LOT, Vector2i(6, 4), 2, 0.0],    # western islet
	["truck_ccf_night.glb: truck_ccf", Vector2i(273, 129), Vector2i(1, 2), 2, 0.75],# by B-01209
	["bank_minimalist_night.glb: bank_minimalist", Vector2i(128, 172), Vector2i(3, 3), 1, 0.0], # Las Vegas
	["bank_minimalist_night.glb: bank_minimalist", Vector2i(138, 172), Vector2i(3, 3), 1, 0.0], # Las Vegas
	["hotels.glb: hotel_tower", Vector2i(127, 178), Vector2i(3, 3), 3, 0.0],        # Las Vegas
	["gas_station_night.glb: m11", Vector2i(117, 162), Vector2i(2, 2), 2, 0.0],     # north side of the Las Vegas highway
	["hungry.glb: burger_king", Vector2i(192, 306), Vector2i(4, 4), 2, 0.0],        # by B-01053
	["business.glb: burger", Vector2i(196, 306), Vector2i(2, 2), 2, 0.0],           # by B-01053
	["hungry.glb: burger_king", Vector2i(211, 145), Vector2i(4, 4), 3, 0.0],        # by B-00553
	["public_main.glb: gas_station", Vector2i(206, 235), Vector2i(4, 3), 3, 0.0],   # by B-02283
	["hotel_orange_night.glb: hotel_orange", Vector2i(145, 293), Vector2i(3, 3), 2, 0.0],    # by B-00892
]

## The western palm islet, reshaped: its centre, radii and the turn of its long side.
const ISLET_AT := Vector2(99, 355)
const ISLET_RADII := Vector2(9.5, 6.5)
const ISLET_TURN := 0.5
const ISLET_LOT := Vector2i(96, 353)
const ISLET_SEED := 2412
## The islet of the pirate grave (B-01212), reshaped the same way: centre, radii, turn, noise.
const GRAVE_AT := Vector2i(211, 365)
const GRAVE_ISLET_AT := Vector2(212, 366)
const GRAVE_ISLET_RADII := Vector2(8.5, 5.5)
const GRAVE_ISLET_TURN := -0.4
const GRAVE_ISLET_SEED := 5150
## The empty islet south of the fog road, drawn as a perfect circle: given a ragged coast.
const BARE_ISLET_AT := Vector2(334, 347)
const BARE_ISLET_RADII := Vector2(8.5, 5.0)
const BARE_ISLET_TURN := 0.5
const BARE_ISLET_SEED := 9021

## The house B-01759 is taken away and the main hospital B-00789 takes its ground: the new lot
## and the size of its model (1 = the model's own size).
const HOSPITAL_HOUSE := Vector2i(159, 233)
const HOSPITAL_AT := Vector2i(155, 233)
const HOSPITAL_LOT := Rect2i(155, 233, 7, 5)
const HOSPITAL_SCALE := 1.4
## The pier B-01239 goes to the south beach of the islet of the lighthouse club, running south.
const PIER_AT := Vector2i(124, 289)
const PIER_LOT := Rect2i(99, 360, 2, 5)
## A billboard on the prison island, a few cells from the north lighthouse B-01224.
const PRISON_BILLBOARD := Rect2i(33, 43, 3, 2)
## The emblem of the U.N. leaves its tower B-00786 for the east wall of the tower B-00821.
const UN_EMBLEM_ON := Vector2i(167, 160)
## Ground cleared of trees for the cars parked outside (MapExtras): east of the cinema, the
## bunker front, the chassis wreck of the desert.
const CLEARED := [Rect2i(204, 206, 4, 5), Rect2i(119, 141, 2, 3), Rect2i(104, 199, 3, 3)]

## Added buildings taken away again: their number stays, as a cleared lot (B-02589, the burger).
const ADDED_DELETED := [Vector2i(196, 306)]

## Added after the neons of Las Vegas (VegasNeons), so that every number given before stays:
## commercial buildings round the city hall, as the blocks beside it: [model, top-left cell, facing],
## each on a lot of 2x2.
const CITY_HALL_FILL := [
	["building-a.glb", Vector2i(167, 182), 3], ["building-type-p.glb", Vector2i(169, 182), 0],
	["building-e.glb", Vector2i(167, 184), 3], ["building-type-q.glb", Vector2i(169, 184), 2],
	["building-j.glb", Vector2i(167, 187), 3], ["building-b.glb", Vector2i(169, 187), 0],
	["building-type-p.glb", Vector2i(172, 187), 1], ["building-j.glb", Vector2i(172, 189), 1],
	["building-type-q.glb", Vector2i(170, 192), 2], ["building-a.glb", Vector2i(172, 191), 1],
]
## The lane from the street of column 166 to the houses behind the city hall.
const CITY_HALL_LANE := [[Vector2i(167, 186), Vector2i(170, 186)]]
## The street of the hotel B-02592: along its front (south), then down and east to the street of
## column 154. [from, to] of each straight run.
const HOTEL_STREET := [
	[Vector2i(144, 296), Vector2i(147, 296)], [Vector2i(147, 296), Vector2i(147, 299)],
	[Vector2i(147, 299), Vector2i(153, 299)],
]

## B-01143 is taken away.
const DELETED := [["OUTPOST", Vector2i(102, 158)]]
## B-01144 moves to the middle of the big forest north of the bunker, 20 cells from any road,
## building or shore: [kind, from, to].
const MOVED := [["OUTPOST", Vector2i(96, 149), Vector2i(128, 115)]]
## The three satellite dishes B-01129 to B-01131 are drawn as the realistic dish.
const DISHES := [Vector2i(32, 93), Vector2i(36, 91), Vector2i(36, 88)]
const DISH_MODEL := "dish_real2.glb: dish_real2"

## The quarter building that must look west or south.
const TURNED_MODEL := "quarter.glb: quarter_09_b"


static func apply(data: CityData) -> Dictionary:
	var n := {"deleted": 0, "moved": 0, "dishes": 0, "added": 0}
	for d in DELETED:
		var b := MapChanges._find(data, d[0], d[1])
		if b >= 0:
			MapChanges._clear(data, b)
			n["deleted"] += 1
	for m in MOVED:
		var b := MapChanges._find(data, m[0], m[1])
		if b >= 0:
			var lot := Rect2i(m[2], data.building_rect(b).size)
			_prepare(data, lot)
			data.set_building_rect(b, lot)
			n["moved"] += 1
	for c in DISHES:
		var b := MapChanges._find(data, "SAT_DISH", c)
		if b >= 0:
			data.b_model[b] = DISH_MODEL # still a satellite dish
			data.b_scale[b] = -1.0
			n["dishes"] += 1
	_reshape_islet(data, ISLET_AT, ISLET_RADII, ISLET_TURN, ISLET_SEED,
			Rect2i(ISLET_LOT, Vector2i(6, 4)).grow(1), 22)
	_reshape_islet(data, BARE_ISLET_AT, BARE_ISLET_RADII, BARE_ISLET_TURN, BARE_ISLET_SEED,
			Rect2i(), -20)
	# It stays bare: no trees come with the new coast.
	for y in range(int(BARE_ISLET_AT.y) - 14, int(BARE_ISLET_AT.y) + 15):
		for x in range(int(BARE_ISLET_AT.x) - 14, int(BARE_ISLET_AT.x) + 15):
			if data.in_bounds(x, y):
				data.forest[data.idx(x, y)] = 0
	# Its sea is taken north of it: the map ends south of it.
	_reshape_islet(data, GRAVE_ISLET_AT, GRAVE_ISLET_RADII, GRAVE_ISLET_TURN, GRAVE_ISLET_SEED,
			Rect2i(GRAVE_AT, Vector2i.ONE).grow(1), -22)
	n["hospital"] = _enlarge_hospital(data)
	var pier := MapChanges._find(data, "PIER", PIER_AT)
	if pier >= 0:
		data.set_building_rect(pier, PIER_LOT)
		data.b_facing[pier] = 2
	data.un_emblem_on = MapChanges._find(data, "LANDMARK", UN_EMBLEM_ON)
	for r: Rect2i in CLEARED:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				data.forest[data.idx(x, y)] = 0
	for a in ADDED:
		var lot := Rect2i(a[1], a[2])
		_prepare(data, lot)
		var b := data.add_building(lot, Kind.ADDED, a[3], CityTypes.hash2(lot.position.x, lot.position.y, 24), 0.5)
		data.b_model[b] = a[0]
		var scale: float = a[4]
		if VEHICLES.has(a[0]):
			scale = VehicleSites.CELLS_PER_METRE * VehicleSites.size_factor(a[0])
		data.b_scale[b] = -scale if scale > 0.0 else 1.0
		if ADDED_DELETED.has(lot.position):
			MapChanges._clear(data, b)
			continue
		n["added"] += 1
	return n


## The flat grey prison and antenna islands: rough grass outside a yard round what stands
## there, a pier on the south shore, and the path from the prison to its pier. Each entry: the
## cells of the island, the pier (runs south into the sea).
const DRESSED_ISLANDS := [
	[Rect2i(26, 34, 40, 36), Rect2i(46, 68, 2, 5)],   # prison
	[Rect2i(16, 78, 36, 23), Rect2i(31, 99, 2, 5)],   # antenna
]
const PRISON_PATH_X := 47
const PRISON_PATH_Y := Vector2i(57, 67)


static func _dress_islands(data: CityData) -> int:
	var noise := FastNoiseLite.new()
	noise.seed = 3309
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.3
	var built: Array[Rect2i] = []
	for b in data.building_count():
		if data.b_kind[b] != Kind.EMPTY:
			built.append(data.building_rect(b))
	var painted := 0
	for isle in DRESSED_ISLANDS:
		var area: Rect2i = isle[0]
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var i := data.idx(x, y)
				if data.terrain[i] != CityTypes.Terrain.LAND or data.deco[i] != 0:
					continue
				# The yard: one cell round a building, two where the noise says so.
				var yard := 2 if noise.get_noise_2d(x, y) > 0.15 else 1
				if built.any(func(r: Rect2i) -> bool: return r.grow(yard).has_point(Vector2i(x, y))):
					continue
				data.deco[i] = AmenitiesPlanner.LAWN
				painted += 1
		var pier: Rect2i = isle[1]
		data.add_building(pier, Kind.PIER, 2, CityTypes.hash2(pier.position.x, pier.position.y, 26), 0.5)
	for y in range(PRISON_PATH_Y.x, PRISON_PATH_Y.y + 1):
		data.deco[data.idx(PRISON_PATH_X, y)] = AmenitiesPlanner.TRAIL
	return painted


## What comes after VegasNeons: the houses round the city hall, the street of the hotel, the lane.
static func apply_late(data: CityData) -> Dictionary:
	var n := {"city_hall": 0, "streets": 0}
	_prepare(data, PRISON_BILLBOARD)
	data.add_building(PRISON_BILLBOARD, Kind.BILLBOARD, 2,
			CityTypes.hash2(PRISON_BILLBOARD.position.x, PRISON_BILLBOARD.position.y, 26), 0.5)
	for a in CITY_HALL_FILL:
		var lot := Rect2i(a[1], Vector2i(2, 2))
		_prepare(data, lot)
		var b := data.add_building(lot, Kind.SHOP, a[2], CityTypes.hash2(lot.position.x, lot.position.y, 25), 0.5)
		data.b_model[b] = a[0]
		for y in range(lot.position.y, lot.end.y):
			for x in range(lot.position.x, lot.end.x):
				data.zone[data.idx(x, y)] = CityTypes.Zone.COMMERCIAL
		n["city_hall"] += 1
	for run in HOTEL_STREET + CITY_HALL_LANE:
		var c: Vector2i = run[0]
		var step: Vector2i = (run[1] - c).sign()
		while true:
			var i := data.idx(c.x, c.y)
			if data.road[i] == 0:
				data.road[i] = CityTypes.ROAD_STREET
				data.forest[i] = 0
				data.rocky[i] = 0
				data.deco[i] = 0
				n["streets"] += 1
			if c == run[1]:
				break
			c += step
	n["island_grass"] = _dress_islands(data)
	return n


static func _enlarge_hospital(data: CityData) -> int:
	var house := MapChanges._find(data, "HOUSE", HOSPITAL_HOUSE)
	var hospital := MapChanges._find(data, "MAIN_HOSPITAL", HOSPITAL_AT)
	if house < 0 or hospital < 0:
		return 0
	MapChanges._clear(data, house)
	data.set_building_rect(hospital, HOSPITAL_LOT)
	data.b_scale[hospital] = -HOSPITAL_SCALE
	for y in range(HOSPITAL_LOT.position.y, HOSPITAL_LOT.end.y):
		for x in range(HOSPITAL_LOT.position.x, HOSPITAL_LOT.end.x):
			data.zone[data.idx(x, y)] = CityTypes.Zone.CIVIC
			data.forest[data.idx(x, y)] = 0
	return 1


## A round islet gets an irregular coast (bays and capes): it goes back to sea (the sea
## `sea_dy` rows from its middle), then is painted again. A few trees stand outside `clear`.
static func _reshape_islet(data: CityData, at: Vector2, radii: Vector2, turn: float, seed: int,
		clear: Rect2i, sea_dy: int) -> void:
	var sea := data.idx(int(at.x), int(at.y) + sea_dy)
	for y in range(int(at.y) - 14, int(at.y) + 15):
		for x in range(int(at.x) - 14, int(at.x) + 15):
			if not data.in_bounds(x, y):
				continue
			var i := data.idx(x, y)
			data.terrain[i] = data.terrain[sea]
			data.elevation[i] = data.elevation[sea]
			data.zone[i] = data.zone[sea]
			data.forest[i] = 0
			data.rocky[i] = 0
			data.deco[i] = 0
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0
	for y in range(int(at.y) - 14, int(at.y) + 15):
		for x in range(int(at.x) - 14, int(at.x) + 15):
			if not data.in_bounds(x, y):
				continue
			var p := Vector2(x, y)
			var d := (p + Vector2(0.5, 0.5) - at).rotated(-turn)
			var t := Vector2(d.x / radii.x, d.y / radii.y).length()
			var n := noise.get_noise_2d(p.x * 0.14, p.y * 0.14) * 0.6 + noise.get_noise_2d(p.x * 0.32 + 97.0, p.y * 0.32) * 0.25
			if clear.has_point(Vector2i(x, y)):
				n = maxf(n, 0.45)
			# 1 in the middle, 0 on the waterline, the sand ends at 0.42.
			var e := 1.0 - t * t + n
			if e < -0.45:
				continue
			var i := data.idx(x, y)
			if e >= 0.42:
				data.terrain[i] = CityTypes.Terrain.LAND
				data.elevation[i] = clampi(int(139.0 + (e - 0.42) * 160.0), 0, 255)
				if not clear.has_point(Vector2i(x, y)) and noise.get_noise_2d(p.x * 0.4, p.y * 0.4 + 40.0) > 0.1:
					data.forest[i] = 170
			elif e >= 0.0:
				data.terrain[i] = CityTypes.Terrain.BEACH
				data.elevation[i] = int(128.0 + 11.0 * e / 0.42)
			else:
				data.terrain[i] = CityTypes.Terrain.SHALLOW
				data.elevation[i] = maxi(data.elevation[i], clampi(int(128.0 + e * 60.0), 0, 255))
			if e >= 0.0:
				data.zone[i] = CityTypes.Zone.ISLET


## A lot about to be built on: it must be free; its trees and ground details go.
static func _prepare(data: CityData, lot: Rect2i) -> void:
	if not MapChanges._lot_free(data, lot):
		push_warning("[Placements] the lot %s is not free" % lot)
	for y in range(lot.position.y, lot.end.y):
		for x in range(lot.position.x, lot.end.x):
			var i := data.idx(x, y)
			data.forest[i] = 0
			data.deco[i] = 0


## Turns every building drawn as TURNED_MODEL to the south or the west (the side with a street,
## south first). Needs the loaded library, since the model may be picked rather than named; the
## model is pinned so that turning the lot does not change it. Returns how many turned.
static func turn_quarters(data: CityData, lib: ModelLibrary) -> int:
	var n := 0
	for b in data.building_count():
		if data.b_facing[b] >= 2:
			continue
		var pick := BuildingPlacer.pick_for(data, lib, b)
		if pick.is_empty() or lib.model_name(pick["id"]) != TURNED_MODEL:
			continue
		var r := data.building_rect(b)
		data.b_model[b] = TURNED_MODEL
		data.b_facing[b] = 3 if not MapChanges._road_on_side(data, r, 2) and MapChanges._road_on_side(data, r, 3) else 2
		n += 1
	return n
