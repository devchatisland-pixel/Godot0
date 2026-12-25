class_name JunctionMeshes
extends RefCounted
## The crossroads where the highway of the Golden Gate meets the city (HighwayLink): one sheet of
## asphalt with rounded kerbs, crossings, stop lines, lane arrows, a planted median and traffic lights.
## Origin: the edge between the crossing avenue (west of it) and the highway, on the middle line;
## +X runs along the highway to the bridge. Units = cells.

const ROAD := Color("6a6e82")
const KERB := Color("ccd0e8")
const LINE := Color("e6e8f0")
const YELLOW := Color("d9a441")
const LEAF := Color("5fa84f")
const STEEL := Color("5a6070")
## Height of the sheet, just over the street tiles and the asphalt of the highway; of the paint.
const TOP := 0.043
const PAINT := 0.047
## Where the asphalt of the highway starts, and half its width.
const MOUTH := 1.0
const HALF := 1.5
## The roadway of a street of one cell: its kerbs are 0.1 wide.
const NEAR := -0.1
const FAR := -0.9
const LANE := 0.4
const MEDIAN := Vector2(1.12, 4.4)
const MEDIAN_HALF := 0.1
## The kerbs along the highway stop where the first street of the stadium opens on it.
const KERB_END := 5.6


static func highway_end() -> ArrayMesh:
	var k := MeshKit.new()
	# The sheet: the avenue that crosses, the mouth of the highway, the avenue to the city.
	_rect(k, FAR, -2.16, NEAR, 2.16, TOP, ROAD)
	_rect(k, NEAR, -HALF, MOUTH, HALF, TOP, ROAD)
	_rect(k, -1.8, -LANE, FAR, LANE, TOP, ROAD)
	for s: float in [-1.0, 1.0]:
		_corner(k, Vector2(NEAR, s * HALF), Vector2(1, s), 0.45)
		_corner(k, Vector2(FAR, s * LANE), Vector2(-1, s), 0.3)
		k.box(Vector3(NEAR + 0.45, 0.0, s * (HALF + 0.05) - 0.05), Vector3(KERB_END - NEAR - 0.45, 0.05, 0.1), KERB)
	# Crossings on the four sides, a stop line before each.
	var at := -0.8
	while at < -0.15:
		for s: float in [-1.0, 1.0]:
			_rect(k, at, minf(s * 1.98, s * 1.74), at + 0.07, maxf(s * 1.98, s * 1.74), PAINT, LINE)
		at += 0.14
	at = -HALF + 0.08
	while at < HALF - 0.1:
		_rect(k, 0.42, at, 0.72, at + 0.08, PAINT, LINE)
		at += 0.16
	at = -0.34
	while at < 0.3:
		_rect(k, -1.6, at, -1.34, at + 0.07, PAINT, LINE)
		at += 0.14
	_rect(k, 0.86, -HALF + 0.06, 0.92, -MEDIAN_HALF - 0.06, PAINT, LINE)
	_rect(k, -1.74, 0.03, -1.69, LANE - 0.03, PAINT, LINE)
	_rect(k, FAR + 0.03, -2.12, -0.53, -2.07, PAINT, LINE)
	_rect(k, -0.47, 2.07, NEAR - 0.03, 2.12, PAINT, LINE)
	# Arrows of the two lanes to the city: right or on, left or on.
	for x: float in [1.7, 3.3, 5.2]:
		_arrow(k, x, -1.125, -1.0)
		_arrow(k, x, -0.375, 1.0)
	_median(k)
	# Traffic lights: over the lanes of the highway, on a post for the streets.
	_light(k, Vector2(0.98, -HALF - 0.05), Vector2(1, 0), 1.05)
	_light(k, Vector2(-1.76, LANE + 0.05), Vector2(-1, 0), 0.0)
	_light(k, Vector2(FAR - 0.05, -2.1), Vector2(0, -1), 0.0)
	_light(k, Vector2(NEAR + 0.05, 2.1), Vector2(0, 1), 0.0)
	return k.commit()


static func _rect(k: MeshKit, x0: float, z0: float, x1: float, z1: float, y: float, color: Color) -> void:
	k.flat_shape(PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]), y, color)


## The inner corner of two roads at `at`, rounded: `away` (+-1, +-1) points off the road.
static func _corner(k: MeshKit, at: Vector2, away: Vector2, radius: float) -> void:
	var c := at + away * radius
	var fill := PackedVector2Array([at])
	var steps := 8
	for i in steps + 1:
		var a := PI * 0.5 * i / steps
		fill.append(c - Vector2(cos(a) * away.x, sin(a) * away.y) * radius)
	k.flat_shape(fill, TOP, ROAD)
	for i in steps:
		var p := fill[i + 1]
		var q := fill[i + 2]
		var p2 := c + (p - c) * (1.0 - 0.1 / radius)
		var q2 := c + (q - c) * (1.0 - 0.1 / radius)
		k.quad(Vector3(p.x, 0.05, p.y), Vector3(q.x, 0.05, q.y), Vector3(q2.x, 0.05, q2.y), Vector3(p2.x, 0.05, p2.y), Vector3.UP, KERB)
		var n := (c - (p + q) * 0.5).normalized()
		k.quad(Vector3(p2.x, 0, p2.y), Vector3(q2.x, 0, q2.y), Vector3(q2.x, 0.05, q2.y), Vector3(p2.x, 0.05, p2.y), Vector3(n.x, 0, n.y), KERB)


