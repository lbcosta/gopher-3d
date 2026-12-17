extends GdUnitTestSuite


# SIM-01
func test_advance_moves_the_tick_forward() -> void:
	var simulation := Simulation.new(1)
	assert_int(simulation.tick).is_equal(0)
	simulation.advance()
	assert_int(simulation.tick).is_equal(1)
	simulation.advance(59)
	assert_int(simulation.tick).is_equal(60)


# SIM-07
func test_simulation_starts_with_the_initial_gophers() -> void:
	assert_int(Simulation.new(1).population()).is_equal(Simulation.INITIAL_GOPHERS)
	assert_int(Simulation.new(1, 7).population()).is_equal(7)


# SIM-02
func test_same_seed_gives_the_same_draws() -> void:
	var first := Simulation.new(42)
	var second := Simulation.new(42)
	var other := Simulation.new(43)
	var draws: Array[int] = []
	var other_draws: Array[int] = []
	for i in 10:
		var value := first.rng.randi()
		assert_int(second.rng.randi()).is_equal(value)
		draws.append(value)
		other_draws.append(other.rng.randi())
	assert_array(other_draws).is_not_equal(draws)
