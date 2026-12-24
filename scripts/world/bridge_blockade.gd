class_name BridgeBlockade
extends MapExtras
## The blockade of the Golden Gate, on the main island side: the army (T-55, BRDM, tents) holds the
## bridge head, its guns towards the fog; behind the barriers of Roadblocks come the fire trucks,
## the ambulances, the car of the ghost hunters and the medical tents. Only the models asked for, each
## clickable; what stands between them is one procedural mesh (BlockadeMeshes). Drawn although every other
## vehicle is off the map. At night the beacons of the rescue vehicles are lit, without blinking.

const JUNGLE_TENT := ["camp_tent_jungle", "camp_tent_jungle", "Army tent"]
const MEDICAL_TENT := ["camp_tent_medical", "camp_tent_medical", "Medical tent"]
const T55 := ["army_tanks", "tank_t55", "T-55 tank"]
const BRDM := ["army_apc", "apc_brdm", "BRDM armoured car"]
const FIRE_TRUCK := "p54_33_fire_truck"
const GHOST_CAR := "ghost_ambulance"

## Pack models: [number (GB-01...: it never changes, the missing ones were taken off), model, place from the
## bridge head (x along the highway, z across it), the way the nose looks]. The tents: the way their +Z
## side looks (door to the south, the red cross to the east).
const ARMY := [
	# The tanks: two pairs on the road, two on each verge.
	[1, T55, Vector2(-6.7, -0.85), Vector2(1, 0)], [2, T55, Vector2(-6.7, 0.85), Vector2(1, 0)],
	[3, T55, Vector2(-9.7, -0.8), Vector2(1, 0)], [4, T55, Vector2(-9.7, 0.8), Vector2(1, 0)],
	[5, T55, Vector2(-6.4, -3.05), Vector2(1, 0.22)], [6, T55, Vector2(-6.5, 3.05), Vector2(1, -0.2)],
	[7, T55, Vector2(-8.3, -4.3), Vector2(1, 0.12)], [8, T55, Vector2(-8.4, 4.4), Vector2(1, -0.12)],
	# The armoured cars: beside the road, two at the camp, and one across the road behind the barriers.
	[9, BRDM, Vector2(-9.6, -2.35), Vector2(1, 0.1)], [10, BRDM, Vector2(-9.4, 2.35), Vector2(1, -0.1)],
	[11, BRDM, Vector2(-11.1, -2.4), Vector2(1, 0)], [12, BRDM, Vector2(-10.9, 3.1), Vector2(1, -0.1)],
	[13, BRDM, Vector2(-22.3, -2.7), Vector2(1, 0)], [14, BRDM, Vector2(-23.7, -2.7), Vector2(1, 0)],
	[15, BRDM, Vector2(-20.4, -0.6), Vector2(-0.35, 1)],
	# The camp north of the road.
	[16, JUNGLE_TENT, Vector2(-19.4, -4.3), Vector2(1, 0)], [17, JUNGLE_TENT, Vector2(-17.95, -4.3), Vector2(1, 0)],
	[18, JUNGLE_TENT, Vector2(-16.5, -4.3), Vector2(1, 0)], [19, JUNGLE_TENT, Vector2(-15.05, -4.3), Vector2(1, 0)],
	# The field hospital south of it.
	[21, MEDICAL_TENT, Vector2(-17.4, 6.0), Vector2(1, 0)], [22, MEDICAL_TENT, Vector2(-15.4, 6.0), Vector2(1, 0)],
]
## Catalog vehicles: [number, id, place, the way the nose looks].
const RESCUE := [
	[24, FIRE_TRUCK, Vector2(-16.7, -0.55), Vector2(1, 0.32)], [25, FIRE_TRUCK, Vector2(-19.3, 1.0), Vector2(1, 0)],
	[26, FIRE_TRUCK, Vector2(-22.9, -1.0), Vector2(1, 0)], [27, FIRE_TRUCK, Vector2(-25.4, 0.9), Vector2(1, 0)],
	[29, AMBULANCE, Vector2(-18.4, 2.6), Vector2(0, -1)], [30, AMBULANCE, Vector2(-17.5, 2.6), Vector2(0, -1)],
	[31, AMBULANCE, Vector2(-15.7, 1.05), Vector2(-1, -0.12)], [33, AMBULANCE, Vector2(-23.2, 0.95), Vector2(1, 0)],
	# In the middle of the road, its nose to the barriers.
	[34, GHOST_CAR, Vector2(-13.9, 0.0), Vector2(1, 0)],
]
const RED := "lamp_glow_red"
const BLUE := "lamp_glow_blue"
## Beacons of the vehicles, lit without blinking: [lamp, its place in the metres of the model,
## size of its glow when it is not BEACON_SIZE].
const BEACONS := {
	FIRE_TRUCK: [[RED, Vector3(-0.8, 3.1, -4.1)], [RED, Vector3(0.8, 3.1, -4.1)]],
	AMBULANCE: [[RED, Vector3(-0.9, 2.65, -1.0)], [BLUE, Vector3(0.9, 2.65, 2.9)]],
	GHOST_CAR: [[BLUE, Vector3(-0.55, 2.35, -0.55), 0.36], [BLUE, Vector3(0.55, 2.35, -0.55), 0.36],
			[BLUE, Vector3(-0.55, 2.35, 1.6), 0.36], [BLUE, Vector3(0.55, 2.35, 1.6), 0.36]],
}
const BEACON_SIZE := 0.75
const FLARE_SIZE := 0.5
const GLOW_RED := Color(1.0, 0.07, 0.03)


