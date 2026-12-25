class_name SiteMeshes
extends RefCounted
## Things built for one place of the map (FinalEdits puts them there): the concrete pier and the
## helicopter landing zone of the prison island, the parking lot of the stadium and the driveway of
## the burger restaurant beside the mountain. Units = cells (a metre is 0.17), base at y = 0, centred.

const PIER := "concrete_pier"
const HELIPAD := "prison_helipad"
const PARKING := "stadium_parking"
const DRIVEWAY := "burger_driveway"
## Drawn as they are from far away too: they are flat, a box in their place would be a wall.
const FLAT := [PIER, HELIPAD, PARKING]

const CONCRETE := Color("c6c2ba")
const CONCRETE_DARK := Color("9d998f")
const JOINT := Color("a9a59b")
const RUBBER := Color("33363d")
const STEEL := Color("aab2ba")
const YELLOW := Color("e8b93a")
const WHITE := Color("f1f1ee")
const RED := Color("cf4036")
const TARMAC := Color("5d616c")
const ROAD := Color("6a6e82")
const KERB := Color("ccd0e8")
const LINE := Color("e6e8f0")
const BLUE := Color("4a7fc4")


static func build_all(lib: ModelLibrary) -> void:
	lib.add_named(PIER, concrete_pier())
	lib.add_named(HELIPAD, helipad())
	lib.add_named(PARKING, parking())
	lib.add_named(DRIVEWAY, driveway())


## Flat rectangle between two corners (x, z), its top at `top`.
static func _flat(k: MeshKit, x0: float, z0: float, x1: float, z1: float, top: float, color: Color, from: float = 0.0) -> void:
	k.box(Vector3(x0, from, z0), Vector3(x1 - x0, top - from, z1 - z0), color)


# --- The pier of the prison ------------------------------------------------------------------------
## Runs out along +Z: a ramp on the shore, a jetty on piles, a wider head where the boats moor.
const DECK := 0.2
const PIER_END := 2.95
const HEAD_Z := 1.3
const STEM := 0.62
const HEAD := 1.38


