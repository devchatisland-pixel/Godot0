class_name BlockadeMeshes
extends RefCounted
## What stands between the vehicles and tents of the blockade of the Golden Gate (BridgeBlockade): concrete
## blocks, tank traps, razor wire, sandbags, light towers, triage, fire hoses, and the crews (soldiers,
## firefighters, medics). One mesh in map units: the origin is the head of the bridge, on the middle lane;
## the highway comes from -X (three lanes, z from -1.5 to 1.5), the bridge starts at +X.

const Base := preload("res://scripts/procedural/secret_base_meshes.gd")

const CONCRETE := Color("c4beb1")
const CONCRETE_DARK := Color("a39d91")
const STEEL := Color("5d5148")
const WIRE := Color("a7adb3")
const DARK := Color("33363d")
const WHITE := Color("f3f2ee")
const RED := Color("d23a30")
const ORANGE := Color("ef7d2c")
const YELLOW := Color("f0c02f")
const MUD := Color("7d6b45")
const OLIVE := Color("5f6a42")
const SKIN := Color("d9a27c")
const HOSE := Color("d8c06a")

enum Crew { SOLDIER, FIREFIGHTER, MEDIC }
## Trousers, jacket, helmet of each crew.
const CLOTHES := {
	Crew.SOLDIER: [Color("4d5636"), Color("66704a"), Color("49522f")],
	Crew.FIREFIGHTER: [Color("33342f"), Color("d9b23c"), Color("c8352c")],
	Crew.MEDIC: [Color("2f4a78"), Color("f0eee8"), Color("d8453b")],
}
## Crews: x, z, way they look (degrees, 0 = +Z, 90 = +X), crew.
const PEOPLE := [
	# Soldiers behind the sandbags and beside the tanks, looking at the bridge.
	[-5.2, -2.75, 90, Crew.SOLDIER], [-5.35, -2.35, 80, Crew.SOLDIER], [-5.3, 2.35, 95, Crew.SOLDIER],
	[-5.15, 2.75, 100, Crew.SOLDIER], [-8.4, -0.35, 90, Crew.SOLDIER], [-8.5, 0.35, 75, Crew.SOLDIER],
	[-12.0, -1.9, -90, Crew.SOLDIER], [-12.0, 0.45, -80, Crew.SOLDIER], [-15.2, -2.35, 30, Crew.SOLDIER],
	[-17.4, -2.45, -20, Crew.SOLDIER], [-14.0, -2.3, 200, Crew.SOLDIER],
	# Firefighters round their trucks and on the hoses.
	[-12.9, -0.85, 90, Crew.FIREFIGHTER], [-13.35, -0.7, 80, Crew.FIREFIGHTER], [-14.7, 0.1, 60, Crew.FIREFIGHTER],
	[-18.0, -0.1, 90, Crew.FIREFIGHTER], [-18.4, -0.2, 45, Crew.FIREFIGHTER], [-13.2, 0.95, 100, Crew.FIREFIGHTER],
	# Medics between the ambulances and the tents.
	[-19.55, 3.85, 0, Crew.MEDIC], [-18.35, 3.75, 40, Crew.MEDIC], [-16.75, 3.8, -30, Crew.MEDIC],
	[-15.55, 4.1, -80, Crew.MEDIC], [-14.9, 2.6, -60, Crew.MEDIC],
]
## Stretchers of the triage: x, z, occupied.
const STRETCHERS := [[-19.2, 4.05, true], [-18.7, 4.05, true], [-17.2, 4.05, true], [-16.4, 4.05, false], [-15.9, 4.05, true]]
## Light towers: x, z, way the lamps look (degrees).
const LIGHTS := [[-6.6, -3.9, 90], [-6.4, 4.3, 90], [-14.0, 3.1, 60], [-20.9, -2.4, 40]]
## Flares burning on the road: x, z.
const FLARES := [[-21.9, -1.0], [-21.6, 0.0], [-21.9, 1.0], [-3.1, -0.9], [-3.3, 0.0], [-3.1, 0.9]]


