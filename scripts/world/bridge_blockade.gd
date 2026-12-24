class_name BridgeBlockade
extends MapExtras
## The blockade of the Golden Gate, on the main island side: the army (T-55, BRDM, tents) holds the
## bridge head, its guns towards the fog; behind the barriers of Roadblocks come the fire trucks,
## the ambulances and the medical tents. Only the models asked for, each clickable; what stands between
## them and the crews is one procedural mesh (BlockadeMeshes). Drawn although every other vehicle is
## off the map. At night the beacons of the fire trucks and ambulances flash in turn.

const JUNGLE_TENT := ["camp_tent_jungle", "camp_tent_jungle", "Army tent"]
const MEDICAL_TENT := ["camp_tent_medical", "camp_tent_medical", "Medical tent"]
const T55 := ["army_tanks", "tank_t55", "T-55 tank"]
const BRDM := ["army_apc", "apc_brdm", "BRDM armoured car"]
const FIRE_TRUCK := "p54_33_fire_truck"

## Pack models: [model, place from the bridge head (x along the highway, z across it), the way the
## nose looks]. The tents: the way their +Z side looks (door to the south, the red cross to the east).
const ARMY := [
	# The tanks: two pairs on the road, two on each verge.
	[T55, Vector2(-6.7, -0.85), Vector2(1, 0)], [T55, Vector2(-6.7, 0.85), Vector2(1, 0)],
	[T55, Vector2(-9.7, -0.8), Vector2(1, 0)], [T55, Vector2(-9.7, 0.8), Vector2(1, 0)],
	[T55, Vector2(-6.4, -3.05), Vector2(1, 0.22)], [T55, Vector2(-6.5, 3.05), Vector2(1, -0.2)],
	[T55, Vector2(-8.3, -4.3), Vector2(1, 0.12)], [T55, Vector2(-8.4, 4.4), Vector2(1, -0.12)],
	# The armoured cars: beside the road, and one across it behind the barriers.
	[BRDM, Vector2(-9.6, -2.35), Vector2(1, 0.1)], [BRDM, Vector2(-9.4, 2.35), Vector2(1, -0.1)],
	[BRDM, Vector2(-11.1, -2.4), Vector2(1, 0)], [BRDM, Vector2(-10.9, 3.1), Vector2(1, -0.1)],
	[BRDM, Vector2(-22.3, -2.7), Vector2(1, 0)], [BRDM, Vector2(-23.7, -2.7), Vector2(1, 0)], [BRDM, Vector2(-20.4, -0.6), Vector2(-0.35, 1)],
	# The camp north of the road.
	[JUNGLE_TENT, Vector2(-19.4, -4.3), Vector2(1, 0)], [JUNGLE_TENT, Vector2(-17.95, -4.3), Vector2(1, 0)],
	[JUNGLE_TENT, Vector2(-16.5, -4.3), Vector2(1, 0)], [JUNGLE_TENT, Vector2(-15.05, -4.3), Vector2(1, 0)],
	# The field hospital south of it.
	[MEDICAL_TENT, Vector2(-19.4, 6.0), Vector2(1, 0)], [MEDICAL_TENT, Vector2(-17.4, 6.0), Vector2(1, 0)],
	[MEDICAL_TENT, Vector2(-15.4, 6.0), Vector2(1, 0)],
	[MEDICAL_TENT, Vector2(-21.4, 6.0), Vector2(1, 0)],
]
## Catalog vehicles: [id, place, the way the nose looks].
const RESCUE := [
	[FIRE_TRUCK, Vector2(-16.7, -0.55), Vector2(1, 0.32)], [FIRE_TRUCK, Vector2(-19.3, 1.0), Vector2(1, 0)],
	[FIRE_TRUCK, Vector2(-22.9, -1.0), Vector2(1, 0)], [FIRE_TRUCK, Vector2(-25.4, 0.9), Vector2(1, 0)],
	[AMBULANCE, Vector2(-19.3, 2.6), Vector2(0, -1)], [AMBULANCE, Vector2(-18.4, 2.6), Vector2(0, -1)],
	[AMBULANCE, Vector2(-17.5, 2.6), Vector2(0, -1)], [AMBULANCE, Vector2(-15.7, 1.05), Vector2(-1, -0.12)],
	[AMBULANCE, Vector2(-20.2, 2.6), Vector2(0, -1)],
	[AMBULANCE, Vector2(-23.2, 0.95), Vector2(1, 0)],
]
## Beacons of the vehicles, in the metres of their model: [left lamp, right lamp].
const BEACONS := {
	FIRE_TRUCK: [Vector3(-0.8, 3.1, -4.1), Vector3(0.8, 3.1, -4.1)],
	AMBULANCE: [Vector3(-0.9, 2.65, -1.0), Vector3(0.9, 2.65, 2.9)],
}
const BEACON_SIZE := 0.75
const FLARE_SIZE := 0.5
const GLOW_RED := Color(1.0, 0.07, 0.03)
## Seconds between two flashes.
const FLASH := 0.42

var _flash: Array[Node3D] = []
var _time := 0.0


## Overrides MapExtras.build: only the blockade.
func build(lib: ModelLibrary, data: CityData) -> void:
	if data.bridge.x < 0:
		return
	var head := Vector2(data.bridge.x, data.bridge.y + 0.5)
	var n := 0
	for m in ARMY:
		var id := _pack_model(lib, m[0][0], m[0][1])
		if id < 0:
			continue
		var tent: bool = m[0] == JUNGLE_TENT or m[0] == MEDICAL_TENT
		# The vehicles of the packs have their nose at -Z.
		var way: Vector2 = m[2] if tent else -m[2]
		_put(lib.meshes[id], head + m[1], way.normalized(), BlockadeMeshes.road_lift(m[1].y), 1.0, m[0][2], "%s.glb: %s" % [m[0][0], m[0][1]], n)
		n += 1
	for i in 2:
		var group := Node3D.new()
		group.name = "Beacons_%d" % i
		_flash.append(group)
	var red := _glow(lib, "lamp_glow_red", GLOW_RED)
	var blue := _glow(lib, "lamp_glow_blue", NightWindows.LAMP_GLOW_BLUE)
	for v in RESCUE:
		var made := _vehicle(lib, v[0], head + v[1], (v[2] as Vector2).normalized(), "", BlockadeMeshes.road_lift(v[1].y), n)
		if made == 0:
			continue
		n += made
		var mi := get_child(get_child_count() - 1) as MeshInstance3D
		for i in 2:
			_lamp(_flash[i], red if i == 0 or v[0] == FIRE_TRUCK else blue, mi.transform * (BEACONS[v[0]][i] as Vector3), BEACON_SIZE)
	for c in get_children():
		var pick: Dictionary = c.get_meta("pick")
		pick["uid"] = "GB-%02d" % (int(pick["number"]) + 1)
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
		_lamp(self, red, origin + Vector3(f[0], 0.05 + BlockadeMeshes.road_lift(f[1]), f[1]), FLARE_SIZE)
	for group in _flash:
		add_child(group)
	_flash[1].visible = false
	print("[Blockade] %d vehicles and tents at the Golden Gate" % n)


func _process(delta: float) -> void:
	if _flash.is_empty():
		return
	_time += delta
	var first := fmod(_time, FLASH * 2.0) < FLASH
	if _flash[0].visible != first:
		_flash[0].visible = first
		_flash[1].visible = not first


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


func _lamp(parent: Node3D, glow: Mesh, at: Vector3, size: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = glow
	mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
