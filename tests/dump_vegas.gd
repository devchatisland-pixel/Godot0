extends SceneTree
## Prints Las Vegas (Zone.ENTERTAINMENT) as text: one letter per cell, then its buildings.
##   godot --headless --path . --script res://tests/dump_vegas.gd
## '#' road, '.' free land of the zone, ',' free land beside it, '~' sea, 'k' lot cleared by hand,
## 'N' building with a neon, 'B' any other building.

const AREA := Rect2i(112, 156, 44, 66)


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	var data := CityGenerator.new(cfg).generate()
	var grid := {}
	for b in data.building_count():
		var r := data.building_rect(b)
		if not AREA.intersects(r):
			continue
		var c := "N" if data.b_sign[b] != 0 or data.b_neon.has(b) else "B"
		if data.b_kind[b] == CityTypes.Kind.EMPTY:
			c = "k" if ZoneFill.keep_empty.has(b) or ManualEdits.hand_deleted.has(b) else ""
		else:
			print("[Vegas] b%d %s %s facing %d zone %s sign %d %s" % [b, CityTypes.Kind.find_key(int(data.b_kind[b])), r,
					data.b_facing[b], CityTypes.Zone.find_key(int(data.zone_at(r.position.x, r.position.y))), data.b_sign[b], data.b_model.get(b, "")])
		if c == "":
			continue
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if c != "k" or not grid.has(Vector2i(x, y)):
					grid[Vector2i(x, y)] = c
	for y in range(AREA.position.y, AREA.end.y):
		var line := "%3d " % y
		for x in range(AREA.position.x, AREA.end.x):
			var i := data.idx(x, y)
			if data.road[i] != 0:
				line += "#"
			elif grid.has(Vector2i(x, y)):
				line += grid[Vector2i(x, y)]
			elif data.terrain[i] != CityTypes.Terrain.LAND:
				line += "~"
			else:
				line += "." if data.zone[i] == CityTypes.Zone.ENTERTAINMENT else ","
		print(line)
	quit(0)
