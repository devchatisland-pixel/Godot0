class_name MapExtras
extends Node3D
## Vehicles, boats, aircraft and the balloon placed by hand, each at its own spot (they are not
## numbered buildings: clickable like the roadblock pieces). Drawn although every other vehicle
## is off the map.

const CURATED := "res://FREEMODELS/curated/%s.glb"
## Draught of the boats and the carrier (cells below the water).
const BOAT_DRAUGHT := 0.05
const CARRIER_DRAUGHT := 0.4
## The waterline of the submarine: its hull lies half under water.
const SUB_DRAUGHT := 0.48
## The jet cruiser floats on its hull, its two propellers under water.
const CRUISER_DRAUGHT := 0.4

## Catalog vehicles: [id, cell position, heading (the way the nose looks), title, share of the size
## the catalog vehicles are drawn at (1 when left out)].
const VEHICLES := [
	# Two cruisers across the west highway, beside its barriers.
	["police_us_cruiser", Vector2(94.6, 164.9), Vector2(0, 1), "Police car (roadblock)"],
	["police_us_cruiser", Vector2(94.6, 166.2), Vector2(0, -1), "Police car (roadblock)"],
	["police_jp_black", Vector2(119.8, 142.5), Vector2(1, 0), ""],          # in front of the bunker
	["p54_43_tractor_vintage_trailer", Vector2(276.5, 233.0), Vector2(0, 1), ""],
	["p54_21_harvester_olive", Vector2(272.5, 268.0), Vector2(0, 1), ""],
	["p54_26_pickup_40s_red", Vector2(277.0, 245.7), Vector2(1, 0), ""],
	["p54_46_helicopter_military", Vector2(110.7, 141.0), Vector2(1, 0), "", 0.45],
	["school_bus", Vector2(238.5, 203.2), Vector2(1, 0), "", 0.62],          # parking lot south of the school
	# Parked east of the cinema.
	["m8_sedan_mustard", Vector2(204.9, 207.2), Vector2(1, 0), ""],
	["m8_pickup_olive", Vector2(204.9, 207.9), Vector2(1, 0), ""],
	["m8_long_sedan_black", Vector2(204.9, 209.3), Vector2(1, 0), ""],
	["m8_wagon_blue", Vector2(206.6, 207.2), Vector2(-1, 0), ""],
	["m8_wagon_sloped_burgundy", Vector2(206.6, 208.6), Vector2(-1, 0), ""],
	["m8_pickup_blue", Vector2(206.6, 209.3), Vector2(-1, 0), ""],
]
## Cars of the drive-in (in turn), in the bays of DriveInMeshes. The first ones are numbered here,
## the others at the very end, so that no number moves.
const DRIVE_IN_FIRST := 12
const DRIVE_IN_CARS := ["m8_sedan_mustard", "m8_pickup_blue", "m8_pickup_olive", "m8_long_sedan_black",
		"m8_wagon_blue", "m8_wagon_sloped_burgundy"]

## Pack models: [file, node, cell position, heading, height above the ground, scale, title].
const MODELS := [
	["boat_wooden", "boat_wooden", Vector2(221.0, 366.0), Vector2(0, 1), -BOAT_DRAUGHT, 1.0, "Wooden boat"],
	["boat_cargo", "boat_cargo", Vector2(96.5, 264.0), Vector2(0, 1), -BOAT_DRAUGHT, 1.0, "Cargo ship"],    # at sea off the port
	["boat_simple", "boat_simple", Vector2(92.0, 332.0), Vector2(1, 0), -BOAT_DRAUGHT, 1.0, "Boat"],
	["boat_sub", "boat_sub", Vector2(330.0, 52.0), Vector2(-1, 0), -SUB_DRAUGHT, 1.0, "Submarine"],
	["boat_fishing", "boat_fishing", Vector2(48.0, 300.0), Vector2(1, 0), -BOAT_DRAUGHT, 1.0, "Fishing boat"],
	["jet_cruiser", "jet_cruiser", Vector2(204.0, 40.5), Vector2(0, 1), -CRUISER_DRAUGHT, 1.0, "Jet cruiser"], # X-031, at sea off the concert camp
	["carrier", "carrier", FogIsland.CARRIER_BANK, Vector2(1, 0), -CARRIER_DRAUGHT, 1.0, "Aircraft carrier"],  # in the fog, south-east
	# Three F-14 in a V over the sea north of the main island, near the prison.
	["jet_f14", "jet_f14", Vector2(80.0, 30.0), Vector2(1, 0), 7.0, 2.0, "F-14 Tomcat"],
	["jet_f14", "jet_f14", Vector2(76.8, 26.8), Vector2(1, 0), 7.0, 2.0, "F-14 Tomcat"],
	["jet_f14", "jet_f14", Vector2(76.8, 33.2), Vector2(1, 0), 7.0, 2.0, "F-14 Tomcat"],
	# Two F-111 parked on the secret base (their nose is -Z, hence the heading turned round).
	["jet_f111", "jet_f111", Vector2(108.0, 141.2), Vector2(0, 1), 0.02, 0.8, "F-111 Aardvark"],
	["jet_f111", "jet_f111", Vector2(108.0, 143.4), Vector2(0, 1), 0.02, 0.8, "F-111 Aardvark"],
	["army_apc", "apc_ee11_aa", Vector2(202.5, 322.5), Vector2(1, 0), 0.0, 1.0, "Armoured car"],
	[], [],   # two T-55 south of the base, taken away (X-039, X-040): their numbers stay free
	["balloon", "balloon", Vector2(285.0, 115.0), Vector2(0, 1), 7.0, 1.0, "Hot air balloon"],
]

