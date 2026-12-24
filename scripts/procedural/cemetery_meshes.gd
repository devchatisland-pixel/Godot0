class_name CemeteryMeshes
extends RefCounted
## The cemetery (8x7 lot): walled garden with a chapel, a round place with an angel, a family vault,
## rows of varied graves and old trees. Centred on its lot, base at y = 0, gate towards +Z.
## The lot faces north, so the camera sees the -X and -Z sides: tall things (chapel, big trees) stand
## along the +X and +Z walls, and the graves, the chapel door and the vault look at the camera.
## Nothing here glows: the cemetery is dark at night.

## Half size of the walled ground (0.96 of the 8x7 lot, so it is drawn at scale 1).
const HW := 3.84
const HD := 3.36
const GROUND := 0.03
## Centre of the round place.
const PLACE := Vector2(0.0, -0.3)

const LAWN := Color("6cae55")
const LAWN_LIGHT := Color("7bbd61")
const GRAVEL := Color("dccfae")
const KERB := Color("b3aa98")
const WALL := Color("a89f8f")
const COPING := Color("c9c1b1")
const IRON := Color("343842")
const CHAPEL := Color("d9d0bd")
const TRIM := Color("efe8d8")
const SLATE := Color("505a78")
const SLATE_DARK := Color("414a66")
const WOOD := Color("7a4f33")
const BRONZE := Color("4f6f62")
const GLASS_BLUE := Color("3f6fae")
const GLASS_RED := Color("b5484a")
const GLASS_GOLD := Color("dba63f")
const MARBLE := Color("f1eee6")
const EARTH := Color("7d5f42")
const TRUNK := Color("6f5038")
const CYPRESS := Color("2f6a43")
const CYPRESS_LIGHT := Color("3b7d4c")
const HEDGE := Color("3f8348")
const HEDGE_TOP := Color("55994f")
const STONES: Array[Color] = [
	Color("c9c6bf"), Color("a9a7a4"), Color("e4e0d6"), Color("8b8c94"), Color("cbb99b"), Color("6a6d79"),
]
const LEAVES: Array[Color] = [Color("4c8f45"), Color("5da24e"), Color("6fb359")]
const BLOSSOM: Array[Color] = [Color("e39ab4"), Color("eeb0c5"), Color("f6c6d5")]
const FLOWERS: Array[Color] = [
	Color("e2504f"), Color("f6f1e4"), Color("f2c23e"), Color("a977cf"), Color("ee8fb0"),
]


static func cemetery() -> ArrayMesh:
	var k := MeshKit.new()
	_ground(k)
	_walls(k)
	_gate(k)
	_chapel(k)
	_vault(k, 3.05, PLACE.y)
	_monument(k)
	_graves(k)
	_planting(k)
	k.xform = Transform3D.IDENTITY
	return k.commit()


## Following parts are drawn round this point, turned by `yaw` and leaning sideways by `lean`.
static func _at(k: MeshKit, x: float, z: float, y: float = GROUND, yaw: float = 0.0, lean: float = 0.0) -> void:
	k.xform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lean), Vector3(x, y, z))


# --- Outlines (XY plane, counter-clockwise) -----------------------------------------------
static func _round_top(w: float, h: float, steps: int = 6) -> PackedVector2Array:
	var r := w * 0.5
	var out := PackedVector2Array([Vector2(-r, 0), Vector2(r, 0)])
	for i in steps + 1:
		var a := PI * float(i) / steps
		out.append(Vector2(cos(a) * r, h - r + sin(a) * r))
	return out


static func _pointed_top(w: float, h: float) -> PackedVector2Array:
	var r := w * 0.5
	var s := h - w * 0.85
	return PackedVector2Array([Vector2(-r, 0), Vector2(r, 0), Vector2(r, s), Vector2(r * 0.72, s + w * 0.45),
			Vector2(0, h), Vector2(-r * 0.72, s + w * 0.45), Vector2(-r, s)])


static func _shoulder_top(w: float, h: float) -> PackedVector2Array:
	var r := w * 0.5
	return PackedVector2Array([Vector2(-r, 0), Vector2(r, 0), Vector2(r, h * 0.74), Vector2(r * 0.55, h * 0.95),
			Vector2(0, h), Vector2(-r * 0.55, h * 0.95), Vector2(-r, h * 0.74)])


