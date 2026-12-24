class_name NightWindows
extends RefCounted
## Makes the city visible at night.
## Kenney kits: they colour everything from one small palette texture; its
## window swatches (light and mid blue glass) become an emission mask, so only
## the windows glow. One mask per palette (128x128), materials shared as before.
## Curated packs (photo textures): the facade is softly lit, like floodlit
## buildings; the night skyline keeps the lights painted in its own texture.

const ModelCat := ModelCatalog.Cat
## Kit categories whose windows light up.
const CATEGORIES := [ModelCat.SKYSCRAPER, ModelCat.COMMERCIAL, ModelCat.HOUSE, ModelCat.INDUSTRIAL]
## Palette colours used for window glass in the Kenney city kits.
const WINDOW_COLORS := [Color("d0e8ff"), Color("6794d9"), Color("b5ccec")]
const MASK_SIZE := 128
## The houses and blocks of the kits paint their windows slate blue, like their roofs and base
## bands: a window pane is told apart by its shape (upright, small, thin), in model units.
const PANE_WIDTH := Vector2(0.12, 0.42)
const PANE_HEIGHT := Vector2(0.09, 0.22)
const PANE_DEPTH := 0.1
## Share of the panes with the light on, and their brightness at night.
const PANES_LIT := 0.62
const PANE_NIGHT := 1.0
## The light blue glass of the red and white quarter (a flat colour, no texture).
const QUARTER_CATS := [ModelCat.QUARTER_LOW, ModelCat.QUARTER_MID, ModelCat.QUARTER_TALL]
const QUARTER_NIGHT := 0.9
## Pack categories lit at night -> brightness of the facade.
const PACK_GLOW := {
	ModelCat.TOWER_PHOTO: 0.45, ModelCat.LANDMARK: 0.55, ModelCat.NY_STREET: 0.45,
	ModelCat.NY_MIDRISE: 0.45, ModelCat.PANEL: 0.4, ModelCat.QUARTER_LOW: 0.35,
	ModelCat.QUARTER_MID: 0.35, ModelCat.QUARTER_TALL: 0.35, ModelCat.POLICE: 0.5,
	ModelCat.STADIUM: 0.75, ModelCat.OUTPOST: 0.25,
	ModelCat.POLICE_MAIN: 0.55, ModelCat.CITY_HALL_MAIN: 0.6, ModelCat.HOSPITAL_MAIN: 0.6,
	ModelCat.SCHOOL_MAIN: 0.45, ModelCat.PHARMACY: 0.55, ModelCat.GAS_STATION: 0.7,
	ModelCat.UN_TOWER: 0.55, ModelCat.CRANE: 0.35, ModelCat.BRIDGE: 0.6,
	ModelCat.BANK_PACK: 0.6, ModelCat.BANK_MIN: 0.6, ModelCat.ZONE_APT: 0.4, ModelCat.ZONE_QUARTER: 0.35, ModelCat.HOUSE2: 0.35, ModelCat.TOWN2: 0.4,
	ModelCat.SHOP2: 0.5, ModelCat.HOTEL_SMALL: 0.55, ModelCat.HOTEL_PACK: 0.6, ModelCat.HOTEL_LOW: 0.55, ModelCat.MUSEUM_PACK: 0.6,
	ModelCat.CHURCH_PACK: 0.4, ModelCat.GAS_PACK: 0.8, ModelCat.WAREHOUSE: 0.3, ModelCat.FACTORY: 0.45,
	ModelCat.RUIN: 0.3, ModelCat.URBAN: 0.6, ModelCat.MCDONALDS: 0.7, ModelCat.BURGER_KING: 0.6,
	ModelCat.METAL_BRIDGE: 0.4, ModelCat.MANSION: 0.4, ModelCat.PRISON_BLOCK: 0.4, ModelCat.POOR_SLAB: 0.3,
	ModelCat.POOR_BLOCK: 0.3, ModelCat.RUSSIAN: 0.3, ModelCat.STALL: 0.7, ModelCat.POLICE_CAR: 0.3,
	ModelCat.COOLING: 0.3, ModelCat.COOLING_HALL: 0.3, ModelCat.WATCHTOWER: 0.2,
	# The floodlights (concert camp, prison) shine by themselves at night: no light is added.
	ModelCat.FLOODLIGHT: 1.3,
}
## Neon roof signs: dim by day, very bright at night (they glow in their own colours).
const NEON_PACKS := [ModelCat.NEON_CONTROLLER, ModelCat.NEON_PACMAN, ModelCat.NEON_WOMAN,
		ModelCat.NEON_JOYSTICK, ModelCat.NEON_MARTINI, ModelCat.NEON_BAR,
		ModelCat.NEON_BULL, ModelCat.NEON_FUN, ModelCat.NEON_PALM,
		ModelCat.NEON_CLUB, ModelCat.NEON_GIRL, ModelCat.NEON_LOVE,
		ModelCat.NEON_CLUB_BOLD, ModelCat.NEON_CLUB_XXX, ModelCat.NEON_CLUB_OPEN,
		ModelCat.NEON_CLUB_PRIVE, ModelCat.NEON_CLUB_LIVE, ModelCat.NEON_HEART]
