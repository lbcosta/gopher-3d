extends GdUnitTestSuite

const CENTER := Vector2(50, 30)

var _simulation: Simulation
var _hated: Gopher


func before_test() -> void:
	_simulation = Simulation.new(1, 0)
	for plant in _simulation.world.plants.duplicate():
		_simulation.world.remove_plant(plant)
	_hated = _add(Vector2(50, 50))


func _add(at: Vector2) -> Gopher:
	var gopher := _simulation.colony.new_gopher()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.lifespan = 0
	gopher.speed = Gopher.Speed.FAST
	gopher.set_age(5001)
	gopher.satiety = 10.0
	gopher.position = at
	gopher.think_in = 0
	_simulation.colony.add(gopher)
	return gopher


func _judges(opinions: Array) -> Array[Gopher]:
	var judges: Array[Gopher] = []
	for i in opinions.size():
		var judge := _add(Vector2(8 + i * 10, 8))
		judge.change_affinity(_hated.id, opinions[i])
		judges.append(judge)
	return judges


# SOC-13
func test_more_than_half_of_at_least_four_judges_must_hate(
	opinions: Array,
	expected: bool,
	_test_parameters := [
		[[-90, -90, -90], false],
		[[-90, -90, 0, 0], false],
		[[-90, -90, -90, 50], true],
		[[-90, -90, -90, 0, 0], true],
		[[-20, -20, -20, -20], false],
	]
) -> void:
	_judges(opinions)
	_simulation.advance(Social.EXILE_CHECK_TICKS)
	assert_bool(_hated.exiled or _hated.left).is_equal(expected)


# SOC-13: adolescentes não julgam, e crianças não são julgadas.
func test_only_adults_judge_and_children_are_spared() -> void:
	for judge in _judges([-90, -90, -90, -90]):
		judge.maturity = PackedInt32Array([1000, 2000, 30000])
		judge.set_age(5001)
	_simulation.advance(Social.EXILE_CHECK_TICKS)
	assert_bool(_hated.exiled).is_false()
	before_test()
	_judges([-90, -90, -90, -90])
	_hated.set_age(1100)
	_simulation.advance(Social.EXILE_CHECK_TICKS)
	assert_bool(_hated.exiled).is_false()


# SOC-14, CMP-08
func test_the_exiled_walks_straight_to_the_nearest_edge_and_leaves() -> void:
	_judges([-90, -90, -90, -90])
	var id := _hated.id
	_simulation.colony.put(_hated, Vector2(50, 45))
	_hated.exiled = true
	_hated.satiety = 3.5
	_simulation.world.add_plant(World.Kind.GRASS, Vector2(50, 38), 9999)
	_simulation.advance()
	assert_int(_hated.intent).is_equal(Mind.Intent.LEAVE)
	assert_float(_hated.position.x).is_equal_approx(50.0, 0.001)
	assert_float(_hated.position.y).is_greater(45.0)
	# Faltam 13.4 cm, a 0.05 por Tick: 268 Ticks.
	_simulation.advance(300)
	assert_bool(_hated.left).is_true()
	assert_bool(_hated.alive).is_true()
	assert_object(_simulation.colony.by_id(id)).is_null()
	for judge in _simulation.colony.members:
		assert_bool(judge.affinity.has(id)).is_false()


# SOC-14: sem comer.
func test_the_exiled_does_not_eat_on_the_way() -> void:
	_hated.exiled = true
	_hated.satiety = 5.0
	_hated.think_in = 0
	var plant := _simulation.world.add_plant(World.Kind.GRASS, Vector2(50, 53), 9999)
	_simulation.advance(80)
	assert_bool(plant.gone).is_false()
	assert_float(_hated.satiety).is_less(5.0)


# SOC-14, CMP-03: nem conversa.
func test_nobody_talks_to_the_exiled() -> void:
	var lonely := _add(Vector2(50, 40))
	lonely.loneliness = 8.0
	_hated.exiled = true
	assert_bool(_simulation.colony.social.can_talk(lonely, _hated)).is_false()
	_simulation.advance()
	assert_int(lonely.target_gopher).is_equal(0)


