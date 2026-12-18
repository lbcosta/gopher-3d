extends GdUnitTestSuite

const CENTER := Vector2(50, 30)

var _simulation: Simulation


func before_test() -> void:
	_simulation = Simulation.new(1, 0)
	for plant in _simulation.world.plants.duplicate():
		_simulation.world.remove_plant(plant)


func _add(at: Vector2, loneliness: float = 0.0) -> Gopher:
	var gopher := _simulation.colony.new_gopher()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.lifespan = 0
	gopher.speed = Gopher.Speed.FAST
	gopher.neediness = Gopher.Neediness.MEDIUM
	gopher.set_age(5001)
	gopher.satiety = 10.0
	gopher.loneliness = loneliness
	gopher.position = at
	gopher.direction = 0.0
	gopher.think_in = 0
	_simulation.colony.add(gopher)
	return gopher


func _talk(a: Gopher, b: Gopher) -> void:
	_simulation.colony.social.start_conversation(a, b)
	_simulation.advance(Social.CONVERSATION_TICKS + 1)


# SOC-01, SOC-02
func test_affinity_is_one_sided_and_limited() -> void:
	var a := _add(CENTER)
	var b := _add(CENTER + Vector2(10, 0))
	assert_float(a.affinity_for(b.id)).is_equal(0.0)
	assert_bool(a.affinity.has(b.id)).is_false()
	a.change_affinity(b.id, 60.0)
	assert_bool(a.loves(b.id)).is_true()
	assert_bool(b.loves(a.id)).is_false()
	a.change_affinity(b.id, 500.0)
	assert_float(a.affinity_for(b.id)).is_equal(100.0)
	a.change_affinity(b.id, -160.0)
	assert_bool(a.hates(b.id)).is_true()
	a.change_affinity(b.id, -500.0)
	assert_float(a.affinity_for(b.id)).is_equal(-100.0)


# SOC-03
func test_affinity_fades_toward_zero() -> void:
	var a := _add(CENTER)
	a.change_affinity(901, 5.0)
	a.change_affinity(902, -5.0)
	a.change_affinity(903, 0.0)
	_simulation.advance(Social.DRIFT_EVERY_TICKS * 2)
	assert_float(a.affinity_for(901)).is_equal(3.0)
	assert_float(a.affinity_for(902)).is_equal(-3.0)
	assert_float(a.affinity_for(903)).is_equal(0.0)
	assert_bool(a.affinity.has(903)).is_true()


# SOC-06
func test_like_chance(
	affinity: float, expected: float, _test_parameters := [[0.0, 0.6], [100.0, 0.8], [-100.0, 0.4]]
) -> void:
	assert_float(Social.like_chance(affinity)).is_equal_approx(expected, 0.0001)


# SOC-04, CMP-03, CMP-06, GOP-16
func test_a_lonely_gopher_walks_to_someone_and_talks() -> void:
	var lonely := _add(CENTER, 5.0)
	var other := _add(CENTER + Vector2(9, 0))
	other.speed = Gopher.Speed.SLOW
	_simulation.advance()
	assert_int(lonely.intent).is_equal(Mind.Intent.TALK)
	assert_int(lonely.target_gopher).is_equal(other.id)
	var ticks := 0
	while lonely.talking_to == 0 and ticks < 600:
		_simulation.advance()
		ticks += 1
	assert_int(lonely.talking_to).is_equal(other.id)
	assert_int(other.talking_to).is_equal(lonely.id)
	assert_int(other.intent).is_equal(Mind.Intent.TALK)
	assert_int(_simulation.colony.social.conversations.size()).is_equal(1)


# CMP-06
func test_it_prefers_who_it_likes_and_then_who_is_near() -> void:
	var lonely := _add(CENTER, 8.0)
	_add(CENTER + Vector2(6, 0))
	var friend := _add(CENTER + Vector2(-12, 0))
	lonely.change_affinity(friend.id, 10.0)
	_simulation.advance()
	assert_int(lonely.target_gopher).is_equal(friend.id)


# CMP-03: odiados, bebês e crianças não são alvo.
func test_it_never_looks_for_who_it_hates_or_who_cannot_speak() -> void:
	var lonely := _add(CENTER, 8.0)
	var hated := _add(CENTER + Vector2(6, 0))
	var child := _add(CENTER + Vector2(-6, 0))
	child.set_age(1500)
	lonely.change_affinity(hated.id, -70.0)
	_simulation.advance()
	assert_int(lonely.intent).is_equal(Mind.Intent.WANDER)
	assert_int(lonely.target_gopher).is_equal(0)