## The casinos and clubs of Las Vegas: their bulbs, neons and lit windows (the materials with an
## emissiveFactor) glow dimly by day, brightly at night; the walls are not lit.
const VEGAS_PACKS := [ModelCat.VEGAS_CASINO, ModelCat.VEGAS_CLUB]
const VEGAS_DAY := 0.3
const VEGAS_NIGHT := 2.5
## A lit logo keeps its own colours at night (as bright as a neon, they would all turn white).
const LOGO_PACKS := [ModelCat.SIGN_WINDOWS]
const LOGO_DAY := 0.15
const LOGO_NIGHT := 0.9
const NEON_DAY := 0.35
const NEON_NIGHT := 5.0
## The thin tubes of the wall neons (VegasNeons): any brighter, their colours turn white.
const WALL_NEON_NIGHT := 1.6
## Brightness of the halo (a bigger copy added behind the sign) at night.
const HALO_NIGHT := 3.0
## Night packs keep the lights painted in their emission map (a lit facade where they have none).
const NIGHT_PACKS := [ModelCat.URBAN2, ModelCat.NIGHT_TOWER]
## Billboard panels at night: soft warm white, at this brightness.
const BILLBOARD_LIGHT := Color(1.0, 0.96, 0.88)
const BILLBOARD_GLOW := 1.0
## Night duplicates (tools/make_night_variants.py: the pharmacy cross, the police lights, the
## lit words CINEMA, HOTEL and POLICE, the hotel stars) bring
## their own night map, which holds a third of the final light: off by day, x3 at night.
## A higher value makes the light the lamps throw around them stronger; the lamps themselves
## keep their colour.
const OWN_NIGHT := 3.0
## The glow round the blue beacons of the forest fire truck (lamp_glow) and its strength at night.
const LAMP_GLOW_BLUE := Color(0.1, 0.42, 1.0)
const LAMP_GLOW_NIGHT := 1.6
## The warm light round a street lamp.
const LAMP_GLOW_STREET := Color(1.0, 0.62, 0.22)


