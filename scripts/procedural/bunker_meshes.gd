class_name BunkerMeshes
extends RefCounted
## The bunker beside the secret base (3x3 lot): a rocky mound over a concrete portal with an open blast
## door, a pillbox on its flank, an observation cupola and aerials on top, tank obstacles and a
## camouflage net. Modelled 3.84 across so that it is drawn at 0.75, the scale of SecretBaseMeshes, whose
## colours and parts it shares. Base at y = 0, front towards +Z (east on the map): the camera sees the
## -X and +Z sides. The middle of the front stays free for the car parked there (MapExtras).
## Nothing here glows at night.

const HALF := 1.92
## The mound: middle (x, z), half sizes, height.
const MOUND := Vector2(0.0, -0.5)
const MOUND_R := Vector2(1.62, 1.25)
const MOUND_H := 1.15
const RINGS := 9
const SEGMENTS := 30
## The portal: front face, half width, height; half width and height of the opening.
const FRONT := 0.8
const PORTAL_W := 0.86
const PORTAL_H := 0.86
const DOOR_W := 0.44
const DOOR_H := 0.58

const SANDS: Array[Color] = [Color("d6ab68"), Color("ddb473"), Color("cfa360")]
const ROCKS: Array[Color] = [Color("a98458"), Color("b58f61"), Color("9c7950")]
const SCRUB: Array[Color] = [Color("7f8b4c"), Color("949a58")]

const Base := preload("res://scripts/procedural/secret_base_meshes.gd")


static func bunker() -> ArrayMesh:
	var k := MeshKit.new()
	_ground(k)
	_mound(k)
	_portal(k)
	_pillbox(k)
	_summit(k)
	_yard(k)
	_net(k)
	k.xform = Transform3D.IDENTITY
	return k.commit()


static func _ground(k: MeshKit) -> void:
	Base._flat(k, -HALF, -HALF, HALF, HALF, 0.007, Base.GROUND_EDGE)
	Base._flat(k, -HALF + 0.07, -HALF + 0.07, HALF - 0.07, HALF - 0.07, Base.Y_SAND, Base.GROUND)
	# Concrete driveway with its joints, worn tracks and a yellow line on both sides.
	Base._flat(k, -0.56, 0.5, 0.56, HALF, Base.Y_ROAD, Base.APRON)
	for i in 3:
		Base._flat(k, -0.56, 1.05 + i * 0.3, 0.56, 1.065 + i * 0.3, Base.Y_ROAD + 0.003, Base.JOINT)
	for side in [-1.0, 1.0]:
		Base._flat(k, side * 0.5 - 0.018, FRONT, side * 0.5 + 0.018, HALF, Base.Y_LINE, Base.YELLOW)
		Base._flat(k, side * 0.2 - 0.045, FRONT, side * 0.2 + 0.045, HALF, Base.Y_ROAD + 0.004, Base.APRON.darkened(0.12))


# --- The mound ------------------------------------------------------------------------------------
## Height of the mound at `t` (0 = middle, 1 = foot).
static func _height(t: float) -> float:
	return MOUND_H * (1.0 - pow(t, 2.3))


static func _mound_point(ring: int, seg: int) -> Vector3:
	var t := float(ring) / RINGS
	var a := TAU * float(seg % SEGMENTS) / SEGMENTS
	# Rounded rectangle rather than an ellipse, its foot and its slopes uneven.
	var c := Vector2(cos(a), sin(a))
	var r := pow(pow(absf(c.x), 2.7) + pow(absf(c.y), 2.7), -1.0 / 2.7)
	var bump := CityTypes.hashf(ring, seg % SEGMENTS, 77) - 0.5
	var foot := 1.0 - 0.1 * CityTypes.hashf(seg % SEGMENTS, 5, 41) * t
	var p := c * r * t * foot
	var y := 0.0 if ring == RINGS else _height(t) + (bump * 0.13 if ring > 2 else bump * 0.03)
	return Vector3(MOUND.x + p.x * MOUND_R.x, Base.Y_SAND * 0.5 + maxf(y, 0.03 if ring < RINGS else 0.0), MOUND.y + p.y * MOUND_R.y)


static func _mound(k: MeshKit) -> void:
	k.xform = Transform3D.IDENTITY
	for ring in RINGS:
		for seg in SEGMENTS:
			var a := _mound_point(ring, seg)
			var b := _mound_point(ring, seg + 1)
			var c := _mound_point(ring + 1, seg + 1)
			var d := _mound_point(ring + 1, seg)
			_facet(k, a, c, d, ring * 97 + seg)
			if ring > 0:
				_facet(k, a, b, c, ring * 97 + seg + 5000)


