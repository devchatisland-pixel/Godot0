class_name SecretBaseMeshes
extends RefCounted
## The secret base of the desert (kind AIRBASE): runway, taxiways and apron, the big hangar with its
## secret, two camouflaged shelters, control tower, command block with radar dome, fuel depot and a
## guard post. Modelled along X (15.6 x 6.75), base at y = 0, front towards +Z; it is drawn at 0.75 and
## faces east, so the camera sees the -X and +Z sides: doors look at +Z, tall things stand at +X.
## MapExtras parks the F-111 on the runway centre line (z = -2) and holds the helicopter over the
## helipad; the jeep of MapPlacements stands before the guard post. Keep these spots where they are.
## Nothing here glows: a secret base is dark at night.

const HALF := 7.8
## Heights of the flat layers.
const Y_SAND := 0.012
const Y_ROAD := 0.022
const Y_LINE := 0.027

const RUNWAY_Z := -2.0
const RUNWAY_W := 1.7
const HELIPAD := Vector2(2.0, 1.6)
const GATE_X := -1.33

const GROUND := Color("d3b988")
const GROUND_EDGE := Color("c4a673")
const ASPHALT := Color("464a55")
const SHOULDER := Color("5c606b")
const TAXIWAY := Color("595d68")
const APRON := Color("bfbab0")
const JOINT := Color("a8a399")
const WHITE := Color("f3f2ee")
const YELLOW := Color("f0bf3a")
const RED := Color("cf4036")
const DARK := Color("383c46")
const STEEL := Color("9aa3ab")
const STEEL_DARK := Color("868f98")
const STEEL_INSIDE := Color("6a717b")
const CONCRETE := Color("cbc4b6")
const CONCRETE_DARK := Color("aea798")
const GLASS := Color("6f9fc0")
const GLASS_DARK := Color("44617a")
const KHAKI := Color("8a8358")
const SANDBAG := Color("b9a272")
const WOOD := Color("9a7448")
const CAMO: Array[Color] = [Color("a99565"), Color("7d8054"), Color("8e7449"), Color("c0a873")]


static func secret_base() -> ArrayMesh:
	var k := MeshKit.new()
	_ground(k)
	_runway(k)
	_apron(k)
	_hangar(k, -4.95, 1.15)
	_shelter(k, -2.35, 0.55, 3)
	_shelter(k, -0.75, 0.55, 8)
	_tower(k, 3.75, 0.15)
	_command(k)
	_radar_dome(k, 6.25, -0.32)
	_mast(k, 2.75, -0.62)
	_fuel(k)
	_gate(k)
	_stores(k)
	_guard_tower(k, -7.0, -0.55)
	_guard_tower(k, 7.15, 1.85)
	for p in [[-3.1, 0.1], [0.55, 0.05], [4.2, 2.95]]:
		_floodlight(k, p[0], p[1])
	k.xform = Transform3D.IDENTITY
	return k.commit()


static func _at(k: MeshKit, x: float, z: float, y: float = Y_SAND, yaw: float = 0.0) -> void:
	k.xform = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


## Flat rectangle between two corners (x, z), its top at `top`.
static func _flat(k: MeshKit, x0: float, z0: float, x1: float, z1: float, top: float, color: Color) -> void:
	k.box(Vector3(x0, 0, z0), Vector3(x1 - x0, top, z1 - z0), color)


# --- Numbers ----------------------------------------------------------------------------------
const SEGMENTS := {1: "bc", 3: "abgcd", 5: "afgcd", 6: "afgedc", 8: "abcdefg"}


## A number painted flat (XZ plane, its top towards -Z), each digit `h` high, centred on the origin.
static func _number(k: MeshKit, digits: Array, h: float, color: Color) -> void:
	var w := h * 0.52
	var t := h * 0.17
	var step := w + h * 0.22
	for i in digits.size():
		var x0 := (float(i) - (digits.size() - 1) * 0.5) * step - w * 0.5
		var boxes := {
			"a": [0.0, 0.0, w, t], "g": [0.0, (h - t) * 0.5, w, t], "d": [0.0, h - t, w, t],
			"f": [0.0, 0.0, t, h * 0.5], "e": [0.0, h * 0.5, t, h * 0.5],
			"b": [w - t, 0.0, t, h * 0.5], "c": [w - t, h * 0.5, t, h * 0.5],
		}
		for s in SEGMENTS[digits[i]]:
			var b: Array = boxes[s]
			k.box(Vector3(x0 + b[0], 0, b[1] - h * 0.5), Vector3(b[2], 0.004, b[3]), color)


# --- Ground, runway, taxiways, apron -------------------------------------------------------------
static func _ground(k: MeshKit) -> void:
	# Graded sand; it stops short of the south end, where the two T-55 stand.
	_flat(k, -7.3, -3.35, 7.3, 3.4, Y_SAND - 0.005, GROUND_EDGE)
	_flat(k, -7.2, -3.25, 7.2, 3.3, Y_SAND, GROUND)