static func apply(lib: ModelLibrary) -> void:
	_apply_kits(lib)
	var done := {}
	for cat in PACK_GLOW:
		for id in lib.ids(cat):
			if not light_own(lib.meshes[id]):
				_light_facade(lib.meshes[id], PACK_GLOW[cat], done)
	# Not lit as a whole: only their night map (the blue beacons of the forest fire truck,
	# the red word CINEMA, the windows and the gold dollar sign of the dollar buildings).
	for cat in [ModelCat.TRUCK_CCF, ModelCat.CINEMA2, ModelCat.VEGAS_DOLLAR]:
		for id in lib.ids(cat):
			light_own(lib.meshes[id])
	var glass := {}
	for cat in QUARTER_CATS:
		for id in lib.ids(cat):
			_light_panes(lib.meshes[id] as ArrayMesh, glass, {}, true)
	for cat in [ModelCat.SKYLINE2, ModelCat.FUTURE, ModelCat.NIGHT_SKYLINE]:
		for id in lib.ids(cat):
			_light_skyline(lib.meshes[id], done)
	for cat in NEON_PACKS:
		for id in lib.ids(cat):
			_light_facade(lib.meshes[id], NEON_NIGHT, done, NEON_DAY, true)
	var paint := StandardMaterial3D.new() # every unlit colour of the buildings of Las Vegas
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.85
	for cat in VEGAS_PACKS:
		for id in lib.ids(cat):
			_light_glowing(lib.meshes[id], done)
			lib.meshes[id] = _merge_unlit(lib.meshes[id], paint)
	for cat in LOGO_PACKS:
		for id in lib.ids(cat):
			_light_facade(lib.meshes[id], LOGO_NIGHT, done, LOGO_DAY)
	for cat in NIGHT_PACKS:
		for id in lib.ids(cat):
			var mesh := lib.meshes[id]
			var has_lights := false
			for s in mesh.get_surface_count():
				var mat := mesh.surface_get_material(s) as BaseMaterial3D
				has_lights = has_lights or (mat != null and mat.emission_enabled)
			if has_lights:
				_light_skyline(mesh, done)
			else:
				_light_facade(mesh, 0.45, done)
	for id in lib.ids(ModelCat.BILLBOARD):
		light_billboard(lib.meshes[id])
	# The hand-placed buildings (MapPlacements): their own night map, else a lit facade.
	for label: String in MapPlacements.PACK_MODELS:
		var id := lib.named_id(ModelLibrary.ADDED_PREFIX + label)
		if id >= 0 and label == VEGAS_SIGN:
			_light_vegas_sign(lib.meshes[id])
		elif id >= 0 and label != MapPlacements.DISH_MODEL and not light_own(lib.meshes[id]):
			_light_facade(lib.meshes[id], MapPlacements.NIGHT_GLOW, done)
	# The neons of Las Vegas and their buildings (VegasNeons).
	for host in VegasNeons.host_names():
		var id := lib.named_id(ModelLibrary.ADDED_PREFIX + VegasNeons.label(host))
		if id >= 0:
			_light_glowing(lib.meshes[id], done)
			lib.meshes[id] = _merge_unlit(lib.meshes[id], paint)
	for neon: String in VegasNeons.WALL:
		var id := lib.named_id(VegasNeons.mesh_name(neon))
		if id >= 0:
			_light_facade(lib.meshes[id], WALL_NEON_NIGHT, done, NEON_DAY, true)
	ClubSigns.build(lib)
	CityHallSign.build(lib)
	lib.add_named("lamp_glow_blue", lamp_glow(LAMP_GLOW_BLUE))
	lib.add_named("lamp_glow_street", lamp_glow(LAMP_GLOW_STREET))


## The glow in the air round a small lamp (one cell across, scaled by its instance): a soft round
## spot that always faces the camera and only adds light, invisible by day. It lights nothing
## else. Its middle is the lamp; it is drawn a bit nearer to the camera, so that what the lamp
## stands on does not cut it in half.
static func lamp_glow(color: Color) -> ArrayMesh:
	var spot := Gradient.new()
	spot.offsets = PackedFloat32Array([0.0, 0.1, 0.22, 0.45, 0.7, 1.0])
	spot.colors = PackedColorArray([color.lerp(Color.WHITE, 0.75), color.lerp(Color.WHITE, 0.4), color * 0.75,
			color * 0.3, color * 0.09, Color.BLACK])
	var tex := GradientTexture2D.new()
	tex.gradient = spot
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.albedo_color = Color.BLACK
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	m.emission_texture = tex
	SignAtlas.register_night(m, 0.0, LAMP_GLOW_NIGHT)
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0, 0.6)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, quad.get_mesh_arrays())
	out.surface_set_material(0, m)
	return out


