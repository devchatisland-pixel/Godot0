class_name VegasNeons
extends RefCounted
## Fills the empty land of Las Vegas with one building per neon sign: every neon of the project
## (docs/audit neons models.docx) stands there once, on the framed board of its own building
## (tools/make_vegas_buildings.py, vegas_neon.glb). NEONS is the whole list.
## Runs after MapPlacements: the buildings come at the end of the list, of the kind ADDED, and
## CityData.b_neon says which neon each carries.
## The boards look south or east, the two sides the camera sees.

const Kind := CityTypes.Kind
const Zone := CityTypes.Zone
const HOSTS_FILE := "res://FREEMODELS/curated/vegas_neon.glb"
const WALL_FILE := "res://FREEMODELS/curated/neon_wall.glb"
const LOT := 2
const STYLES := ["club", "casino", "lounge", "disco", "hotel"]
## Board shape -> width, height (BOARDS of tools/make_vegas_buildings.py). The front of a board is
## at BOARD_Z in the model, its top is the top of the model.
const BOARDS := {"tall": Vector2(0.98, 1.28), "square": Vector2(1.2, 1.12), "wide": Vector2(1.35, 0.79)}
const BOARD_Z := 0.7
## Room left between a neon and the edge of its board, and in front of it.
const MARGIN := 0.07
const GAP := 0.012

## Neons of the model catalog (ModelCatalog.Cat) -> width / height.
const LIBRARY := {
	"NEON_CLUB": 3.41, "NEON_GIRL": 1.81, "NEON_LOVE": 1.13, "NEON_CLUB_BOLD": 3.45, "NEON_CLUB_XXX": 3.0,
	"NEON_CLUB_OPEN": 3.41, "NEON_CLUB_PRIVE": 3.45, "NEON_CLUB_LIVE": 3.13, "NEON_HEART": 1.22,
	"NEON_PACMAN": 3.15, "NEON_FUN": 2.17, "NEON_PALM": 0.77, "NEON_MARTINI": 1.03, "NEON_WOMAN": 0.73,
	"NEON_CONTROLLER": 1.0, "NEON_JOYSTICK": 1.41, "NEON_BAR": 1.55, "NEON_BULL": 2.03,
}
## Neons of neon_wall.glb (tools/build_wall_neons.mjs) -> width / height.
const WALL := {
	"adults-only": 1.64, "angel-wings": 0.95, "anime-bikini": 0.52, "anime-heart": 0.57, "anime-sitting": 0.84,
	"back-amber": 0.52, "back-curves": 0.56, "back-hat": 0.51, "bad-girl": 0.41, "banana": 0.60,
	"bar-bottle": 1.94, "bar-lady": 0.73, "bikini-body": 0.53, "bikini-girl": 0.69, "bikini-pose": 0.67,
	"bikini-standing": 0.46, "bikini-white": 0.81, "biting-lip": 1.37, "boots": 0.75, "bow": 1.03,
	"bum-outline": 0.64, "burlesque": 0.25, "bust": 0.80, "cheers": 0.76, "cocktail": 0.77,
	"cowgirl": 0.69, "curvy-silhouette": 0.43, "embrace": 0.48, "flame": 0.76, "flamingo": 0.49,
	"framed-finger": 1.15, "garter-legs": 1.74, "grab": 0.83, "hands-hips": 0.76, "heels-crossed": 0.81,
	"high-heels-open": 0.79, "high-heels": 1.94, "hug-knees": 1.04, "kiss-me": 0.88, "lady-seated": 0.80,
	"leg-ring-gold": 0.42, "leg-ring-violet": 0.39, "leggings": 0.31, "legs-frame": 0.48, "legs-gold": 0.92,
	"legs-heels": 0.78, "legs-red": 1.75, "legs-up": 0.93, "lips-strawberry": 0.67, "lips-tongue": 1.04,
	"live-sex": 1.76, "lollipop-lips": 0.76, "lounging": 2.81, "moon-girl": 0.48, "mudflap": 1.47,
	"pin-up-colour": 0.66, "pin-up": 0.74, "pole-dance": 0.57, "pole-girl": 0.54, "pole-upside": 0.58,
	"reclining": 1.43, "relax": 2.43, "selfie": 0.59, "send-nudes": 1.68, "sexy": 0.91,
	"shh": 0.69, "silhouette": 0.55, "smoking-hand": 0.70, "standing-woman": 0.43, "stiletto": 1.01,
	"stockings": 0.79, "sunglasses": 0.79, "tied-legs": 1.32, "towel": 0.57, "white-legs": 0.45,
	"wine-glass-lady": 0.57, "wine-lady": 0.64, "yellow-lady": 0.64,
}
## The blocks of Las Vegas. The empty lots and the bare lawn left there by public buildings and a
## casino that were taken away become ground of the zone and are built on too.
const BLOCKS := Rect2i(116, 162, 36, 52)
## A lot is hidden when a building stands within this many cells of it towards the camera.
const HIDDEN_REACH := 4
## Lots cleared by hand that stay empty: the bare stripe of column 153, the concert camp.
const KEPT_EMPTY := ["ModelEdits.clear_column", "ConcertSite"]