# GOP-32, GOP-33
func test_exile_is_told_once_as_a_loss() -> void:
	_judges([-90, -90, -90, -90])
	_simulation.advance(Social.EXILE_CHECK_TICKS * 2)
	var told := 0
	for event in _simulation.log_events:
		if event.type == Event.Type.EXILED:
			told += 1
			assert_int(event.severity()).is_equal(Event.Severity.LOSS)
			assert_str(event.message()).is_equal("A Colônia expulsou %s" % _hated.gopher_name)
	assert_int(told).is_equal(1)


# CMP-09
func test_social_moods_follow_the_table() -> void:
	var mind := _simulation.colony.mind
	var gopher := _add(CENTER)
	var rival := _add(CENTER + Vector2(4.9, 0))
	gopher.satiety = 6.0
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.NEUTRAL)
	gopher.loneliness = 7.0
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.LONELY)
	gopher.satiety = 2.0
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.HUNGRY)
	gopher.change_affinity(rival.id, -90.0)
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.ANGRY)
	_simulation.colony.put(rival, CENTER + Vector2(5.5, 0))
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.HUNGRY)
	gopher.exiled = true
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.EXILED)


# SOC-14, PLA-07: sem comer, mas pisoteando o que cresce no caminho, como todos.
func test_the_exiled_still_tramples_growing_plants() -> void:
	_hated.exiled = true
	_hated.satiety = 5.0
	var plant := _simulation.world.add_plant(World.Kind.GRASS, Vector2(50, 54))
	plant.age = plant.growing_at
	_simulation.advance(80)
	assert_bool(plant.gone).is_true()
	assert_float(_hated.satiety).is_less(5.0)


# SOC-12: a Expulsão não apaga um rancor do mesmo Tick.
func test_exile_does_not_erase_the_rivalry_of_the_same_tick() -> void:
	_judges([-90, -90, -90, -90])
	_simulation.advance(Social.EXILE_CHECK_TICKS - 1)
	var rival := _add(_hated.position + Vector2(6, 0))
	var plant := _simulation.world.add_plant(World.Kind.GRASS, rival.position, 9999)
	_hated.satiety = 5.0
	_hated.intent = Mind.Intent.EAT
	_hated.target_plant = plant
	_hated.think_in = 20
	rival.satiety = 5.0
	rival.plant_clear_steps = 0
	_simulation.advance()
	assert_bool(_hated.exiled).is_true()
	assert_bool(plant.gone).is_true()
	assert_float(_hated.affinity_for(rival.id)).is_equal(-float(Social.RIVAL_DELTA))


# REP-03, SIM-09
func test_exile_breaks_a_couple_in_the_judgment_tick() -> void:
	_judges([-90, -90, -90, -90])
	var partner := _add(_hated.position - Vector2(0, 3.2))
	_hated.change_affinity(partner.id, 100)
	partner.change_affinity(_hated.id, 100)
	_simulation.tick = Social.EXILE_CHECK_TICKS - 1
	_simulation.world.tick = _simulation.tick
	_simulation.colony.social.start_conversation(_hated, partner)
	_simulation.colony.social.conversations[0].end_tick = _simulation.tick + 1
	_simulation.advance()
	var types: Array[int] = []
	for event in _simulation.log_events:
		types.append(event.type)
	(
		assert_array(types)
		. override_failure_message("Julgamento aconteceu antes da reprodução")
		. is_equal([Event.Type.COUPLE, Event.Type.BIRTH, Event.Type.EXILED])
	)
	assert_bool(_hated.exiled).override_failure_message("Expulsão não começou").is_true()
	(
		assert_array(_simulation.colony.family.couples)
		. override_failure_message("Casal durou até depois do julgamento")
		. is_empty()
	)
	assert_int(_hated.mate).override_failure_message("Exilado manteve ID do par").is_equal(0)
	assert_int(partner.mate).override_failure_message("Adulto manteve ID do exilado").is_equal(0)