## The sign WELCOME TO LAS VEGAS: part of the name of each material -> [colour of its light, day,
## night]. The tubes and bulbs glow in their own colours, the letters stand out on the board.
const VEGAS_SIGN := "vegas_sign.glb: VegasSign"
const VEGAS_SIGN_LIGHTS := {
	"GlowCYAN": [Color(0.0, 0.85, 1.0), 0.3, 1.6], "GlowOrange": [Color(1.0, 0.42, 0.0), 0.3, 1.6],
	"GlowStarWhite": [Color(1.0, 0.95, 0.8), 0.3, 1.4], "GlowRed": [Color(1.0, 0.05, 0.03), 0.3, 1.6],
	"GlowWelcomeWhite": [Color(1.0, 0.93, 0.75), 0.2, 1.2], "GlowWELCOME": [Color(1.0, 0.12, 0.03), 0.3, 1.6],
	"GlowFramePurple": [Color(1.0, 0.1, 0.9), 0.3, 1.7], "GlowFrameOrange": [Color(1.0, 0.75, 0.1), 0.3, 1.6],
	"lambert20": [Color(1.0, 0.03, 0.02), 0.0, 1.5], "phong1": [Color(0.12, 0.45, 1.0), 0.0, 1.5],
	"lambert17": [Color(1.0, 0.72, 0.05), 0.0, 0.8], "lambert18": [Color(0.12, 0.1, 1.0), 0.0, 0.45],
	"lambert19": [Color(1.0, 0.05, 0.02), 0.0, 0.7],
}


static func _light_vegas_sign(mesh: Mesh) -> void:
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat == null:
			continue
		for part: String in VEGAS_SIGN_LIGHTS:
			if mat.resource_name.contains(part):
				var light: Array = VEGAS_SIGN_LIGHTS[part]
				var m := mat.duplicate() as BaseMaterial3D
				m.emission_enabled = true
				m.emission = light[0]
				SignAtlas.register_night(m, light[1], light[2])
				mesh.surface_set_material(s, m)
				break


## Billboards: only the flat poster panel lights up at night, lit by its own picture (a blank
## panel glows plain white); the frame stays dark. Returns false when no panel was found.
static func light_billboard(mesh: Mesh) -> bool:
	if mesh.has_meta("night_lit"):
		return mesh.get_meta("night_lit")
	var found := false
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat == null or not _is_panel(mesh, s):
			continue
		var m := mat.duplicate() as BaseMaterial3D
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED # the park panel is alpha-cut at 1.0
		m.emission_enabled = true
		m.emission = BILLBOARD_LIGHT
		m.emission_texture = mat.albedo_texture
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		SignAtlas.register_night(m, 0.0, BILLBOARD_GLOW)
		mesh.surface_set_material(s, m)
		found = true
	mesh.set_meta("night_lit", found)
	return found


## Models with their own night map (an emission texture): only the map lights up, at
## night. Returns false when the mesh has no such map.
static func light_own(mesh: Mesh) -> bool:
	if mesh.has_meta("own_night"):
		return mesh.get_meta("own_night")
	var lit := {}
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat == null or mat.emission_texture == null or lit.has(mat):
			continue
		mat.emission_enabled = true
		# The map alone is the light. The importer leaves the emission colour white (the
		# emissiveFactor of the file): added to the map, it would turn the whole model white.
		mat.emission = Color.BLACK
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		# The map has its own texture coordinates when the model brings a second set.
		mat.emission_on_uv2 = (mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV2) != 0
		SignAtlas.register_night(mat, 0.0, OWN_NIGHT)
		lit[mat] = true
	mesh.set_meta("own_night", not lit.is_empty())
	return not lit.is_empty()