# SOC-04: recusa.
func test_who_hates_the_visitor_refuses_the_conversation() -> void:
	var lonely := _add(CENTER, 8.0)
	var proud := _add(CENTER + Vector2(3.22, 0))
	proud.change_affinity(lonely.id, -80.0)
	_simulation.advance()
	assert_int(lonely.talking_to).is_equal(0)
	assert_int(proud.talking_to).is_equal(0)
	assert_bool(_simulation.colony.social.can_talk(lonely, proud)).is_false()


# SOC-05, GOP-13
func test_talkers_stand_still_facing_each_other_for_the_whole_conversation() -> void:
	var a := _add(CENTER)
	var b := _add(CENTER + Vector2(0, 4))
	_simulation.colony.social.start_conversation(a, b)
	_simulation.advance(Social.CONVERSATION_TICKS - 2)
	assert_int(a.talking_to).is_equal(b.id)
	assert_vector(a.position).is_equal(CENTER)
	assert_vector(b.position).is_equal(CENTER + Vector2(0, 4))
	assert_float(a.direction).is_equal_approx(90.0, 0.01)
	assert_float(b.direction).is_equal_approx(270.0, 0.01)
	_simulation.advance(3)
	assert_int(a.talking_to).is_equal(0)
	assert_int(b.talking_to).is_equal(0)
	assert_array(_simulation.colony.social.conversations).is_empty()


# SOC-01, SOC-06
func test_each_side_draws_its_own_result() -> void:
	var liked := 0
	for i in 60:
		var a := _add(Vector2(10 + (i % 10) * 9, 5 + (i / 10) * 9), 6.0)
		var b := _add(a.position + Vector2(4, 0), 2.0)
		_simulation.colony.social.start_conversation(a, b)
	var members := _simulation.colony.members.duplicate()
	_simulation.advance(Social.CONVERSATION_TICKS)
	var mismatches := 0
	for i in range(0, 120, 2):
		var a: Gopher = members[i]
		var b: Gopher = members[i + 1]
		for side: Array in [[a, b], [b, a]]:
			var value: float = side[0].affinity_for(side[1].id)
			assert_bool(value == Social.LIKE_DELTA or value == -Social.DISLIKE_DELTA).is_true()
			assert_bool(side[0].last_chat_liked).is_equal(value > 0.0)
			if value > 0.0:
				liked += 1
		if a.last_chat_liked != b.last_chat_liked:
			mismatches += 1
		assert_float(a.loneliness).is_between(1.9, 2.3)
		assert_float(b.loneliness).is_between(0.0, 0.3)
	# 120 sorteios com chance 0.6: em média 72, com desvio de 5.4.
	assert_int(liked).is_between(50, 94)
	assert_int(mismatches).is_greater(10)


# CMP-09
func test_liking_a_conversation_makes_the_gopher_happy() -> void:
	var a := _add(CENTER)
	var b := _add(CENTER + Vector2(4, 0))
	a.satiety = 6.0
	a.change_affinity(b.id, 100.0)
	for i in 10:
		if a.last_chat_liked:
			break
		_simulation.colony.social.start_conversation(a, b)
		_simulation.advance(Social.CONVERSATION_TICKS + 1)
	assert_int(_simulation.colony.mind.mood_of(a)).is_equal(Mind.Mood.HAPPY)


# SOC-08
func test_the_same_pair_waits_before_talking_again() -> void:
	var a := _add(CENTER)
	var b := _add(CENTER + Vector2(4, 0))
	var c := _add(CENTER + Vector2(0, 20))
	_talk(a, b)
	var social := _simulation.colony.social
	assert_bool(social.can_talk(a, b)).is_false()
	assert_bool(social.can_talk(b, a)).is_false()
	assert_bool(social.can_talk(a, c)).is_true()
	a.position = Vector2(5, 5)
	_simulation.colony.put(b, Vector2(95, 55))
	_simulation.colony.put(c, Vector2(95, 5))
	_simulation.advance(Social.PAIR_COOLDOWN_TICKS + 2)
	assert_bool(social.can_talk(a, b) or a.talking_to != 0 or b.talking_to != 0).is_true()


# SOC-04: dois que Vagam e colidem conversam de vez em quando.
func test_wanderers_that_bump_into_each_other_sometimes_talk() -> void:
	var talked := 0
	var total := 400
	for i in total:
		before_test()
		_simulation.rng.seed = i
		var a := _add(CENTER)
		_add(CENTER + Vector2(3.22, 0))
		a.direction = 0.0
		_simulation.colony.try_step(a)
		if a.talking_to != 0:
			talked += 1
	var chance: float = Social.CASUAL_CHAT_CHANCE
	assert_float(float(talked) / total).is_between(chance * 0.6, chance * 1.4)


