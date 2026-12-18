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
func test_only_the_parent_gets_double_gift_chance(
	level: int, chance: float, _test_parameters := [[0, 0.05], [1, 0.20], [2, 0.50]]
) -> void:
	var parent := _add(CENTER, 9)
	var child := _add(CENTER + Vector2(4, 0), 2)
	var stranger := _add(CENTER + Vector2(8, 0), 2)
	parent.child_ids.append(child.id)
	child.parent_ids.append(parent.id)
	parent.generosity = level
	child.generosity = level
	(
		assert_float(Social.gift_chance(parent, child))
		. override_failure_message("Doação ao Filhote não dobrou")
		. is_equal_approx(chance * 2, 0.0001)
	)
	(
		assert_float(Social.gift_chance(child, parent))
		. override_failure_message("Doação ao pai dobrou")
		. is_equal_approx(chance, 0.0001)
	)
	(
		assert_float(Social.gift_chance(parent, stranger))
		. override_failure_message("Doação a um Gopher sem parentesco dobrou")
		. is_equal_approx(chance, 0.0001)
	)
