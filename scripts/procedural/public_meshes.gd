class_name PublicMeshes
extends RefCounted
## Public buildings modelled in the Kenney style: the two museums and the
## post office (the cemetery is in CemeteryMeshes). Centred on their lot, base
## at y = 0, front towards +Z, long buildings modelled along X. The building
## placer scales them to fill their lot. Windows and lamps glow at night.

const STONE := Color("e6dcc6")
const WHITE := Color("f4f2f8")
const ROOF := Color("8d8aa3")
const WINDOW := Color("3d4566")
const DOME := Color("6f9c9a")
const PAVING := Color("d8d3c4")
const GRASS := Color("74b85a")
const DARK := Color("4a4d63")
const GOLD := Color("e8b33a")
const BRICK := Color("b5654a")
const BLUE := Color("2f5fb3")


static func build_all(lib: ModelLibrary) -> void:
	lib.add_named("museum_art", museum_art())
	lib.add_named("museum_history", museum_history())
	lib.add_named("post_office", post_office())
	lib.add_named("cemetery", CemeteryMeshes.cemetery())
	lib.add_named("golden_arches", golden_arches())
	lib.add_named("grave", grave())
	lib.add_named("cross_light", cross_light())
	lib.add_named("beacon_green", cross_light(Color("2aff7a")))
	lib.add_named("beacon_ball", beacon_ball())
	lib.add_named("beacon_ball_green", beacon_ball(Color("2aff7a")))


# --- Art museum (7x5): wide temple front, two wings, glass pyramid --------------------
static func museum_art() -> ArrayMesh:
	var k := MeshKit.new()
	k.box(Vector3(-3.3, 0, -2.3), Vector3(6.6, 0.03, 4.6), PAVING)
	# Two wings and the central hall.
	for x in [-3.0, 1.2]:
		var wing := Vector3(x, 0.03, -1.9)
		k.box(wing, Vector3(1.8, 1.0, 2.6), STONE, ROOF)
		k.windows(wing, Vector3(1.8, 1.0, 2.6), 2, 4, WINDOW)
	var hall := Vector3(-1.3, 0.03, -2.0)
	k.box(hall, Vector3(2.6, 1.35, 2.9), STONE, ROOF)
	k.windows(hall, Vector3(2.6, 1.35, 2.9), 2, 5, WINDOW)
	# Wide stairs, ten columns and the pediment with its sign.
	for i in 4:
		k.box(Vector3(-1.6 + i * 0.05, 0.03 + i * 0.06, 0.9 + 0.65 - i * 0.12),
				Vector3(3.2 - i * 0.1, 0.06, 0.6), STONE)
	for i in 10:
		k.block(Vector3(-1.45 + i * 0.322, 0.27, 1.25), Vector3(0.12, 1.0, 0.12), WHITE)
	k.box(Vector3(-1.6, 1.27, 0.88), Vector3(3.2, 0.14, 0.5), WHITE)
	k.gable(Vector3(-1.6, 1.41, 0.88), Vector3(3.2, 0.42, 0.5), WHITE, STONE)
	k.front_sign(0.0, 1.29, 1.385, 1.5, "sign_museum")
	# Glass pyramid in the courtyard behind (lit at night).
	k.box(Vector3(-0.55, 1.38, -1.5), Vector3(1.1, 0.03, 1.1), PAVING)
	k.glow(true)
	k.cylinder(Vector3(0, 1.41, -0.95), 0.62, 0.0, 0.7, 4, Color("bcd8ef"))
	k.glow(false)
	# Banners and lanterns along the front.
	for x in [-2.6, -2.0, 1.6, 2.2]:
		k.box(Vector3(x, 0.4, 0.71), Vector3(0.22, 0.45, 0.01), Color("c0392b"))
	k.glow(true)
	for x in [-1.8, 1.8]:
		k.block(Vector3(x, 0.03, 1.9), Vector3(0.06, 0.45, 0.06), WHITE)
	k.glow(false)
	return k.commit()