# --- Ground: lawn, gravel paths with stone kerbs, round place --------------------------------
static func _ground(k: MeshKit) -> void:
	k.box(Vector3(-HW, 0, -HD), Vector3(HW * 2, GROUND, HD * 2), LAWN)
	# Lighter mown strips between the rows of graves.
	for s in [[-3.45, -2.95, 2.85, 2.0], [0.6, -2.95, 2.85, 2.0], [-3.45, 0.4, 2.85, 2.55], [0.6, 0.4, 2.85, 0.85]]:
		k.box(Vector3(s[0], GROUND, s[1]), Vector3(s[2], 0.01, s[3]), LAWN_LIGHT)
	_path(k, Rect2(-0.3, -2.75, 0.6, 2.75 + HD))
	_path(k, Rect2(-3.3, PLACE.y - 0.2, 5.9, 0.4))
	_path(k, Rect2(0.0, 1.83, 1.85, 0.44))
	var c := Vector3(PLACE.x, GROUND, PLACE.y)
	k.cylinder(c, 0.98, 0.98, 0.035, 28, KERB)
	k.cylinder(c, 0.92, 0.92, 0.045, 28, GRAVEL)
	k.cylinder(c, 0.6, 0.6, 0.055, 24, COPING)


static func _path(k: MeshKit, r: Rect2) -> void:
	k.box(Vector3(r.position.x - 0.04, GROUND, r.position.y - 0.04), Vector3(r.size.x + 0.08, 0.02, r.size.y + 0.04), KERB)
	k.box(Vector3(r.position.x, GROUND, r.position.y), Vector3(r.size.x, 0.032, r.size.y), GRAVEL)


# --- Wall: low stone wall, pillars, iron railings --------------------------------------------
static func _walls(k: MeshKit) -> void:
	var x := HW - 0.09
	var z := HD - 0.09
	_wall(k, Vector2(-x, -z), Vector2(x, -z), 7)
	_wall(k, Vector2(-x, z), Vector2(-x, -z), 6)
	_wall(k, Vector2(x, -z), Vector2(x, z), 6)
	_wall(k, Vector2(x, z), Vector2(0.46, z), 3)
	_wall(k, Vector2(-0.46, z), Vector2(-x, z), 3)


static func _wall(k: MeshKit, a: Vector2, b: Vector2, bays: int) -> void:
	var length := a.distance_to(b)
	var bay := length / bays
	_at(k, a.x, a.y, GROUND, -(b - a).angle())
	k.box(Vector3(0, 0, -0.045), Vector3(length, 0.13, 0.09), WALL)
	k.box(Vector3(0, 0.13, -0.06), Vector3(length, 0.03, 0.12), COPING)
	k.box(Vector3(0, 0.36, -0.012), Vector3(length, 0.022, 0.024), IRON)
	for i in bays:
		var bars := roundi(bay / 0.14)
		for j in range(1, bars):
			k.block(Vector3((i + float(j) / bars) * bay, 0.16, 0), Vector3(0.02, 0.27, 0.02), IRON)
		_pillar(k, Vector3(i * bay, 0, 0), 0.15, 0.42)


static func _pillar(k: MeshKit, at: Vector3, w: float, h: float) -> void:
	k.block(at, Vector3(w, h, w), WALL)
	k.block(at + Vector3(0, h, 0), Vector3(w + 0.05, 0.035, w + 0.05), COPING)
	k.block(at + Vector3(0, h + 0.035, 0), Vector3(w * 0.6, 0.035, w * 0.6), COPING)


# --- Gate: two tall pillars with stone balls, iron arch with a cross, open leaves ----------------
static func _gate(k: MeshKit) -> void:
	var z := HD - 0.12
	for side in [-1.0, 1.0]:
		_at(k, side * 0.46, z)
		_pillar(k, Vector3.ZERO, 0.22, 0.72)
		k.ball(Vector3(0, 0.86, 0), 0.075, COPING, 4, 8)
		# The leaf, opened inwards.
		_at(k, side * 0.36, z - 0.05, GROUND + 0.04, PI * 0.5 + side * 0.25)
		for y in [0.04, 0.42]:
			k.box(Vector3(0, y, -0.012), Vector3(0.33, 0.024, 0.024), IRON)
		for i in 6:
			k.block(Vector3(0.012 + i * 0.062, 0, 0), Vector3(0.02, 0.4 + 0.035 * i, 0.02), IRON)
	for r in [0.42, 0.34]:
		for i in 10:
			var a0 := PI * float(i) / 10.0
			var a1 := PI * float(i + 1) / 10.0
			var p0 := Vector2(cos(a0) * r, 0.74 + sin(a0) * r * 0.8)
			var p1 := Vector2(cos(a1) * r, 0.74 + sin(a1) * r * 0.8)
			k.xform = Transform3D(Basis(Vector3.BACK, (p1 - p0).angle()), Vector3(p0.x, GROUND + p0.y, z))
			k.box(Vector3(0, -0.014, -0.014), Vector3(p0.distance_to(p1) + 0.01, 0.028, 0.028), IRON)
	_at(k, 0, z, GROUND + 1.07)
	_cross(k, 0.2, 0.03, IRON)