## A surface whose bounding box is almost flat (thinner than 2% of its width).
static func _is_panel(mesh: Mesh, s: int) -> bool:
	var verts: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
	if verts.is_empty():
		return false
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	return box.size[box.get_shortest_axis_index()] < box.get_longest_axis_size() * 0.02


## Copy of every material of `mesh` whose texture also lights it at night.
## `keep_emission` keeps the emission colour the material already has (neon signs).
static func _light_facade(mesh: Mesh, energy: float, done: Dictionary, day: float = 0.0,
		keep_emission: bool = false) -> void:
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat == null:
			continue
		if not done.has(mat):
			var m := mat.duplicate() as BaseMaterial3D
			m.emission_enabled = true
			if mat.albedo_texture != null:
				m.emission = Color.BLACK
				m.emission_texture = mat.albedo_texture
				m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			elif not (keep_emission and mat.emission_enabled):
				m.emission = mat.albedo_color
			SignAtlas.register_night(m, day, energy)
			done[mat] = m
			done[m] = m
		mesh.surface_set_material(s, done[mat])


## Only the materials that glow by themselves (emissiveFactor): day and night brightness.
static func _light_glowing(mesh: Mesh, done: Dictionary) -> void:
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat == null or not mat.emission_enabled:
			continue
		if not done.has(mat):
			var m := mat.duplicate() as BaseMaterial3D
			SignAtlas.register_night(m, VEGAS_DAY, VEGAS_NIGHT)
			done[mat] = m
			done[m] = m
		mesh.surface_set_material(s, done[mat])


## The same mesh with its unlit plain colours in one surface, as vertex colours drawn with `paint`:
## one draw call for the walls, ledges and roof units of a detailed building instead of a dozen.
## The surfaces that glow keep their own materials.
static func _merge_unlit(mesh: Mesh, paint: Material) -> ArrayMesh:
	var out := ArrayMesh.new()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		var arrays := mesh.surface_get_arrays(s)
		if mat == null or mat.emission_enabled or mat.albedo_texture != null:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(out.get_surface_count() - 1, mat)
			continue
		var from := points.size()
		points.append_array(arrays[Mesh.ARRAY_VERTEX])
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		colors.resize(points.size())
		for k in range(from, points.size()):
			colors[k] = mat.albedo_color
		for k: int in arrays[Mesh.ARRAY_INDEX]:
			indices.append(from + k)
	if not points.is_empty():
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = points
		all[Mesh.ARRAY_NORMAL] = normals
		all[Mesh.ARRAY_COLOR] = colors
		all[Mesh.ARRAY_INDEX] = indices
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
		out.surface_set_material(out.get_surface_count() - 1, paint)
	return out


## A copy of a neon sign that only adds light (additive, invisible by day): drawn a bit
## bigger behind the sign it thickens the glow.
static func _halo(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(s))
		var src := mesh.surface_get_material(s) as BaseMaterial3D
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color.BLACK
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		if src != null and src.emission_texture != null:
			m.emission = Color.BLACK
			m.emission_texture = src.emission_texture
		elif src != null:
			m.emission = src.emission if src.emission_enabled else src.albedo_color
		SignAtlas.register_night(m, 0.0, HALO_NIGHT)
		out.surface_set_material(s, m)
	return out


## The skyline has its city lights in an emission map: dim by day, bright at night.
static func _light_skyline(mesh: Mesh, done: Dictionary) -> void:
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat == null or done.has(mat) or not mat.emission_enabled:
			continue
		done[mat] = mat
		SignAtlas.register_night(mat, 0.15, 1.6)


