class_name FloraMeshes
extends RefCounted
## The trees of the nature zone and the palms of its beaches (tools/make_nature_trees.py), one
## surface each, and the lighter version of each for the zoomed out view.

const PACK := "res://FREEMODELS/curated/nature_trees.glb"
## CityData.flora holds 1 + the index in this list.
const NAMES: Array[String] = ["oak", "elm", "birch", "pine", "bush", "palm_a", "palm_b", "palm_c"]
const OAK := 1
const ELM := 2
const BIRCH := 3
const PINE := 4
const BUSH := 5
const PALM := 6 # the first of the three


static func build_all(lib: ModelLibrary) -> void:
	var colors := ParkMeshes.paint()
	for plant in NAMES:
		for node: String in [plant, plant + "_far"]:
			var mesh := lib.load_node(PACK, node)
			if mesh == null:
				push_warning("[Forest] could not load " + node)
				continue
			lib.add_named("flora_" + node, ParkMeshes.one_surface(mesh, colors))
