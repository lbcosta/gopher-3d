extends GdUnitTestSuite


func _gopher(speed: int = Gopher.Speed.NORMAL) -> Gopher:
	var gopher := Gopher.new()
	gopher.speed = speed
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.satiety = Gopher.MAX_SATIETY
	gopher.set_age(0)
	return gopher


# REP-11
func test_family_links_are_writable_and_independent() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var colony := Colony.new(rng, World.new(rng))
	var pairs := [
		[Gopher.new(), Gopher.new()],
		[colony.new_gopher(), colony.new_gopher()],
	]
	for pair in pairs:
		var gopher: Gopher = pair[0]
		var other: Gopher = pair[1]
		assert_int(gopher.mate).override_failure_message("O Gopher nasce sem parceiro.").is_zero()
		(
			assert_array(gopher.parent_ids)
			. override_failure_message("Os pais começam vazios.")
			. is_empty()
		)
		(
			assert_array(gopher.child_ids)
			. override_failure_message("Os filhos começam vazios.")
			. is_empty()
		)

		gopher.mate = 7
		gopher.parent_ids.append(11)
		gopher.child_ids.append(13)

		(
			assert_int(gopher.mate)
			. override_failure_message("O ID do parceiro deve ser salvo.")
			. is_equal(7)
		)
		(
			assert_array(gopher.parent_ids)
			. override_failure_message("O ID do pai deve ser salvo.")
			. is_equal(PackedInt32Array([11]))
		)
		(
			assert_array(gopher.child_ids)
			. override_failure_message("O ID do filho deve ser salvo.")
			. is_equal(PackedInt32Array([13]))
		)
		(
			assert_int(other.mate)
			. override_failure_message("O outro Gopher segue sem parceiro.")
			. is_zero()
		)
		(
			assert_array(other.parent_ids)
			. override_failure_message("Os pais do outro Gopher não mudam.")
			. is_empty()
		)
		(
			assert_array(other.child_ids)
			. override_failure_message("Os filhos do outro Gopher não mudam.")
			. is_empty()
		)


# GOP-22
func test_stage_follows_the_maturity(
	age: int,
	stage: int,
	_test_parameters := [
		[0, Gopher.Stage.BABY],
		[999, Gopher.Stage.BABY],
		[1000, Gopher.Stage.CHILD],
		[1999, Gopher.Stage.CHILD],
		[2000, Gopher.Stage.TEEN],
		[2999, Gopher.Stage.TEEN],
		[3000, Gopher.Stage.ADULT],
		[9000, Gopher.Stage.ADULT],
	]
) -> void:
	var gopher := _gopher()
	gopher.set_age(age)
	assert_int(gopher.stage).is_equal(stage)


# GOP-24
func test_scale_grows_in_a_straight_line(
	age: int,
	expected: float,
	_test_parameters := [
		[0, 0.35],
		[500, 0.45],
		[1000, 0.55],
		[1500, 0.675],
		[2000, 0.8],
		[2500, 0.9],
		[3000, 1.0],
		[8000, 1.0]
	]
) -> void:
	var gopher := _gopher()
	gopher.set_age(age)
	assert_float(gopher.scale).is_equal_approx(expected, 0.0001)
	assert_float(gopher.hit_radius).is_equal_approx(Gopher.HIT_RADIUS * expected, 0.0001)


# GOP-22, GOP-24: crescer Tick a Tick dá o mesmo que pular para a Idade.
func test_growing_tick_by_tick_matches_setting_the_age() -> void:
	var grown := _gopher()
	var jumped := _gopher()
	var changes: Array[int] = []
	for i in 3100:
		if grown.grow():
			changes.append(grown.age)
		jumped.set_age(i + 1)
		if i % 97 == 0 or i > 2990:
			assert_float(grown.scale).is_equal_approx(jumped.scale, 0.0001)
			assert_float(grown.hit_radius).is_equal_approx(jumped.hit_radius, 0.0001)
			assert_int(grown.stage).is_equal(jumped.stage)
	assert_array(changes).is_equal([1000, 2000, 3000])


# GOP-26
func test_satiety_falls_with_the_speed_cost(
	speed: int,
	cost: float,
	_test_parameters := [
		[Gopher.Speed.SLOW, 0.8], [Gopher.Speed.NORMAL, 1.0], [Gopher.Speed.FAST, 1.3]
	]
) -> void:
	var gopher := _gopher(speed)
	for i in 1000:
		gopher.grow()
	assert_float(gopher.satiety).is_equal_approx(10.0 - cost, 0.0001)


func test_satiety_never_goes_below_zero() -> void:
	var gopher := _gopher()
	gopher.satiety = 0.0005
	gopher.grow()
	assert_float(gopher.satiety).is_equal(0.0)


# GOP-27, GOP-28
func test_eating_stops_at_the_ceiling() -> void:
	var gopher := _gopher()
	gopher.satiety = 5.0
	assert_bool(gopher.is_full()).is_false()
	gopher.eat(2)
	assert_float(gopher.satiety).is_equal_approx(7.0, 0.0001)
	gopher.eat(9)
	assert_float(gopher.satiety).is_equal(10.0)
	assert_bool(gopher.is_full()).is_true()


# GOP-28
func test_hunger_includes_the_threshold() -> void:
	var gopher := _gopher()
	gopher.satiety = 3.01
	assert_bool(gopher.is_hungry()).is_false()
	gopher.satiety = 3.0
	assert_bool(gopher.is_hungry()).is_true()
