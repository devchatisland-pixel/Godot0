class_name ParkMeshes
extends RefCounted
## Small details of the ground: the planks and lamps of the boardwalk of the red district, and the
## rocks and dry tufts that blend the desert into the meadows. Each one is centred on its cell.
## Also loads the small parks of the commercial zone (tools/make_city_parks.py), under their names.

const CITY_PARKS := "res://FREEMODELS/curated/city_parks.glb"

const DARK_WOOD := Color("6e4a2e")


static func build_all(lib: ModelLibrary) -> void:
	lib.add_named("plank", plank())
	lib.add_named("boardwalk_lamp", boardwalk_lamp())
	lib.add_named("rock", rock())
	lib.add_named("dry_tuft", dry_tuft())
	for park: String in CommercialFill.models():
		var mesh := lib.load_node(CITY_PARKS, park)
		if mesh == null:
			push_warning("[Parks] could not load " + park)
			continue
		lib.add_named(park, mesh)


## A small park from far away: its lawn, flat on the ground whatever stands on it.
static func place_far(xform: Transform3D, box: AABB, color: Color, batch: InstanceBatch) -> void:
	var at := Vector3(box.get_center().x, 0.0, box.get_center().z)
	batch.add_box(xform * Transform3D(Basis.from_scale(Vector3(box.size.x, 0.05, box.size.z)), at), color)


## One wooden plank tile (a whole cell), laid just above the sand.
static func plank() -> ArrayMesh:
	var k := MeshKit.new()
	k.box(Vector3(-0.5, 0, -0.5), Vector3(1.0, 0.05, 1.0), Color("b58a5a"))
	for i in 4:
		k.box(Vector3(-0.5, 0.051, -0.5 + 0.25 * i), Vector3(1.0, 0.004, 0.02), DARK_WOOD)
	return k.commit()


## A post with a glowing bulb (lit at night).
static func boardwalk_lamp() -> ArrayMesh:
	var k := MeshKit.new()
	k.box(Vector3(-0.02, 0, -0.02), Vector3(0.04, 0.55, 0.04), Color("3d3f4a"))
	k.glow(true)
	k.block(Vector3(0, 0.6, 0), Vector3(0.12, 0.1, 0.12), Color.WHITE)
	k.glow(false)
	return k.commit()


static func rock() -> ArrayMesh:
	var k := MeshKit.new()
	k.cylinder(Vector3(0, 0, 0), 0.14, 0.07, 0.11, 5, Color("9b8f7a"), Color("b3a78f"))
	k.cylinder(Vector3(0.12, 0, 0.05), 0.08, 0.04, 0.07, 5, Color("8a7f6c"), Color("a39880"))
	return k.commit()


static func dry_tuft() -> ArrayMesh:
	var k := MeshKit.new()
	var colors := [Color("bfae5a"), Color("d4c47a"), Color("a89a4a")]
	for i in 6:
		var a := TAU * i / 6.0
		var h := 0.16 + 0.05 * float(i % 3)
		k.cylinder(Vector3(cos(a) * 0.05, 0, sin(a) * 0.05), 0.03, 0.0, h, 4, colors[i % 3])
	return k.commit()
