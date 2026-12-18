extends GdUnitTestSuite

const CENTER := Vector2(50, 30)

var _simulation: Simulation
var _gopher: Gopher


func before_test() -> void:
	_simulation = Simulation.new(1, 0)
	for plant in _simulation.world.plants.duplicate():
		_simulation.world.remove_plant(plant)
	_gopher = _add(CENTER, 5.0)


func _add(at: Vector2, satiety: float) -> Gopher:
	var gopher := _simulation.colony.new_gopher()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.lifespan = 0
	gopher.speed = Gopher.Speed.FAST
	gopher.set_age(5000)
	gopher.satiety = satiety
	gopher.position = at
	gopher.think_in = 0
	_simulation.colony.add(gopher)
	return gopher


func _ready_plant(at: Vector2) -> Plant:
	return _simulation.world.add_plant(World.Kind.GRASS, at, 9999)


# CMP-03
func test_need_to_eat_grows_with_the_hunger(
	satiety: float,
	expected: float,
	_test_parameters := [[10.0, 0.0], [9.0, 0.1], [5.0, 0.5], [3.01, 0.699], [3.0, 1.0], [0.5, 1.0]]
) -> void:
	_gopher.satiety = satiety
	assert_float(Mind.need_to_eat(_gopher)).is_equal_approx(expected, 0.0001)


# CMP-01, CMP-06, GOP-16
func test_gopher_walks_to_the_nearest_ready_plant_it_sees() -> void:
	_ready_plant(CENTER + Vector2(12, 0))
	var nearest := _ready_plant(CENTER + Vector2(0, -8))
	_simulation.world.add_plant(World.Kind.GRASS, CENTER + Vector2(-4, 0), 0)
	_simulation.advance()
	assert_int(_gopher.intent).is_equal(Mind.Intent.EAT)
	assert_object(_gopher.target_plant).is_same(nearest)
	assert_float(_gopher.position.y).is_less(CENTER.y)
	assert_float(_gopher.position.x).is_equal_approx(CENTER.x, 0.0001)
	# 8 cm menos 2.5 de alcance, a 0.05 por Tick: 110 Ticks.
	_simulation.advance(115)
	assert_bool(nearest.gone).is_true()
	assert_float(_gopher.satiety).is_greater(5.5)


# CMP-01
func test_a_plant_out_of_sight_is_not_a_target() -> void:
	_ready_plant(CENTER + Vector2(15.5, 0))
	_simulation.advance()
	assert_int(_gopher.intent).is_equal(Mind.Intent.WANDER)
	assert_object(_gopher.target_plant).is_null()


# CMP-04, CMP-05: precisa valer mais que Vagar (0.15) por mais de 0.1.
func test_a_nearly_full_gopher_keeps_wandering(
	satiety: float,
	intent: int,
	_test_parameters := [[7.8, Mind.Intent.WANDER], [7.2, Mind.Intent.EAT]]
) -> void:
	_gopher.satiety = satiety
	_ready_plant(CENTER + Vector2(10, 0))
	_simulation.advance()
	assert_int(_gopher.intent).is_equal(intent)


# CMP-02
func test_gopher_thinks_only_when_its_turn_comes() -> void:
	_gopher.think_in = 5
	_ready_plant(CENTER + Vector2(10, 0))
	_simulation.advance(5)
	assert_int(_gopher.intent).is_equal(Mind.Intent.WANDER)
	_simulation.advance()
	assert_int(_gopher.intent).is_equal(Mind.Intent.EAT)


# CMP-02
func test_gophers_do_not_think_all_at_once() -> void:
	var offsets := {}
	for i in 300:
		var offset := _simulation.colony.new_gopher().think_in
		assert_int(offset).is_between(0, Mind.THINK_EVERY_TICKS - 1)
		offsets[offset] = true
	assert_int(offsets.size()).is_greater(25)


# CMP-02: o alvo sumiu, e ele não espera a vez.
func test_gopher_rethinks_at_once_when_the_target_is_gone() -> void:
	var first := _ready_plant(CENTER + Vector2(8, 0))
	var second := _ready_plant(CENTER + Vector2(-9, 0))
	_simulation.advance()
	assert_object(_gopher.target_plant).is_same(first)
	_simulation.world.remove_plant(first)
	_simulation.advance()
	assert_object(_gopher.target_plant).is_same(second)
	_simulation.world.remove_plant(second)
	_simulation.advance()
	assert_object(_gopher.target_plant).is_null()
	assert_int(_gopher.intent).is_equal(Mind.Intent.WANDER)


# PLA-07
func test_a_wandering_gopher_still_eats_what_it_steps_on() -> void:
	_gopher.satiety = 9.5
	var plant := _ready_plant(CENTER)
	_simulation.advance()
	assert_int(_gopher.intent).is_equal(Mind.Intent.WANDER)
	assert_bool(plant.gone).is_true()


# GOP-15: quem vai a um alvo não gira à toa.
func test_a_gopher_with_a_target_walks_straight() -> void:
	_ready_plant(CENTER + Vector2(14, 0))
	_simulation.advance(100)
	assert_float(_gopher.position.y).is_equal_approx(CENTER.y, 0.001)
	assert_float(_gopher.position.x).is_equal_approx(CENTER.x + 5.0, 0.001)