static func _facet(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, id: int) -> void:
	var mid := (a + b + c) / 3.0
	if absf(mid.x) < 0.7 and mid.z > 0.15:
		return # inside the portal
	var n := (b - a).cross(c - a).normalized()
	if n.y < 0.0:
		n = -n
	var h := CityTypes.hash2(id, 3, 19)
	# Steep faces are bare rock, the others sand.
	var steep := n.y < 0.66 + 0.1 * float(h % 3)
	k._tri(a, b, c, n, ROCKS[(h >> 3) % 3] if steep else SANDS[(h >> 3) % 3])


static func _rock(k: MeshKit, x: float, z: float, y: float, r: float, salt: int) -> void:
	var h := CityTypes.hash2(salt, 7, 23)
	k.xform = Transform3D(Basis(Vector3.UP, float(h % 60) * 0.1) * Basis.from_scale(Vector3(1.25, 0.8, 1.0)), Vector3(x, y, z))
	k.ball(Vector3.ZERO, r, ROCKS[h % 3], 3, 6)


static func _scrub(k: MeshKit, x: float, z: float, y: float, s: float) -> void:
	for i in 5:
		var a := TAU * i / 5.0 + x * 7.0
		k.xform = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.5), Vector3(x, y, z))
		k.cylinder(Vector3.ZERO, 0.03 * s, 0.0, 0.16 * s, 4, SCRUB[i % 2])


# --- The portal: concrete front, blast door, wing walls ------------------------------------------------
static func _portal(k: MeshKit) -> void:
	k.xform = Transform3D.IDENTITY
	var y := Base.Y_ROAD
	var concrete: Color = Base.CONCRETE
	var dark: Color = Base.CONCRETE_DARK
	for side in [-1.0, 1.0]:
		k.box(Vector3(-PORTAL_W if side < 0.0 else DOOR_W, 0, -0.2), Vector3(PORTAL_W - DOOR_W, PORTAL_H, FRONT + 0.2), concrete, SANDS[0])
		# Sloped buttress.
		k.xform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(side * 0.76, 0, FRONT))
		k.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.07, 0.72), Vector2(0, 0.72)]), -0.07, 0.07, concrete)
		k.xform = Transform3D.IDENTITY
	k.box(Vector3(-DOOR_W, y + DOOR_H, -0.2), Vector3(DOOR_W * 2, PORTAL_H - DOOR_H - y, FRONT + 0.2), concrete, SANDS[0])
	# Heavy cornice.
	k.box(Vector3(-PORTAL_W - 0.05, PORTAL_H, FRONT - 0.16), Vector3(PORTAL_W * 2 + 0.1, 0.08, 0.24), dark, Color("d7d0c2"))
	# Tunnel: dark end wall, lighter ribs, and its floor line.
	k.box(Vector3(-DOOR_W, y, 0.3), Vector3(DOOR_W * 2, DOOR_H, 0.02), Color("23262d"))
	for z in [0.42, 0.6]:
		for side in [-1.0, 1.0]:
			k.box(Vector3(side * (DOOR_W - 0.02) - 0.02, y, z), Vector3(0.04, DOOR_H, 0.05), Color("6e6a63"))
		k.box(Vector3(-DOOR_W, y + DOOR_H - 0.04, z), Vector3(DOOR_W * 2, 0.04, 0.05), Color("6e6a63"))
	k.box(Vector3(-DOOR_W, y, 0.3), Vector3(DOOR_W * 2, 0.004, FRONT - 0.3), Color("5a5d64"))
	# Hazard stripes round the opening.
	for side in [-1.0, 1.0]:
		for i in 8:
			k.box(Vector3(side * (DOOR_W + 0.035) - 0.035, y + i * 0.0725, FRONT), Vector3(0.07, 0.0725, 0.012),
					Base.YELLOW if i % 2 == 0 else Base.DARK)
	for i in 14:
		k.box(Vector3(-DOOR_W - 0.07 + i * (DOOR_W * 2 + 0.14) / 14.0, y + DOOR_H, FRONT),
				Vector3((DOOR_W * 2 + 0.14) / 14.0, 0.06, 0.012), Base.YELLOW if i % 2 == 1 else Base.DARK)
	# Number plate, warning lamp (off) and camera over the door.
	k.box(Vector3(-0.2, 0.69, FRONT), Vector3(0.4, 0.145, 0.012), Base.DARK)
	k.xform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.762, FRONT + 0.012))
	Base._number(k, [5, 1], 0.105, Base.WHITE)
	k.xform = Transform3D.IDENTITY
	k.block(Vector3(0.36, 0.71, FRONT + 0.03), Vector3(0.07, 0.07, 0.06), Color("8f3a34"))
	k.box(Vector3(-0.42, 0.74, FRONT), Vector3(0.05, 0.05, 0.13), Base.WHITE)
	# Sand heaped on the roof, from the mound down to the cornice.
	for i in 6:
		var h := CityTypes.hash2(i, 2, 57)
		var x0 := -PORTAL_W + 0.02 + i * (PORTAL_W * 2 - 0.04) / 6.0
		var x1 := x0 + (PORTAL_W * 2 - 0.04) / 6.0
		var y0 := PORTAL_H + 0.1 + 0.05 * float(CityTypes.hash2(i, 9, 58) % 4)
		var y1 := PORTAL_H + 0.1 + 0.05 * float(CityTypes.hash2(i + 1, 9, 58) % 4)
		var a := Vector3(x0, y0, -0.1)
		var b := Vector3(x1, y1, -0.1)
		var c := Vector3(x1, PORTAL_H + 0.004, 0.42 + 0.06 * float(CityTypes.hash2(i + 1, 4, 59) % 4))
		var d := Vector3(x0, PORTAL_H + 0.004, 0.42 + 0.06 * float(CityTypes.hash2(i, 4, 59) % 4))
		k._tri(a, b, c, (c - a).cross(b - a).normalized().abs(), SANDS[h % 3])
		k._tri(a, c, d, (d - a).cross(c - a).normalized().abs(), SANDS[(h >> 4) % 3])
	for q in [[-0.55, 0.42, 0.07], [0.3, 0.5, 0.05], [0.62, 0.3, 0.09]]:
		_rock(k, q[0], q[1], PORTAL_H + 0.03, q[2], int(q[0] * 90.0))
	k.xform = Transform3D.IDENTITY
	_blast_door(k)
	# Wing walls holding back the sand, falling away on both sides.
	for side in [-1.0, 1.0]:
		var turn := -0.42 if side > 0.0 else PI + 0.42
		k.xform = Transform3D(Basis(Vector3.UP, turn), Vector3(side * (PORTAL_W - 0.05), 0, FRONT - 0.06))
		var outline := PackedVector2Array([Vector2(0, 0), Vector2(0.95, 0), Vector2(0.95, 0.16), Vector2(0, 0.72)])
		k.prism(outline, -0.055, 0.055, concrete)
		var slope := Vector2(0.95, -0.56)
		k.xform = k.xform * Transform3D(Basis(Vector3.BACK, slope.angle()), Vector3(0, 0.72, 0))
		k.box(Vector3(-0.02, -0.005, -0.08), Vector3(slope.length() + 0.05, 0.045, 0.16), dark, Color("d7d0c2"))