static func dressing() -> ArrayMesh:
	var k := MeshKit.new()
	_tracks(k)
	_front_line(k)
	_wire(k, -12.5, -2.0, -5.6)
	_wire(k, -12.5, 2.9, 6.2)
	_checkpoint(k)
	_triage(k)
	_hoses(k)
	_camp(k)
	for l in LIGHTS:
		_light_tower(k, l[0], l[1], deg_to_rad(l[2]))
	for f in FLARES:
		k.xform = Transform3D(Basis(Vector3.UP, f[0] * 5.0 + f[1]), Vector3(f[0], 0.02 + road_lift(f[1]), f[1]))
		k.box(Vector3(-0.07, 0, -0.012), Vector3(0.11, 0.024, 0.024), RED)
		k.neon(true)
		k.box(Vector3(0.04, -0.004, -0.016), Vector3(0.04, 0.034, 0.034), Color("ffd0b0"))
		k.neon(false)
	for p in PEOPLE:
		_person(k, p[0], p[1], deg_to_rad(p[2]), p[3])
	k.xform = Transform3D.IDENTITY
	return k.commit()


static func _at(k: MeshKit, x: float, z: float, yaw: float = 0.0, y: float = 0.0) -> void:
	k.xform = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y + road_lift(z), z))


## Height of the ground at `z`: the asphalt of the highway lies a bit above the grass.
static func road_lift(z: float) -> float:
	return HighwaySurface.LIFT if absf(z) < 1.5 else 0.0


# --- Ground: tracks of the tanks in the grass -----------------------------------------------------------
static func _tracks(k: MeshKit) -> void:
	k.xform = Transform3D.IDENTITY
	# From the road out to the tanks of both verges.
	for t in [[-10.4, -1.75, -6.9, -2.95], [-10.6, 1.75, -7.2, 2.95]]:
		var a := Vector2(t[0], t[1])
		var b := Vector2(t[2], t[3])
		var n := (b - a).normalized().orthogonal()
		for side in [-1.0, 1.0]:
			var o: Vector2 = n * (0.19 * side)
			var w := n * 0.055
			k.flat_shape(PackedVector2Array([a + o - w, b + o - w, b + o + w, a + o + w]), 0.012, MUD)
	# Trodden ground of the camp and of the triage.
	for d in [[-16.6, -2.55, 2.6, 0.42], [-17.6, 4.3, 3.1, 0.85]]:
		k.disc(Vector3(d[0], 0.008, d[1]), Vector2(d[2], d[3]), 18, Color("a99a63"))


# --- The front line, before the bridge --------------------------------------------------------------------
static func _front_line(k: MeshKit) -> void:
	# Two staggered rows of concrete blocks across the lanes.
	for i in 5:
		_block(k, -4.1, -1.35 + i * 0.68, 0.0, i % 2 == 0)
	for i in 4:
		_block(k, -4.65, -1.02 + i * 0.68, 0.0, i % 2 == 1)
	# Tank traps on the road and on both verges.
	for h in [[-3.45, -1.1], [-3.5, -0.4], [-3.45, 0.35], [-3.5, 1.05], [-4.1, -2.15], [-4.2, -2.75], [-4.3, -3.35],
			[-4.0, 2.2], [-3.9, 2.8], [-3.95, 3.4]]:
		_hedgehog(k, h[0], h[1])
	# Sandbag positions of the soldiers and before the tanks of the verges, open to the west.
	for s in [[-5.1, -2.55, 0.42], [-5.1, 2.55, 0.42], [-8.2, 0.0, 0.5]]:
		Base._sandbags(k, s[0], s[1], s[2], -PI * 0.5, PI * 0.5)
	for s in [[-8.5, 0.0], [-5.3, -2.55], [-5.3, 2.55]]:
		_crate(k, s[0] - 0.12, s[1], 0.14, OLIVE)


## Concrete block (New Jersey barrier) standing along Z.
static func _block(k: MeshKit, x: float, z: float, yaw: float, striped: bool) -> void:
	_at(k, x, z, yaw)
	k.block(Vector3.ZERO, Vector3(0.17, 0.05, 0.6), CONCRETE_DARK)
	k.block(Vector3(0, 0.05, 0), Vector3(0.09, 0.13, 0.6), CONCRETE)
	if striped:
		for i in 4:
			for side in [-1.0, 1.0]:
				k.block(Vector3(side * 0.046, 0.09, -0.225 + i * 0.15), Vector3(0.006, 0.055, 0.075), RED if i % 2 == 0 else WHITE)


