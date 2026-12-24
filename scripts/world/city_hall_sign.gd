class_name CityHallSign
extends RefCounted
## The words CITY HALL of the city hall model, glowing red at night: a copy of the faces of the
## eight letters, drawn just in front of them by BuildingExtras with the transform of the building.
## By day it has the colour of the letters, so the building looks as it did.

const PART := "city_hall_letters"
## The box of the model (its own units) that holds the letters and nothing else.
const LETTERS := AABB(Vector3(-0.3, 0.81, 0.46), Vector3(0.62, 0.105, 0.015))
## The copy stands this far in front of the letters.
const PROUD := 0.002
const DAY_COLOR := Color(0.55, 0.13, 0.11)
const LIGHT := Color(1.0, 0.05, 0.03)
const NIGHT := 1.8


static func build(lib: ModelLibrary) -> void:
	var ids := lib.ids(ModelCatalog.Cat.CITY_HALL_MAIN)
	if ids.is_empty():
		return
	var faces := lib.meshes[ids[0]].get_faces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var found := 0
	for f in range(0, faces.size() - 2, 3):
		if LETTERS.has_point(faces[f]) and LETTERS.has_point(faces[f + 1]) and LETTERS.has_point(faces[f + 2]):
			for k in 3:
				st.add_vertex(faces[f + k] + Vector3(0, 0, PROUD))
			found += 1
	if found == 0:
		push_warning("[CityHall] no letters found on the model")
		return
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = DAY_COLOR
	m.emission_enabled = true
	m.emission = LIGHT
	SignAtlas.register_night(m, 0.0, NIGHT)
	st.set_material(m)
	lib.add_named(PART, st.commit())
