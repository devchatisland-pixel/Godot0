class_name DriveInMeshes
extends RefCounted
## The drive-in cinema on its 5x4 lot (model units = cells, the screen at the back, -Z, the
## entrance in the middle of the front, +Z): the screen between two towers with its title, two
## curved rows of bays with their speaker posts, a snack bar, the projection booth, the ticket
## booth with its barrier, the road sign, a fence and strings of bulbs.
## No cars in the model: MapExtras parks real ones in the bays (`car_spot`, `car_heading`).

const HALF := Vector2(2.4, 1.9)

const ASPHALT := Color("4a4d5c")
const RAMP := Color("3c3e4b")
const PAINT := Color("d9d9e2")
const CURB := Color("cfc8bd")
const WHITE := Color("f2efe8")
const CREAM := Color("f6e2b8")
const RED := Color("d8413c")
const DARK_RED := Color("a62f33")
const TEAL := Color("2f9e9a")
const NAVY := Color("252842")
const STEEL := Color("8b90a5")
const WOOD := Color("8a6a45")
const YELLOW := Color("ffd34d")
const PINK := Color("ff4f8b")
const CYAN := Color("4fd8ff")
const WARM := Color("ffcf7a")
const GLASS := Color("8fc6d6")

## Bays: the x of the six of a row, the z of the middle of each row, and how much the ends of a
## row come nearer the screen (z - CURVE * x * x).
const BAY_X: Array[float] = [-1.74, -1.1, -0.46, 0.46, 1.1, 1.74]
const ROW_Z: Array[float] = [-0.52, 0.4]
const CURVE := 0.06
## The point behind the screen the cars look at.
const FOCUS := Vector2(0.0, -5.0)

## A letter 5 dots high (3 wide, the N 5): its rows from the top, '1' = lit.
const LETTERS := {
	"A": ["010", "101", "111", "101", "101"], "C": ["111", "100", "100", "100", "111"],
	"D": ["110", "101", "101", "101", "110"], "E": ["111", "100", "110", "100", "111"],
	"I": ["111", "010", "010", "010", "111"], "K": ["101", "101", "110", "101", "101"],
	"N": ["10001", "11001", "10101", "10011", "10001"], "R": ["110", "101", "110", "101", "101"],
	"S": ["111", "100", "111", "001", "111"], "V": ["101", "101", "101", "101", "010"],
	"-": ["000", "000", "111", "000", "000"],
}


## Middle of bay `i` (0..5) of row `row` (0 = nearest the screen), from the middle of the lot.
static func car_spot(row: int, i: int) -> Vector2:
	var x := BAY_X[i]
	return Vector2(x, ROW_Z[row] - CURVE * x * x)


## Where the nose of the car in a bay looks: at the screen.
static func car_heading(spot: Vector2) -> Vector2:
	return (FOCUS - spot).normalized()


static func build() -> ArrayMesh:
	var k := MeshKit.new()
	_ground(k)
	_screen(k)
	_bays(k)
	_projection_booth(k)
	_snack_bar(k)
	_ticket_booth(k)
	_road_sign(k)
	_fence(k)
	_string_lights(k)
	return k.commit()


static func _ground(k: MeshKit) -> void:
	k.box(Vector3(-HALF.x, 0, -HALF.y), Vector3(HALF.x * 2.0, 0.02, HALF.y * 2.0), ASPHALT)
	# Curb round the lot, open at the entrance.
	for x: float in [-HALF.x, HALF.x - 0.05]:
		k.box(Vector3(x, 0, -HALF.y), Vector3(0.05, 0.04, HALF.y * 2.0), CURB)
	k.box(Vector3(-HALF.x, 0, -HALF.y), Vector3(HALF.x * 2.0, 0.04, 0.05), CURB)
	for x: float in [-HALF.x, 0.36]:
		k.box(Vector3(x, 0, HALF.y - 0.05), Vector3(HALF.x - 0.36, 0.04, 0.05), CURB)
	# Arrow painted in the entrance, pointing in.
	k.box(Vector3(-0.03, 0.02, 1.52), Vector3(0.06, 0.004, 0.28), PAINT)
	for side: float in [-1.0, 1.0]:
		k.xform = Transform3D(Basis(Vector3.UP, side * 0.7), Vector3(0, 0.02, 1.52))
		k.box(Vector3(-0.025, 0, 0), Vector3(0.05, 0.004, 0.16), PAINT)
	k.xform = Transform3D.IDENTITY


