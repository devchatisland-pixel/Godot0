class_name FloraPlacer
extends RefCounted
## Draws what ForestSites planted on the cells of a chunk, near (full trees) or far (simplified).
## Pure function, safe to run on worker threads.

## How far from the middle of its cell a plant may stand, and its smallest and biggest size.
const JITTER := 0.3
const SIZE := Vector2(0.82, 1.22)


static func place_cells(data: CityData, lib: ModelLibrary, rect: Rect2i, batch: InstanceBatch, far: bool) -> void:
	var ids := PackedInt32Array([-1])
	for plant in FloraMeshes.NAMES:
		ids.append(lib.named_id("flora_" + plant + ("_far" if far else "")))
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var plant: int = data.flora[y * data.size + x]
			if plant != 0:
				var at := spot(x, y)
				at.origin.y = data.flora_lift.get(y * data.size + x, 0.0)
				batch.add(ids[plant], at)


## Where the plant of the cell stands, its size and its turn.
static func spot(x: int, y: int) -> Transform3D:
	var h := CityTypes.hash2(x, y, 7177)
	var at := Vector3(x + 0.5 + (float(h & 255) / 255.0 - 0.5) * 2.0 * JITTER, 0.0,
			y + 0.5 + (float((h >> 8) & 255) / 255.0 - 0.5) * 2.0 * JITTER)
	var s := lerpf(SIZE.x, SIZE.y, float((h >> 16) & 63) / 63.0)
	return Transform3D(Basis(Vector3.UP, float((h >> 22) & 63) / 64.0 * TAU).scaled(Vector3(s, s, s)), at)