## Latin cross standing on the origin, in the XY plane.
static func _cross(k: MeshKit, h: float, t: float, color: Color) -> void:
	k.block(Vector3.ZERO, Vector3(t, h, t), color)
	k.block(Vector3(0, h * 0.62, 0), Vector3(h * 0.62, t, t * 0.96), color)


# --- Chapel: nave with buttresses and stained glass, bell tower with a slate spire ------------------
static func _chapel(k: MeshKit) -> void:
	# Drawn with its door towards +Z, then turned towards -X.
	var turn := -PI * 0.5
	_at(k, 1.9, 2.05, GROUND, turn)
	var w := 1.0     # width of the nave
	var l := 1.45    # length, towards -Z
	var h := 0.72    # height of the walls
	var top := 0.62  # height of the roof
	k.box(Vector3(-w * 0.5 - 0.05, 0, -l - 0.05), Vector3(w + 0.1, 0.07, l + 0.1), WALL)
	k.box(Vector3(-w * 0.5, 0.07, -l), Vector3(w, h, l), CHAPEL)
	k.box(Vector3(-w * 0.5 - 0.02, 0.05 + h, -l), Vector3(w + 0.04, 0.04, l), TRIM)
	# Front gable, taller than the roof, with a stone coping.
	var g := w * 0.5
	var y0 := 0.07 + h
	k.prism(PackedVector2Array([Vector2(-g, y0), Vector2(g, y0), Vector2(0, y0 + top)]), -0.1, 0.0, CHAPEL)
	k.prism(PackedVector2Array([Vector2(-g, y0), Vector2(g, y0), Vector2(0, y0 + top)]), -l, -l + 0.08, CHAPEL)
	var slope := Vector2(g + 0.07, -top - 0.08)
	for side in [-1.0, 1.0]:
		var ang := atan2(slope.y, slope.x)
		var len := slope.length()
		var local := Transform3D(Basis(Vector3.BACK, ang), Vector3(0, y0 + top + 0.02, 0))
		if side < 0.0:
			local = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -l)) * local
		var keep := k.xform
		k.xform = keep * local
		# Slates in courses, each a little darker or lighter than the next.
		for i in 5:
			var c := SLATE if i % 2 == 0 else SLATE_DARK
			k.box(Vector3(len * i / 5.0, -0.012 * (i % 2) - 0.03, -l + 0.03), Vector3(len / 5.0, 0.05, l - 0.06), c)
		k.box(Vector3(0, -0.04, -0.09), Vector3(len, 0.1, 0.1), TRIM)
		k.box(Vector3(0, -0.04, -l - 0.01), Vector3(len, 0.1, 0.1), TRIM)
		k.xform = keep
	k.box(Vector3(-0.03, y0 + top, -l), Vector3(0.06, 0.06, l), SLATE_DARK)
	# Door in a pointed porch, steps, rose window, cross on the gable.
	k.box(Vector3(-0.28, 0, 0), Vector3(0.56, 0.035, 0.26), KERB)
	k.box(Vector3(-0.22, 0.035, 0), Vector3(0.44, 0.035, 0.18), COPING)
	_arch(k, 0.0, 0.07, 0.0, 0.36, 0.56, 0.05, TRIM)
	_arch(k, 0.0, 0.07, 0.05, 0.25, 0.47, 0.012, WOOD)
	k.box(Vector3(-0.006, 0.07, 0.062), Vector3(0.012, 0.42, 0.006), Color("4d301e"))
	_rose(k, Vector3(0, 0.86, 0.0), 0.17)
	k.xform = k.xform.translated_local(Vector3(0, y0 + top + 0.05, -0.04))
	_cross(k, 0.24, 0.04, TRIM)
	# Buttresses and stained glass along both sides.
	for side in [-1.0, 1.0]:
		_at(k, 1.9, 2.05, GROUND, turn)
		k.xform = k.xform * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * w * 0.5, 0, -l * 0.5))
		for i in 4:
			var bx := (i - 1.5) * (l - 0.12) / 3.0
			k.block(Vector3(bx, 0, 0.05), Vector3(0.09, 0.42, 0.12), CHAPEL, TRIM)
			k.block(Vector3(bx, 0.42, 0.025), Vector3(0.09, 0.2, 0.06), CHAPEL, TRIM)
		for i in 3:
			var wx := (i - 1) * (l - 0.12) / 3.0
			_arch(k, wx, 0.2, 0.0, 0.23, 0.48, 0.015, TRIM)
			_arch(k, wx, 0.225, 0.015, 0.16, 0.42, 0.008, [GLASS_BLUE, GLASS_RED, GLASS_BLUE][i])
			k.box(Vector3(wx - 0.08, 0.38, 0.022), Vector3(0.16, 0.07, 0.006), GLASS_GOLD)
			k.box(Vector3(wx - 0.007, 0.225, 0.024), Vector3(0.014, 0.4, 0.008), TRIM)
	# Bell tower on the far side of the front.
	_at(k, 2.16, 2.74, GROUND, turn)
	var t := 0.44
	k.block(Vector3.ZERO, Vector3(t + 0.08, 0.1, t + 0.08), WALL)
	k.block(Vector3(0, 0.1, 0), Vector3(t, 1.3, t), CHAPEL)
	for y in [0.84, 1.4]:
		k.block(Vector3(0, y, 0), Vector3(t + 0.06, 0.045, t + 0.06), TRIM)
	for q in 4:
		_at(k, 2.16, 2.74, GROUND, turn + q * PI * 0.5)
		_arch(k, 0.0, 0.95, t * 0.5, 0.25, 0.4, 0.012, TRIM)
		_arch(k, 0.0, 0.97, t * 0.5 + 0.012, 0.18, 0.34, 0.006, Color("3a3d4c"))
		for i in 3:
			k.box(Vector3(-0.08, 1.0 + i * 0.07, t * 0.5 + 0.016), Vector3(0.16, 0.022, 0.012), KERB)
		_arch(k, 0.0, 0.42, t * 0.5, 0.1, 0.28, 0.008, Color("3a3d4c"))
		k.block(Vector3(t * 0.5 - 0.02, 1.445, t * 0.5 - 0.02), Vector3(0.07, 0.12, 0.07), TRIM)
	_at(k, 2.16, 2.74, GROUND + 1.445, turn + PI * 0.25)
	k.cylinder(Vector3.ZERO, t * 0.72, t * 0.44, 0.16, 4, SLATE_DARK)
	k.cylinder(Vector3(0, 0.16, 0), t * 0.44, 0.0, 0.62, 4, SLATE)
	_at(k, 2.16, 2.74, GROUND + 2.18, turn)
	_cross(k, 0.22, 0.03, Color("d9a63a"))


