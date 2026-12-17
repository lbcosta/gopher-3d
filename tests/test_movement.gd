extends GdUnitTestSuite


func _colony() -> Colony:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return Colony.new(rng, World.new(rng, false))


func _adult(colony: Colony, at: Vector2, direction: float = 0.0) -> Gopher:
	var gopher := colony.new_gopher()
	gopher.speed = Gopher.Speed.FAST
	gopher.set_age(5000)
	gopher.direction = direction
	gopher.position = at
	colony.add(gopher)
	return gopher


func _assert_heading(gopher: Gopher, expected: float) -> void:
	(
		assert_float(absf(angle_difference(deg_to_rad(gopher.direction), deg_to_rad(expected))))
		. is_less(0.001)
	)


# GOP-03, GOP-13, GOP-14
func test_step_follows_the_direction(
	direction: float,
	expected: Vector2,
	_test_parameters := [
		[0.0, Vector2(0.05, 0)],
		[90.0, Vector2(0, 0.05)],
		[180.0, Vector2(-0.05, 0)],
		[270.0, Vector2(0, -0.05)],
	]
) -> void:
	var colony := _colony()
	var gopher := _adult(colony, Vector2(50, 30), direction)
	colony.try_step(gopher)
	assert_vector(gopher.position).is_equal_approx(
		Vector2(50, 30) + expected, Vector2(0.0001, 0.0001)
	)
	_assert_heading(gopher, direction)


# GOP-17
func test_gopher_bounces_on_the_edges(
	at: Vector2,
	direction: float,
	expected: float,
	_test_parameters := [
		[Vector2(98.4, 30), 30.0, 150.0],
		[Vector2(1.6, 30), 150.0, 30.0],
		[Vector2(50, 58.4), 30.0, -30.0],
		[Vector2(50, 1.6), -30.0, 30.0],
		[Vector2(98.4, 58.4), 45.0, 225.0],
	]
) -> void:
	var colony := _colony()
	var gopher := _adult(colony, at, direction)
	colony.try_step(gopher)
	_assert_heading(gopher, expected)
	assert_float(gopher.position.x).is_between(1.6 - 0.0001, 98.4 + 0.0001)
	assert_float(gopher.position.y).is_between(1.6 - 0.0001, 58.4 + 0.0001)


# GOP-19, GOP-20
func test_head_on_collision_turns_the_gopher_back() -> void:
	var colony := _colony()
	var gopher := _adult(colony, Vector2(50, 30), 0.0)
	_adult(colony, Vector2(53.21, 30))
	colony.try_step(gopher)
	_assert_heading(gopher, 180.0)
	assert_vector(gopher.position).is_equal_approx(Vector2(49.95, 30), Vector2(0.0001, 0.0001))


# GOP-20: só a componente ao longo dos centros se inverte.
func test_glancing_collision_keeps_the_other_component() -> void:
	var colony := _colony()
	var gopher := _adult(colony, Vector2(50, 30), 45.0)
	_adult(colony, Vector2(53.21, 30))
	colony.try_step(gopher)
	_assert_heading(gopher, 135.0)


# GOP-19
func test_overlapping_gophers_may_step_apart() -> void:
	var colony := _colony()
	var gopher := _adult(colony, Vector2(50, 30), 180.0)
	_adult(colony, Vector2(51, 30))
	colony.try_step(gopher)
	_assert_heading(gopher, 180.0)
	assert_float(gopher.position.x).is_equal_approx(49.95, 0.0001)


# GOP-19
func test_coincident_centers_do_not_collide() -> void:
	var colony := _colony()
	var gopher := _adult(colony, Vector2(50, 30), 0.0)
	_adult(colony, Vector2(50, 30))
	colony.try_step(gopher)
	assert_float(gopher.position.x).is_equal_approx(50.05, 0.0001)


# GOP-21, SIM-10
func test_the_dead_are_not_obstacles() -> void:
	var colony := _colony()
	var gopher := _adult(colony, Vector2(50, 30), 0.0)
	_adult(colony, Vector2(53.21, 30)).alive = false
	colony.try_step(gopher)
	assert_float(gopher.position.x).is_equal_approx(50.05, 0.0001)


# GOP-15
func test_wandering_turns_now_and_then_by_whole_degrees() -> void:
	var colony := _colony()
	var gopher := _adult(colony, Vector2(50, 30), 0.0)
	var turns := 0
	var total := 4000
	for i in total:
		colony.put(gopher, Vector2(50, 30))
		gopher.satiety = 10.0
		gopher.direction = 100.0
		colony.act(gopher)
		var turned := rad_to_deg(angle_difference(deg_to_rad(100.0), deg_to_rad(gopher.direction)))
		if absf(turned) > 0.01:
			turns += 1
			assert_float(absf(turned)).is_less_equal(90.01)
			assert_float(absf(turned - roundf(turned))).is_less(0.01)
	# A chance, menos o giro de 0º, que não se vê.
	var chance := Gopher.TURN_CHANCE
	assert_float(float(turns) / total).is_between(chance * 0.7, chance * 1.3)


# GOP-25
func test_growing_against_the_edge_pushes_the_gopher_inside() -> void:
	var colony := _colony()
	var gopher := _adult(colony, Vector2(0.6, 0.6), 225.0)
	gopher.maturity = PackedInt32Array([600, 1500, 2700])
	gopher.set_age(0)
	for i in 2800:
		gopher.satiety = 10.0
		colony.act(gopher)
		assert_float(gopher.position.x).is_greater_equal(gopher.hit_radius - 0.0001)
		assert_float(gopher.position.y).is_greater_equal(gopher.hit_radius - 0.0001)


# SIM-05, DES-04: depois de muito andar, a grade ainda sabe onde todos estão.
func test_grid_follows_the_gophers() -> void:
	var simulation := Simulation.new(3, 60)
	simulation.advance(2000)
	var out: Array = []
	for gopher in simulation.colony.members:
		simulation.colony.gophers_near(gopher.position, 0.5, out)
		assert_bool(out.has(gopher)).is_true()
		assert_float(gopher.position.x).is_between(0.0, World.WIDTH)
		assert_float(gopher.position.y).is_between(0.0, World.DEPTH)