static func _screen(k: MeshKit) -> void:
	# A low stage under the screen, with a row of flowers.
	k.box(Vector3(-1.75, 0.02, -1.74), Vector3(3.5, 0.08, 0.22), CURB)
	for i in 22:
		var colors := [RED, YELLOW, PINK, WHITE]
		k.block(Vector3(-1.65 + i * 0.157, 0.1, -1.6), Vector3(0.07, 0.05, 0.07), colors[i % 4])
	# The screen: white frame, dark border, the film.
	k.box(Vector3(-1.66, 0.34, -1.82), Vector3(3.32, 1.72, 0.09), WHITE)
	k.box(Vector3(-1.6, 0.4, -1.735), Vector3(3.2, 1.6, 0.012), NAVY)
	k.panel(Vector3(-1.55, 0.425, -1.718), Vector3(3.1, 0, 0), Vector3(0, 1.55, 0), "movie")
	for x: float in [-1.1, 0.0, 1.1]:
		k.box(Vector3(x - 0.05, 0.02, -1.84), Vector3(0.1, 0.34, 0.08), STEEL)
	# Art deco towers on both sides: stepped top, red stripes, a ball.
	for side: float in [-1.0, 1.0]:
		var x := side * 1.84
		k.block(Vector3(x, 0.02, -1.75), Vector3(0.32, 2.0, 0.24), TEAL)
		k.block(Vector3(x, 2.02, -1.75), Vector3(0.22, 0.18, 0.18), CREAM)
		k.block(Vector3(x, 2.2, -1.75), Vector3(0.12, 0.14, 0.12), TEAL)
		for i in 3:
			k.block(Vector3(x, 0.55 + i * 0.5, -1.75), Vector3(0.34, 0.07, 0.26), RED)
		for dx: float in [-0.06, 0.06]:
			k.block(Vector3(x + dx, 0.02, -1.625), Vector3(0.035, 1.94, 0.012), CREAM)
		k.ball(Vector3(x, 2.4, -1.75), 0.07, YELLOW)
	# The title on top of the screen.
	k.box(Vector3(-0.95, 2.06, -1.8), Vector3(1.9, 0.4, 0.07), DARK_RED)
	k.box(Vector3(-0.99, 2.45, -1.81), Vector3(1.98, 0.04, 0.09), CREAM)
	_text(k, "DRIVE-IN", Vector3(0, 2.11, -1.724), 0.058, YELLOW)


static func _bays(k: MeshKit) -> void:
	for row in ROW_Z.size():
		for i in BAY_X.size():
			var p := car_spot(row, i)
			var turn := Basis(Vector3.UP, atan2(car_heading(p).x, car_heading(p).y))
			k.xform = Transform3D(turn, Vector3(p.x, 0.02, p.y))
			# The ramp under the front wheels (+Z = the nose) and the lines of the bay.
			k.box(Vector3(-0.27, 0, 0.14), Vector3(0.54, 0.018, 0.16), RAMP)
			for x: float in [-0.3, 0.29]:
				k.box(Vector3(x, 0, -0.34), Vector3(0.012, 0.004, 0.62), PAINT)
			# Speaker post by the driver's window.
			k.block(Vector3(0.255, 0, 0.03), Vector3(0.022, 0.2, 0.022), STEEL)
			k.block(Vector3(0.255, 0.18, 0.03), Vector3(0.06, 0.07, 0.05), RED)
	k.xform = Transform3D.IDENTITY


static func _projection_booth(k: MeshKit) -> void:
	k.block(Vector3(0, 0.02, 1.02), Vector3(0.44, 0.3, 0.34), CREAM)
	k.block(Vector3(0, 0.32, 1.02), Vector3(0.36, 0.2, 0.3), WHITE)
	k.block(Vector3(0, 0.52, 1.02), Vector3(0.48, 0.05, 0.4), RED)
	k.block(Vector3(0, 0.37, 0.865), Vector3(0.24, 0.1, 0.012), GLASS)
	# The lens, and a vent on the roof.
	k.glow(true)
	k.block(Vector3(0, 0.4, 0.855), Vector3(0.07, 0.05, 0.03), Color.WHITE)
	k.glow(false)
	k.block(Vector3(0.12, 0.57, 1.08), Vector3(0.08, 0.07, 0.08), STEEL)