# --- History museum (4x4): stairs, colonnade, pediment and a dome ----------------------------
static func museum_history() -> ArrayMesh:
	var k := MeshKit.new()
	k.box(Vector3(-1.45, 0, -1.45), Vector3(2.9, 0.03, 2.9), PAVING)
	for i in 3:
		k.box(Vector3(-0.8 + i * 0.05, 0.03 + i * 0.05, 0.7 - i * 0.08), Vector3(1.6 - i * 0.1, 0.05, 0.35), STONE)
	var body := Vector3(-1.2, 0.03, -1.1)
	var body_size := Vector3(2.4, 0.9, 1.65)
	k.box(body, body_size, STONE, ROOF)
	k.windows(body, body_size, 2, 7, WINDOW)
	for i in 6:
		k.block(Vector3(-0.62 + i * 0.25, 0.18, 0.72), Vector3(0.08, 0.7, 0.08), WHITE)
	k.box(Vector3(-0.75, 0.88, 0.55), Vector3(1.5, 0.08, 0.3), WHITE)
	k.gable(Vector3(-0.75, 0.96, 0.55), Vector3(1.5, 0.25, 0.3), WHITE, STONE)
	k.front_sign(0.0, 0.89, 0.855, 0.62, "sign_museum")
	var top := Vector3(0, 0.93, -0.3)
	k.cylinder(top, 0.5, 0.5, 0.35, 16, WHITE)
	for i in 4:
		var r := 0.48 * cos(i * 0.38)
		var r2 := 0.48 * cos((i + 1) * 0.38)
		k.cylinder(top + Vector3(0, 0.35 + i * 0.12, 0), r, r2, 0.12, 16, DOME)
	k.block(top + Vector3(0, 0.83, 0), Vector3(0.03, 0.3, 0.03), WHITE)
	k.glow(true)
	k.block(top + Vector3(0, 1.13, 0), Vector3(0.06, 0.06, 0.06), WHITE)
	k.glow(false)
	return k.commit()


# --- Post office (3x2): brick, blue band, sign, mail vans -------------------------------------
static func post_office() -> ArrayMesh:
	var k := MeshKit.new()
	k.box(Vector3(-1.45, 0, -0.95), Vector3(2.9, 0.02, 1.9), Color("5a5d6e"))
	var body := Vector3(-1.2, 0.02, -0.85)
	var size := Vector3(1.7, 0.8, 1.1)
	k.box(body, size, BRICK, ROOF)
	k.windows(body, size, 2, 5, WINDOW)
	k.box(Vector3(-1.21, 0.5, 0.25), Vector3(1.72, 0.06, 0.02), BLUE)
	k.box(Vector3(-0.6, 0.02, 0.25), Vector3(0.5, 0.35, 0.12), WHITE)
	k.front_sign(-0.35, 0.58, 0.27, 1.0, "sign_post")
	# Flag pole and mail box.
	k.block(Vector3(-1.35, 0.02, 0.75), Vector3(0.03, 1.0, 0.03), WHITE)
	k.box(Vector3(-1.335, 0.8, 0.75), Vector3(0.3, 0.18, 0.01), BLUE)
	k.block(Vector3(0.1, 0.02, 0.7), Vector3(0.12, 0.18, 0.1), BLUE)
	# Garage with three white and blue vans.
	for i in 3:
		var p := Vector3(0.85, 0.02, -0.6 + i * 0.5)
		k.block(p, Vector3(0.5, 0.2, 0.26), WHITE)
		k.block(p + Vector3(0.2, 0.05, 0), Vector3(0.1, 0.1, 0.27), BLUE)
	k.glow(true)
	k.block(Vector3(-0.35, 0.37, 0.4), Vector3(0.3, 0.03, 0.05), WHITE)
	k.glow(false)
	return k.commit()


# --- Golden arches (unit sign, in the XY plane facing +Z): two big yellow arches, glowing ----------
static func golden_arches() -> ArrayMesh:
	var k := MeshKit.new()
	k.neon(true)
	var yellow := Color("ffc61a")
	for cx in [-0.2, 0.2]:
		var segs := 9
		for i in segs:
			var a0 := PI * float(i) / segs
			var a1 := PI * float(i + 1) / segs
			var p0 := Vector3(cx + cos(a0) * 0.2, 0.18 + sin(a0) * 0.36, 0.0)
			var p1 := Vector3(cx + cos(a1) * 0.2, 0.18 + sin(a1) * 0.36, 0.0)
			var mid := (p0 + p1) * 0.5
			var len := p0.distance_to(p1) + 0.02
			k.xform = Transform3D(Basis(Vector3.BACK, atan2(p1.y - p0.y, p1.x - p0.x)), mid)
			k.box(Vector3(-len * 0.5, -0.035, -0.03), Vector3(len, 0.07, 0.06), yellow)
		for side in [-1.0, 1.0]:
			k.xform = Transform3D.IDENTITY
			k.box(Vector3(cx + side * 0.2 - 0.035, 0.0, -0.03), Vector3(0.07, 0.18, 0.06), yellow)
	k.xform = Transform3D.IDENTITY
	k.neon(false)
	return k.commit()


# --- Cross light (unit cube): the tiny red light on top of a church cross, glowing -----------------
static func cross_light(color: Color = Color("ff2a3a")) -> ArrayMesh:
	var k := MeshKit.new()
	k.neon(true)
	k.box(Vector3(-0.5, -0.5, -0.5), Vector3.ONE, color)
	k.neon(false)
	return k.commit()


# --- Beacon ball (unit diameter): the light on the tip of the radio towers, glowing --------------------
static func beacon_ball(color: Color = Color("ff2a3a")) -> ArrayMesh:
	var k := MeshKit.new()
	k.neon(true)
	k.ball(Vector3.ZERO, 0.5, color)
	k.neon(false)
	return k.commit()


