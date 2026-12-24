class_name BuildingPicker
extends Node
## Makes every building clickable. A click (or tap) that is not a drag casts the camera
## ray against the buildings; the nearest one hit is selected:
##   - it glows (a pulsing skin over the building, a frame and a wave on the ground,
##     a bobbing arrow above it, always visible),
##   - an information bubble opens over it (BuildingPopup),
##   - `building_selected` is emitted with the info Dictionary (see BuildingInfo), so
##     that a database or game logic can react to a precise building later.
## Clicking elsewhere, Esc or the X of the bubble clears the selection.
## Things that are not numbered buildings (the vehicles, the shops, the roadblock pieces) are
## clickable too: their MeshInstance3D carries a "pick" meta Dictionary and is handed over
## with add_props() (see BuildingInfo.for_prop for the info they show).

signal building_selected(info: Dictionary)
signal selection_cleared

const OVERLAY := preload("res://shaders/selection_overlay.gdshader")
const RING := preload("res://shaders/selection_ring.gdshader")
## Highest building the quick test allows for (cells); the exact test uses the real model.
const COARSE_HEIGHT := 45.0
## Height of fillers without a model (plazas, gardens, yards).
const FLAT_HEIGHT := 0.6

var selected := -1
## Index in `_props` of the selected vehicle/shop/roadblock piece, or -1.
var selected_prop := -1
## Entries {"box": AABB, "mesh": Mesh, "xform": Transform3D, "info": Dictionary}.
var _props: Array[Dictionary] = []

var _cam: IsoCamera
var _data: CityData
var _lib: ModelLibrary
var _popup: BuildingPopup
var _fx := Node3D.new()
var _overlay: MeshInstance3D
var _ring: MeshInstance3D
var _arrow: MeshInstance3D
var _box := AABB()
var _footprint := Vector2.ONE


func setup(cam: IsoCamera, data: CityData, lib: ModelLibrary) -> void:
	_cam = cam
	_data = data
	_lib = lib
	_cam.tapped.connect(_on_tap)
	_popup = BuildingPopup.new()
	add_child(_popup)
	_popup.closed.connect(clear)
	_fx.name = "SelectionFx"
	add_child(_fx)
	_build_fx()
	_fx.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and (selected >= 0 or selected_prop >= 0):
		clear()


func _on_tap(screen_pos: Vector2) -> void:
	var from := _cam.project_ray_origin(screen_pos)
	var dir := _cam.project_ray_normal(screen_pos)
	var b := _pick_building(from, dir)
	var p := _pick_prop(from, dir)
	if b.x < 0 and p.x < 0:
		clear()
	elif p.x >= 0 and (b.x < 0 or p.y < b.y or _stands_on(int(p.x), int(b.x))):
		select_prop(int(p.x))
	else:
		select(int(b.x))


## True when prop `k` is one placed by hand that stands inside the lot of building `b` (a
## helicopter on the airbase): the click means the prop, not the building round it.
func _stands_on(k: int, b: int) -> bool:
	var info: Dictionary = _props[k]["info"]
	return info["kind"] == "EXTRA" and _data.building_rect(b).has_point(info["cell"])


## Registers every child MeshInstance3D of `root` that has a "pick" meta (a Dictionary with
## uid, number, title, kind, model, category, note) as a clickable thing.
func add_props(root: Node) -> int:
	var n := 0
	for c in root.get_children():
		if not c is MeshInstance3D or not c.has_meta("pick"):
			continue
		var mi: MeshInstance3D = c
		var m: Dictionary = mi.get_meta("pick")
		var info := BuildingInfo.for_prop(_data, m["uid"], m["number"], m["title"], m["kind"],
				m["model"], m["category"], mi, m["note"], m.get("front", Vector3.FORWARD))
		_props.append({"box": mi.transform * mi.mesh.get_aabb(), "mesh": mi.mesh,
				"xform": mi.transform, "info": info})
		n += 1
	return n