## Tank trap: three crossed steel beams.
static func _hedgehog(k: MeshKit, x: float, z: float) -> void:
	for i in 3:
		var b := Basis(Vector3.UP, TAU * i / 3.0 + x * 9.0 + z * 4.0) * Basis(Vector3.BACK, 0.62)
		k.xform = Transform3D(b, Vector3(x, 0.13 + road_lift(z), z))
		k.box(Vector3(-0.23, -0.02, -0.02), Vector3(0.46, 0.04, 0.04), STEEL if i > 0 else STEEL.lightened(0.12))


## Roll of razor wire along Z at x, from z0 to z1, on short posts.
static func _wire(k: MeshKit, x: float, z0: float, z1: float) -> void:
	var length := absf(z1 - z0)
	var way := signf(z1 - z0)
	var turns := int(length / 0.13)
	var sides := 6
	var r := 0.11
	for i in turns * sides:
		var a0 := TAU * float(i) / sides
		var a1 := TAU * float(i + 1) / sides
		var p0 := Vector3(cos(a0) * r, r + sin(a0) * r, way * length * float(i) / (turns * sides))
		var p1 := Vector3(cos(a1) * r, r + sin(a1) * r, way * length * float(i + 1) / (turns * sides))
		k.xform = Transform3D(Basis.looking_at(p1 - p0, Vector3.UP if absf((p1 - p0).normalized().y) < 0.95 else Vector3.BACK),
				Vector3(x, 0.01, z0) + p0)
		k.box(Vector3(-0.006, -0.006, -p0.distance_to(p1)), Vector3(0.012, 0.012, p0.distance_to(p1)), WIRE)
	for i in 5:
		_at(k, x, z0 + (z1 - z0) * i / 4.0)
		k.block(Vector3.ZERO, Vector3(0.028, 0.3, 0.028), DARK)