## Neons taken down by hand (B-02677, B-02675, B-02631, B-02628): their buildings stay, without the
## board on the roof (the PLAIN hosts of the pack).
const TAKEN_DOWN := ["NEON_PALM", "NEON_PACMAN", "NEON_JOYSTICK", "NEON_CONTROLLER"]
const PLAIN := "_plain"
const PLAIN_HOSTS := ["vegas_neon_hotel_tall", "vegas_neon_casino_wide", "vegas_neon_club_square", "vegas_neon_casino_square"]


## Takes the neons of TAKEN_DOWN off their buildings; returns how many.
static func take_down(data: CityData) -> int:
	var n := 0
	for b: int in data.b_neon.keys():
		if TAKEN_DOWN.has(data.b_neon[b]):
			data.b_neon.erase(b)
			data.b_model[b] = String(data.b_model[b]) + PLAIN
			n += 1
	return n


## Every neon: name -> width / height.
static func neons() -> Dictionary:
	var out := LIBRARY.duplicate()
	out.merge(WALL)
	return out


## The names of the hosts, one per style and board shape, and those without a board.
static func host_names() -> PackedStringArray:
	var out := PackedStringArray()
	for style: String in STYLES:
		for shape: String in BOARDS:
			out.append("vegas_neon_%s_%s" % [style, shape])
	for host: String in PLAIN_HOSTS:
		out.append(host + PLAIN)
	return out


static func label(host: String) -> String:
	return "vegas_neon.glb: " + host


static func mesh_name(neon: String) -> String:
	return "neon:" + neon


## The board on which a neon of this shape is drawn biggest.
static func board_for(aspect: float) -> String:
	var best := ""
	var most := 0.0
	for shape: String in BOARDS:
		var room: Vector2 = BOARDS[shape] - Vector2.ONE * MARGIN * 2.0
		var h := minf(room.y, room.x / aspect)
		if h * h * aspect > most:
			most = h * h * aspect
			best = shape
	return best


static func apply(data: CityData) -> int:
	var aspects := neons()
	var names := aspects.keys()
	# Mixed, always the same way: no two neons of a kind side by side.
	names.sort_custom(func(a: String, b: String) -> bool: return a.md5_text() < b.md5_text())
	var lots := _lots(data, names.size())
	if lots.size() < names.size():
		push_warning("[Neons] only %d lots in Las Vegas for %d neons" % [lots.size(), names.size()])
	print("[City] free lots in Las Vegas: ", lots.size())
	var n := mini(lots.size(), names.size())
	for k in n:
		# Spread over every lot of the zone when there are more lots than neons.
		var lot: Rect2i = lots[k * lots.size() / n]
		var facing := _facing(data, lot)
		var b := data.add_building(lot, Kind.ADDED, facing, CityTypes.hash2(lot.position.x, lot.position.y, 1224), 0.5)
		var style: String = STYLES[(k + lot.position.y / 3) % STYLES.size()]
		data.b_model[b] = label("vegas_neon_%s_%s" % [style, board_for(aspects[names[k]])])
		data.b_neon[b] = names[k]
		for y in range(lot.position.y, lot.end.y):
			for x in range(lot.position.x, lot.end.x):
				data.forest[data.idx(x, y)] = 0
				data.deco[data.idx(x, y)] = 0
	return n


## East when only that side has a street, else south.
static func _facing(data: CityData, lot: Rect2i) -> int:
	return 1 if ZoneFill._road_cells(data, lot, 1) > 0 and ZoneFill._road_cells(data, lot, 2) == 0 else 2