static func _runway(k: MeshKit) -> void:
	var z0 := RUNWAY_Z - RUNWAY_W * 0.5
	var z1 := RUNWAY_Z + RUNWAY_W * 0.5
	_flat(k, -HALF, z0, HALF, z1, Y_ROAD - 0.004, SHOULDER)
	_flat(k, -HALF, z0 + 0.09, HALF, z1 - 0.09, Y_ROAD, ASPHALT)
	# Darker tyre marks where the aircraft touch down, and patches of newer asphalt.
	for s in [[-5.2, -2.14, 2.4], [-5.0, -1.93, 2.0], [2.9, -2.1, 2.3], [3.1, -1.9, 1.9]]:
		_flat(k, s[0], s[1], s[0] + s[2], s[1] + 0.07, Y_ROAD + 0.002, ASPHALT.darkened(0.18))
	for s in [[-3.3, -1.5, 0.7, 0.3], [0.3, -2.7, 0.9, 0.35], [5.0, -1.6, 0.5, 0.35]]:
		_flat(k, s[0], s[1], s[0] + s[2], s[1] + s[3], Y_ROAD + 0.001, ASPHALT.lightened(0.07))
	# Side lines, dashed centre line, threshold bars, aiming points, numbers.
	for z in [z0 + 0.14, z1 - 0.17]:
		_flat(k, -HALF + 0.15, z, HALF - 0.15, z + 0.03, Y_LINE, WHITE)
	var x := -5.3
	while x < 5.2:
		_flat(k, x, RUNWAY_Z - 0.02, x + 0.42, RUNWAY_Z + 0.02, Y_LINE, WHITE)
		x += 0.75
	for end in [-1.0, 1.0]:
		for i in 8:
			var z := RUNWAY_Z + (i - 3.5) * 0.165
			var bx: float = end * (HALF - 0.55)
			_flat(k, bx - 0.3, z - 0.045, bx + 0.3, z + 0.045, Y_LINE, WHITE)
		for side in [-1.0, 1.0]:
			var ax: float = end * 4.75
			_flat(k, ax - 0.3, RUNWAY_Z + side * 0.34 - 0.06, ax + 0.3, RUNWAY_Z + side * 0.34 + 0.06, Y_LINE, WHITE)
		_at(k, end * 6.25, RUNWAY_Z, Y_LINE - 0.004, end * PI * 0.5)
		_number(k, [3, 6] if end < 0.0 else [1, 8], 0.6, WHITE)
		k.xform = Transform3D.IDENTITY
	# Small runway markers (they are not lit), wind sock, distance boards.
	x = -7.4
	while x < 7.5:
		for z in [z0 - 0.06, z1 + 0.06]:
			k.block(Vector3(x, Y_SAND, z), Vector3(0.05, 0.045, 0.05), YELLOW)
		x += 1.2
	for b in [-3.6, 0.6, 3.9]:
		k.block(Vector3(b, Y_SAND, -3.1), Vector3(0.26, 0.2, 0.05), DARK, YELLOW)
		k.box(Vector3(b - 0.1, 0.06, -3.073), Vector3(0.2, 0.12, 0.004), WHITE)
	_at(k, 6.3, -3.08)
	k.block(Vector3.ZERO, Vector3(0.12, 0.03, 0.12), CONCRETE)
	k.block(Vector3.ZERO, Vector3(0.03, 0.62, 0.03), WHITE)
	k.xform = k.xform * Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, -PI * 0.5 - 0.2), Vector3(0, 0.6, 0))
	for i in 5:
		k.cylinder(Vector3(0, i * 0.075, 0), 0.062 - i * 0.007, 0.055 - i * 0.007, 0.075, 7, RED if i % 2 == 0 else WHITE)
	k.xform = Transform3D.IDENTITY