## Pointed arch (door, window) lying on a wall: centred at x, foot at y, standing `depth` out of z.
static func _arch(k: MeshKit, x: float, y: float, z: float, w: float, h: float, depth: float, color: Color) -> void:
	var out := PackedVector2Array()
	for p in _pointed_top(w, h):
		out.append(p + Vector2(x, y))
	k.prism(out, z, z + depth, color)


## Round window of eight coloured petals in a stone ring, lying on a wall that looks towards +Z.
static func _rose(k: MeshKit, c: Vector3, r: float) -> void:
	var keep := k.xform
	k.xform = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c)
	k.cylinder(Vector3.ZERO, r, r, 0.02, 16, TRIM)
	k.cylinder(Vector3(0, 0.02, 0), r * 0.8, r * 0.8, 0.008, 16, GLASS_BLUE)
	for i in 8:
		var a := TAU * i / 8.0
		k.cylinder(Vector3(cos(a), 0, sin(a)) * r * 0.54 + Vector3(0, 0.028, 0), r * 0.16, r * 0.16, 0.006, 6,
				GLASS_RED if i % 2 == 0 else GLASS_GOLD)
	k.cylinder(Vector3(0, 0.028, 0), r * 0.22, r * 0.22, 0.01, 8, TRIM)
	k.xform = keep


