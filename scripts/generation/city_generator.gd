class_name CityGenerator
extends RefCounted
## Runs every generation step in order. Designed to run on a worker thread:
## it only touches its own CityData and reports progress through a callable.

var _cfg: CityConfig
var _progress: Callable


func _init(cfg: CityConfig, progress: Callable = Callable()) -> void:
	_cfg = cfg
	_progress = progress


func generate() -> CityData:
	var t0 := Time.get_ticks_msec()
	MapLayout.set_scale(_cfg.map_scale)
	ZoneFill.keep_empty.clear()
	# The city as it was (generated alone on its own grid), then the map around it.
	var core := _generate_core()
	var core_data: CityData = core["data"]
	var data := CityData.new(_cfg.map_size, _cfg.chunk_size)
	data.city_name = _cfg.city_name
	data.tree_share = _cfg.tree_share
	var offset := (_cfg.map_size - _cfg.core_size) / 2
	CoreEmbed.copy(core_data, data, offset)

	_report(0.9, "Growing the island")
	var island := ExtensionIsland.new(_cfg, data)
	island.core = core_data
	island.core_height = core["height"]
	island.offset = offset
	island.shape()
	var rng := RandomNumberGenerator.new()
	rng.seed = _cfg.seed + 777
	var extension := ExtensionPlanner.new(_cfg, data, island, rng)
	extension.build()

	_report(0.97, "Hiding an island in the fog")
	data.fog = FogIslandShaper.new(_cfg, data)
	data.fog.shape(FogIslandShaper.SIZE / 2)

	var fill := UrbanFill.apply(data)
	print("[City] %d towers added south of the airport" % fill)
	var edits := ManualEdits.apply(data)
	print("[City] %d hand edits applied" % edits)
	print("[City] secret base and motorhome swapped: ", ManualEdits.swap_base(data))
	print("[City] bunker moved beside the secret base: ", ManualEdits.move_bunker(data))
	var piers := BeachSites.apply(data)
	print("[City] %d piers" % piers)
	var boats := BoatSites.apply(data)
	print("[City] %d boats" % boats)
	var props := PropSites.apply(data)
	print("[City] props: ", props)
	# Once every building and prop stands: the roads are made one clean network.
	print("[City] road network: ", RoadNetwork.apply(data))
	ManualEdits.apply_late(data)
	print("[City] building budget: ", BuildingBudget.apply(data))
	# The urban island is rebuilt last, so that nothing else of the map depends on it.
	print("[City] urban island: ", UrbanIslandRebuild.apply(data))
	print("[City] buildings deleted or resized by hand (expect 26 + 1 = 27): ", ManualEdits.delete_by_hand(data))
	print("[City] houses turned from west to east: ", ManualEdits.finish(data))
	# The last drastic changes: an empty urban island, balloons in the air, submarines at sea.
	print("[City] overhaul: ", MapOverhaul.apply(data, _cfg.seed))
	print("[City] urban skyline: ", UrbanSkyline.apply(data))
	# Churches, the neon tower, the ghetto blocks and more skyscrapers downtown.
	print("[City] additions: ", MapAdditions.apply(data))
	# The concert camp clears what stands on its square, after the budget has counted it.
	ConcertSite.apply(data)
	# Wall signs of the urban island, more billboards, basketball courts, a bigger secret base.
	print("[City] retouch: ", MapRetouch.apply(data))
	# One model of each for the hotels and the industrial port, the oil rig at sea.
	print("[City] port rework: ", PortRework.apply(data))
	print("[City] boats taken off the map: ", ModelEdits.clear_boats(data))
	print("[City] stripe of column 153 emptied: ", ModelEdits.clear_column(data, 153, 171, 241))
	# Hand changes: deletions, moves (stadium, hospital, police, UN, hotel), the radio towers, the jail.
	print("[City] map changes: ", MapChanges.apply(data))
	# Last: the main island grows to the south (rows slipped in, the coast moves down).
	print("[City] stretch to the south: ", MapStretch.apply(data))
	# Hand changes asked on the map as it is now (cells after the stretch).
	print("[City] map changes 5: ", MapChanges.fifth_wave(data))
	print("[City] map changes 6: ", MapChanges.sixth_wave(data))
	print("[City] map changes 7: ", MapChanges.seventh_wave(data))
	print("[City] map changes 8: ", MapChanges.eighth_wave(data))
	print("[City] map changes 9: ", MapChanges.ninth_wave(data))
	print("[City] Las Vegas roof signs: ", MapRetouch.vegas_signs(data))
	AmenitiesPlanner.apply(data)
	# The empty plots of the suburbs, the red district and the south apartments, built on with
	# the models chosen for them.
	print("[City] empty plots filled: ", ZoneFill.apply(data))
	# Models placed by hand on the map as it now is: last, so no building number moves.
	print("[City] placements: ", MapPlacements.apply(data))
	print("[City] neon buildings of Las Vegas: ", VegasNeons.apply(data))
	print("[City] late placements: ", MapPlacements.apply_late(data))
	# After every building stands: road is only taken away, so nothing moves.
	print("[City] road cells of empty loops removed: ", RoadNetwork.open_empty_loops(data))
	# The bare ground left in the commercial zone: small parks, and shops on the narrow strips.
	print("[City] commercial zone filled: ", CommercialFill.apply(data))
	# Hand changes asked on the finished map: nothing that has a number moves any more.
	print("[City] final edits: ", FinalEdits.apply(data))
	print("[City] highways linked to the city and across the tower island: ", HighwayLink.apply(data), " cells")
	# Last: the woods of the nature zone and the palms of the beaches and islands, round all that stands.
	print("[City] forests: ", ForestSites.apply(data, _cfg.seed))
	data.build_chunk_index()
	_report(1.0, "City ready")
	var services: Dictionary = core["services"].duplicate()
	for k in extension.counts:
		services[k] = services.get(k, 0) + extension.counts[k]
	_print_stats(data, core["blocks"] + extension.block_count, services, Time.get_ticks_msec() - t0)
	return data