## Added after the others, so that no number moves (same columns as VEHICLES).
const LATE_VEHICLES := [
	# South side of the roadblock before the Golden Gate, its nose to the bridge.
	["humvee_grey", Vector2(303.4, 193.6), Vector2(1, 0), ""],
	# Alone in the emptiest part of the desert, in the middle of its clearing (MapPlacements.CLEARED).
	["p54_12_wreck_chassis", Vector2(105.5, 200.5), Vector2(0, 1), ""],
]
## Added after the ambulances, so that no number moves (same columns as VEHICLES).
const LAST_VEHICLES := [
	# A second school bus beside the first one.
	["school_bus", Vector2(238.5, 203.95), Vector2(1, 0), "", 0.62],
]
## Added at the very end, so that no number moves (same columns as MODELS).
const LAST_MODELS := [
	[], [],   # two boats at the piers of the prison and antenna islands, taken away (X-047, X-048)
]
## Added after the cars of the drive-in, so that no number moves (same columns as VEHICLES).
const FINAL_VEHICLES := [
	["police_us_cruiser", Vector2(236.55, 238.25), Vector2(0, 1), ""],       # front yard of the police headquarters
	["police_jp_black", Vector2(174.27, 185.35), Vector2(0, 1), ""],          # at the kerb, before the steps of the city hall
	["p54_41_loader_claw_yellow", Vector2(135.0, 262.31), Vector2(-1, 0), ""], # port street, along the containers
	["p54_08_tow_truck_yellow", Vector2(118.31, 242.5), Vector2(0, 1), ""],  # port street, by the halls
]
## Height of the head of Waldo (cells); a beach ball is 0.16 across.
const WALDO_SIZE := 0.12
## Added after the parking lot of the stadium, so that no number moves (same columns as MODELS).
const FINAL_MODELS := [
	# Waldo, his head out of the water of the bay in front of the deck chairs P-000 and P-001, turned to
	# the camera (tools/make_waldo.py). He is as thin as a sheet: seen from the side he disappears.
	# Tiny on purpose, to be searched for: the head of someone who would sit in those chairs.
	["waldo", "waldo", Vector2(128.9, 78.9), Vector2(1, 1), -0.05 * WALDO_SIZE, WALDO_SIZE, "Waldo"],
]
const AMBULANCE := "p54_11_ambulance"
## From the front of a hospital lot to the middle of its ambulance (cells).
const AMBULANCE_GAP := 0.35


func build(lib: ModelLibrary, data: CityData) -> void:
	var n := 0
	for v in VEHICLES:
		n += _vehicle(lib, v[0], v[1], v[2], v[3], 0.0, n, v[4] if v.size() > 4 else 1.0)
	n += _drive_in(lib, data, 0, DRIVE_IN_FIRST, n)
	for m in MODELS:
		n += _model(lib, m, n)
	for v in LATE_VEHICLES:
		n += _vehicle(lib, v[0], v[1], v[2], v[3], 0.0, n)
	for b in data.building_count():
		if data.b_kind[b] == CityTypes.Kind.MAIN_HOSPITAL or data.b_kind[b] == CityTypes.Kind.HOSPITAL:
			n += _ambulance(lib, data, b, n)
	for v in LAST_VEHICLES:
		n += _vehicle(lib, v[0], v[1], v[2], v[3], 0.0, n, v[4])
	for m in LAST_MODELS:
		n += _model(lib, m, n)
	n += _drive_in(lib, data, DRIVE_IN_FIRST, 1000, n)
	for v in FINAL_VEHICLES:
		n += _vehicle(lib, v[0], v[1], v[2], v[3], 0.0, n)
	n += _stadium_parking(lib, data, n)
	for m in FINAL_MODELS:
		n += _model(lib, m, n)
	print("[Extras] %d placed" % n)


