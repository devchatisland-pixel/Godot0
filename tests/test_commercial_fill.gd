extends SceneTree
## The commercial zone has no bare ground left (CommercialFill), nothing it built overlaps another
## building or a street, its shops stand on a street, its parks have a model, and no shop stands on
## a lot cleared by hand. The lots of OWN_PARKS each have their own park, found nowhere else.
##   godot --headless --path . --script res://tests/test_commercial_fill.gd

const Kind := CityTypes.Kind
var _fails := 0


func _init() -> void:
	var cfg := CityConfig.create()
	cfg.use_threads = false
	var data := CityGenerator.new(cfg).generate()
	var owner := {}
	var parks := 0
	var own := {}
	for b in data.building_count():
		if data.b_kind[b] == Kind.EMPTY:
			continue
		var park: bool = data.b_kind[b] == Kind.CITY_PARK
		var r := data.building_rect(b)
		if park:
			parks += 1
			var model: String = data.b_model.get(b, "")
			if CommercialFill.OWN_PARKS.values().has(model):
				if CommercialFill.OWN_PARKS.get(r.position, "") != model or own.has(model):
					_fail("B-%05d has the park of another lot: %s" % [b, model])
				var size := model.split("_")[1].split("x")
				if mini(r.size.x, r.size.y) != int(size[0]) or maxi(r.size.x, r.size.y) != int(size[1]):
					_fail("B-%05d is not of the size of %s" % [b, model])
				own[model] = true
			elif not CommercialFill.models().has(model):
				_fail("B-%05d has no park model" % b)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				if park and data.is_road(x, y):
					_fail("B-%05d lies on the street at %s" % [b, c])
				if owner.has(c) and (park or data.b_kind[owner[c]] == Kind.CITY_PARK):
					_fail("B-%05d and B-%05d overlap at %s" % [b, owner[c], c])
				owner[c] = b
	if own.size() != CommercialFill.OWN_PARKS.size():
		_fail("only %d of the %d lots with their own park" % [own.size(), CommercialFill.OWN_PARKS.size()])
	var bare := 0
	for y in data.size:
		for x in data.size:
			if x != CommercialFill.EMPTY_STRIPE_X and data.zone_at(x, y) == CityTypes.Zone.COMMERCIAL \
					and not data.is_road(x, y) and not owner.has(Vector2i(x, y)):
				bare += 1
				print("FAIL bare ground at %d,%d" % [x, y])
	if bare > 0:
		_fail("%d commercial cells are bare" % bare)
	if parks < 20:
		_fail("only %d parks" % parks)
	# The shops of one cell are those of this step: on a street, never where a lot was cleared by hand.
	var shops := 0
	for b in data.building_count():
		var r := data.building_rect(b)
		if data.b_kind[b] == Kind.SHOP and r.size == Vector2i.ONE and data.b_seed[b] == CityTypes.hash2(r.position.x, r.position.y, 1225):
			shops += 1
			if ZoneFill._front(data, r) < 0:
				_fail("B-%05d has no street" % b)
			for e in ZoneFill.keep_empty:
				if data.b_kind[e] == Kind.EMPTY and data.building_rect(e).has_point(r.position):
					_fail("B-%05d stands on the lot B-%05d cleared by hand" % [b, e])
	print("[Test] %d parks, %d shops, %d bare cells" % [parks, shops, bare])
	print("[Test] %s" % ("FAILED: %d" % _fails if _fails > 0 else "all commercial fill checks passed"))
	quit(1 if _fails > 0 else 0)


func _fail(msg: String) -> void:
	_fails += 1
	print("[Test] FAIL: ", msg)
