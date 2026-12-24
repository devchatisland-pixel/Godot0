class_name CentralPark
extends Node3D
## The central park: lawns, winding paths, a natural lake, trees, shrubs and benches, made as one
## landscape for its 30 x 24 cells (tools/make_central_park.py). Nothing in it moves, and there is
## no attraction: it is meant to stay quiet. Drawn at all zooms, one draw call per part.

const PACK := "res://FREEMODELS/curated/central_park.glb"
const SIZE := Vector2i(30, 24)
## The parts of the pack. Only the ground is clickable: the box round all the trees would catch the
## clicks meant for the buildings behind the park.
const GROUND := "ground"
const PARTS := [GROUND, "trees"]


func build(data: CityData, lib: ModelLibrary) -> void:
	var park := data.central_park
	if park.size.x <= 0:
		return
	if park.size != SIZE:
		push_warning("[Park] the central park is %s cells, its model %s" % [park.size, SIZE])
		return
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 1.0
	for part: String in PARTS:
		var mesh := lib.load_node(PACK, part)
		if mesh == null:
			push_warning("[Park] could not load " + part)
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Park_" + part
		mi.mesh = one_surface(mesh, paint)
		mi.position = Vector3(park.position.x + SIZE.x * 0.5, 0.0, park.position.y + SIZE.y * 0.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part == GROUND:
			mi.set_meta("pick", {"uid": "CP-00", "number": 0, "title": "Central Park", "kind": "CENTRAL_PARK",
					"model": "central_park.glb", "category": "Central park", "note": "lawns, lake, trees and benches",
					"front": Vector3.BACK})
		add_child(mi)
	print("[Park] central park: %d parts placed" % get_child_count())


## The mesh with the plain colours of its materials painted on its vertices: one surface, so one
## draw call instead of some thirty.
static func one_surface(mesh: Mesh, paint: Material) -> ArrayMesh:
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
	made.surface_set_material(0, paint)
	return made