## One entry of MODELS; an empty one only takes a number. Returns the numbers used.
func _model(lib: ModelLibrary, m: Array, n: int) -> int:
	if m.is_empty():
		return 1
	var mesh_name := "extra:%s" % m[1]
	var id := lib.named_id(mesh_name)
	if id < 0:
		var mesh := lib.load_node(CURATED % m[0], m[1])
		if mesh == null:
			push_warning("[Extras] could not load " + String(m[0]))
			return 0
		id = lib.add_named(mesh_name, mesh)
		NightWindows.light_own(mesh)
	_put(lib.meshes[id], m[2], m[3], m[4], m[5], m[6], "%s.glb: %s" % [m[0], m[1]], n)
	return 1


## An ambulance in front of hospital `b`, along the street its front looks at.
func _ambulance(lib: ModelLibrary, data: CityData, b: int, n: int) -> int:
	var r := data.building_rect(b)
	var o := Vector2(CityTypes.FACING_OFFSETS[data.b_facing[b]])
	var at := Vector2(r.position) + Vector2(r.size) * 0.5 + o * (Vector2(r.size) * 0.5 + Vector2.ONE * AMBULANCE_GAP)
	return _vehicle(lib, AMBULANCE, at, Vector2(absf(o.y), absf(o.x)), "", 0.0, n)


func _vehicle(lib: ModelLibrary, id: String, at: Vector2, heading: Vector2, title: String, lift: float, n: int,
		size: float = 1.0) -> int:
	var mid := MapVehicles.mesh_id(lib, id)
	if mid < 0:
		return 0
	var s: float = VehicleSites.CELLS_PER_METRE * MapVehicles.POLICE_SCALE.get(id, 1.0) * VehicleSites.size_factor(id) * size
	# The catalog vehicles face -Z.
	_put(lib.meshes[mid], at, -heading, lift, s, title if title != "" else String(MapVehicles.entry(id).get("name", id)), id, n)
	return 1


## The cars `from` .. `to` - 1 of the drive-in, each in its bay, its nose to the screen.
func _drive_in(lib: ModelLibrary, data: CityData, from: int, to: int, n: int) -> int:
	var made := 0
	for b in data.building_count():
		if data.b_kind[b] != CityTypes.Kind.DRIVE_IN:
			continue
		var r := data.building_rect(b)
		var middle := Vector2(r.position) + Vector2(r.size) * 0.5
		var spots := DriveInMeshes.car_spots()
		for i in range(from, mini(to, spots.size())):
			var id: String = DRIVE_IN_CARS[(i * 5 + i / 6) % DRIVE_IN_CARS.size()]
			made += _vehicle(lib, id, middle + spots[i], DriveInMeshes.car_heading(spots[i]), "",
					DriveInMeshes.CAR_LIFT, n + made)
	return made


## The cars of the parking lot of the stadium.
func _stadium_parking(lib: ModelLibrary, data: CityData, n: int) -> int:
	var made := 0
	for b in data.building_count():
		if data.b_model.get(b, "") != SiteMeshes.PARKING:
			continue
		var r := data.building_rect(b)
		for car in SiteMeshes.parked_cars():
			made += _vehicle(lib, car[2], Vector2(r.position) + Vector2(r.size) * 0.5 + car[0], car[1], "", SiteMeshes.LOT_TOP, n + made)
	return made


## One mesh standing at `at`, its +Z turned to `heading`, clickable.
func _put(mesh: Mesh, at: Vector2, heading: Vector2, lift: float, scale: float, title: String, model: String, n: int) -> void:
	var box := mesh.get_aabb()
	var basis := Basis(Vector3.UP, atan2(heading.x, heading.y)) * Basis.from_scale(Vector3.ONE * scale)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(basis, Vector3(at.x, lift, at.y)
			- basis * Vector3(box.get_center().x, box.position.y, box.get_center().z))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Extra_%d" % n
	add_child(mi)
	mi.set_meta("pick", {
		"uid": "X-%03d" % n, "number": n, "title": title, "kind": "EXTRA",
		"model": model, "category": "Added", "note": "",
	})
