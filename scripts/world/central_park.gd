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
	var paint := ParkMeshes.paint()
	for part: String in PARTS:
		var mesh := lib.load_node(PACK, part)
		if mesh == null:
			push_warning("[Park] could not load " + part)
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Park_" + part
		mi.mesh = ParkMeshes.one_surface(mesh, paint)
		mi.position = Vector3(park.position.x + SIZE.x * 0.5, 0.0, park.position.y + SIZE.y * 0.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part == GROUND:
			mi.set_meta("pick", {"uid": "CP-00", "number": 0, "title": "Central Park", "kind": "CENTRAL_PARK",
					"model": "central_park.glb", "category": "Central park", "note": "lawns, lake, trees and benches",
					"front": Vector3.BACK})
		add_child(mi)
	print("[Park] central park: %d parts placed" % get_child_count())