static func _snack_bar(k: MeshKit) -> void:
	k.box(Vector3(1.12, 0.02, 1.1), Vector3(1.1, 0.4, 0.55), WHITE)
	k.box(Vector3(1.08, 0.42, 1.06), Vector3(1.18, 0.07, 0.63), RED)
	# Serving window with its counter, and the door.
	k.neon(true)
	k.box(Vector3(1.24, 0.16, 1.652), Vector3(0.56, 0.17, 0.008), WARM)
	k.neon(false)
	k.box(Vector3(1.22, 0.13, 1.65), Vector3(0.6, 0.035, 0.07), WOOD)
	k.box(Vector3(1.93, 0.02, 1.652), Vector3(0.18, 0.3, 0.008), TEAL)
	# Striped awning over the window.
	for i in 8:
		k.box(Vector3(1.2 + i * 0.08, 0.33, 1.65), Vector3(0.08, 0.035, 0.14), RED if i % 2 == 0 else WHITE)
	# Sign on the roof.
	k.box(Vector3(1.14, 0.49, 1.56), Vector3(0.72, 0.19, 0.04), NAVY)
	_text(k, "SNACKS", Vector3(1.5, 0.52, 1.605), 0.026, CYAN)
	# A giant tub of popcorn.
	var at := Vector3(2.04, 0.49, 1.34)
	k.cylinder(at, 0.1, 0.14, 0.27, 12, WHITE, YELLOW)
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		k.xform = Transform3D(Basis(Vector3.UP, -a), at)
		k.box(Vector3(0.108, 0.02, -0.025), Vector3(0.028, 0.22, 0.05), RED)
		k.xform = Transform3D.IDENTITY
		k.ball(at + d * 0.08 + Vector3(0, 0.29, 0), 0.05, CREAM, 4, 6)
	k.ball(at + Vector3(0, 0.32, 0), 0.07, YELLOW, 4, 8)
	# Two tables with parasols beside it.
	for p: Vector3 in [Vector3(0.82, 0.02, 1.34), Vector3(0.62, 0.02, 1.68)]:
		k.cylinder(p, 0.015, 0.015, 0.3, 6, STEEL)
		k.cylinder(p + Vector3(0, 0.13, 0), 0.09, 0.09, 0.018, 10, WHITE)
		k.cylinder(p + Vector3(0, 0.3, 0), 0.17, 0.0, 0.11, 10, TEAL if p.z > 1.5 else RED)


static func _ticket_booth(k: MeshKit) -> void:
	k.block(Vector3(-0.52, 0.02, 1.6), Vector3(0.24, 0.34, 0.24), CREAM)
	k.block(Vector3(-0.52, 0.36, 1.6), Vector3(0.33, 0.05, 0.33), RED)
	k.block(Vector3(-0.52, 0.41, 1.6), Vector3(0.18, 0.05, 0.18), DARK_RED)
	k.block(Vector3(-0.52, 0.17, 1.722), Vector3(0.16, 0.13, 0.008), GLASS)
	k.block(Vector3(-0.394, 0.17, 1.6), Vector3(0.008, 0.13, 0.16), GLASS)
	# The barrier, lifted to let the cars in.
	k.block(Vector3(-0.34, 0.02, 1.76), Vector3(0.06, 0.16, 0.06), STEEL)
	k.xform = Transform3D(Basis(Vector3.BACK, 0.55), Vector3(-0.34, 0.17, 1.76))
	for i in 6:
		k.box(Vector3(i * 0.1, -0.015, -0.015), Vector3(0.1, 0.03, 0.03), RED if i % 2 == 0 else WHITE)
	k.xform = Transform3D.IDENTITY


