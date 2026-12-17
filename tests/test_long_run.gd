extends GdUnitTestSuite


func test_run_reports_the_population_once_per_minute() -> void:
	var lines := LongRun.run(1, 2)
	assert_int(lines.size()).is_equal(4)
	assert_str(lines[0]).is_equal("minute,population")
	assert_str(lines[1]).is_equal("0,%d" % Simulation.INITIAL_GOPHERS)
	assert_str(lines[2]).starts_with("1,")
	assert_str(lines[3]).starts_with("2,")


func test_run_accepts_another_initial_population() -> void:
	assert_str(LongRun.run(1, 0, 12)[1]).is_equal("0,12")


# SIM-02
func test_run_is_the_same_for_the_same_seed() -> void:
	assert_array(LongRun.run(5, 2)).is_equal(LongRun.run(5, 2))