## An arrow for who drives to the city (-X): straight on, with a branch to the side `turn` (z).
static func _arrow(k: MeshKit, x: float, z: float, turn: float) -> void:
	_rect(k, x - 0.2, z - 0.016, x + 0.24, z + 0.016, PAINT, LINE)
	k.flat_shape(PackedVector2Array([Vector2(x - 0.38, z), Vector2(x - 0.2, z - 0.07), Vector2(x - 0.2, z + 0.07)]), PAINT, LINE)
	_rect(k, x + 0.02, minf(z, z + turn * 0.12), x + 0.055, maxf(z, z + turn * 0.12), PAINT, LINE)
	k.flat_shape(PackedVector2Array([Vector2(x + 0.037, z + turn * 0.22), Vector2(x - 0.02, z + turn * 0.12), Vector2(x + 0.095, z + turn * 0.12)]), PAINT, LINE)


## The planted median between the two ways, round at both ends, and the painted wedge that leads to it.
static func _median(k: MeshKit) -> void:
	for ring: Array in [[MEDIAN_HALF, 0.07, KERB], [MEDIAN_HALF - 0.03, 0.078, LEAF.lightened(0.12)]]:
		var r: float = ring[0]
		var from := MEDIAN.x + MEDIAN_HALF
		var to := MEDIAN.y - MEDIAN_HALF
		k.box(Vector3(from, 0.0, -r), Vector3(to - from, ring[1], r * 2), ring[2])
		for x: float in [from, to]:
			k.cylinder(Vector3(x, 0, 0), r, r, ring[1], 14, ring[2])
	var x := MEDIAN.x + 0.42
	var i := 0
	while x < MEDIAN.y - 0.2:
		var r := 0.07 + 0.018 * (i % 3)
		k.ball(Vector3(x, 0.08 + r * 0.55, 0.012 * (i % 2)), r, LEAF.darkened(0.06 * (i % 3)), 5, 8)
		x += 0.2 + 0.05 * (i % 2)
		i += 1
	# A white post with its blue plate on the nose: keep right.
	k.cylinder(Vector3(MEDIAN.x + 0.12, 0.07, 0), 0.02, 0.02, 0.13, 8, LINE)
	k.block(Vector3(MEDIAN.x + 0.12, 0.2, 0), Vector3(0.03, 0.09, 0.09), Color("3f72c4"))
	for s: float in [-1.0, 1.0]:
		k.flat_shape(PackedVector2Array([Vector2(MEDIAN.y, s * 0.1), Vector2(MEDIAN.y + 2.2, s * 0.03),
				Vector2(MEDIAN.y + 2.2, s * 0.05), Vector2(MEDIAN.y, s * 0.13)]), PAINT, YELLOW)
	for j in 6:
		var a := MEDIAN.y + 0.1 + j * 0.24
		var h := lerpf(0.1, 0.05, j / 6.0)
		k.flat_shape(PackedVector2Array([Vector2(a, h), Vector2(a + 0.05, h), Vector2(a + 0.05 + h * 1.6, -h), Vector2(a + h * 1.6, -h)]), PAINT, YELLOW)


## Traffic lights at `at`, looking along `to`; `reach` > 0 holds them over the road on an arm (+Z).
static func _light(k: MeshKit, at: Vector2, to: Vector2, reach: float) -> void:
	var high := 0.78 if reach > 0.0 else 0.5
	k.cylinder(Vector3(at.x, 0.02, at.y), 0.018, 0.013, high, 8, STEEL)
	var heads := [Vector2(at.x, at.y)]
	if reach > 0.0:
		k.box(Vector3(at.x - 0.012, high, at.y), Vector3(0.024, 0.022, reach), STEEL)
		heads = [Vector2(at.x, at.y + reach * 0.42), Vector2(at.x, at.y + reach)]
	for h: Vector2 in heads:
		k.block(Vector3(h.x, high - 0.08, h.y), Vector3(0.07, 0.2, 0.07), Color("2b2f38"))
		var lamps := [Color("e2463c"), Color("6b5520"), Color("24543a")]
		if to.y != 0.0:
			lamps = [Color("5e2522"), Color("6b5520"), Color("3fc46a")]
		k.neon(true)
		for i in 3:
			k.block(Vector3(h.x + to.x * 0.038, high - 0.017 - i * 0.062, h.y + to.y * 0.038), Vector3(0.04 if to.x == 0.0 else 0.008, 0.042, 0.04 if to.x != 0.0 else 0.008), lamps[i])
		k.neon(false)