## The original pipeline on a core_size grid; same seed, same city as before.
func _generate_core() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _cfg.seed
	var data := CityData.new(_cfg.core_size, _cfg.chunk_size)
	data.city_name = _cfg.city_name

	_report(0.05, "Raising the island")
	var island := IslandShaper.new(_cfg, data)
	island.shape()

	_report(0.3, "Choosing districts")
	var districts := DistrictPlanner.new(_cfg, data, island)
	districts.plan()

	_report(0.4, "Laying out roads")
	var roads := RoadPlanner.new(_cfg, data, island, districts, rng)
	roads.build()

	_report(0.6, "Zoning blocks")
	var zones := districts.assign_zones(roads.blocks)
	districts.paint_zones(roads.blocks, zones)

	_report(0.7, "Dividing lots")
	var lots := LotPlanner.new(_cfg, data, districts, rng)
	lots.build(roads.blocks, zones)

	_report(0.8, "Placing public services")
	var services := ServicePlanner.new(_cfg, data, districts, lots)
	services.build(roads.blocks, zones)
	LandmarkPlanner.new(data, districts, island, services, lots).build()
	services.finish()
	return {"data": data, "height": island.height, "services": services.counts,
			"blocks": roads.blocks.size()}


func _report(value: float, text: String) -> void:
	if _progress.is_valid():
		_progress.call_deferred(value, text)


func _print_stats(data: CityData, block_count: int, services: Dictionary, ms: int) -> void:
	var names := {}
	for k in CityTypes.Kind.keys():
		names[CityTypes.Kind[k]] = k
	var per_kind := {}
	for i in data.building_count():
		var k: String = names[int(data.b_kind[i])]
		per_kind[k] = per_kind.get(k, 0) + 1
	print("[City] %s generated in %d ms: %d blocks, %d lots" % [
			data.city_name, ms, block_count, data.building_count()])
	print("[City] lots per kind: ", per_kind)
	var svc := {}
	for k in services:
		svc[names[k]] = services[k]
	print("[City] services: ", svc)