# --- Pirate grave (1x1): a long mound of earth and a wooden cross lashed with rope ------------------
static func grave() -> ArrayMesh:
	var k := MeshKit.new()
	_grave_mound(k, Vector3(0, 0, 0.04), Vector3(0.23, 0.13, 0.37))
	_grave_cross(k, Vector3(0, 0, -0.2))
	return k.commit()


## Heaped earth, `half` = half width, height, half length: rings climbing from the outline to a ridge along Z.
static func _grave_mound(k: MeshKit, at: Vector3, half: Vector3) -> void:
	const SEGMENTS := 20
	const RINGS := 5
	var earth := Color("6b4f34")
	k.disc(at + Vector3(0, 0.006, 0), Vector2(half.x + 0.035, half.z + 0.035), SEGMENTS, earth.lightened(0.12))
	var rings: Array[PackedVector3Array] = []
	for r in RINGS + 1:
		var t := 1.0 - float(r) / RINGS
		var ring := PackedVector3Array()
		for i in SEGMENTS:
			var turn := TAU * i / SEGMENTS
			var uneven := float(CityTypes.hash2(i, r, 1717) % 100) / 100.0 - 0.5
			# Rounded box rather than an ellipse: the shape of a grave.
			var edge := Vector3(signf(cos(turn)) * pow(absf(cos(turn)), 0.8) * half.x, 0,
					signf(sin(turn)) * pow(absf(sin(turn)), 0.8) * half.z)
			var ridge := Vector3(0, 0, sin(turn) * half.z * 0.5)
			var point := ridge.lerp(edge * (1.0 + 0.07 * uneven), t)
			point.y = half.y * (1.0 - pow(t, 1.8)) + (0.012 * uneven if r > 0 and r < RINGS - 1 else 0.0)
			ring.append(at + point)
		rings.append(ring)
	for r in RINGS:
		for i in SEGMENTS:
			var j := (i + 1) % SEGMENTS
			var p := rings[r][i]
			var q := rings[r][j]
			var s := rings[r + 1][j]
			var t := rings[r + 1][i]
			var n := (s - p).cross(t - q).normalized()
			if n.y < 0.0:
				n = -n
			k.quad(p, q, s, t, n, earth.lightened(0.05 * float(CityTypes.hash2(i, r, 2929) % 100) / 100.0))


## Two old planks, a little crooked, the arm tied across the post with rope.
static func _grave_cross(k: MeshKit, at: Vector3) -> void:
	var wood := Color("80593a")
	var lean := Transform3D(Basis(Vector3.BACK, deg_to_rad(2.5)) * Basis(Vector3.RIGHT, deg_to_rad(-3.0)), at)
	k.xform = lean
	_plank(k, 0.66, 0.076, 0.05, wood)
	var joint := Vector3(0, 0.47, 0.044)
	# The arm: the same plank lying on its side in front of the post.
	k.xform = lean * Transform3D(Basis(Vector3.BACK, deg_to_rad(-93.5)), joint - Vector3(0.2, -0.012, 0))
	_plank(k, 0.4, 0.068, 0.04, wood.lightened(0.07))
	# Rope: three strands each way over the arm, and round the back of the post.
	var rope := Color("b89a68")
	for side in [-1.0, 1.0]:
		for i in 3:
			var strand := Transform3D(Basis(Vector3.BACK, side * PI * 0.25), joint + Vector3((i - 1) * 0.0125, 0, 0))
			k.xform = lean * strand
			k.box(Vector3(-0.004, -0.047, 0.019), Vector3(0.008, 0.094, 0.006 + 0.002 * side),
					rope.darkened(0.1 * (i % 2)))
	k.xform = lean
	for y in [0.421, 0.434, 0.509, 0.522]:
		k.box(Vector3(-0.042, y, -0.03), Vector3(0.084, 0.009, 0.06), rope.darkened(0.06))
	k.xform = Transform3D.IDENTITY


## A weathered plank standing on the origin: worn top corners, a split and lines of grain.
static func _plank(k: MeshKit, length: float, width: float, depth: float, color: Color) -> void:
	var w := width * 0.5
	var z := depth * 0.5
	k.prism(PackedVector2Array([Vector2(-w * 0.94, 0), Vector2(w * 0.94, 0), Vector2(w, length * 0.55),
			Vector2(w * 0.92, length - 0.018), Vector2(w * 0.55, length), Vector2(-w * 0.7, length - 0.006),
			Vector2(-w, length - 0.03)]), -z, z, color)
	var grain := color.darkened(0.28)
	for line in [Vector3(-0.42, 0.06, 0.5), Vector3(0.3, 0.3, 0.42), Vector3(-0.1, 0.72, 0.27)]:
		k.box(Vector3(line.x * w - 0.003, line.y * length, z), Vector3(0.006, line.z * length, 0.002), grain)