## Thick steel leaf swung out on the far side: the camera sees its inner face with ribs and bolts.
static func _blast_door(k: MeshKit) -> void:
	var steel := Color("6f7f83")
	k.xform = Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.22), Vector3(DOOR_W + 0.1, Base.Y_ROAD + 0.005, FRONT + 0.05))
	k.box(Vector3(0, 0, -0.05), Vector3(0.74, DOOR_H - 0.02, 0.1), steel, steel.lightened(0.2))
	for z in [0.05]:
		for y in [0.1, 0.28, 0.46]:
			k.box(Vector3(0.05, y, z), Vector3(0.62, 0.045, 0.025), steel.darkened(0.22))
		for x in [0.08, 0.6]:
			k.box(Vector3(x, 0.04, z), Vector3(0.045, DOOR_H - 0.1, 0.03), steel.darkened(0.22))
	# Locking wheel and the three bolts on the free edge.
	var keep := k.xform
	k.xform = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.36, 0.3, 0.05))
	k.cylinder(Vector3.ZERO, 0.03, 0.03, 0.05, 8, Base.DARK)
	k.cylinder(Vector3(0, 0.05, 0), 0.1, 0.1, 0.02, 12, Base.RED)
	k.cylinder(Vector3(0, 0.07, 0), 0.07, 0.07, 0.002, 12, steel)
	k.xform = keep
	for y in [0.1, 0.27, 0.44]:
		k.box(Vector3(0.74, y, -0.025), Vector3(0.05, 0.05, 0.05), Color("c9ced2"))