static func concrete_pier() -> ArrayMesh:
	var k := MeshKit.new()
	var under := DECK - 0.075
	# Ramp from the footpath up to the deck, with its two cheeks.
	k.quad(Vector3(-STEM, 0.012, -PIER_END), Vector3(STEM, 0.012, -PIER_END), Vector3(STEM, DECK, -2.25), Vector3(-STEM, DECK, -2.25),
			Vector3(0, 0.96, -0.26), CONCRETE.darkened(0.04))
	for s: float in [-1.0, 1.0]:
		k.quad(Vector3(s * STEM, 0, -PIER_END), Vector3(s * STEM, 0, -2.25), Vector3(s * STEM, DECK, -2.25), Vector3(s * STEM, 0.012, -PIER_END),
				Vector3(s, 0, 0), CONCRETE_DARK)
	# Abutment on the shore, deck slabs, the beams under their edges.
	k.box(Vector3(-STEM, 0, -2.25), Vector3(STEM * 2, under, 0.35), CONCRETE_DARK)
	k.box(Vector3(-STEM, under, -2.25), Vector3(STEM * 2, 0.075, HEAD_Z + 2.25), CONCRETE_DARK, CONCRETE)
	k.box(Vector3(-HEAD, under, HEAD_Z), Vector3(HEAD * 2, 0.075, PIER_END - HEAD_Z), CONCRETE_DARK, CONCRETE)
	var z := -1.55
	while z < HEAD_Z:
		k.box(Vector3(-STEM + 0.03, under - 0.04, z - 0.06), Vector3(STEM * 2 - 0.06, 0.04, 0.12), CONCRETE_DARK.darkened(0.12))
		for x: float in [-0.45, 0.45]:
			k.cylinder(Vector3(x, -0.02, z), 0.062, 0.062, under, 10, CONCRETE_DARK.darkened(0.05))
		z += 0.72
	for x: float in [-1.2, -0.4, 0.4, 1.2]:
		for pz: float in [1.5, 2.12, 2.76]:
			k.cylinder(Vector3(x, -0.02, pz), 0.075, 0.075, under + 0.02, 10, CONCRETE_DARK.darkened(0.05))
	# Joints between the slabs, worn patches.
	z = -1.55
	while z < PIER_END - 0.2:
		var w := STEM if z < HEAD_Z else HEAD
		_flat(k, -w + 0.05, z, w - 0.05, z + 0.014, DECK + 0.002, JOINT, DECK)
		z += 0.72
	for x: float in [-0.46, 0.46]:
		_flat(k, x, HEAD_Z + 0.05, x + 0.014, PIER_END - 0.05, DECK + 0.002, JOINT, DECK)
	for s: Array in [[-0.2, -0.9, 0.2, 0.13], [0.75, 2.05, 0.24, 0.16], [0.15, 0.55, 0.15, 0.2], [-0.9, 2.5, 0.18, 0.12]]:
		k.disc(Vector3(s[0], DECK + 0.003, s[1]), Vector2(s[2], s[3]), 11, CONCRETE.darkened(0.07))
	# Kerbs and handrails of the jetty.
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (STEM - 0.03) - 0.03, DECK, -2.25), Vector3(0.06, 0.03, HEAD_Z + 2.25), CONCRETE)
		var x := s * (STEM - 0.03)
		z = -2.2
		while z < HEAD_Z + 0.01:
			k.block(Vector3(x, DECK + 0.03, z), Vector3(0.018, 0.17, 0.018), STEEL)
			z += 0.29
		for h: float in [0.11, 0.19]:
			k.box(Vector3(x - 0.008, DECK + h, -2.2), Vector3(0.016, 0.016, HEAD_Z + 2.12), STEEL)
	# The head: yellow edge, bollards, rubber fenders, a ladder down to the water.
	for s: float in [-1.0, 1.0]:
		_flat(k, minf(s * HEAD, s * (HEAD - 0.05)), HEAD_Z, maxf(s * HEAD, s * (HEAD - 0.05)), PIER_END, DECK + 0.006, YELLOW, DECK)
		for bz: float in [1.62, 2.66]:
			_bollard(k, s * (HEAD - 0.15), bz)
		for i in 5:
			k.block(Vector3(s * (HEAD + 0.025), 0.015, HEAD_Z + 0.2 + i * 0.32), Vector3(0.05, DECK - 0.02, 0.1), RUBBER)
	_flat(k, -HEAD + 0.05, PIER_END - 0.05, HEAD - 0.05, PIER_END, DECK + 0.006, YELLOW, DECK)
	for x: float in [-0.5, 0.5]:
		_bollard(k, x, PIER_END - 0.16)
	for x: float in [-1.15, -0.8, -0.35, 0.35, 0.8, 1.15]:
		k.block(Vector3(x, 0.015, PIER_END + 0.025), Vector3(0.1, DECK - 0.02, 0.05), RUBBER)
	for x: float in [-0.055, 0.055]:
		k.block(Vector3(x, 0.0, PIER_END + 0.03), Vector3(0.014, DECK + 0.12, 0.014), STEEL)
	for i in 4:
		k.block(Vector3(0, 0.03 + i * 0.05, PIER_END + 0.03), Vector3(0.11, 0.01, 0.014), STEEL)
	# Two lamps, and the locker of the life buoy.
	for s: float in [-1.0, 1.0]:
		_lamp(k, s * (HEAD - 0.16), HEAD_Z + 0.12, -s)
	k.block(Vector3(-0.95, DECK, HEAD_Z + 0.13), Vector3(0.2, 0.15, 0.09), RED, RED.darkened(0.12))
	k.block(Vector3(-0.95, DECK + 0.055, HEAD_Z + 0.177), Vector3(0.13, 0.03, 0.006), WHITE)
	return k.commit()


