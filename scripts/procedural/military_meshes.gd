class_name MilitaryMeshes
extends RefCounted
## The military models of the desert: registers the bunker (BunkerMeshes) and the secret base
## (SecretBaseMeshes), and builds the extra runway of the airport.

const LINE := Color("f4f4f4")


static func build_all(lib: ModelLibrary) -> void:
	lib.add_named("bunker", BunkerMeshes.bunker())
	lib.add_named("airbase", SecretBaseMeshes.secret_base())
	lib.add_named("runway_ext", runway_extension())


## Where the jets of the airbase stand in its own space: position and yaw (the F-111 model
## has its nose towards -Z): one only, on the apron before the shelters (the others were taken away to
## make the airbase lighter).
const JET_SPOTS := [
	[Vector3(0.45, 0.02, 2.1), 0.0],
]


## Extra runway of the airport, in the space of the airport model (centred, 18 x 32 units):
## the landing track lies on its west side from z = -6.6 to 16; this goes on to both ends.
static func runway_extension() -> ArrayMesh:
	var k := MeshKit.new()
	var asphalt := Color("4c4f5e")
	var x0 := -9.09
	var w := 6.88
	k.box(Vector3(x0, 0.0, -16.0), Vector3(w, 0.06, 9.37), asphalt)
	k.box(Vector3(x0, 0.0, 16.0), Vector3(w, 0.06, 2.5), asphalt)
	var z := -15.0
	while z < -7.6:
		k.box(Vector3(x0 + w * 0.5 - 0.1, 0.061, z), Vector3(0.2, 0.004, 0.9), LINE)
		z += 1.8
	z = 16.6
	while z < 18.0:
		k.box(Vector3(x0 + w * 0.5 - 0.1, 0.061, z), Vector3(0.2, 0.004, 0.9), LINE)
		z += 1.8
	return k.commit()