# --- Pillbox on the flank ---------------------------------------------------------------------------
static func _pillbox(k: MeshKit) -> void:
	var c := Vector3(-1.2, 0, -0.42)
	k.xform = Transform3D(Basis(Vector3.UP, PI / 6.0), c)
	k.cylinder(Vector3.ZERO, 0.5, 0.46, 0.56, 6, Base.CONCRETE)
	k.cylinder(Vector3(0, 0.56, 0), 0.56, 0.56, 0.07, 6, Base.CONCRETE_DARK)
	k.cylinder(Vector3(0, 0.63, 0), 0.54, 0.4, 0.06, 6, SANDS[1])
	# Firing slits in stepped frames, on the sides that look outwards.
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		k.xform = Transform3D(Basis(Vector3.UP, -a + PI * 0.5 + PI / 6.0), c)
		if absf(wrapf(-a + PI / 6.0, -PI, PI)) < 1.2:
			continue
		k.box(Vector3(-0.17, 0.33, 0.4), Vector3(0.34, 0.13, 0.025), Color("ddd6c8"))
		k.box(Vector3(-0.13, 0.36, 0.42), Vector3(0.26, 0.065, 0.012), Color("23262d"))


# --- On top of the mound: cupola, vents, aerials ---------------------------------------------------------
static func _summit(k: MeshKit) -> void:
	var top := MOUND_H - 0.06
	k.xform = Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(-0.12, top, -0.55))
	k.cylinder(Vector3.ZERO, 0.42, 0.38, 0.14, 8, Base.CONCRETE)
	k.cylinder(Vector3(0, 0.14, 0), 0.34, 0.34, 0.07, 8, Color("23262d"))
	for i in 8:
		var a := TAU * i / 8.0
		k.block(Vector3(cos(a) * 0.335, 0.14, sin(a) * 0.335), Vector3(0.06, 0.07, 0.06), Base.CONCRETE)
	k.cylinder(Vector3(0, 0.21, 0), 0.42, 0.42, 0.05, 8, Base.CONCRETE_DARK)
	k.cylinder(Vector3(0, 0.26, 0), 0.4, 0.24, 0.07, 8, Base.CONCRETE)
	k.cylinder(Vector3(0.02, 0.33, 0), 0.11, 0.11, 0.025, 10, Base.DARK) # hatch
	k.block(Vector3(-0.17, 0.3, 0.05), Vector3(0.035, 0.2, 0.035), Base.DARK) # periscope
	k.block(Vector3(-0.17, 0.48, 0.065), Vector3(0.055, 0.05, 0.07), Base.DARK)
	# Mushroom vents.
	for v in [[0.5, -0.12, 0.92], [-0.72, -0.98, 0.72], [0.62, -1.15, 0.62]]:
		k.xform = Transform3D(Basis.IDENTITY, Vector3(v[0], v[2] - 0.1, v[1]))
		k.cylinder(Vector3.ZERO, 0.085, 0.085, 0.28, 8, Base.CONCRETE)
		k.cylinder(Vector3(0, 0.28, 0), 0.09, 0.09, 0.03, 8, Base.DARK)
		k.cylinder(Vector3(0, 0.31, 0), 0.14, 0.05, 0.06, 8, Base.STEEL)
	# Radio mast with cross bars and stays, and a dish.
	var foot := Vector3(0.5, 0.9, -0.75)
	k.xform = Transform3D(Basis(Vector3.UP, 0.5), foot)
	k.block(Vector3.ZERO, Vector3(0.18, 0.14, 0.18), Base.CONCRETE)
	for i in 6:
		k.block(Vector3(0, 0.14 + i * 0.22, 0), Vector3(0.04, 0.22, 0.04), Base.RED if i % 2 == 0 else Base.WHITE)
	k.block(Vector3(0, 1.46, 0), Vector3(0.014, 0.28, 0.014), Base.DARK)
	for i in 3:
		k.block(Vector3(0, 1.0 + i * 0.16, 0), Vector3(0.42 - i * 0.1, 0.018, 0.018), Base.DARK)
	Base._dish(k, Transform3D(Basis(Vector3.UP, -0.6), Vector3(0.93, 0.62, -0.42)), 0.2)
	# Rocks and dry scrub.
	for r in [[-1.3, -1.35, 0.1, 0.16], [-0.62, -0.02, 0.86, 0.1], [1.32, -0.05, 0.22, 0.15], [1.25, -1.2, 0.3, 0.17],
			[-1.62, 0.42, 0.03, 0.12], [-0.3, -1.5, 0.35, 0.13], [-1.68, -1.25, 0.03, 0.09]]:
		_rock(k, r[0], r[1], r[2], r[3], int(r[0] * 50.0))
	for s in [[-0.85, -0.05, 0.62, 1.0], [-0.55, -1.32, 0.62, 1.1], [1.1, -0.72, 0.62, 1.0], [-1.72, -0.95, 0.02, 1.0],
			[-1.5, 0.75, 0.02, 1.1], [0.95, 0.12, 0.5, 0.9]]:
		_scrub(k, s[0], s[1], s[2], s[3])


