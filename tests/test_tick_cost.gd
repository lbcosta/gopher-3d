extends GdUnitTestSuite

const TICKS := 600


# DES-02. No CI a máquina é outra e o tempo não diz nada: lá a medida só é impressa.
func test_full_colony_tick_fits_the_budget() -> void:
	var simulation := Simulation.new(1, Colony.MAX_GOPHERS)
	var started := Time.get_ticks_usec()
	for i in TICKS:
		# Ninguém morre no meio da medida: a Colônia fica cheia o tempo todo.
		if i % 100 == 0:
			for gopher in simulation.colony.members:
				gopher.satiety = 9.0
		simulation.advance()
	var average := (Time.get_ticks_usec() - started) / 1000.0 / TICKS
	print("Tick médio com %d Gophers: %.3f ms" % [simulation.population(), average])
	assert_int(simulation.population()).is_equal(Colony.MAX_GOPHERS)
	if not OS.has_environment("CI"):
		assert_float(average).is_less_equal(Perf.TICK_AVG_MS)