## Overrides MapExtras.build: only the blockade.
func build(lib: ModelLibrary, data: CityData) -> void:
	if data.bridge.x < 0:
		return
	var head := Vector2(data.bridge.x, data.bridge.y + 0.5)
	var n := 0
	for m in ARMY:
		var model: Array = m[1]
		var id := _pack_model(lib, model[0], model[1])
		if id < 0:
			continue
		var tent: bool = model == JUNGLE_TENT or model == MEDICAL_TENT
		# The vehicles of the packs have their nose at -Z.
		var way: Vector2 = m[3] if tent else -m[3]
		_put(lib.meshes[id], head + m[2], way.normalized(), BlockadeMeshes.road_lift(m[2].y), 1.0, model[2],
				"%s.glb: %s" % [model[0], model[1]], m[0])
		n += 1
	var glows := {RED: _glow(lib, RED, GLOW_RED), BLUE: _glow(lib, BLUE, NightWindows.LAMP_GLOW_BLUE)}
	for v in RESCUE:
		if _vehicle(lib, v[1], head + v[2], (v[3] as Vector2).normalized(), "", BlockadeMeshes.road_lift(v[2].y), v[0]) == 0:
			continue
		n += 1
		var at := (get_child(get_child_count() - 1) as MeshInstance3D).transform
		for lamp in BEACONS[v[1]]:
			_lamp(glows[lamp[0]], at * (lamp[1] as Vector3), lamp[2] if lamp.size() > 2 else BEACON_SIZE)
	for c in get_children():
		if not c.has_meta("pick"):
			continue
		var pick: Dictionary = c.get_meta("pick")
		pick["uid"] = "GB-%02d" % int(pick["number"])
		pick["kind"] = "ROADBLOCK"
		pick["category"] = "Blockade"
		pick["note"] = "blockade of the Golden Gate"
		c.name = "Blockade_%d" % int(pick["number"])
	var origin := Vector3(head.x, 0, head.y)
	var dressing := MeshInstance3D.new()
	dressing.name = "Dressing"
	dressing.mesh = BlockadeMeshes.dressing()
	dressing.position = origin
	dressing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dressing)
	for f in BlockadeMeshes.FLARES:
		_lamp(glows[RED], origin + Vector3(f[0], 0.05 + BlockadeMeshes.road_lift(f[1]), f[1]), FLARE_SIZE)
	print("[Blockade] %d vehicles and tents at the Golden Gate" % n)


## Library id of `node` of a curated pack, shared with the other places that draw it.
func _pack_model(lib: ModelLibrary, file: String, node: String) -> int:
	var mesh_name := "extra:%s" % node
	var id := lib.named_id(mesh_name)
	if id >= 0:
		return id
	var mesh := lib.load_node(CURATED % file, node)
	if mesh == null:
		push_warning("[Blockade] could not load " + file)
		return -1
	return lib.add_named(mesh_name, mesh)


func _glow(lib: ModelLibrary, mesh_name: String, color: Color) -> Mesh:
	var id := lib.named_id(mesh_name)
	if id < 0:
		id = lib.add_named(mesh_name, NightWindows.lamp_glow(color))
	return lib.meshes[id]


func _lamp(glow: Mesh, at: Vector3, size: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = glow
	mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