## Registers one clickable thing that is drawn elsewhere (an instance of a MultiMesh): its
## mesh, its transform and the same "pick" Dictionary as add_props reads.
func add_prop(mesh: Mesh, xform: Transform3D, m: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = xform
	var info := BuildingInfo.for_prop(_data, m["uid"], m["number"], m["title"], m["kind"],
			m["model"], m["category"], mi, m["note"], m.get("front", Vector3.FORWARD))
	mi.free()
	_props.append({"box": xform * mesh.get_aabb(), "mesh": mesh, "xform": xform, "info": info})


## (index, distance) of the nearest vehicle/shop/roadblock piece on the ray, or (-1, INF).
func _pick_prop(from: Vector3, dir: Vector3) -> Vector2:
	var best := Vector2(-1.0, INF)
	for k in _props.size():
		var hit = (_props[k]["box"] as AABB).intersects_ray(from, dir)
		if hit != null:
			var t := from.distance_to(hit)
			if t < best.y:
				best = Vector2(k, t)
	return best


# --- Picking ---------------------------------------------------------------------------------
## The building under a screen position, or -1.
func pick(screen_pos: Vector2) -> int:
	return int(_pick_building(_cam.project_ray_origin(screen_pos), _cam.project_ray_normal(screen_pos)).x)


## (index, distance) of the nearest building on the ray, or (-1, INF).
func _pick_building(from: Vector3, dir: Vector3) -> Vector2:
	var best := -1
	var best_t := INF
	for i in _data.building_count():
		if _data.b_kind[i] == CityTypes.Kind.EMPTY:
			continue
		var r := _data.building_rect(i)
		var coarse := AABB(Vector3(r.position.x, 0.0, r.position.y), Vector3(r.size.x, COARSE_HEIGHT, r.size.y))
		if coarse.intersects_ray(from, dir) == null:
			continue
		var hit = _box_of(i).intersects_ray(from, dir)
		if hit != null:
			var t := from.distance_to(hit)
			if t < best_t:
				best_t = t
				best = i
	return Vector2(best, best_t)


## World box of building `i` (its real model when it has one).
func _box_of(i: int) -> AABB:
	var pick := BuildingPlacer.pick_for(_data, _lib, i)
	if not pick.is_empty():
		var xform: Transform3D = pick["xform"]
		return xform * _lib.bounds[pick["id"]]
	var r := _data.building_rect(i)
	return AABB(Vector3(r.position.x, 0.0, r.position.y), Vector3(r.size.x, FLAT_HEIGHT, r.size.y))


# --- Selection ---------------------------------------------------------------------------------
func select_prop(k: int) -> void:
	selected = -1
	selected_prop = k
	var e: Dictionary = _props[k]
	_box = e["box"]
	_footprint = Vector2(_box.size.x, _box.size.z)
	_fx.visible = true
	_overlay.visible = true
	_overlay.mesh = e["mesh"]
	_overlay.transform = e["xform"]
	var c := _box.get_center()
	_ring.position = Vector3(c.x, 0.07, c.z)
	_popup.show_info(e["info"])
	building_selected.emit(e["info"])


func select(i: int) -> void:
	selected = i
	selected_prop = -1
	_box = _box_of(i)
	var r := _data.building_rect(i)
	_footprint = Vector2(r.size)
	var info := BuildingInfo.describe(_data, _lib, i)
	_show_fx(i)
	_popup.show_info(info)
	building_selected.emit(info)


func clear() -> void:
	if selected < 0 and selected_prop < 0:
		return
	selected = -1
	selected_prop = -1
	_fx.visible = false
	_popup.hide_popup()
	selection_cleared.emit()


func _process(_delta: float) -> void:
	if selected < 0 and selected_prop < 0:
		return
	var zs := _zoom_scale()
	var c := _box.get_center()
	var top := _box.end.y
	_popup.set_anchor(_cam.unproject_position(Vector3(c.x, top + 0.8 * zs, c.z)))
	# Bobbing arrow, a little bigger when zoomed out so that it stays easy to see.
	var bob := sin(Time.get_ticks_msec() * 0.005) * 0.35 * zs
	_arrow.position = Vector3(c.x, top + 1.6 * zs + bob, c.z)
	_arrow.scale = Vector3.ONE * zs
	_arrow.rotation.y += _delta * 1.8
	var size := maxf(_footprint.x, _footprint.y) + 8.0 * zs
	var quad := _ring.mesh as QuadMesh
	quad.size = Vector2(size, size)
	var mat := _ring.material_override as ShaderMaterial
	mat.set_shader_parameter("half_size", _footprint * 0.5 / size)
	mat.set_shader_parameter("thickness", 0.16 * zs / size)


## 1 when zoomed in, more when zoomed out.
func _zoom_scale() -> float:
	return clampf(_cam.zoom / 55.0, 1.0, 6.0)


func _show_fx(i: int) -> void:
	_fx.visible = true
	var pick := BuildingPlacer.pick_for(_data, _lib, i)
	if pick.is_empty():
		_overlay.visible = false
	else:
		_overlay.visible = true
		_overlay.mesh = _lib.meshes[pick["id"]]
		_overlay.transform = pick["xform"]
	var c := _box.get_center()
	_ring.position = Vector3(c.x, 0.07, c.z)


func _build_fx() -> void:
	_overlay = MeshInstance3D.new()
	var glow := ShaderMaterial.new()
	glow.shader = OVERLAY
	_overlay.material_override = glow
	_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx.add_child(_overlay)

	_ring = MeshInstance3D.new()
	_ring.mesh = QuadMesh.new()
	_ring.rotation_degrees = Vector3(-90, 0, 0)
	var ring_mat := ShaderMaterial.new()
	ring_mat.shader = RING
	_ring.material_override = ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx.add_child(_ring)

	_arrow = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.6
	cone.bottom_radius = 0.0
	cone.height = 1.3
	cone.radial_segments = 4
	_arrow.mesh = cone
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow_mat.albedo_color = Color(1.0, 0.72, 0.18)
	arrow_mat.no_depth_test = true
	arrow_mat.render_priority = 5
	_arrow.material_override = arrow_mat
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx.add_child(_arrow)