## The free lots of Las Vegas, in reading order.
static func _lots(data: CityData, count: int) -> Array[Rect2i]:
	var free := PackedByteArray()
	free.resize(data.size * data.size)
	for i in free.size():
		free[i] = 1 if data.zone[i] == Zone.ENTERTAINMENT and data.road[i] == 0 \
				and data.terrain[i] == CityTypes.Terrain.LAND else 0
	var built := {}
	for b in data.building_count():
		if data.b_kind[b] == Kind.EMPTY and not KEPT_EMPTY.has(ZoneFill.keep_empty.get(b, "")):
			continue
		var r := data.building_rect(b)
		for y in range(maxi(r.position.y, 0), mini(r.end.y, data.size)):
			for x in range(maxi(r.position.x, 0), mini(r.end.x, data.size)):
				free[data.idx(x, y)] = 0
				built[Vector2i(x, y)] = true
	for y in range(BLOCKS.position.y, BLOCKS.end.y):
		for x in range(BLOCKS.position.x, BLOCKS.end.x):
			var i := data.idx(x, y)
			if (data.zone[i] == Zone.CIVIC or data.zone[i] == Zone.PARK) and data.road[i] == 0 and not built.has(Vector2i(x, y)):
				data.zone[i] = Zone.ENTERTAINMENT
				data.forest[i] = 0
				data.deco[i] = 0
				free[i] = 1
	var out: Array[Rect2i] = []
	for y in data.size:
		for x in data.size:
			if free[data.idx(x, y)] == 1:
				out.append_array(_tile(data, _block(data, free, Vector2i(x, y))))
	# Lots to spare: the neons a building would hide the most go elsewhere.
	while out.size() > count:
		var worst := 0
		for k in out.size():
			if _hidden(built, out[k]) > _hidden(built, out[worst]):
				worst = k
		if _hidden(built, out[worst]) == 0:
			break
		out.remove_at(worst)
	out.sort_custom(func(a: Rect2i, b: Rect2i) -> bool:
		return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	return out


## How much of the view of `lot` from the camera (south-east) older buildings take.
static func _hidden(built: Dictionary, lot: Rect2i) -> int:
	var n := 0
	for k in range(1, HIDDEN_REACH + 1):
		for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
			if built.has(lot.end - Vector2i.ONE + Vector2i(k, k) + o):
				n += HIDDEN_REACH + 1 - k
	return n


## Takes the free cells touching `from` (one block of the zone) out of `free`: cell -> true.
static func _block(data: CityData, free: PackedByteArray, from: Vector2i) -> Dictionary:
	var cells := {}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if not data.in_bounds(c.x, c.y) or free[data.idx(c.x, c.y)] == 0:
			continue
		free[data.idx(c.x, c.y)] = 0
		cells[c] = true
		for o in CityTypes.FACING_OFFSETS:
			todo.append(c + o)
	return cells


## The most lots that fit in a block: laid from each of its four corners, by rows or by columns, the
## lots along a street first or in one go; on a tie the first way stays.
static func _tile(data: CityData, cells: Dictionary) -> Array[Rect2i]:
	var best: Array[Rect2i] = []
	for street_first in [true, false]:
		for way in 8:
			var sx := -1 if way & 1 else 1
			var sy := -1 if way & 2 else 1
			var order: Array = cells.keys()
			order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				var p := Vector2i(a.x * sx, a.y * sy)
				var q := Vector2i(b.x * sx, b.y * sy)
				return p < q if way & 4 else Vector2i(p.y, p.x) < Vector2i(q.y, q.x))
			var left := cells.duplicate()
			var lots: Array[Rect2i] = []
			for street in ([true, false] if street_first else [false]):
				for c: Vector2i in order:
					var lot := Rect2i(c, Vector2i(LOT, LOT))
					if _fits(left, lot) and (not street or ZoneFill._front(data, lot) >= 0):
						lots.append(lot)
						for y in LOT:
							for x in LOT:
								left.erase(c + Vector2i(x, y))
			if lots.size() > best.size():
				best = lots
	return best


static func _fits(cells: Dictionary, lot: Rect2i) -> bool:
	for y in range(lot.position.y, lot.end.y):
		for x in range(lot.position.x, lot.end.x):
			if not cells.has(Vector2i(x, y)):
				return false
	return true


## Loads the hosts and the neons (ModelLibrary, once the catalog is loaded).
static func load_models(lib: ModelLibrary) -> void:
	for host in host_names():
		_add(lib, ModelLibrary.ADDED_PREFIX + label(host), label(host), lib._load_pack_mesh(HOSTS_FILE, host))
	for neon: String in WALL:
		_add(lib, mesh_name(neon), "neon_wall.glb: " + neon, lib._load_pack_mesh(WALL_FILE, neon))
	lib._close_pack()
	for cat: String in LIBRARY:
		var ids := lib.ids(ModelCatalog.Cat[cat])
		if ids.is_empty():
			push_warning("[Neons] no model for " + cat)
		else:
			lib.named[mesh_name(cat)] = ids[0]


static func _add(lib: ModelLibrary, key: String, text: String, mesh: Mesh) -> void:
	if mesh == null:
		push_warning("[Neons] could not load " + text)
		return
	lib.named[key] = lib.add_mesh(mesh, 0, text)


## Hangs the neon of building `i` on the board of its host, drawn with `xform`.
static func place(data: CityData, lib: ModelLibrary, i: int, host: int, xform: Transform3D, batch: InstanceBatch) -> void:
	var id := lib.named_id(mesh_name(data.b_neon[i]))
	var shape: String = String(data.b_model[i]).get_slice("_", 4)
	if id < 0 or not BOARDS.has(shape):
		return
	var board: Vector2 = BOARDS[shape]
	var room := board - Vector2.ONE * MARGIN * 2.0
	var box := lib.bounds[id]
	var s := minf(room.x / box.size.x, room.y / box.size.y)
	var at := Vector3(0.0, lib.bounds[host].end.y - board.y * 0.5, BOARD_Z + GAP)
	var back := Vector3(box.get_center().x, box.get_center().y, box.position.z)
	batch.add(id, xform * Transform3D(Basis.from_scale(Vector3.ONE * s), at - back * s))


## "angel-wings" -> "Angel wings", "NEON_CLUB_XXX" -> "Club xxx".
static func title(neon: String) -> String:
	return neon.trim_prefix("NEON_").replace("_", " ").replace("-", " ").to_lower().capitalize()
