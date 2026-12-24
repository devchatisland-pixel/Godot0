class_name MapExtras
extends Node3D
## Vehicles, boats, aircraft and the balloon placed by hand, each at its own spot (they are not
## numbered buildings: clickable like the roadblock pieces). Drawn although every other vehicle
## is off the map.

const CURATED := "res://FREEMODELS/curated/%s.glb"
## Draught of the boats and the carrier (cells below the water).
const BOAT_DRAUGHT := 0.05
const CARRIER_DRAUGHT := 0.4

## Catalog vehicles: [id, cell position, heading (the way the nose looks), title].
const VEHICLES := [
	# Two cruisers across the west highway, beside its barriers.
	["police_us_cruiser", Vector2(102.6, 164.9), Vector2(0, 1), "Police car (roadblock)"],
	["police_us_cruiser", Vector2(102.6, 166.2), Vector2(0, -1), "Police car (roadblock)"],
	["police_jp_black", Vector2(119.8, 142.5), Vector2(1, 0), ""],          # in front of the bunker
	["p54_43_tractor_vintage_trailer", Vector2(276.5, 233.0), Vector2(1, 0), ""],
	["p54_21_harvester_olive", Vector2(272.5, 268.0), Vector2(1, 0), ""],
	["p54_26_pickup_40s_red", Vector2(277.0, 245.7), Vector2(1, 0), ""],
	["p54_46_helicopter_military", Vector2(110.7, 141.0), Vector2(1, 0), ""],
	["school_bus", Vector2(238.5, 203.2), Vector2(1, 0), ""],          # parking lot south of the school
	# Parked east of the cinema.
	["m8_sedan_mustard", Vector2(204.9, 207.2), Vector2(1, 0), ""],
	["m8_pickup_olive", Vector2(204.9, 207.9), Vector2(1, 0), ""],
	["m8_long_sedan_black", Vector2(204.9, 209.3), Vector2(1, 0), ""],
	["m8_wagon_blue", Vector2(206.6, 207.2), Vector2(-1, 0), ""],
	["m8_wagon_sloped_burgundy", Vector2(206.6, 208.6), Vector2(-1, 0), ""],
	["m8_pickup_blue", Vector2(206.6, 209.3), Vector2(-1, 0), ""],
]
## Cars of the drive-in (in turn), in two rows facing the screen.
const DRIVE_IN_CARS := ["m8_sedan_mustard", "m8_pickup_blue", "m8_pickup_olive", "m8_long_sedan_black",
		"m8_wagon_blue", "m8_wagon_sloped_burgundy"]

## Pack models: [file, node, cell position, heading, height above the ground, scale, title].
const MODELS := [
	["boat_wooden", "boat_wooden", Vector2(221.0, 366.0), Vector2(0, 1), -BOAT_DRAUGHT, 1.0, "Wooden boat"],
	["boat_cargo", "boat_cargo", Vector2(78.0, 242.0), Vector2(0, 1), -BOAT_DRAUGHT, 1.0, "Cargo ship"],
	["boat_simple", "boat_simple", Vector2(48.0, 300.0), Vector2(1, 0), -BOAT_DRAUGHT, 1.0, "Boat"],
	["boat_simple", "boat_simple", Vector2(330.0, 52.0), Vector2(-1, 0), -BOAT_DRAUGHT, 1.0, "Boat"],
	["boat_fishing", "boat_fishing", Vector2(92.0, 332.0), Vector2(1, 0), -BOAT_DRAUGHT, 1.0, "Fishing boat"],
	["boat_fishing", "boat_fishing", Vector2(292.0, 26.0), Vector2(0, 1), -BOAT_DRAUGHT, 1.0, "Fishing boat"],
	["carrier", "carrier", Vector2(318.0, 231.0), Vector2(1, 0), -CARRIER_DRAUGHT, 1.0, "Aircraft carrier"],
	# Three F-14 in a V over the sea north of the main island, near the prison.
	["jet_f14", "jet_f14", Vector2(80.0, 30.0), Vector2(1, 0), 7.0, 2.0, "F-14 Tomcat"],
	["jet_f14", "jet_f14", Vector2(76.8, 26.8), Vector2(1, 0), 7.0, 2.0, "F-14 Tomcat"],
	["jet_f14", "jet_f14", Vector2(76.8, 33.2), Vector2(1, 0), 7.0, 2.0, "F-14 Tomcat"],
	# Two F-111 parked on the secret base (their nose is -Z, hence the heading turned round).
	["jet_f111", "jet_f111", Vector2(108.0, 141.2), Vector2(0, 1), 0.02, 1.3, "F-111 Aardvark"],
	["jet_f111", "jet_f111", Vector2(108.0, 143.4), Vector2(0, 1), 0.02, 1.3, "F-111 Aardvark"],
	["army_apc", "apc_ee11_aa", Vector2(202.5, 322.5), Vector2(1, 0), 0.0, 1.0, "Armoured car"],
	["army_tanks", "tank_t55", Vector2(105.5, 148.6), Vector2(0, 1), 0.0, 1.0, "T-55 tank"],
	["army_tanks", "tank_t55", Vector2(107.0, 148.6), Vector2(0, 1), 0.0, 1.0, "T-55 tank"],
	["balloon", "balloon", Vector2(258.0, 143.0), Vector2(0, 1), 7.0, 1.0, "Hot air balloon"],
]


func build(lib: ModelLibrary, data: CityData) -> void:
	var n := 0
	for v in VEHICLES:
		n += _vehicle(lib, v[0], v[1], v[2], v[3], 0.0, n)
	for b in data.building_count():
		if data.b_kind[b] == CityTypes.Kind.DRIVE_IN:
			n += _drive_in(lib, data.building_rect(b), n)
	for m in MODELS:
		var mesh_name := "extra:%s" % m[1]
		var id := lib.named_id(mesh_name)
		if id < 0:
			var mesh := lib.load_node(CURATED % m[0], m[1])
			if mesh == null:
				push_warning("[Extras] could not load " + String(m[0]))
				continue
			id = lib.add_named(mesh_name, mesh)
			NightWindows.light_own(mesh)
		_put(lib.meshes[id], m[2], m[3], m[4], m[5], m[6], "%s.glb: %s" % [m[0], m[1]], n)
		n += 1
	print("[Extras] %d placed" % n)


func _vehicle(lib: ModelLibrary, id: String, at: Vector2, heading: Vector2, title: String, lift: float, n: int) -> int:
	var mid := MapVehicles.mesh_id(lib, id)
	if mid < 0:
		return 0
	var s: float = VehicleSites.CELLS_PER_METRE * MapVehicles.POLICE_SCALE.get(id, 1.0) * VehicleSites.size_factor(id)
	# The catalog vehicles face -Z.
	_put(lib.meshes[mid], at, -heading, lift, s, title if title != "" else String(MapVehicles.entry(id).get("name", id)), id, n)
	return 1


## Six cars in each of two rows on the drive-in lot (it faces south, the screen at its back).
func _drive_in(lib: ModelLibrary, r: Rect2i, n: int) -> int:
	var made := 0
	var rows := [0.36, 0.62]
	for row in rows.size():
		for i in 6:
			var id: String = DRIVE_IN_CARS[(i + row * 3) % DRIVE_IN_CARS.size()]
			var at := Vector2(r.position.x + r.size.x * (0.07 + 0.86 * (i + 0.5) / 6.0),
					r.position.y + r.size.y * rows[row])
			made += _vehicle(lib, id, at, Vector2(0, -1), "", 0.03, n + made)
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
