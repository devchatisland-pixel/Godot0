class_name ClubSigns
extends RefCounted
## The neon of the lighthouse club (MapPlacements), as a mesh in the frame of its model, so that
## BuildingExtras draws it with the transform of the building: the glowing part of the "Light House
## Club" sign, in its frame on the east wall (lighthouse_club_neon.glb).

const MODEL := "lighthouse_club.glb: lighthouse_club"
const NEON_FILE := "res://FREEMODELS/curated/lighthouse_club_neon.glb"
const NEON_NODE := "lighthouse_club_neon"
const PARTS := ["club_sign_neon"]

const NIGHT := 1.6
const GLASS := Color(0.7, 0.85, 0.95, 0.12)


static func build(lib: ModelLibrary) -> void:
	var sign_mesh := lib.load_node(NEON_FILE, NEON_NODE)
	if sign_mesh == null:
		push_warning("[Club] could not load " + NEON_FILE)
		return
	_light(sign_mesh)
	lib.add_named(PARTS[0], sign_mesh)


## The tubes glow through the light maps of the file; the pane before them is clear glass.
static func _light(mesh: Mesh) -> void:
	for s in mesh.get_surface_count():
		var m := (mesh.surface_get_material(s) as BaseMaterial3D).duplicate() as BaseMaterial3D
		if m.emission_texture != null:
			m.emission_enabled = true
			m.emission = Color.BLACK # the importer leaves it white: added to the map, all would be white
			m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			SignAtlas.register_night(m, NightWindows.NEON_DAY, NIGHT)
		else:
			m.albedo_texture = null
			m.albedo_color = GLASS
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh.surface_set_material(s, m)
