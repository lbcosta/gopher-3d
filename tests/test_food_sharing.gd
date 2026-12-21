extends GdUnitTestSuite

const CENTER := Vector2(50, 30)

var _simulation: Simulation


func before_test() -> void:
	_simulation = Simulation.new(1, 0)
	for plant in _simulation.world.plants.duplicate():
		_simulation.world.remove_plant(plant)


func _add(at: Vector2, satiety: float) -> Gopher:
	var gopher := _simulation.colony.new_gopher()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.lifespan = 0
	gopher.speed = Gopher.Speed.FAST
	gopher.generosity = Gopher.Generosity.HIGH
	gopher.set_age(5001)
	gopher.satiety = satiety
	gopher.position = at
	gopher.think_in = 0
	_simulation.colony.add(gopher)
	return gopher


func _ready_plant(at: Vector2) -> Plant:
	return _simulation.world.add_plant(World.Kind.GRASS, at, 9999)


func _newborn_of_elder(parent: Gopher) -> Gopher:
	var mate := _add(CENTER + Vector2(3.25, 0), 10.0)
	var family := _simulation.colony.family
	parent.change_affinity(mate.id, 50.0)
	mate.change_affinity(parent.id, 50.0)
	family.pair(parent, mate)
	family.update()
	var child := _simulation.colony.members[-1]
	assert_int(child.stage).override_failure_message("O Filhote não nasceu").is_equal(
		Gopher.Stage.BABY
	)
	parent.lifespan = 10000
	parent.set_age(7999)
	parent.grow()
	parent.satiety = 7.0
	child.satiety = 3.0
	child.position = parent.position
	return child


# SOC-07, CMP-03, CMP-06
func test_a_tip_leads_the_hungry_one_to_food_it_cannot_see() -> void:
	var hungry := _add(CENTER, 2.5)
	var friend := _add(CENTER + Vector2(5, 0), 10.0)
	friend.generosity = Gopher.Generosity.LOW
	var plant := _ready_plant(CENTER + Vector2(19, 0))
	_simulation.colony.social.start_conversation(hungry, friend)
	_simulation.advance(Social.CONVERSATION_TICKS + 1)
	assert_object(hungry.tip).is_same(plant)
	assert_object(friend.tip).is_null()
	_simulation.advance(2)
	assert_int(hungry.intent).is_equal(Mind.Intent.EAT)
	assert_object(hungry.target_plant).is_same(plant)


# SOC-07: sem Fome não há Dica.
func test_there_is_no_tip_for_who_is_not_hungry() -> void:
	var calm := _add(CENTER, 8.0)
	var friend := _add(CENTER + Vector2(5, 0), 10.0)
	_ready_plant(CENTER + Vector2(19, 0))
	_simulation.colony.social.start_conversation(calm, friend)
	_simulation.advance(Social.CONVERSATION_TICKS + 1)
	assert_object(calm.tip).is_null()


# SOC-07: a Dica vale até a Planta sumir.
func test_a_tip_ends_with_the_plant() -> void:
	var hungry := _add(CENTER, 2.5)
	var plant := _ready_plant(CENTER + Vector2(25, 0))
	hungry.tip = plant
	_simulation.advance()
	assert_object(hungry.target_plant).is_same(plant)
	_simulation.world.remove_plant(plant)
	_simulation.advance(2)
	assert_object(hungry.target_plant).is_null()
	assert_object(hungry.tip).is_null()
	assert_int(hungry.intent).is_equal(Mind.Intent.WANDER)


# SOC-10
func test_gift_moves_satiety_and_brings_them_closer() -> void:
	var giver := _add(CENTER, 9.0)
	var receiver := _add(CENTER + Vector2(3.21, 0), 1.0)
	var given := false
	for seed_value in 40:
		_simulation.rng.seed = seed_value
		given = _simulation.colony.social.try_gift(giver, receiver)
		if given:
			break
		before_test()
		giver = _add(CENTER, 9.0)
		receiver = _add(CENTER + Vector2(3.21, 0), 1.0)
	assert_bool(given).is_true()
	assert_float(giver.satiety).is_equal_approx(7.0, 0.0001)
	assert_float(receiver.satiety).is_equal_approx(3.0, 0.0001)
	assert_float(receiver.affinity_for(giver.id)).is_equal(float(Social.GIFT_GRATITUDE))
	assert_float(giver.affinity_for(receiver.id)).is_equal(float(Social.GIFT_WARMTH))