static func _apply_kits(lib: ModelLibrary) -> void:
	var lit_materials := {}
	var masks := {}
	var panes := {}
	var images := {}
	for cat in CATEGORIES:
		for id in lib.ids(cat):
			var mesh := lib.meshes[id]
			if cat != ModelCat.SKYSCRAPER:
				_light_panes(mesh as ArrayMesh, panes, images, false)
			for s in mesh.get_surface_count():
				var mat := mesh.surface_get_material(s) as BaseMaterial3D
				if mat == null or mat.albedo_texture == null or (mat.emission_enabled and mat.emission_on_uv2):
					continue
				if not lit_materials.has(mat):
					lit_materials[mat] = _lit_copy(mat, masks)
				if lit_materials[mat] != null:
					mesh.surface_set_material(s, lit_materials[mat])


static func _lit_copy(mat: BaseMaterial3D, masks: Dictionary) -> BaseMaterial3D:
	var tex := mat.albedo_texture
	if not masks.has(tex):
		masks[tex] = _mask(tex)
	if masks[tex] == null:
		return null
	var m := mat.duplicate() as BaseMaterial3D
	m.emission_enabled = true
	# Additive emission: black colour + mask, so only the windows glow.
	m.emission = Color.BLACK
	m.emission_texture = masks[tex]
	SignAtlas.register_night(m, 0.0, 1.3)
	return m


## Warm light where the palette has window glass, black elsewhere.
static func _mask(tex: Texture2D) -> Texture2D:
	var img := tex.get_image()
	if img == null:
		return null # headless runs have no texture data
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(MASK_SIZE, MASK_SIZE, Image.INTERPOLATE_NEAREST)
	var found := false
	for y in MASK_SIZE:
		for x in MASK_SIZE:
			var c := img.get_pixel(x, y)
			var lit := false
			for w in WINDOW_COLORS:
				if absf(c.r - w.r) + absf(c.g - w.g) + absf(c.b - w.b) < 0.08:
					lit = true
					break
			found = found or lit
			img.set_pixel(x, y, SignAtlas.WINDOW_LIGHT if lit else Color.BLACK)
	return ImageTexture.create_from_image(img) if found else null

## Lights some of the windows of a mesh without adding a surface: the second UV set tells the
## lit faces apart, and a two texel map read through it holds their light. `glass`: the flat
## light blue surfaces are the windows; else the slate panes (and the pale glass) of a kit.
static func _light_panes(mesh: ArrayMesh, materials: Dictionary, images: Dictionary, glass: bool) -> void:
	if mesh == null or mesh.has_meta("panes"):
		return
	mesh.set_meta("panes", true)
	var surfaces := []
	var found := false
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		var arrays := mesh.surface_get_arrays(s)
		var flags := PackedVector2Array()
		if mat != null and glass and mat.albedo_texture == null and _is_glass(mat.albedo_color):
			flags = _lit_faces(arrays, null)
		elif mat != null and not glass and mat.albedo_texture != null:
			flags = _lit_faces(arrays, _readable(mat.albedo_texture, images))
		surfaces.append([arrays, flags, mat])
		found = found or not flags.is_empty()
	if not found:
		return
	mesh.clear_surfaces()
	for entry in surfaces:
		var arrays: Array = entry[0]
		var flags: PackedVector2Array = entry[1]
		var mat: Material = entry[2]
		if not flags.is_empty():
			arrays[Mesh.ARRAY_TEX_UV2] = flags
			mat = _pane_material(mat as BaseMaterial3D, materials, QUARTER_NIGHT if glass else PANE_NIGHT)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static func _is_glass(c: Color) -> bool:
	return c.b > c.r + 0.15 and c.g > c.r + 0.1


static func _readable(tex: Texture2D, images: Dictionary) -> Image:
	if not images.has(tex):
		var img := tex.get_image()
		if img != null:
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
		images[tex] = img
	return images[tex]