static func _bollard(k: MeshKit, x: float, z: float) -> void:
	k.cylinder(Vector3(x, DECK, z), 0.055, 0.055, 0.012, 12, RUBBER.lightened(0.15))
	k.cylinder(Vector3(x, DECK + 0.012, z), 0.032, 0.028, 0.055, 12, RUBBER)
	k.cylinder(Vector3(x, DECK + 0.067, z), 0.046, 0.04, 0.022, 12, RUBBER, RUBBER.lightened(0.12))


## A lamp post whose arm reaches `towards` (-1 or 1 along x).
static func _lamp(k: MeshKit, x: float, z: float, towards: float) -> void:
	k.block(Vector3(x, DECK, z), Vector3(0.08, 0.04, 0.08), CONCRETE_DARK)
	k.cylinder(Vector3(x, DECK + 0.04, z), 0.016, 0.011, 0.74, 8, STEEL.darkened(0.25))
	k.box(Vector3(minf(x, x + towards * 0.2), DECK + 0.77, z - 0.01), Vector3(0.2, 0.018, 0.02), STEEL.darkened(0.25))
	k.block(Vector3(x + towards * 0.19, DECK + 0.755, z), Vector3(0.1, 0.022, 0.05), STEEL.darkened(0.35))
	k.glow(true)
	k.block(Vector3(x + towards * 0.19, DECK + 0.746, z), Vector3(0.08, 0.01, 0.036), Color.WHITE)
	k.glow(false)


# --- The landing zone of the prison ----------------------------------------------------------------
const PAD := 2.35
const PAD_TOP := 0.045


## A square concrete pad with its painted circle and H, lights round the edge and a wind sock.
static func helipad() -> ArrayMesh:
	var k := MeshKit.new()
	_flat(k, -PAD, -PAD, PAD, PAD, PAD_TOP - 0.02, CONCRETE_DARK)
	k.box(Vector3(-PAD + 0.06, PAD_TOP - 0.02, -PAD + 0.06), Vector3(PAD * 2 - 0.12, 0.02, PAD * 2 - 0.12), CONCRETE_DARK, CONCRETE)
	for i in range(1, 6):
		var at := -PAD + PAD * 2.0 * i / 6.0
		_flat(k, at - 0.008, -PAD + 0.06, at + 0.008, PAD - 0.06, PAD_TOP + 0.002, JOINT, PAD_TOP)
		_flat(k, -PAD + 0.06, at - 0.008, PAD - 0.06, at + 0.008, PAD_TOP + 0.002, JOINT, PAD_TOP)
	var c := Vector3(0, PAD_TOP, 0)
	k.disc(c + Vector3(0, 0.004, 0), Vector2(1.86, 1.86), 48, YELLOW)
	k.disc(c + Vector3(0, 0.007, 0), Vector2(1.75, 1.75), 48, TARMAC)
	k.disc(c + Vector3(0, 0.010, 0), Vector2(1.22, 1.22), 40, WHITE)
	k.disc(c + Vector3(0, 0.013, 0), Vector2(1.13, 1.13), 40, TARMAC)
	for s: float in [-1.0, 1.0]:
		_flat(k, s * 0.42 - 0.11, -0.68, s * 0.42 + 0.11, 0.68, PAD_TOP + 0.017, WHITE, PAD_TOP + 0.013)
	_flat(k, -0.31, -0.11, 0.31, 0.11, PAD_TOP + 0.017, WHITE, PAD_TOP + 0.013)
	# White corner marks, the lights of the edge.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var x := sx * (PAD - 0.2)
			var z := sz * (PAD - 0.2)
			_flat(k, minf(x, x - sx * 0.5), z - 0.03, maxf(x, x - sx * 0.5), z + 0.03, PAD_TOP + 0.005, WHITE, PAD_TOP)
			_flat(k, x - 0.03, minf(z, z - sz * 0.5), x + 0.03, maxf(z, z - sz * 0.5), PAD_TOP + 0.005, WHITE, PAD_TOP)
	for i in 5:
		var at := (PAD - 0.09) * (float(i) / 2.0 - 1.0)
		for p: Vector2 in [Vector2(at, -PAD + 0.09), Vector2(at, PAD - 0.09), Vector2(-PAD + 0.09, at), Vector2(PAD - 0.09, at)]:
			k.cylinder(Vector3(p.x, PAD_TOP, p.y), 0.034, 0.03, 0.018, 8, RUBBER)
			k.glow(true)
			k.cylinder(Vector3(p.x, PAD_TOP + 0.018, p.y), 0.022, 0.014, 0.02, 8, Color.WHITE)
			k.glow(false)
	# Wind sock on its mast, extinguisher cabinet.
	var mast := Vector3(PAD - 0.28, PAD_TOP, -PAD + 0.28)
	k.block(mast, Vector3(0.13, 0.03, 0.13), CONCRETE_DARK)
	k.cylinder(mast, 0.016, 0.011, 0.86, 8, WHITE)
	k.xform = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, -PI * 0.5 - 0.22), mast + Vector3(0, 0.83, 0))
	for i in 5:
		k.cylinder(Vector3(0, i * 0.09, 0), 0.075 - i * 0.008, 0.067 - i * 0.008, 0.09, 9, RED if i % 2 == 0 else WHITE)
	k.xform = Transform3D.IDENTITY
	k.block(Vector3(-PAD + 0.3, PAD_TOP, -PAD + 0.24), Vector3(0.24, 0.17, 0.12), RED, RED.darkened(0.12))
	k.block(Vector3(-PAD + 0.3, PAD_TOP + 0.05, -PAD + 0.302), Vector3(0.17, 0.05, 0.006), WHITE)
	return k.commit()