# SOC-10: a chance é a Generosidade, e o par só tenta uma vez por intervalo.
func test_gift_chance_follows_the_generosity(
	generosity: int,
	lowest: int,
	highest: int,
	_test_parameters := [
		[Gopher.Generosity.LOW, 3, 40],
		[Gopher.Generosity.MEDIUM, 50, 112],
		[Gopher.Generosity.HIGH, 160, 240],
	]
) -> void:
	var gifts := 0
	for i in 400:
		before_test()
		_simulation.rng.seed = i
		var giver := _add(CENTER, 9.0)
		giver.generosity = generosity
		var receiver := _add(CENTER + Vector2(3.21, 0), 1.0)
		if _simulation.colony.social.try_gift(giver, receiver):
			gifts += 1
		assert_bool(_simulation.colony.social.try_gift(giver, receiver)).is_false()
	assert_int(gifts).is_between(lowest, highest)


# SOC-10: quem não pode doar, ou não precisa receber.
func test_gift_conditions(
	giver_age: int,
	giver_satiety: float,
	receiver_satiety: float,
	_test_parameters := [[1500, 9.0, 1.0], [5001, 6.9, 1.0], [5001, 9.0, 3.5]]
) -> void:
	var gifts := 0
	for i in 60:
		before_test()
		_simulation.rng.seed = i
		var giver := _add(CENTER, giver_satiety)
		giver.set_age(giver_age)
		var receiver := _add(CENTER + Vector2(3.21, 0), receiver_satiety)
		if _simulation.colony.social.try_gift(giver, receiver):
			gifts += 1
	assert_int(gifts).is_equal(0)


# SOC-10, SOC-11
func test_gift_draw_respects_certainty_and_strict_threshold(
	chance: float,
	draw: float,
	expected: bool,
	_test_parameters := [
		[1.0, 0.0, true],
		[1.0, 0.999, true],
		[1.0, 1.0, true],
		[0.4, 0.399, true],
		[0.4, 0.4, false],
		[0.4, 1.0, false],
	]
) -> void:
	(
		assert_bool(Social.gift_succeeds(chance, draw))
		. override_failure_message("Resultado incorreto no limite da chance de Doação")
		. is_equal(expected)
	)


# SOC-10, SOC-11
func test_certain_gift_consumes_one_draw() -> void:
	var parent := _add(CENTER, 10.0)
	var child := _newborn_of_elder(parent)
	var expected_rng := RandomNumberGenerator.new()
	expected_rng.seed = 42
	_simulation.rng.seed = expected_rng.seed
	expected_rng.randf()
	var given := _simulation.colony.social.try_gift(parent, child)
	assert_bool(given).override_failure_message("A Doação certa falhou").is_true()
	(
		assert_int(_simulation.rng.state)
		. override_failure_message("A tentativa deve consumir exatamente um sorteio")
		. is_equal(expected_rng.state)
	)


# GOP-28, SOC-10, SOC-11
func test_ineligible_parent_gift_keeps_satiety_affinity_and_rng_state(
	parent_satiety: float,
	child_satiety: float,
	offset: Vector2,
	_test_parameters := [
		[6.9, 3.0, Vector2.ZERO], [7.0, 3.1, Vector2.ZERO], [7.0, 3.0, Vector2(8, 0)]
	]
) -> void:
	var parent := _add(CENTER, 10.0)
	var child := _newborn_of_elder(parent)
	parent.satiety = parent_satiety
	child.satiety = child_satiety
	child.position += offset
	var rng_state := _simulation.rng.state
	var given := _simulation.colony.social.try_gift(parent, child)
	assert_bool(given).override_failure_message("Houve Doação sem cumprir as condições").is_false()
	assert_float(parent.satiety).override_failure_message("Mudou a Saciedade do pai").is_equal(
		parent_satiety
	)
	assert_float(child.satiety).override_failure_message("Mudou a Saciedade do Filhote").is_equal(
		child_satiety
	)
	(
		assert_float(parent.affinity_for(child.id))
		. override_failure_message("Mudou a Afinidade do pai")
		. is_equal(50.0)
	)
	(
		assert_float(child.affinity_for(parent.id))
		. override_failure_message("Mudou a Afinidade do Filhote")
		. is_equal(50.0)
	)
	(
		assert_int(_simulation.rng.state)
		. override_failure_message("A tentativa inelegível consumiu um sorteio")
		. is_equal(rng_state)
	)