static func _apron(k: MeshKit) -> void:
	var edge := RUNWAY_Z + RUNWAY_W * 0.5 - 0.04
	# Two taxiways with wide corners, their yellow lines and hold bars.
	for tx in [-3.55, 1.4]:
		_flat(k, tx - 0.35, edge, tx + 0.35, 0.0, Y_ROAD - 0.002, TAXIWAY)
		k.flat_shape(PackedVector2Array([Vector2(tx - 0.75, edge), Vector2(tx + 0.75, edge), Vector2(tx + 0.35, edge + 0.4),
				Vector2(tx - 0.35, edge + 0.4)]), Y_ROAD - 0.001, TAXIWAY)
		_flat(k, tx - 0.02, RUNWAY_Z + 0.1, tx + 0.02, 0.4 if tx > 0.0 else 2.7, Y_LINE + 0.002, YELLOW)
		for z in [-0.72, -0.66]:
			_flat(k, tx - 0.33, z, tx + 0.33, z + 0.025, Y_LINE, YELLOW)
	# Concrete slabs with their joints.
	_flat(k, -6.75, -0.15, 3.05, 2.95, Y_ROAD - 0.001, APRON)
	_flat(k, 3.05, 1.55, 4.55, 2.95, Y_ROAD - 0.001, APRON)
	for i in 13:
		var x := -6.0 + i * 0.75
		_flat(k, x, -0.15, x + 0.018, 2.95, Y_ROAD + 0.001, JOINT)
	for i in 4:
		_flat(k, -6.75, 0.55 + i * 0.7, 3.05, 0.568 + i * 0.7, Y_ROAD + 0.001, JOINT)
	for s in [[-5.9, 2.55, 0.5, 0.24], [-0.4, 2.0, 0.35, 0.3], [0.3, 2.45, 0.3, 0.2]]: # oil stains
		k.disc(Vector3(s[0], Y_ROAD + 0.003, s[1]), Vector2(s[2], s[3]) * 0.6, 9, APRON.darkened(0.1))
	# Yellow line along the parking places, one branch to each door.
	_flat(k, -4.97, 2.66, HELIPAD.x, 2.7, Y_LINE, YELLOW)
	for x in [-4.95, -2.35, -0.75]:
		_flat(k, x - 0.02, 1.3 if x > -4.0 else 2.2, x + 0.02, 2.7, Y_LINE, YELLOW)
	# Helipad under the helicopter.
	var c := Vector3(HELIPAD.x, 0, HELIPAD.y)
	k.disc(c + Vector3(0, Y_LINE, 0), Vector2(0.86, 0.86), 32, YELLOW)
	k.disc(c + Vector3(0, Y_LINE + 0.003, 0), Vector2(0.8, 0.8), 32, TAXIWAY)
	k.disc(c + Vector3(0, Y_LINE + 0.006, 0), Vector2(0.62, 0.62), 32, WHITE)
	k.disc(c + Vector3(0, Y_LINE + 0.009, 0), Vector2(0.56, 0.56), 32, TAXIWAY)
	for side in [-1.0, 1.0]:
		k.box(c + Vector3(side * 0.2 - 0.05, Y_LINE + 0.006, -0.32), Vector3(0.1, 0.006, 0.64), WHITE)
	k.box(c + Vector3(-0.18, Y_LINE + 0.006, -0.05), Vector3(0.36, 0.006, 0.1), WHITE)


# --- Barrel vaults (hangar, shelters) ----------------------------------------------------------------
## Half outline of a vault from the right foot over the top to the left foot.
static func _vault(r: float, wall: float, rise: float, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(r, 0)])
	for i in steps + 1:
		var a := PI * float(i) / steps
		out.append(Vector2(cos(a) * r, wall + sin(a) * rise))
	out.append(Vector2(-r, 0))
	return out


## Curved wall along Z following `line`; `inside` draws the face that looks inwards.
static func _shell(k: MeshKit, line: PackedVector2Array, z0: float, z1: float, colors: Array[Color], inside: bool = false) -> void:
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		k.quad(Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1),
				-n if inside else n, colors[i % colors.size()])


