class_name MountainMeshes
extends RefCounted
## The three mountains of the nature zone: bare rock and snow above, grassy slopes below. They hold
## no tree of their own: the woods of the map (ForestSites) climb them and each tree
## stands on the slope, so `height_at` gives the very surface of the mesh. Units = cells.

const NAMES: Array[String] = ["mountain_a", "mountain_b", "mountain_c"]
## Side of the squares of the surface.
const STEP := 0.8
## The squares are turned by this much, so that their edges line up neither with the map nor the camera.
const TURN := 0.38
## Peaks of each mountain: [x, z, radius of the foot, height].
const PEAKS := [
	[[0.0, 0.0, 9.0, 11.4], [4.2, -2.6, 5.8, 6.8], [-4.0, 2.9, 5.6, 5.4]],
	[[0.0, 0.0, 8.6, 10.2], [-4.4, -0.8, 6.0, 7.6], [3.4, 3.2, 5.6, 4.6]],
	[[0.0, 0.0, 12.4, 18.0], [-5.8, -3.4, 6.6, 8.6], [4.8, 5.0, 7.0, 7.8]],
]
## Half the side of each surface, in squares.
const HALF: Array[int] = [15, 15, 19]
## Heights where the trees end and where the snow begins.
const TREE_LINE: Array[float] = [4.8, 4.5, 7.2]
const SNOW_LINE: Array[float] = [6.9, 6.3, 10.8]
## How much of the slope is drawn below the ground, so that the foot meets it cleanly.
const SUNK := 0.12

const GRASS := Color("5c9d4c")
const GRASS_HIGH := Color("7fae5e")
const SCREE := Color("a39b8c")
const ROCK := Color("8c867e")
const ROCK_STEEP := Color("716c67")
const SNOW := Color("f3f6fa")

static var _heights: Array[PackedFloat32Array] = _all_heights()


static func build_all(lib: ModelLibrary) -> void:
	for v in NAMES.size():
		lib.add_named(NAMES[v], _mesh(v))


## Which of the three stands for the seed of a mountain building.
static func variant(seed: int) -> int:
	return (seed >> 3) % NAMES.size()


## The mountain at the point of the map: Vector3(x and z from its middle, variant), or variant -1.
static func at(data: CityData, x: float, z: float) -> Vector3:
	var best := Vector3(0, 0, -1)
	var top := -INF
	for m in data.mountains:
		var reach := HALF[int(m.z)] * STEP
		if absf(x - m.x) > reach or absf(z - m.y) > reach:
			continue
		var h := height(int(m.z), x - m.x, z - m.y)
		if h > top and h > -SUNK: # the feet of two of them may meet: the higher one is seen
			top = h
			best = Vector3(x - m.x, z - m.y, m.z)
	return best


## Height of the slope at a point of the map, 0 off the mountains.
static func height_at(data: CityData, x: float, z: float) -> float:
	var p := at(data, x, z)
	return maxf(height(int(p.z), p.x, p.y), 0.0) if p.z >= 0.0 else 0.0


## Height of the mesh at (x, z) from its middle: the same two triangles per square as `_mesh`.
static func height(v: int, x: float, z: float) -> float:
	var p := Vector2(x, z).rotated(-TURN) / STEP
	var gx := p.x + HALF[v]
	var gz := p.y + HALF[v]
	if minf(gx, gz) < 0.0 or maxf(gx, gz) >= HALF[v] * 2:
		return -SUNK
	var i := int(gx)
	var j := int(gz)
	var fx := gx - i
	var fz := gz - j
	var a := _node(v, i, j)
	var b := _node(v, i + 1, j)
	var c := _node(v, i + 1, j + 1)
	var d := _node(v, i, j + 1)
	if (i + j) % 2 == 0:
		return a + (b - a) * fx + (c - b) * fz if fx >= fz else a + (d - a) * fz + (c - d) * fx
	return a + (b - a) * fx + (d - a) * fz if fx + fz <= 1.0 else c + (d - c) * (1.0 - fx) + (b - c) * (1.0 - fz)


## How steep the slope is there (rise per cell).
static func slope(v: int, x: float, z: float) -> float:
	const D := 0.5
	return Vector2(height(v, x + D, z) - height(v, x - D, z), height(v, x, z + D) - height(v, x, z - D)).length() / (2.0 * D)


