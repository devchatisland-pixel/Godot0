class_name FinalEdits
extends RefCounted
## Hand changes asked on the finished map (cells and numbers as the information bubble shows them).
## Runs after everything but the forests: what it adds comes at the end of the building list, so no
## number of the map moves. The boats and the vehicles asked with them are in MapExtras.

const Kind := CityTypes.Kind
const Zone := CityTypes.Zone

## The jeep B-02577 is parked beside the black car of the bunker (X-002).
const JEEP := [Vector2i(112, 143), Vector2i(119, 143)]
## The bank B-02585 of Las Vegas becomes a casino.
const BANK_AT := Vector2i(138, 172)
const CASINO_MODEL := "vegas_buildings.glb: vegas_casino_b"
const CASINO_SCALE := 1.2
## The three satellite dishes B-01137 to B-01139 are drawn as the realistic dish.
const DISHES := [Vector2i(108, 183), Vector2i(108, 187), Vector2i(104, 188)]
const DISH_MODEL := "dish_real.glb: dish_real"

## The water tower B-01739 becomes a nuclear plant, alone on the free ground north of the halls of the
## port, with a street of its own from the port street to its open south side: lot, size of the model,
## [from, to] of each straight run of the street.
const WATER_TOWER := Vector2i(110, 244)
const PLANT_LOT := Rect2i(105, 230, 8, 14)
const PLANT_MODEL := "nuclear2.glb: nuclear2"
const PLANT_SCALE := 0.85
const PLANT_STREET := [[Vector2i(109, 244), Vector2i(109, 246)], [Vector2i(110, 246), Vector2i(117, 246)]]

## The wooden pier B-02700 of the prison becomes a concrete one at the end of the footpath.
const PRISON_PIER := Vector2i(46, 68)
const PRISON_PIER_LOT := Rect2i(46, 68, 3, 6)
## The landing zone, east of the walls of the jail, and the footpath to it from the one of the pier.
const HELIPAD_LOT := Rect2i(58, 49, 5, 5)
const HELIPAD_PATH := [
	[Vector2i(59, 54), Vector2i(59, 65)], [Vector2i(48, 65), Vector2i(58, 65)],
]

## The parking lot of the stadium, on its north side between the two streets.
const PARKING_LOT := Rect2i(259, 194, 8, 5)

## The square of the cinema B-00784: little houses with their gardens along its streets; the ground
## in front of the cinema and its parked cars stay as they are. [model, top-left cell, facing].
const CINEMA_HOUSES := [
	["building-type-a.glb", Vector2i(198, 203), 0], ["building-type-k.glb", Vector2i(200, 203), 0],
	["building-type-e.glb", Vector2i(202, 203), 0], ["building-type-n.glb", Vector2i(198, 206), 3],
	["building-type-h.glb", Vector2i(198, 208), 3], ["building-type-c.glb", Vector2i(204, 211), 2],
]
const CINEMA_GARDENS := [
	Rect2i(198, 203, 6, 3), Rect2i(198, 206, 2, 5), Rect2i(204, 210, 2, 3),
]


static func apply(data: CityData) -> Dictionary:
	var n := {}
	ScenicProps.plan(data) # planned now: no beach chair moves away from what is added here
	var jeep := MapChanges._find(data, "ADDED", JEEP[0])
	if jeep >= 0:
		data.set_building_rect(jeep, Rect2i(JEEP[1], Vector2i.ONE))
	n["neons_down"] = VegasNeons.take_down(data)
	var bank := MapChanges._find(data, "ADDED", BANK_AT)
	if bank >= 0:
		data.b_kind[bank] = Kind.CASINO
		data.b_model[bank] = CASINO_MODEL
		data.b_scale[bank] = -CASINO_SCALE
		data.b_facing[bank] = 3 # its model looks the other way: the front is on the east street
	for c in DISHES:
		var b := MapChanges._find(data, "SAT_DISH", c)
		if b >= 0:
			data.b_model[b] = DISH_MODEL
			data.b_scale[b] = -1.0
	n["plant"] = _plant(data)
	n["prison"] = _prison(data)
	_add(data, PARKING_LOT, SiteMeshes.PARKING, 2)
	n["houses"] = _cinema_square(data)
	return n


static func _add(data: CityData, lot: Rect2i, model: String, facing: int) -> int:
	MapPlacements._prepare(data, lot)
	var b := data.add_building(lot, Kind.ADDED, facing, CityTypes.hash2(lot.position.x, lot.position.y, 27), 0.5)
	data.b_model[b] = model
	data.b_scale[b] = -1.0
	return b


static func _plant(data: CityData) -> int:
	var b := MapChanges._find(data, "INDUSTRIAL", WATER_TOWER)
	if b < 0:
		return 0
	MapPlacements._prepare(data, PLANT_LOT)
	data.b_kind[b] = Kind.NUCLEAR_PLANT
	data.set_building_rect(b, PLANT_LOT)
	data.b_model[b] = PLANT_MODEL
	data.b_scale[b] = -PLANT_SCALE
	var ground := PLANT_LOT.grow(2)
	for y in range(ground.position.y, ground.end.y):
		for x in range(ground.position.x, ground.end.x):
			var i := data.idx(x, y)
			data.zone[i] = Zone.INDUSTRIAL
			data.forest[i] = 0
			data.edge[i] = 0
	for run in PLANT_STREET:
		for y in range(run[0].y, run[1].y + 1):
			for x in range(run[0].x, run[1].x + 1):
				var i := data.idx(x, y)
				data.road[i] = CityTypes.ROAD_STREET
				data.forest[i] = 0
				data.rocky[i] = 0
				data.deco[i] = 0
	return 1


static func _prison(data: CityData) -> int:
	var pier := MapChanges._find(data, "PIER", PRISON_PIER)
	if pier >= 0:
		data.set_building_rect(pier, PRISON_PIER_LOT)
		data.b_model[pier] = SiteMeshes.PIER
		data.b_scale[pier] = -1.0
	_add(data, HELIPAD_LOT, SiteMeshes.HELIPAD, 2)
	for run in HELIPAD_PATH:
		for y in range(run[0].y, run[1].y + 1):
			for x in range(run[0].x, run[1].x + 1):
				data.deco[data.idx(x, y)] = AmenitiesPlanner.TRAIL
	return 1


static func _cinema_square(data: CityData) -> int:
	for r: Rect2i in CINEMA_GARDENS:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				data.zone[data.idx(x, y)] = Zone.SUBURBAN
				data.forest[data.idx(x, y)] = 0
	for h in CINEMA_HOUSES:
		var lot := Rect2i(h[1], Vector2i(2, 2))
		MapPlacements._prepare(data, lot)
		var b := data.add_building(lot, Kind.HOUSE, h[2], CityTypes.hash2(lot.position.x, lot.position.y, 27), 0.5)
		data.b_model[b] = h[0]
	return CINEMA_HOUSES.size()
