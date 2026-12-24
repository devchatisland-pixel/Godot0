class_name DriveInMeshes
extends RefCounted
## The drive-in cinema on its lot of 11 x 10 cells: the model of tools/make_drive_in.py (screen,
## curved rows, snack bar, ticket gate, road sign) with the film on its screen and its lights for
## the night. The real cars in the bays are parked by MapExtras (`car_spots`, `car_heading`).

const MODEL := "res://FREEMODELS/curated/drive_in.glb"
const NODE := "drive_in"
const FILM := preload("res://textures/drive_in_film.png")

## The lot, centred on the origin (units = cells), the screen at -Z.
const LOT := AABB(Vector3(-5.5, 0, -5), Vector3(11, 4.4, 10))
## The film: x from, x to, y from, y to, z (FILM of tools/make_drive_in.py).
const FILM_X := Vector2(-2.75, 2.75)
const FILM_Y := Vector2(0.92, 3.32)
const FILM_Z := -4.39

## The field, as in tools/make_drive_in.py: rows on arcs round (0, FOCUS_Z).
const FOCUS_Z := -7.5
const ROWS: Array[float] = [5.45, 6.85, 8.25, 9.65]
const ROW_HALF := 24.0
const BAY := 0.47
const GAP: Array[float] = [0.0, 0.0, 1.95, 1.95]
## Height of the ground of the bays.
const CAR_LIFT := 0.04
## Bays left empty, as [row, bay from the left].
const EMPTY_BAYS: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(0, 6), Vector2i(1, 3), Vector2i(1, 4), Vector2i(1, 9),
	Vector2i(2, 1), Vector2i(2, 5), Vector2i(3, 0), Vector2i(3, 2), Vector2i(3, 3),
	Vector2i(3, 6), Vector2i(3, 8), Vector2i(3, 9),
]

## Material of the model -> its light, and how strong it is at night.
const NIGHT := {
	"window": [Color(1.0, 0.8, 0.5), 0.75],
	"window_cool": [Color(1.0, 0.8, 0.5), 0.75],
	"letters": [Color(1.0, 0.9, 0.7), 0.9],
}


static func build(lib: ModelLibrary) -> ArrayMesh:
	var out := ArrayMesh.new()
	var model := lib.load_node(MODEL, NODE)
	if model == null:
		push_warning("[DriveIn] could not load " + MODEL)
	else:
		for s in model.get_surface_count():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, model.surface_get_arrays(s))
			var mat := model.surface_get_material(s)
			if mat is BaseMaterial3D and NIGHT.has(mat.resource_name):
				var light: Array = NIGHT[mat.resource_name]
				mat = mat.duplicate()
				mat.emission_enabled = true
				mat.emission = light[0]
				SignAtlas.register_night(mat, 0.0, light[1])
			out.surface_set_material(out.get_surface_count() - 1, mat)
	_add_film(out)
	# The whole lot, so that the placer centres the model on it whatever sticks out.
	out.custom_aabb = LOT
	return out


static func _add_film(out: ArrayMesh) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_normal(Vector3.BACK)
		st.set_uv(c)
		st.add_vertex(Vector3(lerpf(FILM_X.x, FILM_X.y, c.x), lerpf(FILM_Y.y, FILM_Y.x, c.y), FILM_Z))
	var m := StandardMaterial3D.new()
	m.albedo_texture = FILM
	m.emission_enabled = true
	m.emission_texture = FILM
	m.emission = Color.BLACK   # added to the map: the film glows in its own colours
	m.roughness = 0.9
	SignAtlas.register_night(m, 0.2, 1.0)
	st.set_material(m)
	st.commit(out)


## Middle of every bay with a car, from the middle of the lot, row by row from the screen.
static func car_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for row in ROWS.size():
		var gap := rad_to_deg(asin(GAP[row] / ROWS[row]))
		var spans := [[-ROW_HALF, ROW_HALF]] if gap == 0.0 else [[-ROW_HALF, -gap], [gap, ROW_HALF]]
		var step := rad_to_deg(BAY / ROWS[row])
		var bay := 0
		for span: Array in spans:
			var n := int((span[1] - span[0]) / step + 0.000001)
			for i in n:
				if not EMPTY_BAYS.has(Vector2i(row, bay)):
					var a := deg_to_rad((span[0] + span[1]) * 0.5 + (i + 0.5 - n * 0.5) * step)
					out.append(Vector2(sin(a), cos(a)) * ROWS[row] + Vector2(0, FOCUS_Z))
				bay += 1
	return out


## Where the nose of the car in a bay looks: at the middle of the arcs, behind the screen.
static func car_heading(spot: Vector2) -> Vector2:
	return (Vector2(0, FOCUS_Z) - spot).normalized()


## The lot from far away: the field, the screen and the snack bar as plain boxes.
static func place_far(xform: Transform3D, batch: InstanceBatch) -> void:
	for b: Array in [
		[Vector3(0, 0, -0.1), Vector3(8.6, 0.04, 7.2), Color("6a6e84")],
		[Vector3(0, 0, -4.5), Vector3(5.8, 3.5, 0.25), Color("e6e4e6")],
		[Vector3(0, 0, 1.0), Vector3(2.7, 0.6, 1.4), Color("d8443c")],
	]:
		batch.add_box(xform * Transform3D(Basis.from_scale(b[1]), b[0]), b[2])