# --- The parking lot of the stadium ----------------------------------------------------------------
## 8 x 5 cells between two streets: three rows of bays, two lanes. Each row: middle (z), bays, the
## way the noses look.
const LOT := Vector2(8.0, 5.0)
const BAY := Vector2(0.47, 0.92)
const LOT_ROWS := [[-1.77, 15, -1.0], [0.0, 12, 1.0], [1.77, 15, 1.0]]
const LANES: Array[float] = [-0.88, 0.88]
const LANE_WIDTH := 0.8
## How far the way in runs over the pavement of the street, and height of the ground.
const OVER := 0.13
const LOT_TOP := 0.024
const FULL := 0.62
const CARS := ["m8_sedan_black", "m8_wagon_teal", "m8_long_sedan_silver", "m8_sedan_dark_red", "p54_05_sedan_90s_teal",
		"m8_wagon_blue", "p54_04_sedan_modern_silver", "m8_sedan_mustard", "m8_pickup_olive", "m8_long_sedan_charcoal",
		"p54_03_sedan_classic_maroon", "m8_wagon_sloped_red", "m8_pickup_blue"]


static func parking() -> ArrayMesh:
	var k := MeshKit.new()
	var hx := LOT.x * 0.5 - 0.1
	var hz := LOT.y * 0.5 - 0.1
	_flat(k, -hx, -hz, hx, hz, LOT_TOP, ROAD)
	# Kerb all round, open at the lanes; the ways in run on to the street.
	for s: float in [-1.0, 1.0]:
		_flat(k, -hx, s * hz - 0.04, hx, s * hz + 0.04, LOT_TOP + 0.025, KERB)
		var edges := [-hz, LANES[0] - LANE_WIDTH * 0.5, LANES[0] + LANE_WIDTH * 0.5, LANES[1] - LANE_WIDTH * 0.5, LANES[1] + LANE_WIDTH * 0.5, hz]
		for i in [0, 2, 4]:
			_flat(k, s * hx - 0.04, edges[i], s * hx + 0.04, edges[i + 1], LOT_TOP + 0.025, KERB)
		for lane in LANES:
			_flat(k, minf(s * hx, s * (LOT.x * 0.5 + OVER)), lane - LANE_WIDTH * 0.5, maxf(s * hx, s * (LOT.x * 0.5 + OVER)),
					lane + LANE_WIDTH * 0.5, LOT_TOP + 0.002, ROAD)
	# Bays: the lines between them, the line at their nose, a wheel stop in each.
	for row: Array in LOT_ROWS:
		var z: float = row[0]
		var n: int = row[1]
		var nose: float = row[2]
		var half := n * BAY.x * 0.5
		for i in n + 1:
			var x := -half + i * BAY.x
			_flat(k, x - 0.012, z - BAY.y * 0.5, x + 0.012, z + BAY.y * 0.5, LOT_TOP + 0.003, LINE, LOT_TOP)
		var front := z + nose * BAY.y * 0.5
		_flat(k, -half, front - 0.012, half, front + 0.012, LOT_TOP + 0.003, LINE, LOT_TOP)
		for i in n:
			var x := -half + (i + 0.5) * BAY.x
			k.block(Vector3(x, LOT_TOP, z + nose * (BAY.y * 0.5 - 0.06)), Vector3(0.26, 0.018, 0.035), CONCRETE)
	# Two wide blue bays by the stadium, arrows on the lanes, oil stains.
	for i in 2:
		var x := (i - 0.5) * BAY.x + BAY.x * 0.5
		_flat(k, x - 0.2, 1.45, x + 0.2, 2.1, LOT_TOP + 0.002, BLUE, LOT_TOP)
	for lane in LANES:
		var way := -signf(lane)
		for x: float in [-2.4, 0.0, 2.4]:
			_flat(k, x - 0.16, lane - 0.014, x + 0.16, lane + 0.014, LOT_TOP + 0.003, LINE, LOT_TOP)
			k.flat_shape(PackedVector2Array([Vector2(x + way * 0.3, lane), Vector2(x + way * 0.14, lane - 0.07), Vector2(x + way * 0.14, lane + 0.07)]),
					LOT_TOP + 0.003, LINE)
	for s: Array in [[-1.9, -1.7], [2.2, 0.1], [0.8, 1.72], [-2.9, 1.8], [1.4, -1.8]]:
		k.disc(Vector3(s[0], LOT_TOP + 0.002, s[1]), Vector2(0.09, 0.12), 9, ROAD.darkened(0.12))
	return k.commit()


