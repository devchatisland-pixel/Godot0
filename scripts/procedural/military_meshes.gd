class_name MilitaryMeshes
extends RefCounted
## The military corner of the desert: a half-buried bunker (the secret base itself is in
## SecretBaseMeshes) and the extra runway of the airport. Centred on their lot, base
## at y = 0, front towards +Z.

const SAND := Color("d9b06a")
const CONCRETE := Color("b9b4aa")
const DARK := Color("4a4d55")
const LINE := Color("f4f4f4")
const KHAKI := Color("7d7a4f")


static func build_all(lib: ModelLibrary) -> void:
	lib.add_named("bunker", bunker())
	lib.add_named("airbase", SecretBaseMeshes.secret_base())
	lib.add_named("runway_ext", runway_extension())


# --- Bunker (3x3): sand berm, concrete front with a steel door, sandbags ------------------
static func bunker() -> ArrayMesh:
	var k := MeshKit.new()
	# Berm: stepped sand mound covering the bunker.
	for i in 4:
		var s := 2.5 - i * 0.45
		k.box(Vector3(-s * 0.5, i * 0.14, -1.25 + i * 0.12), Vector3(s, 0.14, s * 0.85), SAND.darkened(i * 0.04))
	# Concrete entrance block and the door.
	k.box(Vector3(-0.6, 0, 0.55), Vector3(1.2, 0.5, 0.35), CONCRETE, Color("a19c92"))
	k.box(Vector3(-0.22, 0, 0.9), Vector3(0.44, 0.34, 0.01), DARK)
	k.box(Vector3(-0.55, 0.35, 0.9), Vector3(1.1, 0.04, 0.02), Color("d8c04a"))
	# Sandbag walls on both sides of the entrance.
	for side in [-1.0, 1.0]:
		for i in 3:
			k.block(Vector3(side * (0.8 + i * 0.18), 0, 1.0 - i * 0.05), Vector3(0.18, 0.12, 0.12), KHAKI)
			k.block(Vector3(side * (0.8 + i * 0.18), 0.12, 1.0 - i * 0.05), Vector3(0.16, 0.1, 0.11), KHAKI.darkened(0.1))
	# Air vents and a radio mast on top.
	k.block(Vector3(-0.3, 0.56, -0.5), Vector3(0.14, 0.18, 0.14), CONCRETE)
	k.block(Vector3(0.3, 0.56, -0.6), Vector3(0.14, 0.14, 0.14), CONCRETE)
	k.block(Vector3(0.0, 0.56, -0.2), Vector3(0.03, 1.1, 0.03), DARK)
	k.glow(true)
	k.block(Vector3(0, 0.38, 0.92), Vector3(0.1, 0.06, 0.04), Color("ff6644"))
	k.block(Vector3(0, 1.66, -0.2), Vector3(0.06, 0.06, 0.06), Color("ff6644"))
	k.glow(false)
	return k.commit()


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