## The sign by the road, at the front left corner (where it hides nothing of the lot).
static func _road_sign(k: MeshKit) -> void:
	var x := -1.75
	for dx: float in [-0.36, 0.36]:
		k.block(Vector3(x + dx, 0.02, 1.62), Vector3(0.06, 0.95, 0.06), STEEL)
	k.box(Vector3(x - 0.54, 0.68, 1.6), Vector3(1.08, 0.34, 0.07), NAVY)
	k.box(Vector3(x - 0.56, 1.02, 1.59), Vector3(1.12, 0.035, 0.09), YELLOW)
	_text(k, "DRIVE-IN", Vector3(x, 0.75, 1.676), 0.031, PINK)
	# The programme board under it.
	k.box(Vector3(x - 0.42, 0.36, 1.61), Vector3(0.84, 0.27, 0.04), WHITE)
	for i in 3:
		k.box(Vector3(x - 0.32 + i * 0.03, 0.55 - i * 0.07, 1.652), Vector3(0.64 - i * 0.06, 0.025, 0.004), NAVY)
	# A star on top.
	k.neon(true)
	for i in 4:
		k.xform = Transform3D(Basis(Vector3.BACK, PI * i / 4.0), Vector3(x, 1.2, 1.63))
		k.box(Vector3(-0.13, -0.016, -0.016), Vector3(0.26, 0.032, 0.032), YELLOW)
	k.xform = Transform3D.IDENTITY
	k.neon(false)


static func _fence(k: MeshKit) -> void:
	# Both sides, and the front beside the entrance.
	for x: float in [-HALF.x + 0.09, HALF.x - 0.09]:
		for i in 9:
			k.block(Vector3(x, 0.02, -1.72 + i * 0.43), Vector3(0.035, 0.16, 0.035), WHITE)
		k.box(Vector3(x - 0.008, 0.12, -1.72), Vector3(0.016, 0.025, 3.44), WHITE)
	for run: Array in [[-2.31, -0.72], [0.36, 2.31]]:
		var from: float = run[0]
		var to: float = run[1]
		var n := int(ceil((to - from) / 0.43))
		for i in n + 1:
			k.block(Vector3(lerpf(from, to, float(i) / n), 0.02, 1.81), Vector3(0.035, 0.16, 0.035), WHITE)
		k.box(Vector3(from, 0.12, 1.802), Vector3(to - from, 0.025, 0.016), WHITE)


## Poles along both sides with a wire and its bulbs.
static func _string_lights(k: MeshKit) -> void:
	for x: float in [-HALF.x + 0.09, HALF.x - 0.09]:
		var poles: Array[float] = [-1.55, -0.45, 0.65, 1.75]
		for z in poles:
			k.block(Vector3(x, 0.02, z), Vector3(0.04, 0.6, 0.04), STEEL)
		for s in poles.size() - 1:
			# The wire sags between two poles: three straight pieces.
			var pts: Array[Vector3] = []
			for j in 4:
				var t := j / 3.0
				pts.append(Vector3(x, 0.61 - 0.09 * 4.0 * t * (1.0 - t), lerpf(poles[s], poles[s + 1], t)))
			for j in 3:
				var d := pts[j + 1] - pts[j]
				k.xform = Transform3D(Basis(Vector3.RIGHT, -atan2(d.y, d.z)), pts[j])
				k.box(Vector3(-0.005, -0.005, 0), Vector3(0.01, 0.01, d.length()), NAVY)
			k.xform = Transform3D.IDENTITY
			k.glow(true)
			for j in [1, 2]:
				k.block(pts[j] - Vector3(0, 0.05, 0), Vector3(0.045, 0.045, 0.045), Color.WHITE)
			k.glow(false)


## `text` in lit dot letters standing on the front (+Z), centred at `at` (its bottom), `px` the
## size of one dot.
static func _text(k: MeshKit, text: String, at: Vector3, px: float, color: Color) -> void:
	var dots := -1   # one empty column between two letters, none after the last
	for c in text:
		dots += String(LETTERS[c][0]).length() + 1
	var x := at.x - dots * px * 0.5
	k.neon(true)
	for c in text:
		var rows: Array = LETTERS[c]
		var wide := String(rows[0]).length()
		for r in rows.size():
			for col in wide:
				if rows[r][col] == "1":
					k.box(Vector3(x + col * px, at.y + (4 - r) * px, at.z - 0.006), Vector3(px, px, 0.012), color)
		x += (wide + 1) * px
	k.neon(false)