## The big hangar: steel vault with ribs, number 51 over the half-open doors, a flying saucer rolled half out.
static func _hangar(k: MeshKit, x: float, z: float) -> void:
	var r := 1.6
	var l := 1.05 # half length
	var wall := 0.42
	var rise := 0.85
	var door := 1.05 # half width of the opening
	var door_h := 0.8
	_at(k, x, z, Y_ROAD)
	var line := _vault(r, wall, rise, 12)
	k.box(Vector3(-r - 0.08, 0, -l - 0.06), Vector3(r * 2 + 0.16, 0.035, l * 2 + 0.06), CONCRETE_DARK)
	_shell(k, line, -l, l, [STEEL, STEEL_DARK])
	_shell(k, _vault(r - 0.05, wall, rise - 0.05, 12), -l + 0.04, l - 0.03, [STEEL_INSIDE, STEEL_INSIDE.darkened(0.08)], true)
	for i in 6:
		var rz := -l + i * (l * 2 - 0.07) / 5.0
		_shell(k, _vault(r + 0.025, wall, rise + 0.025, 12), rz, rz + 0.07, [Color("b4bbc1")])
		for side in [-1.0, 1.0]:
			k.block(Vector3(side * (r + 0.02), 0, rz + 0.035), Vector3(0.09, 0.3, 0.09), CONCRETE)
	k.prism(line, -l, -l + 0.04, STEEL_DARK)
	# Front wall round the opening: two sides and the arch above.
	var arc := PackedVector2Array()
	for p in _vault(r, wall, rise, 24):
		arc.append(p)
	var cap := PackedVector2Array()
	var right := PackedVector2Array([Vector2(door, 0), Vector2(r, 0)])
	for p in arc:
		if p.y >= door_h:
			cap.append(p)
		elif p.x > 0.0 and p.y > 0.0:
			right.append(p)
	var cut := r * sqrt(1.0 - pow((door_h - wall) / rise, 2.0))
	right.append(Vector2(cut, door_h))
	right.append(Vector2(door, door_h))
	cap.insert(0, Vector2(cut, door_h))
	cap.append(Vector2(-cut, door_h))
	var left := PackedVector2Array()
	for i in range(right.size() - 1, -1, -1):
		left.append(Vector2(-right[i].x, right[i].y))
	k.prism(cap, l - 0.05, l, STEEL)
	k.prism(right, l - 0.05, l, STEEL)
	k.prism(left, l - 0.05, l, STEEL)
	k.box(Vector3(-1.5, door_h - 0.02, l), Vector3(3.0, 0.05, 0.05), DARK)
	# Sliding doors, half open, with a hazard stripe at their foot.
	for side in [-1.0, 1.0]:
		var cx: float = 1.22 if side > 0.0 else -1.3
		k.block(Vector3(cx, 0, l + 0.025), Vector3(0.72, door_h - 0.02, 0.03), Color("6d7f86"))
		for i in 4:
			k.block(Vector3(cx + (i - 1.5) * 0.18, 0.1, l + 0.043), Vector3(0.02, door_h - 0.14, 0.012), Color("5c6d74"))
		for i in 6:
			k.box(Vector3(cx - 0.36 + i * 0.12, 0.0, l + 0.041), Vector3(0.12, 0.08, 0.01), YELLOW if i % 2 == 0 else DARK)
	k.box(Vector3(-0.66, Y_LINE - Y_ROAD, -l + 0.05), Vector3(1.32, 0.035, l * 2 - 0.08), Color("8b9097"))
	# 51 on the arch, on a dark plate.
	var keep := k.xform
	k.box(Vector3(-0.31, 0.85, l), Vector3(0.62, 0.33, 0.012), DARK)
	k.xform = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.015, l + 0.012))
	_number(k, [5, 1], 0.25, WHITE)
	k.xform = keep
	# Ventilators on the ridge, windows on the sunny side.
	for i in 4:
		var vz := -0.75 + i * 0.5
		k.cylinder(Vector3(0, wall + rise - 0.01, vz), 0.06, 0.06, 0.08, 7, STEEL_DARK)
		k.cylinder(Vector3(0, wall + rise + 0.07, vz), 0.1, 0.03, 0.045, 7, Color("b4bbc1"))
	for i in 4:
		k.box(Vector3(-r - 0.012, 0.18, -0.86 + i * 0.4), Vector3(0.012, 0.16, 0.24), GLASS_DARK)
	_saucer(k, keep * Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.0, 0.98)))
	k.xform = keep


## The secret: a silver saucer on three legs.
static func _saucer(k: MeshKit, where: Transform3D) -> void:
	k.xform = where
	var silver := Color("d5dbe0")
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		k.block(Vector3(cos(a) * 0.26, 0, sin(a) * 0.26), Vector3(0.035, 0.2, 0.035), DARK)
	k.cylinder(Vector3(0, 0.16, 0), 0.24, 0.56, 0.1, 18, silver.darkened(0.12))
	k.cylinder(Vector3(0, 0.26, 0), 0.58, 0.58, 0.03, 18, Color("7fa08f"))
	k.cylinder(Vector3(0, 0.29, 0), 0.56, 0.24, 0.1, 18, silver)
	k.cylinder(Vector3(0, 0.39, 0), 0.2, 0.15, 0.08, 12, Color("7cc7b2"))
	k.cylinder(Vector3(0, 0.47, 0), 0.15, 0.04, 0.05, 12, Color("95dcc6"))


## Hardened shelter: thick concrete vault painted in camouflage, closed steel doors.
static func _shelter(k: MeshKit, x: float, z: float, salt: int) -> void:
	_at(k, x, z, Y_ROAD)
	var r := 0.66
	var l := 0.62
	var line := _vault(r, 0.12, 0.6, 10)
	# Camouflage: every panel of the vault its own colour.
	var bands := 5
	for b in bands:
		var colors: Array[Color] = []
		for i in line.size() - 1:
			colors.append(CAMO[CityTypes.hash2(i / 2, b, salt) % CAMO.size()])
		_shell(k, line, -l + b * l * 2.0 / bands, -l + (b + 1) * l * 2.0 / bands, colors)
	k.prism(line, -l - 0.01, -l, CAMO[0])
	k.prism(line, l - 0.02, l, CONCRETE)
	_shell(k, _vault(r + 0.03, 0.12, 0.63, 10), l - 0.1, l + 0.01, [CONCRETE])
	k.prism(_vault(r - 0.13, 0.1, 0.48, 10), l, l + 0.025, Color("66706f"))
	k.box(Vector3(-0.01, 0, l + 0.025), Vector3(0.02, 0.56, 0.008), DARK)
	for y in [0.14, 0.32]:
		k.box(Vector3(-0.46, y, l + 0.025), Vector3(0.92, 0.02, 0.01), Color("535c5b"))
	for i in 8:
		k.box(Vector3(-0.52 + i * 0.13, 0, l + 0.025), Vector3(0.13, 0.055, 0.014), YELLOW if i % 2 == 0 else DARK)
	# Blast walls beside the door, a vent on top.
	for side in [-1.0, 1.0]:
		k.block(Vector3(side * 0.7, 0, l + 0.12), Vector3(0.09, 0.26, 0.3), CONCRETE, Color("ddd7ca"))
	k.block(Vector3(0, 0.7, -0.25), Vector3(0.14, 0.09, 0.14), CONCRETE_DARK)


