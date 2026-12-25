extends SceneTree
## MapChanges: the deleted buildings are gone, the stadium stands by the east highway with a street
## to it, the moved buildings are where they were sent, the towers use the radio tower model.
##   godot --headless --path . --script res://tests/test_map_changes.gd

const Kind := CityTypes.Kind

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_fails += 1


## `cell` is a cell of the map before MapStretch (as the hand edits name them).
func _at(data: CityData, kind: int, cell: Vector2i) -> int:
	cell = MapStretch.cell(cell)
	for b in data.building_count():
		if data.b_kind[b] == kind and data.building_rect(b).position == cell:
			return b
	return -1


func _count_in(data: CityData, kind: int, area: Rect2i) -> int:
	area.position = MapStretch.cell(area.position)
	var n := 0
	for b in data.building_count():
		if data.b_kind[b] == kind and data.building_rect(b).intersects(area):
			n += 1
	return n


## The hand placements (MapPlacements), their late part and the deck chairs turned by hand.
func _check_placements(data: CityData, lib: ModelLibrary) -> void:
	var at := {}
	for b in data.building_count():
		if data.b_kind[b] != Kind.EMPTY:
			at[data.building_rect(b).position] = b
	for a in MapPlacements.ADDED:
		if a[1] == FinalEdits.JEEP[0] or a[1] == FinalEdits.BANK_AT:
			continue # changed again afterwards: test_final_edits.gd
		if MapPlacements.ADDED_DELETED.has(a[1]):
			_check(data.b_model.get(at.get(a[1], -1), "") != a[0], "taken away: %s at %s" % [a[0], a[1]])
		else:
			_check(at.has(a[1]) and data.b_facing[at[a[1]]] == a[3], "%s at %s, facing %d" % [a[0], a[1], a[3]])
	for f in MapPlacements.CITY_HALL_FILL:
		_check(at.has(f[1]) and data.b_model.get(at[f[1]], "") == f[0] and lib.names.has(f[0]), "%s by the city hall at %s" % [f[0], f[1]])
	var road := true
	for run in MapPlacements.HOTEL_STREET:
		road = road and data.is_road(run[0].x, run[0].y) and data.is_road(run[1].x, run[1].y)
	_check(road and data.is_road(154, 299), "the street of the hotel reaches the street of column 154")
	var chairs := 0
	var gone := 0
	for p in ScenicProps.plan(data):
		gone += int(p.has("gone"))
		for t in ScenicProps.TURNED:
			if p["file"] == ScenicProps.CHAIR and Vector2(p["at"].x, p["at"].z).distance_to(t[0]) < ScenicProps.HAND_REACH:
				var looks := Basis(Vector3.UP, p["yaw"]) * Vector3.RIGHT
				chairs += int(Vector2(looks.x, looks.z).distance_to(t[1]) < 0.01)
	_check(chairs == ScenicProps.TURNED.size() and gone == 3, "%d deck chairs turned, %d props taken away" % [chairs, gone])


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	var data := CityGenerator.new(cfg).generate()

	for d in MapChanges.DELETED:
		_check(_at(data, Kind[d[0]], d[1]) < 0, "deleted: %s at %s" % [d[0], d[1]])

	# The stadium: beside the east highway (rows 190 to 192), reached by a street from it.
	var st := -1
	for b in data.building_count():
		if data.b_kind[b] == Kind.STADIUM:
			st = b
	_check(st >= 0, "one stadium")
	var r := data.building_rect(st)
	_check(r.position == MapChanges.STADIUM_AT and data.b_facing[st] == 0, "stadium at %s facing north" % r.position)
	var x := r.position.x + r.size.x / 2
	var street := true
	for y in range(MapChanges.STADIUM_ROAD_FROM_Y, r.position.y):
		street = street and data.road[data.idx(x, y)] == CityTypes.ROAD_STREET
	_check(street, "a street runs from the highway to the stadium")
	_check((data.road[data.idx(x, MapChanges.STADIUM_ROAD_FROM_Y - 1)] & 3) == CityTypes.ROAD_AVENUE, "the street starts on the highway")

	# The main hospital stands in the old stadium block, the old place of the hospital is built on.
	var hosp := -1
	for b in data.building_count():
		if data.b_kind[b] == Kind.MAIN_HOSPITAL:
			hosp = b
	_check(hosp >= 0 and data.building_rect(hosp).position == MapStretch.cell(Vector2i(155, 229)), "main hospital in the old stadium block")
	_check(_count_in(data, Kind.MAIN_HOSPITAL, Rect2i(167, 195, 4, 5)) == 0, "nothing of the hospital left at 167,195")
	_check(_at(data, Kind.POLICE_HQ, Vector2i(233, 231)) >= 0, "police headquarters on the old gas station")
	_check(_at(data, Kind.UN_HQ, Vector2i(164, 116)) >= 0, "United Nations at 164,116")
	_check(_at(data, Kind.HOTEL, Vector2i(238, 306)) >= 0, "hotel on the red district lot")
	_check(_count_in(data, Kind.CHURCH, Rect2i(243, 214, 4, 5)) == 0, "no church at 243,214")
	_check(_count_in(data, Kind.SCHOOL, Rect2i(180, 156, 3, 3)) == 0, "no school at 180,156")

	var towers := 0
	for b in data.building_count():
		if data.b_kind[b] in [Kind.TELECOM_TOWER, Kind.BT_TOWER] and data.b_model.get(b, "") == MapChanges.RADIO_TOWER:
			towers += 1
	_check(towers == 2, "both old towers use the radio tower model (%d)" % towers)

	var plan := VehicleSites.plan(data, MapVehicles.lengths_m())
	var gone := true
	for p in plan:
		gone = gone and not ModelEdits.vehicle_removed_at(p["id"], p["at"])
	_check(gone, "no vehicle left at a removed place")

	# Second wave.
	for c in MapChanges.SKYLINE_DELETED:
		_check(_at(data, Kind.SKYLINE_BLDG, c) < 0, "skyline tower deleted at %s" % c)
	var logo := _at(data, Kind.SKYLINE_BLDG, MapChanges.LOGO_TOWER)
	_check(logo >= 0 and data.b_sign[logo] == ModelCatalog.Cat.SIGN_WINDOWS, "Windows logo on the tower at 58,137")
	var from := _at(data, Kind.SKYLINE_BLDG, MapChanges.ROOF_NEON_FROM)
	var to := _at(data, Kind.SKYLINE_BLDG, MapChanges.ROOF_NEON_TO)
	_check(from >= 0 and to >= 0 and not data.b_more_signs.has(from) and data.b_more_signs.has(to), "roof neon moved")
	for s in [[MapChanges.CLUB_TOWER, "NEON_CLUB_BOLD"], [Vector2i(67, 203), "NEON_BAR"]]:
		var tower := _at(data, Kind.SKYLINE_BLDG, s[0])
		_check(tower >= 0 and data.b_sign[tower] == ModelCatalog.Cat[s[1]], "%s on the tower at %s" % [s[1], s[0]])
	var pac := _at(data, Kind.SKYLINE_BLDG, MapChanges.PACMAN_TOWER)
	_check(pac >= 0 and data.b_more_signs.get(pac, []) == [[ModelCatalog.Cat.NEON_PACMAN, "face"]], "pacman neon on the tower at 67,136")
	var pac_from := _at(data, Kind.SKYLINE_BLDG, MapChanges.PACMAN_FROM)
	_check(pac_from >= 0 and data.b_sign[pac_from] == 0 and not data.b_more_signs.has(pac_from), "no neon left on the tower at 67,144")
	var eiffel := _at(data, Kind.CASINO, MapChanges.EIFFEL_AT)
	_check(eiffel >= 0 and data.b_model.get(eiffel, "") == MapChanges.EIFFEL_MODEL, "Eiffel tower on the office lot")
	_check(data.zone_at(MapChanges.EIFFEL_AT.x, MapChanges.EIFFEL_AT.y) == CityTypes.Zone.PARK, "grass under the Eiffel tower")
	_check(_at(data, Kind.INDUSTRIAL, MapChanges.CRANE_AT) < 0, "original crane deleted")
	_check(_count_in(data, Kind.INDUSTRIAL, Rect2i(125, 257, 4, 7)) == 3, "three big tanks where the power plant was")
	_check(_at(data, Kind.DRIVE_IN, MapChanges.DRIVE_IN_LOT.position) >= 0, "drive-in moved north of the quarter")
	var street_cell := MapStretch.cell(Vector2i(MapChanges.DRIVE_IN_ROAD_X, MapChanges.DRIVE_IN_ROAD_TO_Y - 1))
	_check(data.road[data.idx(street_cell.x, street_cell.y)] != 0, "street to the drive-in")
	_check(_at(data, Kind.FERRIS_WHEEL, MapChanges.WHEEL_LOT.position) >= 0, "Ferris wheel moved")
	var hotel := _at(data, Kind.HOTEL, MapChanges.HOTEL_EAST)
	_check(hotel >= 0 and data.b_facing[hotel] == 1, "hotel looks east")
	var lib := ModelLibrary.new()
	lib.begin(cfg)
	while lib.load_next(40) < 1.0:
		pass
	for m in [MapChanges.EIFFEL_MODEL, MapChanges.QUARTER_MODEL, MapChanges.FACTORY_MODEL, MapChanges.BIG_TANK_MODEL,
			MapChanges.CRANE_MODEL, "port_tanks.glb: tank_oil", MapChanges.RADIO_TOWER, MapChanges.NY_TIMES]:
		_check(lib.names.find(m) >= 0, "library has " + m)

	# Third wave.
	for d in MapChanges.FOURTH_DELETED:
		_check(_at(data, Kind[d[0]], d[1]) < 0, "deleted: %s at %s" % [d[0], d[1]])
	# The fifth wave names its cells on the stretched map.
	for d in MapChanges.FIFTH_DELETED:
		var absent := true
		for b in data.building_count():
			if data.b_kind[b] == Kind[d[0]] and data.building_rect(b).position == d[1]:
				absent = false
		_check(absent, "deleted (fifth wave): %s at %s" % [d[0], d[1]])
	var hall := _at(data, Kind.CITY_HALL, MapChanges.CITY_HALL_LOT.position)
	_check(hall >= 0 and data.is_road(MapChanges.CITY_HALL_LOT.end.x, MapChanges.CITY_HALL_LOT.position.y), "city hall touches the avenue")
	var house := _at(data, Kind.HOUSE, MapChanges.NO_NEON_HOUSE)
	_check(house >= 0 and data.b_sign[house] == 0, "no neon on the house at 190,148")
	var left := 0
	for b in data.building_count():
		if MapChanges.VEHICLE_KINDS.has(data.b_kind[b]):
			left += 1
	_check(left == 0 and plan.is_empty(), "no vehicle, balloon, fire truck or tank left (%d lots, %d planned)" % [left, plan.size()])
	_check(lib.names.find(MapChanges.SHOP_MODEL) >= 0, "library has " + MapChanges.SHOP_MODEL)

	# The stretch to the south: 12 rows slipped in, the red district and the coast moved down.
	_check(MapStretch.cell(Vector2i(190, 300)) == Vector2i(190, 300 + MapStretch.INSERTS.size()), "red district 12 rows further south")
	_check(data.is_land(190, 318 + MapStretch.INSERTS.size() - 2), "the south coast moved down")
	var hot := 0
	for b in data.building_count():
		var p := data.building_rect(b).position
		if MapChanges.THIN_KINDS.has(data.b_kind[b]) and Rect2i(160, 192, 64, 72).has_point(p):
			hot += 1
	print("     regular lots left in the hot chunks: ", hot)

	_check_placements(data, lib)

	print("TEST %s" % ("FAILED" if _fails > 0 else "PASSED"))
	quit(1 if _fails > 0 else 0)