# --- The checkpoint on the city side: no-entry signs, blocks -------------------------------------------------
static func _checkpoint(k: MeshKit) -> void:
	for z in [-1.85, 1.85]:
		_at(k, -21.2, z)
		k.block(Vector3.ZERO, Vector3(0.16, 0.03, 0.16), DARK)
		k.block(Vector3.ZERO, Vector3(0.03, 0.5, 0.03), WIRE)
		for side in [-1.0, 1.0]:
			k.xform = Transform3D(Basis(Vector3.UP, side * PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(-21.2, 0.52, z))
			k.cylinder(Vector3(0, 0.012, 0), 0.15, 0.15, 0.012, 16, RED)
			k.box(Vector3(-0.1, 0.024, -0.025), Vector3(0.2, 0.006, 0.05), WHITE)
	for z in [-1.2, 0.0, 1.2]:
		_block(k, -11.4, z, 0.0, true)


# --- Triage: stretchers on a sheet, drips, boxes ----------------------------------------------------------------
static func _triage(k: MeshKit) -> void:
	k.xform = Transform3D.IDENTITY
	k.box(Vector3(-19.5, 0, 3.72), Vector3(1.1, 0.014, 0.68), Color("d9642e"))
	k.box(Vector3(-17.5, 0, 3.72), Vector3(1.9, 0.014, 0.68), Color("3f74a8"))
	for i in STRETCHERS.size():
		var s: Array = STRETCHERS[i]
		_at(k, s[0], s[1])
		for x in [-0.07, 0.07]:
			k.box(Vector3(x - 0.008, 0.07, -0.21), Vector3(0.016, 0.016, 0.42), WIRE)
			for z in [-0.15, 0.13]:
				k.box(Vector3(x - 0.008, 0, z), Vector3(0.016, 0.07, 0.016), DARK)
		k.block(Vector3(0, 0.08, 0), Vector3(0.13, 0.015, 0.36), ORANGE)
		if s[2]:
			k.block(Vector3(0, 0.095, 0.03), Vector3(0.1, 0.05, 0.25), WHITE if i % 2 == 0 else Color("9fb8cf"))
			k.ball(Vector3(0, 0.125, -0.14), 0.033, SKIN, 4, 6)
			k.block(Vector3(0.13, 0, -0.16), Vector3(0.012, 0.36, 0.012), WIRE)
			k.block(Vector3(0.13, 0.29, -0.14), Vector3(0.035, 0.055, 0.015), Color("cfe6ee"))
	for c in [[-15.2, 4.35], [-15.2, 4.55], [-20.0, 4.4]]:
		_crate(k, c[0], c[1], 0.15, WHITE)
		k.block(Vector3(0, 0.111, 0), Vector3(0.09, 0.006, 0.028), RED)
		k.block(Vector3(0, 0.111, 0), Vector3(0.028, 0.0065, 0.09), RED)


# --- Fire hoses: from the trucks through the barriers --------------------------------------------------------------
static func _hoses(k: MeshKit) -> void:
	for line in [
		[Vector2(-15.9, -0.35), Vector2(-15.3, -1.1), Vector2(-14.3, -1.2), Vector2(-13.6, -0.9), Vector2(-12.95, -0.8)],
		[Vector2(-18.5, 0.75), Vector2(-17.4, 0.15), Vector2(-16.0, 0.2), Vector2(-14.9, 0.4), Vector2(-14.1, 0.95), Vector2(-13.2, 0.95)],
	]:
		# Rounded through the points.
		var pts := PackedVector2Array()
		for i in line.size() - 1:
			var a: Vector2 = line[maxi(i - 1, 0)]
			var d: Vector2 = line[mini(i + 2, line.size() - 1)]
			for j in 5:
				pts.append((line[i] as Vector2).cubic_interpolate(line[i + 1], a, d, float(j) / 5.0))
		pts.append(line[line.size() - 1])
		for i in pts.size() - 1:
			var way := pts[i + 1] - pts[i]
			_at(k, pts[i].x, pts[i].y, -way.angle(), 0.022)
			k.box(Vector3(0, 0, -0.019), Vector3(way.length() + 0.012, 0.024, 0.038), HOSE)
		# The nozzle, held up towards the bridge.
		var tip := pts[pts.size() - 1]
		k.xform = Transform3D(Basis(Vector3.BACK, 0.75), Vector3(tip.x, 0.03 + road_lift(tip.y), tip.y))
		k.box(Vector3(0, 0, -0.016), Vector3(0.24, 0.03, 0.032), HOSE)
		k.box(Vector3(0.24, 0.002, -0.013), Vector3(0.07, 0.026, 0.026), RED)


# --- Army camp: stores, map table, aerial ------------------------------------------------------------------------------
static func _camp(k: MeshKit) -> void:
	for c in [[-13.1, -3.5, 0.2], [-13.1, -3.75, 0.2], [-12.85, -3.55, 0.16], [-20.35, -3.4, 0.2], [-20.3, -3.7, 0.18]]:
		_crate(k, c[0], c[1], c[2], OLIVE)
	for i in 4:
		k.xform = Transform3D.IDENTITY
		k.cylinder(Vector3(-13.35 - (i % 2) * 0.12, 0, -3.95 - (i / 2) * 0.12), 0.05, 0.05, 0.15, 8, [RED, OLIVE][i % 2], DARK)
	# Map table with two crew round it.
	_at(k, -14.45, -2.6, 0.2)
	k.block(Vector3(0, 0.13, 0), Vector3(0.34, 0.015, 0.2), OLIVE, Color("e9e2c8"))
	for x in [-0.15, 0.15]:
		for z in [-0.08, 0.08]:
			k.block(Vector3(x, 0, z), Vector3(0.014, 0.13, 0.014), DARK)
	k.block(Vector3(-0.05, 0.146, 0.01), Vector3(0.1, 0.002, 0.05), Color("6fa3c4"))
	k.block(Vector3(0.08, 0.146, -0.03), Vector3(0.03, 0.02, 0.02), RED)
	# Radio aerial with its dish.
	_at(k, -20.7, -3.9, 0.4)
	k.block(Vector3.ZERO, Vector3(0.16, 0.06, 0.16), DARK)
	k.block(Vector3.ZERO, Vector3(0.026, 1.25, 0.026), WIRE)
	for i in 3:
		k.block(Vector3(0, 0.95 + i * 0.12, 0), Vector3(0.32 - i * 0.08, 0.014, 0.014), DARK)


static func _crate(k: MeshKit, x: float, z: float, s: float, color: Color) -> void:
	_at(k, x, z, x * 3.0 + z)
	k.block(Vector3.ZERO, Vector3(s * 1.25, 0.11, s), color, color.lightened(0.1))
	k.block(Vector3(0, 0.07, 0), Vector3(s * 1.25 + 0.008, 0.012, s + 0.008), color.darkened(0.25))


## Mobile light tower: trailer with a generator, mast and four lamps, lit at night.
static func _light_tower(k: MeshKit, x: float, z: float, yaw: float) -> void:
	_at(k, x, z, yaw)
	k.block(Vector3(0, 0.05, 0), Vector3(0.2, 0.13, 0.3), YELLOW, YELLOW.lightened(0.15))
	k.block(Vector3(0, 0.08, 0.152), Vector3(0.13, 0.07, 0.006), DARK)
	for side in [-1.0, 1.0]:
		k.block(Vector3(side * 0.11, 0, 0), Vector3(0.03, 0.09, 0.09), DARK)
		k.block(Vector3(side * 0.17, 0, -0.12), Vector3(0.16, 0.015, 0.02), DARK)
	k.block(Vector3(0, 0.18, -0.1), Vector3(0.035, 1.0, 0.035), WIRE)
	k.block(Vector3(0, 1.16, -0.1), Vector3(0.36, 0.022, 0.022), DARK)
	for i in 4:
		var lx := (i % 2) * 0.2 - 0.1
		var ly := 1.18 + (i / 2) * 0.11
		k.block(Vector3(lx, ly, -0.1), Vector3(0.17, 0.095, 0.04), DARK)
		k.glow(true)
		k.block(Vector3(lx, ly + 0.012, -0.076), Vector3(0.145, 0.07, 0.01), WHITE)
		k.glow(false)


# --- Crews --------------------------------------------------------------------------------------------------------------
static func _person(k: MeshKit, x: float, z: float, yaw: float, crew: int) -> void:
	var c: Array = CLOTHES[crew]
	_at(k, x, z, yaw, 0.012)
	for side in [-1.0, 1.0]:
		k.block(Vector3(side * 0.026, 0, 0), Vector3(0.036, 0.135, 0.045), c[0])
	k.block(Vector3(0, 0.13, 0), Vector3(0.105, 0.12, 0.062), c[1])
	k.ball(Vector3(0, 0.278, 0), 0.031, SKIN, 4, 6)
	k.cylinder(Vector3(0, 0.285, 0), 0.042, 0.022, 0.034, 7, c[2])
	var keep := k.xform
	for side in [-1.0, 1.0]:
		# Arms: down, or forward to hold a rifle, a hose, a bag.
		k.xform = keep * Transform3D(Basis(Vector3.RIGHT, -0.95), Vector3(side * 0.066, 0.24, 0))
		k.block(Vector3(0, -0.11, 0), Vector3(0.028, 0.11, 0.032), (c[1] as Color).darkened(0.08))
	k.xform = keep
	match crew:
		Crew.SOLDIER:
			k.box(Vector3(-0.05, 0.165, 0.075), Vector3(0.03, 0.022, 0.17), DARK)
			k.block(Vector3(0, 0.15, -0.045), Vector3(0.075, 0.09, 0.035), OLIVE)
		Crew.FIREFIGHTER:
			k.block(Vector3(0, 0.165, 0), Vector3(0.109, 0.016, 0.066), Color("eef0d8"))
			k.block(Vector3(0, 0.14, -0.048), Vector3(0.045, 0.1, 0.035), Color("e0a62e"))
		Crew.MEDIC:
			k.block(Vector3(0, 0.185, 0.032), Vector3(0.045, 0.014, 0.004), RED)
			k.block(Vector3(0, 0.17, 0.032), Vector3(0.014, 0.045, 0.004), RED)