# --- Control tower -------------------------------------------------------------------------------
static func _tower(k: MeshKit, x: float, z: float) -> void:
	_at(k, x, z)
	k.block(Vector3.ZERO, Vector3(1.0, 0.03, 1.0), CONCRETE_DARK)
	k.block(Vector3(0, 0.03, 0), Vector3(0.84, 0.32, 0.8), CONCRETE)
	k.block(Vector3(0, 0.35, 0), Vector3(0.9, 0.035, 0.86), CONCRETE_DARK)
	for i in 3:
		k.box(Vector3(-0.426, 0.14, -0.3 + i * 0.22), Vector3(0.006, 0.12, 0.14), GLASS_DARK)
	k.box(Vector3(-0.32, 0.03, 0.4), Vector3(0.16, 0.24, 0.008), DARK)
	k.box(Vector3(-0.05, 0.14, 0.4), Vector3(0.36, 0.12, 0.006), GLASS_DARK)
	_at(k, x, z, Y_SAND, PI / 8.0)
	k.cylinder(Vector3(0, 0.38, 0), 0.25, 0.2, 0.85, 8, CONCRETE)
	for i in 2:
		k.cylinder(Vector3(0, 0.95 + i * 0.14, 0), 0.226 - i * 0.008, 0.222 - i * 0.008, 0.07, 8, RED)
	# Gallery with its rail, slanted glass, roof.
	k.cylinder(Vector3(0, 1.21, 0), 0.2, 0.4, 0.1, 8, CONCRETE_DARK)
	k.cylinder(Vector3(0, 1.31, 0), 0.43, 0.43, 0.035, 8, CONCRETE)
	k.cylinder(Vector3(0, 1.345, 0), 0.28, 0.29, 0.07, 8, CONCRETE)
	k.cylinder(Vector3(0, 1.415, 0), 0.285, 0.36, 0.23, 8, GLASS)
	var keep := k.xform
	for i in 8:
		var a := TAU * i / 8.0
		k.xform = keep * Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.31), Vector3(cos(a) * 0.287, 1.41, sin(a) * 0.287))
		k.block(Vector3.ZERO, Vector3(0.025, 0.25, 0.025), WHITE)
		k.xform = keep
		k.block(Vector3(cos(a), 0, sin(a)) * 0.41 + Vector3(0, 1.345, 0), Vector3(0.014, 0.11, 0.014), DARK)
		var b := a + TAU / 16.0
		var side := 0.41 * 2.0 * sin(PI / 8.0)
		k.xform = keep * Transform3D(Basis(Vector3.UP, -b), Vector3(cos(b), 0, sin(b)) * 0.41 * cos(PI / 8.0) + Vector3(0, 1.445, 0))
		k.box(Vector3(-0.007, 0, -side * 0.5), Vector3(0.014, 0.014, side), DARK)
	k.xform = keep
	k.cylinder(Vector3(0, 1.645, 0), 0.42, 0.42, 0.04, 8, WHITE)
	k.cylinder(Vector3(0, 1.685, 0), 0.38, 0.3, 0.035, 8, CONCRETE_DARK)
	# Radar bar and aerials on the roof.
	_at(k, x, z, Y_SAND + 1.72, 0.7)
	k.block(Vector3.ZERO, Vector3(0.05, 0.12, 0.05), DARK)
	k.box(Vector3(-0.24, 0.12, -0.03), Vector3(0.48, 0.09, 0.05), RED)
	k.block(Vector3(0.17, 0, 0.12), Vector3(0.016, 0.42, 0.016), DARK)
	k.block(Vector3(-0.15, 0, -0.14), Vector3(0.016, 0.3, 0.016), DARK)