# SOC-09
func test_loneliness_grows_with_the_neediness(
	neediness: int,
	_test_parameters := [[Gopher.Neediness.LOW], [Gopher.Neediness.MEDIUM], [Gopher.Neediness.HIGH]]
) -> void:
	var gopher := _add(CENTER)
	gopher.neediness = neediness
	_simulation.advance(Social.LONELINESS_TICKS[neediness])
	assert_float(gopher.loneliness).is_equal_approx(1.0, 0.001)


# SOC-09
func test_children_do_not_feel_lonely() -> void:
	var child := _add(CENTER)
	child.set_age(1200)
	_simulation.advance(700)
	assert_float(child.loneliness).is_equal(0.0)


# SOC-09, GOP-32, GOP-33
func test_a_gopher_dies_of_loneliness() -> void:
	var gopher := _add(CENTER, 9.9995)
	_simulation.advance(2)
	assert_bool(gopher.alive).is_false()
	var event: Event = _simulation.log_events[-1]
	assert_int(event.type).is_equal(Event.Type.LONELINESS)
	assert_int(event.severity()).is_equal(Event.Severity.LOSS)
	assert_str(event.message()).is_equal("%s morreu de solidão" % gopher.gopher_name)


# SOC-15, GOP-31, SIM-10
func test_when_a_talker_dies_the_other_is_free_and_forgets_it() -> void:
	var a := _add(CENTER)
	var b := _add(CENTER + Vector2(4, 0), 5.0)
	a.change_affinity(b.id, 30.0)
	b.change_affinity(a.id, 30.0)
	_simulation.colony.social.start_conversation(a, b)
	_simulation.advance(10)
	a.satiety = 0.0001
	_simulation.advance(2)
	assert_bool(a.alive).is_false()
	assert_int(b.talking_to).is_equal(0)
	assert_bool(b.affinity.has(a.id)).is_false()
	assert_float(b.loneliness).is_greater(4.9)
	assert_array(_simulation.colony.social.conversations).is_empty()


# SIM-02: conversar também é determinístico, e as Conversas acontecem sozinhas.
func test_a_social_colony_tells_the_same_story_twice() -> void:
	var first := Simulation.new(7)
	var second := Simulation.new(7)
	first.advance(7200)
	second.advance(7200)
	var acquaintances := 0
	assert_int(first.population()).is_equal(second.population())
	for i in first.colony.members.size():
		var a := first.colony.members[i]
		var b := second.colony.members[i]
		assert_vector(a.position).is_equal(b.position)
		assert_dict(a.affinity).is_equal(b.affinity)
		acquaintances += a.affinity.size()
	assert_int(acquaintances).is_greater(40)


# CMP-06
func test_talk_prefers_the_mate_only_while_the_mate_is_eligible() -> void:
	var a := _add(CENTER, 8)
	var mate := _add(CENTER + Vector2(12, 0))
	var nearest := _add(CENTER + Vector2(5, 0))
	var favorite := _add(CENTER + Vector2(7, 0))
	var colony := _simulation.colony
	a.change_affinity(mate.id, 60)
	mate.change_affinity(a.id, 60)
	colony.family.pair(a, mate)
	a.change_affinity(nearest.id, 70)
	a.change_affinity(favorite.id, 90)
	colony.mind.rethink(a)
	assert_int(a.target_gopher).override_failure_message("Não preferiu o par viável").is_equal(
		mate.id
	)
	colony.put(mate, CENTER + Vector2(16, 0))
	colony.mind.rethink(a)
	assert_int(a.target_gopher).override_failure_message("Aceitou par fora da Visão").is_equal(
		favorite.id
	)
	colony.put(mate, CENTER + Vector2(12, 0))
	a.change_affinity(mate.id, -160)
	colony.mind.rethink(a)
	assert_int(a.target_gopher).override_failure_message("Aceitou par odiado").is_equal(favorite.id)
	a.change_affinity(mate.id, 100)
	a.change_affinity(nearest.id, 20)
	colony.social.refuse(a, mate)
	colony.mind.rethink(a)
	(
		assert_int(a.target_gopher)
		. override_failure_message("Ignorou intervalo ou distância no empate")
		. is_equal(nearest.id)
	)