# --- Family vault: little temple with four columns and a bronze door, looking at -X ------------------
static func _vault(k: MeshKit, x: float, z: float) -> void:
	_at(k, x, z, GROUND, -PI * 0.5)
	for i in 3:
		k.block(Vector3(0, i * 0.035, 0.03 - i * 0.03), Vector3(0.86 - i * 0.07, 0.035, 1.0 - i * 0.07), COPING)
	k.box(Vector3(-0.32, 0.105, -0.4), Vector3(0.64, 0.56, 0.62), CHAPEL)
	for cx in [-0.29, -0.13, 0.13, 0.29]:
		k.block(Vector3(cx, 0.105, 0.34), Vector3(0.1, 0.03, 0.1), TRIM)
		k.cylinder(Vector3(cx, 0.135, 0.34), 0.038, 0.032, 0.48, 8, MARBLE)
		k.block(Vector3(cx, 0.615, 0.34), Vector3(0.09, 0.05, 0.09), TRIM)
	k.box(Vector3(-0.38, 0.665, -0.44), Vector3(0.76, 0.07, 0.86), TRIM)
	k.prism(PackedVector2Array([Vector2(-0.38, 0.735), Vector2(0.38, 0.735), Vector2(0, 0.95)]), -0.42, 0.4, CHAPEL)
	for side in [-1.0, 1.0]:
		k.prism(PackedVector2Array([Vector2(0, 0.95), Vector2(0, 0.99), Vector2(side * 0.42, 0.75), Vector2(side * 0.42, 0.71)])
				if side < 0.0 else PackedVector2Array([Vector2(0, 0.95), Vector2(0.42, 0.71), Vector2(0.42, 0.75), Vector2(0, 0.99)]),
				-0.46, 0.44, Color("8f9a9c"))
	_arch(k, 0.0, 0.105, 0.22, 0.26, 0.46, 0.02, TRIM)
	_arch(k, 0.0, 0.105, 0.24, 0.19, 0.4, 0.01, BRONZE)
	k.xform = k.xform.translated_local(Vector3(0, 0.98, 0.38))
	_cross(k, 0.18, 0.035, TRIM)


# --- Angel on a pedestal in the middle of the round place, ring of flowers, benches ----------------------
static func _monument(k: MeshKit) -> void:
	_at(k, PLACE.x, PLACE.y, GROUND + 0.055)
	k.cylinder(Vector3.ZERO, 0.44, 0.44, 0.05, 20, KERB, HEDGE)
	for i in 22:
		var a := TAU * i / 22.0
		var r := 0.38 if i % 2 == 0 else 0.32
		k.block(Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3(0.05, 0.045, 0.05), FLOWERS[i % FLOWERS.size()])
	k.cylinder(Vector3(0, 0.05, 0), 0.26, 0.26, 0.05, 8, COPING)
	k.cylinder(Vector3(0, 0.1, 0), 0.21, 0.21, 0.05, 8, TRIM)
	k.block(Vector3(0, 0.15, 0), Vector3(0.24, 0.32, 0.24), COPING)
	k.block(Vector3(0, 0.47, 0), Vector3(0.3, 0.04, 0.3), TRIM)
	# The angel looks at the camera (-X, -Z): robe, arms, head, halo of hair, two raised wings.
	_at(k, PLACE.x, PLACE.y, GROUND + 0.565, PI * 1.25)
	k.cylinder(Vector3.ZERO, 0.11, 0.055, 0.27, 9, MARBLE)
	k.cylinder(Vector3(0, 0.27, 0), 0.055, 0.075, 0.1, 9, MARBLE)
	k.cylinder(Vector3(0, 0.37, 0), 0.075, 0.025, 0.04, 9, MARBLE)
	k.ball(Vector3(0, 0.455, 0), 0.052, MARBLE, 5, 8)
	k.block(Vector3(0, 0.27, 0.075), Vector3(0.09, 0.05, 0.08), MARBLE)
	var wing := PackedVector2Array([Vector2(0.02, 0.2), Vector2(0.1, 0.04), Vector2(0.19, 0.16), Vector2(0.26, 0.4),
			Vector2(0.22, 0.56), Vector2(0.12, 0.47)])
	var mirrored := PackedVector2Array()
	for i in wing.size():
		mirrored.append(Vector2(-wing[wing.size() - 1 - i].x, wing[wing.size() - 1 - i].y))
	var keep := k.xform
	k.xform = keep * Transform3D(Basis(Vector3.UP, 0.35), Vector3(0, 0, -0.06))
	k.prism(wing, -0.015, 0.015, Color("e3dfd6"))
	k.xform = keep * Transform3D(Basis(Vector3.UP, -0.35), Vector3(0, 0, -0.06))
	k.prism(mirrored, -0.015, 0.015, Color("e3dfd6"))
	# Benches round the place, between the paths.
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		_at(k, PLACE.x + cos(a) * 0.77, PLACE.y + sin(a) * 0.77, GROUND + 0.045, -a - PI * 0.5)
		for bx in [-0.11, 0.11]:
			k.block(Vector3(bx, 0, 0), Vector3(0.03, 0.07, 0.1), IRON)
		k.block(Vector3(0, 0.07, 0), Vector3(0.32, 0.02, 0.11), Color("9a6a42"))
		k.box(Vector3(-0.16, 0.11, -0.06), Vector3(0.32, 0.07, 0.018), Color("9a6a42"))