# --- Command block, radar dome, mast ---------------------------------------------------------------
static func _command(k: MeshKit) -> void:
	_at(k, 5.85, 0.95)
	k.block(Vector3.ZERO, Vector3(2.1, 0.03, 1.05), CONCRETE_DARK)
	k.box(Vector3(-0.95, 0.03, -0.42), Vector3(1.9, 0.42, 0.84), CONCRETE)
	k.box(Vector3(-0.98, 0.45, -0.45), Vector3(1.96, 0.05, 0.9), CONCRETE_DARK, Color("bdb6a7"))
	k.box(Vector3(0.05, 0.5, -0.4), Vector3(0.85, 0.3, 0.72), CONCRETE)
	k.box(Vector3(0.02, 0.8, -0.43), Vector3(0.91, 0.04, 0.78), CONCRETE_DARK, Color("bdb6a7"))
	# Narrow strips of dark glass, blast door under a canopy.
	k.box(Vector3(-0.32, 0.24, 0.42), Vector3(1.2, 0.09, 0.008), GLASS_DARK)
	k.box(Vector3(0.12, 0.62, 0.32), Vector3(0.7, 0.1, 0.008), GLASS_DARK)
	k.box(Vector3(0.042, 0.62, -0.32), Vector3(0.008, 0.1, 0.56), GLASS_DARK)
	k.box(Vector3(-0.958, 0.24, -0.34), Vector3(0.008, 0.09, 0.68), GLASS_DARK)
	k.box(Vector3(-0.76, 0.03, 0.42), Vector3(0.28, 0.3, 0.012), DARK)
	k.box(Vector3(-0.82, 0.35, 0.42), Vector3(0.4, 0.03, 0.16), YELLOW)
	for i in 5:
		k.box(Vector3(-0.32 + i * 0.24 + 0.1, 0.06, 0.42), Vector3(0.035, 0.36, 0.022), CONCRETE_DARK)
	# On the roof: cooling units, pipes, two dishes.
	for i in 2:
		k.block(Vector3(-0.72 + i * 0.3, 0.5, -0.24), Vector3(0.22, 0.12, 0.2), STEEL)
		k.cylinder(Vector3(-0.72 + i * 0.3, 0.62, -0.24), 0.075, 0.075, 0.012, 9, DARK)
	k.box(Vector3(-0.85, 0.5, -0.06), Vector3(0.86, 0.03, 0.035), STEEL_DARK)
	_dish(k, Transform3D(Basis(Vector3.UP, -0.8), Vector3(5.72, Y_SAND + 0.5, 1.2)), 0.17)
	_dish(k, Transform3D(Basis(Vector3.UP, -0.35), Vector3(6.3, Y_SAND + 0.84, 1.0)), 0.2)
	# Flag beside the entrance.
	_at(k, 4.45, 1.9)
	k.block(Vector3.ZERO, Vector3(0.1, 0.04, 0.1), CONCRETE)
	k.block(Vector3.ZERO, Vector3(0.022, 0.95, 0.022), WHITE)
	k.box(Vector3(0.011, 0.73, -0.006), Vector3(0.3, 0.19, 0.012), Color("2f4a7c"))
	k.box(Vector3(0.011, 0.8, -0.008), Vector3(0.3, 0.05, 0.016), WHITE)


## Satellite dish on a foot, looking up over +Z.
static func _dish(k: MeshKit, where: Transform3D, r: float) -> void:
	k.xform = where
	k.block(Vector3.ZERO, Vector3(0.05, r * 0.9, 0.05), DARK)
	k.xform = where * Transform3D(Basis(Vector3.RIGHT, 0.85), Vector3(0, r * 0.95, 0))
	k.cylinder(Vector3(0, -0.02, 0), r * 0.25, r, r * 0.4, 12, WHITE, Color("d3d6da"))
	k.cylinder(Vector3(0, r * 0.4 - 0.018, 0), r * 0.82, r * 0.82, 0.003, 12, Color("b9bec5"))
	k.block(Vector3(0, r * 0.3, 0), Vector3(0.015, r * 0.7, 0.015), DARK)


static func _radar_dome(k: MeshKit, x: float, z: float) -> void:
	_at(k, x, z)
	k.cylinder(Vector3.ZERO, 0.48, 0.44, 0.55, 10, CONCRETE)
	k.cylinder(Vector3(0, 0.55, 0), 0.52, 0.52, 0.05, 10, CONCRETE_DARK)
	# The white ball: its facets alternate a little, like the panels of a real radome.
	var c := Vector3(0, 1.0, 0)
	var r := 0.52
	var rings := 8
	var segs := 14
	for i in rings:
		for j in segs:
			var a0 := PI * float(i) / rings
			var a1 := PI * float(i + 1) / rings
			var b0 := TAU * float(j) / segs
			var b1 := b0 + TAU / segs
			var p := [MeshKit._on_ball(a0, b0), MeshKit._on_ball(a0, b1), MeshKit._on_ball(a1, b1), MeshKit._on_ball(a1, b0)]
			var n: Vector3 = (p[0] + p[1] + p[2] + p[3]).normalized()
			k.quad(c + p[0] * r, c + p[1] * r, c + p[2] * r, c + p[3] * r, n, WHITE if (i + j) % 2 == 0 else Color("dfe3e6"))


