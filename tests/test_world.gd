extends GdUnitTestSuite


func _rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _assert_plants_are_well_placed(world: World) -> void:
	for i in world.plants.size():
		var at := world.plants[i].position
		assert_float(at.x).is_between(World.PLANT_RADIUS, World.WIDTH - World.PLANT_RADIUS)
		assert_float(at.y).is_between(World.PLANT_RADIUS, World.DEPTH - World.PLANT_RADIUS)
		for j in i:
			assert_float(at.distance_to(world.plants[j].position)).is_greater_equal(
				World.PLANT_SPACING
			)


# PLA-02
func test_plant_goes_through_its_stages_in_order() -> void:
	var world := World.new(_rng(1), false)
	var plant := world.add_plant(World.Kind.CARROT, Vector2(50, 30))
	assert_int(plant.stage()).is_equal(World.PlantStage.SEED)
	plant.age = plant.growing_at - 1
	assert_int(plant.stage()).is_equal(World.PlantStage.SEED)
	plant.age = plant.growing_at
	assert_int(plant.stage()).is_equal(World.PlantStage.GROWING)
	plant.age = plant.ready_at - 1
	assert_int(plant.stage()).is_equal(World.PlantStage.GROWING)
	plant.age = plant.ready_at
	assert_int(plant.stage()).is_equal(World.PlantStage.READY)
	plant.age = plant.ready_at * 100
	assert_int(plant.stage()).is_equal(World.PlantStage.READY)


# PLA-02
func test_plant_maturity_is_drawn_inside_the_ranges() -> void:
	var world := World.new(_rng(2), false)
	var seen := {}
	for i in 500:
		var plant := world.add_plant(World.Kind.GRASS, Vector2(50, 30))
		assert_int(plant.growing_at).is_between(1800, 2280)
		assert_int(plant.ready_at).is_between(2400, 3000)
		seen[plant.growing_at] = true
	assert_int(seen.size()).is_greater(250)


# PLA-03, PLA-04
func test_world_starts_with_plants_of_every_kind_and_some_ready() -> void:
	var world := World.new(_rng(4))
	assert_int(world.plants.size()).is_equal(World.INITIAL_PLANTS)
	var kinds := {}
	var ready := 0
	for plant in world.plants:
		kinds[plant.kind] = true
		if plant.stage() == World.PlantStage.READY:
			ready += 1
		assert_int(plant.age).is_between(0, ceili(plant.ready_at * World.INITIAL_AGE_FACTOR))
	assert_int(kinds.size()).is_equal(World.Kind.size())
	# A Idade vai até 1,5 vez a de ficar pronta: um terço delas, em média.
	assert_int(ready).is_between(15, 55)
	_assert_plants_are_well_placed(world)


func test_advance_ages_every_plant() -> void:
	var world := World.new(_rng(5), false)
	var plant := world.add_plant(World.Kind.CLOVER, Vector2(50, 30), 10)
	world.advance()
	assert_int(plant.age).is_equal(11)
	assert_int(world.tick).is_equal(1)


# PLA-05
func test_a_seed_is_born_near_a_ready_plant() -> void:
	var same_kind := 0
	for i in 200:
		var world := World.new(_rng(100 + i), false)
		var origin := world.add_plant(World.Kind.ALFALFA, Vector2(50, 30), 5000)
		for j in World.SPREAD_EVERY_TICKS - 1:
			world.advance()
		assert_int(world.plants.size()).is_equal(1)
		world.advance()
		assert_int(world.plants.size()).is_equal(2)
		var seedling := world.plants[1]
		assert_int(seedling.stage()).is_equal(World.PlantStage.SEED)
		assert_float(seedling.position.distance_to(origin.position)).is_between(
			World.PLANT_SPACING, World.SPREAD_RADIUS
		)
		if seedling.kind == World.Kind.ALFALFA:
			same_kind += 1
	# 0.8 do mesmo tipo, mais 1/6 dos sorteados: 0.833.
	assert_int(same_kind).is_between(147, 184)


# PLA-05
func test_spreading_stops_at_the_capacity() -> void:
	var world := World.new(_rng(6))
	for i in World.SPREAD_EVERY_TICKS * 400:
		world.advance()
	assert_int(world.plants.size()).is_equal(World.PLANT_CAPACITY)
	_assert_plants_are_well_placed(world)


# PLA-05
func test_a_seed_without_room_is_not_born() -> void:
	var world := World.new(_rng(7), false)
	var origin := Vector2(1, 1)
	world.add_plant(World.Kind.GRASS, origin, 5000)
	# No canto, uma malha de triângulos não deixa, em todo o alcance da semente, um ponto
	# a 1,8 cm de todas.
	for row in 12:
		for column in 12:
			var at := Vector2((column + 0.5 * (row % 2)) * 3.0, row * 2.6)
			if at.distance_to(origin) <= World.SPREAD_RADIUS + World.PLANT_SPACING:
				world.add_plant(World.Kind.GRASS, at)
	var count := world.plants.size()
	assert_int(count).is_less(World.PLANT_CAPACITY)
	for i in World.SPREAD_EVERY_TICKS * 3:
		world.advance()
	assert_int(world.plants.size()).is_equal(count)


# PLA-06
func test_without_ready_plants_the_seed_is_born_anywhere() -> void:
	var spots := {}
	for i in 20:
		var world := World.new(_rng(300 + i), false)
		for j in World.SPREAD_EVERY_TICKS:
			world.advance()
		assert_int(world.plants.size()).is_equal(1)
		spots[world.plants[0].position.round()] = true
	assert_int(spots.size()).is_greater(15)


# PLA-03
func test_free_place_respects_the_edges_and_the_spacing() -> void:
	var world := World.new(_rng(8), false)
	assert_bool(world.is_free_for_plant(Vector2(0.5, 30))).is_false()
	assert_bool(world.is_free_for_plant(Vector2(99.5, 30))).is_false()
	assert_bool(world.is_free_for_plant(Vector2(50, 59.5))).is_false()
	assert_bool(world.is_free_for_plant(Vector2(0.9, 0.9))).is_true()
	world.add_plant(World.Kind.POTATO, Vector2(50, 30))
	assert_bool(world.is_free_for_plant(Vector2(51.7, 30))).is_false()
	assert_bool(world.is_free_for_plant(Vector2(51.9, 30))).is_true()


func test_plants_near_is_exact_and_forgets_removed_plants() -> void:
	var world := World.new(_rng(9), false)
	var near := world.add_plant(World.Kind.POTATO, Vector2(50, 30))
	world.add_plant(World.Kind.POTATO, Vector2(54, 30))
	var out: Array = []
	world.plants_near(Vector2(51, 30), 2.0, out)
	assert_array(out).has_size(1)
	assert_object(out[0]).is_same(near)
	world.remove_plant(near)
	world.plants_near(Vector2(51, 30), 2.0, out)
	assert_array(out).is_empty()
	assert_int(world.plants.size()).is_equal(1)


# SIM-02
func test_same_seed_grows_the_same_world() -> void:
	var first := World.new(_rng(11))
	var second := World.new(_rng(11))
	for i in 3000:
		first.advance()
		second.advance()
	assert_int(first.plants.size()).is_equal(second.plants.size())
	for i in first.plants.size():
		assert_vector(first.plants[i].position).is_equal(second.plants[i].position)
		assert_int(first.plants[i].kind).is_equal(second.plants[i].kind)