# --- Before the portal: tank obstacles, sandbags, stores under a net ----------------------------------------
static func _yard(k: MeshKit) -> void:
	# Dragon's teeth along the near corner.
	for i in 5:
		_tooth(k, -1.74 + i * 0.25, 1.74)
	for i in 3:
		_tooth(k, -1.74, 1.49 - i * 0.25)
	Base._sandbags(k, -0.98, 1.2, 0.3, PI * 0.05, PI * 1.0)
	# Warning board beside the driveway.
	k.xform = Transform3D(Basis.IDENTITY, Vector3(0.72, Base.Y_SAND, 1.78))
	k.block(Vector3.ZERO, Vector3(0.025, 0.34, 0.025), Base.DARK)
	k.box(Vector3(-0.13, 0.2, 0.012), Vector3(0.26, 0.19, 0.014), Base.YELLOW)
	k.box(Vector3(-0.1, 0.335, 0.026), Vector3(0.2, 0.032, 0.004), Base.RED)
	for i in 2:
		k.box(Vector3(-0.09, 0.28 - i * 0.042, 0.026), Vector3(0.18 - i * 0.05, 0.017, 0.004), Base.DARK)
	# Crates and drums.
	for c in [[1.2, 1.2, 0.26, 0.2, 0.0], [1.5, 1.22, 0.24, 0.24, 0.15], [1.21, 1.2, 0.18, 0.15, 0.1]]:
		var second: bool = c[3] == 0.15
		k.xform = Transform3D(Basis(Vector3.UP, c[4]), Vector3(c[0], Base.Y_SAND + (0.2 if second else 0.0), c[1]))
		k.block(Vector3.ZERO, Vector3(c[2], c[3], c[2]), Base.WOOD, Base.WOOD.lightened(0.12))
		k.block(Vector3(0, c[3] * 0.4, 0), Vector3(c[2] + 0.012, 0.03, c[2] + 0.012), Base.WOOD.darkened(0.2))
	k.xform = Transform3D.IDENTITY
	for i in 4:
		k.cylinder(Vector3(1.12 + i * 0.13, Base.Y_SAND, 1.5 + 0.05 * (i % 2)), 0.055, 0.055, 0.16, 8,
				[Base.KHAKI, Base.RED, Color("3f6f8f")][i % 3], Base.DARK)


static func _tooth(k: MeshKit, x: float, z: float) -> void:
	k.xform = Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(x, 0, z))
	k.cylinder(Vector3.ZERO, 0.135, 0.12, 0.06, 4, Base.CONCRETE_DARK)
	k.cylinder(Vector3(0, 0.06, 0), 0.115, 0.045, 0.16, 4, Base.CONCRETE)


## Camouflage net on four poles over the stores: it sags between them.
static func _net(k: MeshKit) -> void:
	k.xform = Transform3D.IDENTITY
	var x0 := 0.98
	var z0 := 0.98
	var w := 0.84
	var d := 0.74
	for px in [0.0, 1.0]:
		for pz in [0.0, 1.0]:
			k.block(Vector3(x0 + px * w, Base.Y_SAND, z0 + pz * d), Vector3(0.028, 0.6, 0.028), Base.DARK)
	var n := 5
	for i in n:
		for j in n:
			var p: Array[Vector3] = []
			for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := float(i + q.x) / n
				var v := float(j + q.y) / n
				var sag := 0.13 * (sin(u * PI) + sin(v * PI)) * 0.5 + 0.02 * float(CityTypes.hash2(i + q.x, j + q.y, 9) % 3)
				if (u == 0.0 or u == 1.0) and (v == 0.0 or v == 1.0):
					sag = 0.0
				p.append(Vector3(x0 + u * w, 0.62 - sag, z0 + v * d))
			var up := (p[3] - p[0]).cross(p[1] - p[0]).normalized()
			if up.y < 0.0:
				up = -up
			k.quad(p[0], p[1], p[2], p[3], up, Base.CAMO[CityTypes.hash2(i, j, 63) % 4])