## Lattice mast, red and white, with drums and stays.
static func _mast(k: MeshKit, x: float, z: float) -> void:
	_at(k, x, z)
	k.block(Vector3.ZERO, Vector3(0.36, 0.05, 0.36), CONCRETE)
	var levels := 7
	var h := 0.3
	for i in levels:
		var w := 0.12 - i * 0.012
		var c := RED if i % 2 == 0 else WHITE
		for p in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			k.block(Vector3(p.x * w, 0.05 + i * h, p.y * w), Vector3(0.026, h, 0.026), c)
		k.block(Vector3(0, 0.05 + (i + 1) * h - 0.02, 0), Vector3(w * 2 + 0.02, 0.022, w * 2 + 0.02), c)
	k.block(Vector3(0, 0.05 + levels * h, 0), Vector3(0.02, 0.32, 0.02), WHITE)
	for d in [[1.25, 0.6], [1.65, 2.4]]:
		_at(k, x, z, Y_SAND + d[0], d[1])
		k.xform = k.xform * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.08))
		k.cylinder(Vector3.ZERO, 0.1, 0.1, 0.07, 10, WHITE)


# --- Fuel depot --------------------------------------------------------------------------------------
static func _fuel(k: MeshKit) -> void:
	_at(k, 5.75, 2.65)
	k.block(Vector3.ZERO, Vector3(2.0, 0.02, 1.05), CONCRETE_DARK)
	for s in [[-1.0, -0.525, 2.0, 0.06], [-1.0, 0.465, 2.0, 0.06], [-1.0, -0.525, 0.06, 1.05], [0.94, -0.525, 0.06, 1.05]]:
		k.box(Vector3(s[0], 0, s[1]), Vector3(s[2], 0.11, s[3]), CONCRETE)
	var keep := k.xform
	for i in 3:
		var tz := -0.29 + i * 0.29
		for sx in [-0.55, 0.3]:
			k.block(Vector3(sx, 0.02, tz), Vector3(0.07, 0.1, 0.2), CONCRETE)
		k.xform = keep * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.52, 0.2, tz))
		k.cylinder(Vector3(0, -0.04, 0), 0.07, 0.12, 0.04, 12, WHITE)
		k.cylinder(Vector3.ZERO, 0.12, 0.12, 1.28, 12, WHITE)
		k.cylinder(Vector3(0, 0.2, 0), 0.123, 0.123, 0.09, 12, [RED, YELLOW, RED][i])
		k.cylinder(Vector3(0, 1.28, 0), 0.12, 0.07, 0.04, 12, Color("e2e1dc"))
		k.xform = keep
		k.block(Vector3(-0.1, 0.31, tz), Vector3(0.09, 0.04, 0.09), DARK)
	k.box(Vector3(0.66, 0.1, -0.4), Vector3(0.045, 0.045, 0.8), YELLOW)
	k.block(Vector3(0.75, 0.02, 0.2), Vector3(0.2, 0.26, 0.24), RED, WHITE)


# --- Guard post at the road of the jeep, stores, watchtowers ---------------------------------------------
static func _gate(k: MeshKit) -> void:
	k.xform = Transform3D.IDENTITY
	_flat(k, GATE_X - 0.34, 2.9, GATE_X + 0.34, 3.4, Y_ROAD - 0.003, TAXIWAY)
	_flat(k, GATE_X - 0.015, 2.95, GATE_X + 0.015, 3.2, Y_LINE, WHITE)
	# Booth.
	_at(k, GATE_X - 0.62, 3.12)
	k.block(Vector3.ZERO, Vector3(0.36, 0.04, 0.36), CONCRETE)
	k.block(Vector3(0, 0.04, 0), Vector3(0.29, 0.17, 0.29), WHITE)
	k.block(Vector3(0, 0.21, 0), Vector3(0.27, 0.13, 0.27), GLASS_DARK)
	for px in [-0.13, 0.13]:
		for pz in [-0.13, 0.13]:
			k.block(Vector3(px, 0.21, pz), Vector3(0.03, 0.13, 0.03), WHITE)
	k.block(Vector3(0, 0.34, 0), Vector3(0.4, 0.04, 0.4), RED, Color("dc5a4e"))
	# Barrier across the road, stop sign, concrete blocks and the yellow warning board.
	k.xform = Transform3D.IDENTITY
	k.block(Vector3(GATE_X - 0.38, Y_SAND, 3.16), Vector3(0.07, 0.17, 0.07), DARK)
	for i in 7:
		k.box(Vector3(GATE_X - 0.38 + i * 0.11, 0.155, 3.145), Vector3(0.11, 0.03, 0.03), RED if i % 2 == 0 else WHITE)
	for i in 5:
		var bx := GATE_X + 0.58 + i * 0.36
		k.block(Vector3(bx, Y_SAND, 3.2), Vector3(0.32, 0.05, 0.13), CONCRETE)
		k.block(Vector3(bx, Y_SAND + 0.05, 3.2), Vector3(0.32, 0.09, 0.06), CONCRETE)
	for i in 4:
		var bx := GATE_X - 1.05 - i * 0.36
		k.block(Vector3(bx, Y_SAND, 3.2), Vector3(0.32, 0.05, 0.13), CONCRETE)
		k.block(Vector3(bx, Y_SAND + 0.05, 3.2), Vector3(0.32, 0.09, 0.06), CONCRETE)
	_at(k, GATE_X + 0.5, 3.3)
	k.block(Vector3.ZERO, Vector3(0.025, 0.36, 0.025), DARK)
	k.box(Vector3(-0.14, 0.22, 0.012), Vector3(0.28, 0.2, 0.014), YELLOW)
	k.box(Vector3(-0.11, 0.36, 0.026), Vector3(0.22, 0.035, 0.004), RED)
	for i in 2:
		k.box(Vector3(-0.1, 0.305 - i * 0.045, 0.026), Vector3(0.2 - i * 0.05, 0.018, 0.004), DARK)