# E3: quem vê a comida vive mais que quem só Vagava.
func test_a_colony_that_sees_food_survives_the_first_minutes() -> void:
	var simulation := Simulation.new(3)
	simulation.advance(3 * 3600)
	assert_int(simulation.population()).is_greater(25)


# CMP-02: o alvo saiu da Visão.
func test_gopher_gives_up_a_plant_that_left_its_sight() -> void:
	_ready_plant(CENTER + Vector2(10, 0))
	_simulation.advance()
	assert_int(_gopher.intent).is_equal(Mind.Intent.EAT)
	_simulation.colony.put(_gopher, CENTER - Vector2(10, 0))
	_simulation.advance()
	assert_int(_gopher.intent).is_equal(Mind.Intent.WANDER)
	assert_object(_gopher.target_plant).is_null()


# CMP-05: Comer só perde para Vagar (0.15) por mais de 0.1, ou se ele fica Cheio.
func test_a_gopher_on_its_way_does_not_waver(
	satiety: float,
	intent: int,
	_test_parameters := [[9.0, Mind.Intent.EAT], [9.6, Mind.Intent.WANDER]]
) -> void:
	_ready_plant(CENTER + Vector2(14, 0))
	_simulation.advance()
	_gopher.satiety = satiety
	_gopher.think_in = 0
	_simulation.advance()
	assert_int(_gopher.intent).is_equal(intent)


# CMP-03, REP-04
func test_seeker_tracks_its_partner_outside_sight_and_rethinks_on_invalidation() -> void:
	var mate := _add(CENTER + Vector2(20, 0), 10)
	var colony := _simulation.colony
	_gopher.satiety = 9
	_gopher.change_affinity(mate.id, 60)
	mate.change_affinity(_gopher.id, 60)
	colony.family.pair(_gopher, mate)
	_gopher.target_plant = _ready_plant(CENTER + Vector2(0, 8))
	colony.mind.update(_gopher)
	(
		assert_array(Mind.Intent.keys())
		. override_failure_message("Ordem das Intenções incorreta")
		. is_equal(["LEAVE", "EAT", "TALK", "SEEK_MATE", "WANDER"])
	)
	assert_int(_gopher.intent).override_failure_message("Não procurou o par").is_equal(
		Mind.Intent.SEEK_MATE
	)
	(
		assert_int(_gopher.target_gopher)
		. override_failure_message("Alvo fora da Visão foi perdido")
		. is_equal(mate.id)
	)
	assert_object(_gopher.target_plant).override_failure_message("Manteve o alvo Planta").is_null()
	colony.put(mate, CENTER + Vector2(0, 20))
	colony.mind.update(_gopher)
	(
		assert_float(_gopher.direction)
		. override_failure_message("Não seguiu a nova posição")
		. is_equal_approx(90, 0.001)
	)
	mate.satiety = 6.99
	colony.mind.update(_gopher)
	(
		assert_int(_gopher.intent)
		. override_failure_message("Esperou para reavaliar o alvo inválido")
		. is_equal(Mind.Intent.WANDER)
	)
	assert_int(_gopher.target_gopher).override_failure_message("Manteve o par inválido").is_equal(0)


# CMP-03, CMP-05, REP-04
func test_seeker_waits_at_contact_and_switches_only_above_the_margin() -> void:
	var mate := _add(CENTER + Vector2(3.25, 0), 10)
	var colony := _simulation.colony
	_gopher.satiety = 9
	_gopher.change_affinity(mate.id, 60)
	mate.change_affinity(_gopher.id, 60)
	colony.family.pair(_gopher, mate)
	_gopher.loneliness = 5
	colony.mind.rethink(_gopher)
	assert_int(_gopher.intent).override_failure_message("Conversar perdeu o empate").is_equal(
		Mind.Intent.TALK
	)
	_gopher.loneliness = 0
	colony.mind.rethink(_gopher)
	colony.act(_gopher)
	(
		assert_vector(_gopher.position)
		. override_failure_message("Gopher quicou em vez de esperar")
		. is_equal(CENTER)
	)
	_gopher.loneliness = 6
	_gopher.think_in = 0
	colony.mind.update(_gopher)
	assert_int(_gopher.intent).override_failure_message("Trocou no limite da margem").is_equal(
		Mind.Intent.SEEK_MATE
	)
	_gopher.loneliness = 6.01
	_gopher.think_in = 0
	colony.mind.update(_gopher)
	(
		assert_int(_gopher.intent)
		. override_failure_message("Ignorou vantagem maior que a margem")
		. is_equal(Mind.Intent.TALK)
	)
	colony.social.start_conversation(_gopher, mate)
	colony.mind.update(_gopher)
	(
		assert_int(_gopher.intent)
		. override_failure_message("Interrompeu a Conversa para procurar o par")
		. is_equal(Mind.Intent.TALK)
	)
	_gopher.exiled = true
	colony.mind.update(_gopher)
	assert_int(_gopher.intent).override_failure_message("Sair perdeu prioridade").is_equal(
		Mind.Intent.LEAVE
	)
