class_name ClubSigns
extends RefCounted
## The neons of the lighthouse club (MapPlacements), as meshes in the frame of its model, so that
## BuildingExtras draws them with the transform of the building:
##   - the glowing part of the "Light House Club" sign, in its frame on the east wall
##     (lighthouse_club_neon.glb);
##   - a billboard on the roof of the house: the same sign, bigger, between two neons of
##     neon_wall.glb, on a dark board with a lit edge.

const MODEL := "lighthouse_club.glb: lighthouse_club"
const NEON_FILE := "res://FREEMODELS/curated/lighthouse_club_neon.glb"
const NEON_NODE := "lighthouse_club_neon"
const PARTS := ["club_sign_neon", "club_billboard"]

## The board: middle of its bottom edge (on the ridge of the house, west of the tower), its size.
const BOARD_AT := Vector3(-0.8, 1.2, 0.87)
const BOARD := Vector2(2.9, 1.3)
const DEPTH := 0.06
const EDGE := 0.035
const POST := 0.05
## The roof is entered by the posts this far under the board.
const POST_DOWN := 0.35
const MARGIN := 0.1
const NIGHT := 1.6
const GLASS := Color(0.7, 0.85, 0.95, 0.12)
const EDGE_LIGHT := Color(1.0, 0.15, 0.75)


static func build(lib: ModelLibrary) -> void:
	var sign_mesh := lib.load_node(NEON_FILE, NEON_NODE)
	if sign_mesh == null:
		push_warning("[Club] could not load " + NEON_FILE)
		return
	_light(sign_mesh)
	lib.add_named(PARTS[0], sign_mesh)

	var out := ArrayMesh.new()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("16181f")
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("8d939c")
	var edge := StandardMaterial3D.new()
	edge.albedo_color = EDGE_LIGHT
	edge.emission_enabled = true
	edge.emission = EDGE_LIGHT
	SignAtlas.register_night(edge, 0.3, NIGHT)
	var mid := BOARD_AT + Vector3(0, BOARD.y * 0.5, 0)
	_box(out, mid, Vector3(BOARD.x, BOARD.y, DEPTH), dark)
	for side in [-1.0, 1.0]:
		_box(out, mid + Vector3(0, side * BOARD.y * 0.5, 0), Vector3(BOARD.x + EDGE, EDGE, DEPTH + EDGE), edge)
		_box(out, mid + Vector3(side * BOARD.x * 0.5, 0, 0), Vector3(EDGE, BOARD.y + EDGE, DEPTH + EDGE), edge)
		_box(out, BOARD_AT + Vector3(side * BOARD.x * 0.35, -POST_DOWN * 0.5, 0), Vector3(POST, POST_DOWN, POST), steel)

	# The three neons side by side, as high as the board allows, the gaps between them equal.
	var neons: Array[Mesh] = []
	for name in ["neon:cocktail", "", "neon:flamingo"]:
		if name == "":
			neons.append(sign_mesh)
		elif lib.named_id(name) >= 0:
			neons.append(lib.meshes[lib.named_id(name)])
	var high := BOARD.y - 2.0 * MARGIN
	var width := 0.0
	for m in neons:
		width += m.get_aabb().size.x / m.get_aabb().size.y * high
	var gap := (BOARD.x - width) / float(neons.size() + 1)
	var x := BOARD_AT.x - BOARD.x * 0.5 + gap
	for m in neons:
		var box := m.get_aabb()
		var s := high / box.size.y
		var at := Vector3(x + box.size.x * s * 0.5, mid.y, BOARD_AT.z + DEPTH * 0.5 + 0.012)
		var foot := Vector3(box.get_center().x, box.get_center().y, box.position.z)
		_append(out, m, Transform3D(Basis.from_scale(Vector3.ONE * s), at - foot * s))
		x += box.size.x * s + gap
	lib.add_named(PARTS[1], out)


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


static func _box(out: ArrayMesh, at: Vector3, size: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	_append(out, box, Transform3D(Basis.IDENTITY, at))


static func _append(out: ArrayMesh, mesh: Mesh, xform: Transform3D) -> void:
	for s in mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.append_from(mesh, s, xform)
		st.set_material(mesh.surface_get_material(s))
		st.commit(out)