# --- Graves ------------------------------------------------------------------------------------
## Fields of graves: first column x, first row z, columns, rows.
const FIELDS := [
	[-3.3, -2.45, 7, 3], [0.72, -2.45, 7, 3], [-3.3, 0.98, 7, 4], [0.72, 0.98, 7, 1],
]
const COLUMN := 0.42
const ROW := 0.66


static func _graves(k: MeshKit) -> void:
	for f in FIELDS.size():
		var field: Array = FIELDS[f]
		for row in int(field[3]):
			for col in int(field[2]):
				var x: float = field[0] + col * COLUMN
				var z: float = field[1] + row * ROW
				if _taken(x, z):
					continue
				_grave(k, x, z, CityTypes.hash2(col + f * 20, row, 4711))


## Room kept free for the big trees.
static func _taken(x: float, z: float) -> bool:
	for t: Array in BIG_TREES:
		if Vector2(x, z - 0.15).distance_to(Vector2(t[0], t[1])) < 0.5:
			return true
	return false


## One grave: the stone at (x, z) looking at -Z, its bed in front of it.
static func _grave(k: MeshKit, x: float, z: float, h: int) -> void:
	var stone := STONES[(h >> 3) % STONES.size()]
	var pale := stone.lightened(0.12)
	var lean := (float((h >> 6) % 100) / 100.0 - 0.5) * 0.12
	_at(k, x, z, GROUND + 0.01, PI)
	# Bed: stone kerb filled with grass, gravel or earth, or a slab.
	var bed := (h >> 9) % 5
	if bed == 0:
		k.box(Vector3(-0.13, 0, 0.03), Vector3(0.26, 0.05, 0.4), stone)
		k.box(Vector3(-0.1, 0.05, 0.06), Vector3(0.2, 0.02, 0.34), pale)
	elif bed == 4:
		k.box(Vector3(-0.11, 0, 0.04), Vector3(0.22, 0.03, 0.36), EARTH, HEDGE_TOP)
	else:
		k.box(Vector3(-0.13, 0, 0.03), Vector3(0.26, 0.03, 0.4), pale, KERB)
		k.box(Vector3(-0.1, 0, 0.06), Vector3(0.2, 0.04, 0.34), [HEDGE_TOP, Color("e8e2d2"), EARTH][bed - 1])
	# Flowers on half of the graves.
	if h % 2 == 0:
		var fy := 0.07 if bed == 0 else 0.04
		var c := FLOWERS[(h >> 12) % FLOWERS.size()]
		if h % 4 == 0:
			for i in 3:
				k.block(Vector3(-0.055 + i * 0.055, fy, 0.11 + 0.03 * (i % 2)), Vector3(0.04, 0.05, 0.04), c)
		else:
			k.cylinder(Vector3(0, fy, 0.28), 0.03, 0.04, 0.05, 6, Color("8a5a44"), HEDGE)
			k.block(Vector3(0, fy + 0.05, 0.28), Vector3(0.07, 0.045, 0.07), c)
	# The stone on its foot, leaning a little.
	k.block(Vector3.ZERO, Vector3(0.27, 0.045, 0.12), pale)
	_at(k, x, z, GROUND + 0.05, PI + lean, lean * 0.5)
	var style := (h >> 15) % 12
	var tall := 0.25 + 0.02 * float((h >> 18) % 4)
	match style:
		0, 1, 2:
			k.prism(_round_top(0.22, tall), -0.03, 0.03, stone)
			_inscription(k, tall, stone)
		3, 4:
			k.prism(_pointed_top(0.21, tall + 0.05), -0.03, 0.03, stone)
			_inscription(k, tall - 0.03, stone)
		5, 6:
			k.prism(_shoulder_top(0.24, tall), -0.03, 0.03, stone)
			_inscription(k, tall, stone)
		7, 8:
			_cross(k, 0.38, 0.05, stone)
		9:
			_celtic_cross(k, stone)
		10:
			k.block(Vector3.ZERO, Vector3(0.17, 0.1, 0.11), pale)
			k.xform = k.xform * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, 0.1, 0))
			k.cylinder(Vector3.ZERO, 0.075, 0.045, 0.36, 4, stone)
			k.cylinder(Vector3(0, 0.36, 0), 0.045, 0.0, 0.06, 4, pale)
		_:
			# Low double stone with an urn on top.
			k.box(Vector3(-0.14, 0, -0.035), Vector3(0.28, 0.17, 0.07), stone, pale)
			k.box(Vector3(-0.155, 0.17, -0.045), Vector3(0.31, 0.025, 0.09), pale)
			k.cylinder(Vector3(0, 0.195, 0), 0.02, 0.045, 0.06, 7, pale)
			_inscription(k, 0.17, stone)


