extends GdUnitTestSuite


func _rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _colony(rng_seed: int, count: int) -> Colony:
	var rng := _rng(rng_seed)
	var colony := Colony.new(rng, World.new(rng))
	colony.populate(count)
	return colony


# SIM-07, GOP-04, GOP-05
func test_initial_gophers_have_distinct_names_and_cycle_the_palette() -> void:
	var colony := _colony(1, 40)
	assert_int(colony.members.size()).is_equal(40)
	var names := {}
	for i in colony.members.size():
		var gopher := colony.members[i]
		names[gopher.gopher_name] = true
		assert_int(gopher.id).is_equal(i + 1)
		assert_int(gopher.generation).is_equal(0)
		assert_bool(gopher.alive).is_true()
	assert_int(names.size()).is_equal(40)
	for start in [0, 7, 14, 21, 28]:
		var coats := {}
		for i in 7:
			coats[colony.members[start + i].coat] = true
		assert_int(coats.size()).is_equal(7)


# SIM-07
func test_initial_ages_and_satiety_are_spread_over_their_ranges() -> void:
	var colony := _colony(2, 200)
	var oldest := 0
	var stages := {}
	for gopher in colony.members:
		assert_int(gopher.age).is_between(0, floori(gopher.lifespan * 0.5))
		assert_float(gopher.satiety).is_between(6.0, 10.0)
		oldest = maxi(oldest, gopher.age)
		stages[gopher.stage] = true
	assert_int(oldest).is_greater(12000)
	assert_int(stages.size()).is_equal(4)


# GOP-02, GOP-10, GOP-11
func test_traits_are_drawn_evenly_and_inside_their_ranges() -> void:
	var colony := _colony(3, 0)
	var speeds := {}
	for i in 600:
		var gopher := colony.new_gopher()
		speeds[gopher.speed] = speeds.get(gopher.speed, 0) + 1
		assert_int(gopher.maturity[0]).is_between(600, 1200)
		assert_int(gopher.maturity[1]).is_between(1500, 2400)
		assert_int(gopher.maturity[2]).is_between(2700, 3600)
		assert_float(gopher.direction).is_between(0.0, 359.0)
		assert_float(gopher.direction).is_equal(floorf(gopher.direction))
	for speed: int in Gopher.Speed.values():
		assert_int(speeds[speed]).is_between(150, 250)


# GOP-01
func test_a_new_gopher_is_a_well_fed_baby() -> void:
	var gopher := _colony(4, 0).new_gopher()
	assert_int(gopher.age).is_equal(0)
	assert_int(gopher.stage).is_equal(Gopher.Stage.BABY)
	assert_float(gopher.satiety).is_equal(10.0)
	assert_float(gopher.hit_radius).is_equal_approx(0.56, 0.0001)


# GOP-12
func test_initial_gophers_do_not_overlap_each_other_or_the_plants() -> void:
	var colony := _colony(5, 40)
	for i in colony.members.size():
		var gopher := colony.members[i]
		var radius := gopher.hit_radius
		assert_float(gopher.position.x).is_between(radius, World.WIDTH - radius)
		assert_float(gopher.position.y).is_between(radius, World.DEPTH - radius)
		for j in i:
			var other := colony.members[j]
			assert_float(gopher.position.distance_to(other.position)).is_greater_equal(
				radius + other.hit_radius
			)
		for plant in colony.world.plants:
			assert_float(gopher.position.distance_to(plant.position)).is_greater_equal(
				radius + World.PLANT_RADIUS
			)


# SIM-08
func test_colony_never_passes_its_limit() -> void:
	assert_int(_colony(6, 500).members.size()).is_equal(Colony.MAX_GOPHERS)


# DES-04
func test_gophers_near_is_exact() -> void:
	var colony := _colony(7, 60)
	var out: Array = []
	var center := Vector2(40, 25)
	colony.gophers_near(center, 12.0, out)
	var expected := 0
	for gopher in colony.members:
		if gopher.position.distance_to(center) <= 12.0:
			expected += 1
			assert_bool(out.has(gopher)).is_true()
	assert_int(out.size()).is_equal(expected)


# SIM-02
func test_same_seed_gives_the_same_colony() -> void:
	var first := _colony(8, 40)
	var second := _colony(8, 40)
	for i in 40:
		assert_str(first.members[i].gopher_name).is_equal(second.members[i].gopher_name)
		assert_vector(first.members[i].position).is_equal(second.members[i].position)
		assert_int(first.members[i].coat).is_equal(second.members[i].coat)
