class_name BlockadeMeshes
extends RefCounted
## What stands between the vehicles and tents of the blockade of the Golden Gate (BridgeBlockade): concrete
## blocks, tank traps, razor wire, sandbags, light towers and the triage. Nobody is shown. One mesh in map units: the origin is the head of the bridge, on the middle lane;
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
const OLIVE := Color("5f6a42")

## Stretchers of the triage: x, z.
const STRETCHERS := [[-17.2, 4.05], [-16.4, 4.05], [-15.9, 4.05]]
## Light towers: x, z, way the lamps look (degrees).
const LIGHTS := [[-6.6, -3.9, 90], [-6.4, 4.3, 90], [-14.0, 3.1, 60], [-20.9, -2.4, 40]]
## Flares burning on the road: x, z.
const FLARES := [[-21.9, -1.0], [-21.6, 0.0], [-21.9, 1.0], [-3.1, -0.9], [-3.3, 0.0], [-3.1, 0.9]]


static func dressing() -> ArrayMesh:
	var k := MeshKit.new()
	_front_line(k)
	_wire(k, -12.5, -2.0, -5.6)
	_wire(k, -12.5, 2.9, 6.2)
	_checkpoint(k)
	_triage(k)
	_camp(k)
	for l in LIGHTS:
		_light_tower(k, l[0], l[1], deg_to_rad(l[2]))
	for f in FLARES:
		k.xform = Transform3D(Basis(Vector3.UP, f[0] * 5.0 + f[1]), Vector3(f[0], 0.02 + road_lift(f[1]), f[1]))
		k.box(Vector3(-0.07, 0, -0.012), Vector3(0.11, 0.024, 0.024), RED)
		k.neon(true)
		k.box(Vector3(0.04, -0.004, -0.016), Vector3(0.04, 0.034, 0.034), Color("ffd0b0"))
		k.neon(false)
	k.xform = Transform3D.IDENTITY
	return k.commit()


static func _at(k: MeshKit, x: float, z: float, yaw: float = 0.0, y: float = 0.0) -> void:
	k.xform = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y + road_lift(z), z))


## Height of the ground at `z`: the asphalt of the highway lies a bit above the grass.
static func road_lift(z: float) -> float:
	return HighwaySurface.LIFT if absf(z) < 1.5 else 0.0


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


# --- Triage: stretchers on a sheet, boxes ----------------------------------------------------------------
static func _triage(k: MeshKit) -> void:
	k.xform = Transform3D.IDENTITY
	k.box(Vector3(-17.5, 0, 3.72), Vector3(1.9, 0.014, 0.68), Color("3f74a8"))
	for i in STRETCHERS.size():
		var s: Array = STRETCHERS[i]
		_at(k, s[0], s[1])
		for x in [-0.07, 0.07]:
			k.box(Vector3(x - 0.008, 0.07, -0.21), Vector3(0.016, 0.016, 0.42), WIRE)
			for z in [-0.15, 0.13]:
				k.box(Vector3(x - 0.008, 0, z), Vector3(0.016, 0.07, 0.016), DARK)
		k.block(Vector3(0, 0.08, 0), Vector3(0.13, 0.015, 0.36), ORANGE)
	for c in [[-15.2, 4.35], [-15.2, 4.55]]:
		_crate(k, c[0], c[1], 0.15, WHITE)
		k.block(Vector3(0, 0.111, 0), Vector3(0.09, 0.006, 0.028), RED)
		k.block(Vector3(0, 0.111, 0), Vector3(0.028, 0.0065, 0.09), RED)


# --- Army camp: stores, map table, aerial ------------------------------------------------------------------------------
static func _camp(k: MeshKit) -> void:
	for c in [[-13.1, -3.5, 0.2], [-13.1, -3.75, 0.2], [-12.85, -3.55, 0.16], [-20.35, -3.4, 0.2], [-20.3, -3.7, 0.18]]:
		_crate(k, c[0], c[1], c[2], OLIVE)
	for i in 4:
		k.xform = Transform3D.IDENTITY
		k.cylinder(Vector3(-13.35 - (i % 2) * 0.12, 0, -3.95 - (i / 2) * 0.12), 0.05, 0.05, 0.15, 8, [RED, OLIVE][i % 2], DARK)
	# Map table.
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