static func _node(v: int, i: int, j: int) -> float:
	return _heights[v][j * (HALF[v] * 2 + 1) + i]


# --- The relief -----------------------------------------------------------------------------------
static func _all_heights() -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for v in NAMES.size():
		var ridges := FastNoiseLite.new()
		ridges.seed = 40 + v
		ridges.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		ridges.fractal_octaves = 3
		ridges.frequency = 0.11
		var warp := FastNoiseLite.new()
		warp.seed = 70 + v
		warp.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		warp.fractal_octaves = 2
		warp.frequency = 0.13
		var grid := PackedFloat32Array()
		for j in HALF[v] * 2 + 1:
			for i in HALF[v] * 2 + 1:
				var p := _corner(v, i, j)
				grid.append(_relief(v, p.x, p.y, ridges, warp))
		out.append(grid)
	return out


## Steep at the top, flatter towards the foot; the ridges run down the sides and leave the summit
## and the foot as they are.
static func _relief(v: int, x: float, z: float, ridges: FastNoiseLite, warp: FastNoiseLite) -> float:
	var top := 0.0
	for p: Array in PEAKS[v]:
		var away := Vector2(x - p[0], z - p[1])
		var d := away.length() / float(p[2])
		d *= 1.0 + 0.18 * warp.get_noise_2d(x, z) * smoothstep(0.05, 0.4, d)
		if d >= 1.0:
			continue
		var side := 1.0 - d
		var h: float = float(p[3]) * pow(side, 1.45)
		h += float(p[3]) * 0.17 * (ridges.get_noise_2d(x, z) - 0.25) * smoothstep(0.0, 0.3, d) * smoothstep(0.0, 0.45, side)
		top = maxf(top, h)
	return top - SUNK


# --- The mesh -------------------------------------------------------------------------------------
static func _mesh(v: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in HALF[v] * 2:
		for i in HALF[v] * 2:
			var a := _point(v, i, j)
			var b := _point(v, i + 1, j)
			var c := _point(v, i + 1, j + 1)
			var d := _point(v, i, j + 1)
			if (i + j) % 2 == 0:
				_face(st, v, a, b, c)
				_face(st, v, a, c, d)
			else:
				_face(st, v, a, b, d)
				_face(st, v, b, c, d)
	st.set_material(ParkMeshes.paint())
	return st.commit()


static func _point(v: int, i: int, j: int) -> Vector3:
	var p := _corner(v, i, j)
	return Vector3(p.x, _node(v, i, j), p.y)


static func _corner(v: int, i: int, j: int) -> Vector2:
	return Vector2(i - HALF[v], j - HALF[v]).rotated(TURN) * STEP


static func _face(st: SurfaceTool, v: int, a: Vector3, b: Vector3, c: Vector3) -> void:
	if maxf(a.y, maxf(b.y, c.y)) <= 0.0:
		return # under the ground
	var n := (c - a).cross(b - a).normalized()
	st.set_normal(n)
	st.set_color(_color(v, (a + b + c) / 3.0, n))
	for p: Vector3 in [a, b, c]:
		st.add_vertex(p)


## Grass on the foot, scree and rock above the trees, snow on the top where it can lie.
static func _color(v: int, at_point: Vector3, n: Vector3) -> Color:
	var roll := CityTypes.hashf(int(at_point.x * 10.0) + 500, int(at_point.z * 10.0) + 500, 6400 + v)
	var y := at_point.y
	if y > SNOW_LINE[v] * (0.93 + 0.16 * roll) + (1.0 - smoothstep(0.35, 0.62, n.y)) * 2.2:
		return SNOW.darkened(0.04 * roll)
	var line := TREE_LINE[v]
	var rock := ROCK_STEEP.lerp(ROCK, smoothstep(0.4, 0.62, n.y)).lerp(SCREE, smoothstep(0.62, 0.85, n.y))
	rock = rock.darkened(0.07 * roll)
	var grass := GRASS.lerp(GRASS_HIGH, smoothstep(0.35, 1.0, y / line))
	var bare := smoothstep(0.62, 1.12, y / line + (roll - 0.5) * 0.35) + (1.0 - smoothstep(0.42, 0.56, n.y))
	return grass.lerp(rock, 1.0 if bare > 0.55 else 0.0)