## The cars of the lot: [middle of the bay from the middle of the lot, the way the nose looks, vehicle].
static func parked_cars() -> Array:
	var out := []
	for r in LOT_ROWS.size():
		var row: Array = LOT_ROWS[r]
		for i: int in row[1]:
			var blue := r == 2 and (i == 7 or i == 8)
			if blue or CityTypes.hashf(i, r, 8080) > FULL:
				continue
			# A few are parked the other way round.
			var nose: float = row[2] * (-1.0 if CityTypes.hashf(i, r, 8081) < 0.2 else 1.0)
			var at := Vector2((i + 0.5 - row[1] * 0.5) * BAY.x, row[0] - row[2] * 0.03)
			out.append([at, Vector2(0, nose), CARS[(out.size() * 5 + r) % CARS.size()]])
	return out


# --- The driveway of the burger restaurant ---------------------------------------------------------
## From the parking of the model to the street west of it; the origin is the corner of the lot.
static func driveway() -> ArrayMesh:
	var k := MeshKit.new()
	var dark := Color("4c4a4b")
	var z0 := 3.12
	var z1 := 3.78
	k.flat_shape(PackedVector2Array([Vector2(-0.13, z0 - 0.16), Vector2(0.12, z0), Vector2(0.62, z0), Vector2(0.62, z1),
			Vector2(0.12, z1), Vector2(-0.13, z1 + 0.16)]), 0.026, dark)
	for s: Array in [[z0, -1.0], [z1, 1.0]]:
		_flat(k, 0.1, s[0] - 0.02, 0.48, s[0] + 0.02, 0.045, KERB.darkened(0.12))
	for x: float in [0.02, 0.16, 0.3, 0.44]:
		_flat(k, x, (z0 + z1) * 0.5 - 0.01, x + 0.08, (z0 + z1) * 0.5 + 0.01, 0.029, LINE, 0.026)
	return k.commit()
