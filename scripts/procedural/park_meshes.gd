class_name ParkMeshes
extends RefCounted
## Small details of the ground: the planks and lamps of the boardwalk of the red district, and the
## rocks and dry tufts that blend the desert into the meadows. Each one is centred on its cell.
## Also loads the small parks of the commercial zone (tools/make_city_parks.py and
## tools/make_own_parks.py), under their names.

const CITY_PARKS := "res://FREEMODELS/curated/city_parks.glb"
const OWN_PARKS := "res://FREEMODELS/curated/own_parks.glb"

const DARK_WOOD := Color("6e4a2e")


static func build_all(lib: ModelLibrary) -> void:
	lib.add_named("plank", plank())
	lib.add_named("boardwalk_lamp", boardwalk_lamp())
	lib.add_named("rock", rock())
	lib.add_named("dry_tuft", dry_tuft())
	var colors := paint()
	for park: String in CommercialFill.models():
		_add_park(lib, CITY_PARKS, park, colors)
	for park: String in CommercialFill.OWN_PARKS.values():
		_add_park(lib, OWN_PARKS, park, colors)


static func _add_park(lib: ModelLibrary, path: String, park: String, colors: Material) -> void:
	var mesh := lib.load_node(path, park)
	if mesh == null:
		push_warning("[Parks] could not load " + park)
		return
	lib.add_named(park, one_surface(mesh, colors))


## The material of the parks: the colours are on the vertices (one_surface).
static func paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	return m


## The mesh with the plain colours of its materials painted on its vertices: one surface, so one
## draw call instead of some thirty.
static func one_surface(mesh: Mesh, material: Material) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		var part := PackedColorArray()
		if arrays[Mesh.ARRAY_INDEX] != null:
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var v2 := PackedVector3Array()
			var n2 := PackedVector3Array()
			v2.resize(index.size())
			n2.resize(index.size())
			for i in index.size():
				v2[i] = v[index[i]]
				n2[i] = n[index[i]]
			v = v2
			n = n2
		part.resize(v.size())
		part.fill(mat.albedo_color if mat != null else Color.WHITE)
		verts.append_array(v)
		normals.append_array(n)
		colors.append_array(part)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	made.surface_set_material(0, material)
	return made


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