## UV2 of a surface: (0.75, ..) on the lit faces, (0.25, ..) elsewhere; empty when none is lit.
## Without `img` the whole surface is glass.
static func _lit_faces(arrays: Array, img: Image) -> PackedVector2Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs := PackedVector2Array()
	if img != null:
		if arrays[Mesh.ARRAY_TEX_UV] == null:
			return PackedVector2Array()
		uvs = arrays[Mesh.ARRAY_TEX_UV]
	var index := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		index = arrays[Mesh.ARRAY_INDEX]
	if index.is_empty():
		index.resize(verts.size())
		for i in verts.size():
			index[i] = i
	var panes: Array[int] = []   # first index of the upright slate (or glass) triangles
	var lit: Array[int] = []
	for t in range(0, index.size() - 2, 3):
		if img == null:
			panes.append(t)
			continue
		var uv := (uvs[index[t]] + uvs[index[t + 1]] + uvs[index[t + 2]]) / 3.0
		var c := img.get_pixel(mini(int(fposmod(uv.x, 1.0) * img.get_width()), img.get_width() - 1),
				mini(int(fposmod(uv.y, 1.0) * img.get_height()), img.get_height() - 1))
		for w in WINDOW_COLORS:
			if absf(c.r - w.r) + absf(c.g - w.g) + absf(c.b - w.b) < 0.08:
				lit.append(t)
				break
		if c.r8 < 70 or c.r8 > 115 or c.g8 < 75 or c.g8 > 125 or c.b8 < c.r8 + 20 or c.b8 >= 150:
			continue
		var normal := (verts[index[t + 1]] - verts[index[t]]).cross(verts[index[t + 2]] - verts[index[t]])
		if absf(normal.y) < 0.3 * normal.length():
			panes.append(t)
	# Faces that share a corner make one pane.
	var parent := {}
	var corner := {}
	for t in panes:
		parent[t] = t
	for t in panes:
		for k in 3:
			var key := Vector3i((verts[index[t + k]] * 1000.0).round())
			if corner.has(key):
				parent[_root(parent, t)] = _root(parent, corner[key])
			else:
				corner[key] = t
	var boxes := {}
	for t in panes:
		var r: int = _root(parent, t)
		for k in 3:
			var v := verts[index[t + k]]
			boxes[r] = (boxes[r] as AABB).expand(v) if boxes.has(r) else AABB(v, Vector3.ZERO)
	for t in panes:
		var box: AABB = boxes[_root(parent, t)]
		var width := maxf(box.size.x, box.size.z)
		if img != null and (width < PANE_WIDTH.x or width > PANE_WIDTH.y or box.size.y < PANE_HEIGHT.x
				or box.size.y > PANE_HEIGHT.y or minf(box.size.x, box.size.z) > PANE_DEPTH):
			continue
		var mid := Vector3i((box.get_center() * 100.0).round())
		if float(CityTypes.hash2(mid.x * 31 + mid.y, mid.z, 887) & 1023) / 1024.0 < PANES_LIT:
			lit.append(t)
	if lit.is_empty():
		return PackedVector2Array()
	var out := PackedVector2Array()
	out.resize(verts.size())
	out.fill(Vector2(0.25, 0.5))
	for t in lit:
		for k in 3:
			out[index[t + k]] = Vector2(0.75, 0.5)
	return out


static func _root(parent: Dictionary, t: int) -> int:
	while parent[t] != t:
		parent[t] = parent[parent[t]]
		t = parent[t]
	return t


static func _pane_material(mat: BaseMaterial3D, materials: Dictionary, night: float) -> BaseMaterial3D:
	if not materials.has(mat):
		var img := Image.create(2, 1, false, Image.FORMAT_RGBA8)
		img.set_pixel(0, 0, Color.BLACK)
		img.set_pixel(1, 0, SignAtlas.WINDOW_LIGHT)
		var m := mat.duplicate() as BaseMaterial3D
		m.emission_enabled = true
		# Additive: black colour + map, so that only the lit faces glow.
		m.emission = Color.BLACK
		m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		m.emission_texture = ImageTexture.create_from_image(img)
		m.emission_on_uv2 = true
		SignAtlas.register_night(m, 0.0, night)
		materials[mat] = m
	return materials[mat]