# SOC-10, SOC-11
func test_parent_can_gift_again_at_the_cooldown_boundary() -> void:
	var parent := _add(CENTER, 10.0)
	var child := _newborn_of_elder(parent)
	var social := _simulation.colony.social
	var gift_tick := 73
	_simulation.world.tick = gift_tick
	(
		assert_bool(social.try_gift(parent, child))
		. override_failure_message("A primeira Doação falhou")
		. is_true()
	)
	parent.satiety = 7.0
	child.satiety = 3.0
	var rng_state := _simulation.rng.state
	_simulation.world.tick = gift_tick + 1199
	(
		assert_bool(social.try_gift(parent, child))
		. override_failure_message("A Doação ocorreu antes de terminar o intervalo")
		. is_false()
	)
	(
		assert_int(_simulation.rng.state)
		. override_failure_message("A tentativa durante o intervalo consumiu um sorteio")
		. is_equal(rng_state)
	)
	_simulation.world.tick = gift_tick + 1200
	(
		assert_bool(social.try_gift(parent, child))
		. override_failure_message("A Doação falhou no fim do intervalo")
		. is_true()
	)


# SOC-10: acontece sozinha quando se tocam.
func test_gifts_happen_when_gophers_touch() -> void:
	var gifts := 0
	for i in 60:
		before_test()
		_simulation.rng.seed = i
		var giver := _add(CENTER, 9.0)
		giver.direction = 0.0
		giver.think_in = 20
		var receiver := _add(CENTER + Vector2(3.22, 0), 1.0)
		receiver.think_in = 20
		receiver.direction = 180.0
		_simulation.advance(3)
		if receiver.satiety > 2.0:
			gifts += 1
	assert_int(gifts).is_between(15, 45)


# SOC-12
func test_who_loses_the_plant_resents_who_ate_it() -> void:
	var slow := _add(CENTER, 5.0)
	slow.speed = Gopher.Speed.SLOW
	var plant := _ready_plant(CENTER + Vector2(8, 0))
	var quick := _add(CENTER + Vector2(8, 3), 5.0)
	_simulation.advance()
	assert_object(slow.target_plant).is_same(plant)
	_simulation.advance(30)
	assert_bool(plant.gone).is_true()
	assert_int(plant.eaten_by).is_equal(quick.id)
	assert_float(slow.affinity_for(quick.id)).is_equal(-float(Social.RIVAL_DELTA))
	assert_bool(quick.affinity.has(slow.id)).is_false()


# SOC-12: sem ninguém para culpar.
func test_nobody_is_blamed_when_the_plant_just_vanishes() -> void:
	var gopher := _add(CENTER, 5.0)
	var plant := _ready_plant(CENTER + Vector2(8, 0))
	_add(CENTER + Vector2(8, 8), 10.0)
	_simulation.advance()
	_simulation.world.remove_plant(plant)
	_simulation.advance(2)
	assert_dict(gopher.affinity).is_empty()


# SOC-11
func test_adult_and_elder_parents_only_get_double_gift_chance_for_offspring(
	level: int, chance: float, _test_parameters := [[0, 0.05], [1, 0.20], [2, 0.50]]
) -> void:
	var parent := _add(CENTER, 9)
	var child := _add(CENTER + Vector2(4, 0), 2)
	var stranger := _add(CENTER + Vector2(8, 0), 2)
	var mate := _add(CENTER + Vector2(12, 0), 2)
	var grandparent := _add(CENTER + Vector2(16, 0), 2)
	parent.child_ids.append(child.id)
	child.parent_ids.append(parent.id)
	parent.parent_ids.append(grandparent.id)
	grandparent.child_ids.append(parent.id)
	parent.mate = mate.id
	mate.mate = parent.id
	parent.generosity = level
	parent.lifespan = 10000
	for age in [7999, 8000]:
		parent.set_age(age)
		(
			assert_float(Social.gift_chance(parent, child))
			. override_failure_message("Doação ao Filhote não dobrou")
			. is_equal(chance * 2.0)
		)
		(
			assert_float(Social.gift_chance(parent, mate))
			. override_failure_message("Doação ao parceiro mudou")
			. is_equal(chance)
		)
		(
			assert_float(Social.gift_chance(parent, stranger))
			. override_failure_message("Doação a um Gopher sem parentesco mudou")
			. is_equal(chance)
		)
		(
			assert_float(Social.gift_chance(parent, grandparent))
			. override_failure_message("Doação ao próprio pai mudou")
			. is_equal(chance)
		)