## Two engraved lines on the front of a stone `h` high.
static func _inscription(k: MeshKit, h: float, stone: Color) -> void:
	var c := stone.darkened(0.3) if stone.v > 0.5 else GLASS_GOLD
	for i in 2:
		k.box(Vector3(-0.065 + i * 0.015, h * (0.62 - i * 0.2), 0.028), Vector3(0.13 - i * 0.03, 0.018, 0.008), c)


static func _celtic_cross(k: MeshKit, stone: Color) -> void:
	k.block(Vector3.ZERO, Vector3(0.13, 0.07, 0.1), stone)
	k.block(Vector3(0, 0.07, 0), Vector3(0.055, 0.36, 0.05), stone)
	k.box(Vector3(-0.12, 0.285, -0.024), Vector3(0.24, 0.055, 0.048), stone)
	for i in 8:
		var a := TAU * i / 8.0
		var keep := k.xform
		k.xform = keep * Transform3D(Basis(Vector3.BACK, a), Vector3(0, 0.312, 0))
		k.box(Vector3(0.07, -0.036, -0.018), Vector3(0.026, 0.072, 0.036), stone)
		k.xform = keep


# --- Trees and hedges -----------------------------------------------------------------------------
## The big trees: x, z, size, kind (0 = oak, 1 = willow, 2 = cherry in blossom).
const BIG_TREES := [
	[-3.05, 2.65, 1.0, 0], [3.1, -2.5, 1.0, 1], [-1.0, 2.75, 0.78, 0], [0.98, 2.72, 0.72, 2],
]
## Cypresses: x, z, size. Tall along the far walls, small along the near ones.
const CYPRESSES := [
	[1.5, 3.04, 0.95], [3.48, 3.0, 1.1], [3.48, 1.05, 1.05], [3.48, 0.55, 0.9], [3.48, -1.1, 0.95],
	[3.48, -1.55, 1.1], [-0.62, 2.95, 0.85], [-1.75, 3.02, 1.05], [-2.15, 3.0, 0.9],
	[-0.5, 0.62, 0.72], [0.5, 0.62, 0.72],
]


static func _planting(k: MeshKit) -> void:
	for t: Array in BIG_TREES:
		if t[3] == 1:
			_willow(k, t[0], t[1], t[2])
		else:
			_oak(k, t[0], t[1], t[2], BLOSSOM if t[3] == 2 else LEAVES)
	for c: Array in CYPRESSES:
		_cypress(k, c[0], c[1], c[2])
	# Low clipped hedges along the avenue and at its end.
	k.xform = Transform3D.IDENTITY
	for x in [-0.45, 0.45]:
		for s in [[0.8, 0.85], [2.4, 0.4], [-2.7, 1.3]]:
			k.box(Vector3(x - 0.05, GROUND, s[0]), Vector3(0.1, 0.12, s[1]), HEDGE, HEDGE_TOP)
	k.box(Vector3(-0.45, GROUND, -2.95), Vector3(0.9, 0.16, 0.12), HEDGE, HEDGE_TOP)
	# Box trees clipped in balls on the near side of the place (low: they hide nothing).
	for x in [-0.45, 0.45]:
		_at(k, x, -1.27)
		k.block(Vector3.ZERO, Vector3(0.15, 0.1, 0.15), COPING)
		k.ball(Vector3(0, 0.2, 0), 0.115, HEDGE_TOP, 5, 9)
	# Round shrubs at the foot of the near walls.
	for i in 7:
		var h := CityTypes.hash2(i, 3, 88)
		var r := 0.08 + 0.015 * float(h % 4)
		_bush(k, -3.55, -2.4 + i * 0.86, r, h)
		_bush(k, -2.9 + i * 0.92 + (0.35 if i > 2 else 0.0), -3.08, r, h >> 4)


