extends GdUnitTestSuite


func _simulation() -> Simulation:
	var simulation := Simulation.new(1, 0)
	for plant in simulation.world.plants.duplicate():
		simulation.world.remove_plant(plant)
	return simulation


func _add(simulation: Simulation, age: int, lifespan: int) -> Gopher:
	var gopher := simulation.colony.new_gopher()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.lifespan = lifespan
	gopher.satiety = 9.0
	gopher.set_age(age)
	gopher.position = Vector2(50, 30)
	simulation.colony.add(gopher)
	return gopher


# GOP-02, GOP-06
func test_every_trait_is_drawn_evenly_and_independently() -> void:
	var simulation := _simulation()
	var counts := {"metabolism": {}, "lifespan_level": {}, "generosity": {}, "neediness": {}}
	var pairs := {}
	for i in 900:
		var gopher := simulation.colony.new_gopher()
		for key: String in counts:
			var level: int = gopher.get(key)
			counts[key][level] = counts[key].get(level, 0) + 1
		pairs[Vector2i(gopher.metabolism, gopher.generosity)] = true
		var base: int = Gopher.LIFESPAN[gopher.lifespan_level]
		assert_int(gopher.lifespan).is_between(floori(base * 0.9), ceili(base * 1.1))
	for key: String in counts:
		assert_int(counts[key].size()).is_equal(3)
		for level: int in counts[key]:
			assert_int(counts[key][level]).is_between(240, 360)
	assert_int(pairs.size()).is_equal(9)


# GOP-09, GOP-26
func test_metabolism_multiplies_the_satiety_loss(
	metabolism: int,
	factor: float,
	_test_parameters := [
		[Gopher.Metabolism.SLOW, 0.8],
		[Gopher.Metabolism.NORMAL, 1.0],
		[Gopher.Metabolism.FAST, 1.25],
	]
) -> void:
	var gopher := Gopher.new()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.speed = Gopher.Speed.FAST
	gopher.metabolism = metabolism
	gopher.satiety = 10.0
	gopher.set_age(5000)
	for i in 1000:
		gopher.grow()
	assert_float(gopher.satiety).is_equal_approx(10.0 - 1.3 * factor, 0.0001)


# GOP-10, GOP-22, GOP-24
func test_gopher_turns_elder_at_the_fraction_of_its_lifespan() -> void:
	var simulation := _simulation()
	var gopher := _add(simulation, 15999, 20001)
	simulation.advance()
	assert_int(gopher.age).is_equal(16000)
	assert_int(gopher.stage).is_equal(Gopher.Stage.ADULT)
	simulation.advance()
	assert_int(gopher.stage).is_equal(Gopher.Stage.ELDER)
	assert_float(gopher.scale).is_equal(1.0)
	assert_int(gopher.timeline.size()).is_equal(1)
	assert_str(gopher.timeline[0].message()).is_equal("%s virou idoso" % gopher.gopher_name)


# GOP-18
func test_elder_walks_slower() -> void:
	var gopher := Gopher.new()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.speed = Gopher.Speed.NORMAL
	gopher.lifespan = 20000
	gopher.set_age(5000)
	assert_float(gopher.step_length()).is_equal_approx(0.025, 0.00001)
	gopher.set_age(16000)
	assert_float(gopher.step_length()).is_equal_approx(0.015, 0.00001)


# GOP-18: o Passo de verdade, na Colônia.
func test_elder_step_is_shorter_in_the_colony() -> void:
	var simulation := _simulation()
	var gopher := _add(simulation, 16500, 20000)
	gopher.speed = Gopher.Speed.FAST
	gopher.direction = 0.0
	simulation.colony.try_step(gopher)
	assert_float(gopher.position.x).is_equal_approx(50.03, 0.0001)


# GOP-30, GOP-32, GOP-33
func test_gopher_dies_of_old_age_at_its_lifespan() -> void:
	var simulation := _simulation()
	var gopher := _add(simulation, 19998, 20000)
	simulation.advance()
	assert_bool(gopher.alive).is_true()
	simulation.advance()
	assert_bool(gopher.alive).is_false()
	assert_int(gopher.age).is_equal(20000)
	assert_int(simulation.population()).is_equal(0)
	var event := simulation.log_events[-1]
	assert_int(event.type).is_equal(Event.Type.OLD_AGE)
	assert_int(event.severity()).is_equal(Event.Severity.LOSS)
	assert_str(event.message()).is_equal("%s morreu de velhice" % gopher.gopher_name)


# GOP-29, GOP-30: uma morte só.
func test_hunger_comes_before_old_age() -> void:
	var simulation := _simulation()
	var gopher := _add(simulation, 19999, 20000)
	gopher.satiety = 0.0001
	simulation.advance()
	assert_int(simulation.log_events.size()).is_equal(1)
	assert_int(simulation.log_events[0].type).is_equal(Event.Type.STARVED)


# SIM-07
func test_initial_ages_go_up_to_half_of_each_lifespan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var colony := Colony.new(rng, World.new(rng))
	colony.populate(200)
	var largest := 0.0
	for gopher in colony.members:
		var fraction := float(gopher.age) / gopher.lifespan
		assert_float(fraction).is_between(0.0, 0.5001)
		largest = maxf(largest, fraction)
	assert_float(largest).is_greater(0.45)