static func _stores(k: MeshKit) -> void:
	# Sandbag positions: before the helipad and at the near corner.
	_sandbags(k, 3.55, 2.95, 0.32, PI * 0.1, PI * 0.9)
	_sandbags(k, -6.75, 2.5, 0.3, PI * 0.35, PI * 1.35)
	# Crates, some under a tarpaulin, and fuel drums beside the hangar.
	for c in [[-3.05, 1.75, 0.24, 0.2, 0], [-3.03, 1.45, 0.2, 0.18, 0], [-3.05, 1.74, 0.17, 0.15, 1], [-3.0, 1.05, 0.3, 0.24, 2]]:
		_at(k, c[0], c[1], Y_ROAD + (0.2 if c[4] == 1 else 0.0), 0.12 * c[4])
		var color := KHAKI if c[4] == 2 else WOOD
		k.block(Vector3.ZERO, Vector3(c[2], c[3], c[2]), color, color.lightened(0.12))
		if c[4] != 2:
			k.block(Vector3(0, c[3] * 0.42, 0), Vector3(c[2] + 0.012, 0.03, c[2] + 0.012), color.darkened(0.2))
	k.xform = Transform3D.IDENTITY
	for i in 7:
		var row := i / 4
		k.cylinder(Vector3(0.38 + (i % 4) * 0.13, Y_ROAD, 0.42 + row * 0.13), 0.055, 0.055, 0.16, 8,
				[RED, Color("3f6f8f"), KHAKI][i % 3], DARK)
	# Camouflage net over a pile of stores, at the far end beside the runway.
	for i in 3:
		k.block(Vector3(-6.2 + i * 0.36, Y_SAND, -0.62), Vector3(0.3, 0.16 + 0.05 * (i % 2), 0.32), CAMO[i], CAMO[i].lightened(0.08))


static func _sandbags(k: MeshKit, x: float, z: float, r: float, from: float, to: float) -> void:
	var n := 8
	for row in 2:
		for i in n - row:
			var a := from + (to - from) * (float(i) + 0.5 * row) / float(n - 1)
			_at(k, x + cos(a) * r, z + sin(a) * r, Y_SAND + row * 0.06, -a)
			k.block(Vector3.ZERO, Vector3(0.09, 0.062, 0.14), SANDBAG if (i + row) % 2 == 0 else SANDBAG.darkened(0.09))


static func _guard_tower(k: MeshKit, x: float, z: float) -> void:
	_at(k, x, z)
	for px in [-0.15, 0.15]:
		for pz in [-0.15, 0.15]:
			k.block(Vector3(px, 0, pz), Vector3(0.035, 0.72, 0.035), DARK)
	for y in [0.25, 0.5]:
		for s in [-0.15, 0.15]:
			k.block(Vector3(0, y, s), Vector3(0.3, 0.02, 0.02), DARK)
			k.block(Vector3(s, y, 0), Vector3(0.02, 0.02, 0.3), DARK)
	k.block(Vector3(0, 0.72, 0), Vector3(0.46, 0.035, 0.46), WOOD)
	k.block(Vector3(0, 0.755, 0), Vector3(0.38, 0.13, 0.38), KHAKI)
	k.block(Vector3(0, 0.885, 0), Vector3(0.33, 0.13, 0.33), GLASS_DARK)
	for px in [-0.17, 0.17]:
		for pz in [-0.17, 0.17]:
			k.block(Vector3(px, 0.885, pz), Vector3(0.03, 0.13, 0.03), KHAKI)
	k.xform = k.xform * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, 1.015, 0))
	k.cylinder(Vector3.ZERO, 0.36, 0.05, 0.13, 4, KHAKI.darkened(0.15))


## Floodlight mast (it stays off).
static func _floodlight(k: MeshKit, x: float, z: float) -> void:
	_at(k, x, z)
	k.block(Vector3.ZERO, Vector3(0.1, 0.05, 0.1), CONCRETE)
	k.block(Vector3.ZERO, Vector3(0.03, 1.02, 0.03), STEEL)
	k.block(Vector3(0, 1.0, 0), Vector3(0.3, 0.03, 0.03), DARK)
	for i in 3:
		k.block(Vector3(-0.11 + i * 0.11, 1.02, 0.02), Vector3(0.085, 0.07, 0.05), Color("d9dcdc"))