static func _bush(k: MeshKit, x: float, z: float, r: float, h: int) -> void:
	_at(k, x, z, GROUND, float(h % 7))
	k.xform.basis = k.xform.basis * Basis.from_scale(Vector3(1.0, 0.85, 1.0))
	k.ball(Vector3(0, r * 0.7, 0), r, HEDGE_TOP if h % 3 else Color("e58aa8"), 4, 7)


static func _cypress(k: MeshKit, x: float, z: float, s: float) -> void:
	_at(k, x, z, GROUND, x * 3.0 + z)
	k.cylinder(Vector3.ZERO, 0.035 * s, 0.03 * s, 0.1 * s, 5, TRUNK)
	k.cylinder(Vector3(0, 0.07 * s, 0), 0.07 * s, 0.15 * s, 0.2 * s, 8, CYPRESS)
	k.cylinder(Vector3(0, 0.27 * s, 0), 0.15 * s, 0.12 * s, 0.4 * s, 8, CYPRESS_LIGHT)
	k.cylinder(Vector3(0, 0.67 * s, 0), 0.12 * s, 0.06 * s, 0.36 * s, 8, CYPRESS)
	k.cylinder(Vector3(0, 1.03 * s, 0), 0.06 * s, 0.0, 0.26 * s, 8, CYPRESS_LIGHT)


static func _oak(k: MeshKit, x: float, z: float, s: float, leaves: Array[Color]) -> void:
	_at(k, x, z, GROUND, x)
	k.cylinder(Vector3.ZERO, 0.1 * s, 0.06 * s, 0.55 * s, 7, TRUNK)
	var blobs := [
		[0.0, 0.78, 0.0, 0.34], [0.27, 0.66, 0.08, 0.24], [-0.25, 0.68, 0.12, 0.25], [0.05, 0.64, -0.28, 0.25],
		[-0.08, 0.68, 0.28, 0.23], [0.1, 1.02, 0.04, 0.23], [-0.16, 0.96, -0.1, 0.19],
	]
	for i in blobs.size():
		var b: Array = blobs[i]
		k.ball(Vector3(b[0], b[1], b[2]) * s, float(b[3]) * s, leaves[i % 3], 5, 8)


static func _willow(k: MeshKit, x: float, z: float, s: float) -> void:
	_at(k, x, z, GROUND, 0.4)
	k.xform = k.xform.scaled_local(Vector3.ONE * s)
	k.cylinder(Vector3.ZERO, 0.1, 0.06, 0.8, 7, TRUNK)
	var greens: Array[Color] = [Color("7fa552"), Color("8fb45c"), Color("739a4c")]
	var keep := k.xform
	k.xform = keep * Transform3D(Basis.from_scale(Vector3(1.0, 0.72, 1.0)), Vector3(0, 1.0, 0))
	k.ball(Vector3.ZERO, 0.46, greens[0], 6, 11)
	k.ball(Vector3(0.1, 0.3, 0.04), 0.27, greens[1], 5, 8)
	k.ball(Vector3(-0.16, 0.24, -0.1), 0.24, greens[2], 5, 8)
	# Curtains of hanging branches, wide at the crown and thin at the foot, in two rings.
	for i in 22:
		var a := TAU * i / 22.0
		var h := CityTypes.hash2(i, 5, 31)
		var out := 0.43 if i % 2 == 0 else 0.35
		var drop := 0.56 + 0.06 * float(h % 5)
		k.xform = keep * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * out, 1.04 - drop, sin(a) * out))
		k.xform = k.xform * Transform3D(Basis.from_scale(Vector3(0.6, 1.0, 1.0)), Vector3.ZERO)
		k.cylinder(Vector3.ZERO, 0.03, 0.085, drop * 0.7, 6, greens[h % 3])
		k.cylinder(Vector3(0, drop * 0.7, 0), 0.085, 0.05, drop * 0.3, 6, greens[h % 3])
	k.xform = keep
