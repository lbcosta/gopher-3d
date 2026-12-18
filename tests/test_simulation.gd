extends GdUnitTestSuite


# Uma Simulação vazia de Gophers e de Plantas, para montar a cena à mão.
func _empty() -> Simulation:
	var simulation := Simulation.new(1, 0)
	for plant in simulation.world.plants.duplicate():
		simulation.world.remove_plant(plant)
	return simulation


func _add(simulation: Simulation, at: Vector2, age: int, satiety: float) -> Gopher:
	var gopher := simulation.colony.new_gopher()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.speed = Gopher.Speed.NORMAL
	gopher.set_age(age)
	gopher.satiety = satiety
	gopher.position = at
	simulation.colony.add(gopher)
	return gopher


func _types(events: Array[Event]) -> Array[int]:
	var types: Array[int] = []
	for event in events:
		types.append(event.type)
	return types


# SIM-01
func test_advance_moves_the_tick_forward() -> void:
	var simulation := Simulation.new(1)
	assert_int(simulation.tick).is_equal(0)
	simulation.advance()
	assert_int(simulation.tick).is_equal(1)
	assert_int(simulation.world.tick).is_equal(1)
	simulation.advance(59)
	assert_int(simulation.tick).is_equal(60)


# SIM-07
func test_simulation_starts_with_the_initial_gophers() -> void:
	assert_int(Simulation.new(1).population()).is_equal(Simulation.INITIAL_GOPHERS)
	assert_int(Simulation.new(1, 7).population()).is_equal(7)


# GOP-32: uma vez por Fome, até sair dela.
func test_hunger_is_reported_once_when_it_starts() -> void:
	var simulation := _empty()
	var gopher := _add(simulation, Vector2(50, 30), 5000, 3.0005)
	simulation.advance(200)
	assert_array(_types(simulation.log_events)).is_equal([Event.Type.HUNGRY])
	assert_int(simulation.log_events[0].tick).is_equal(1)
	assert_str(simulation.log_events[0].subject_name).is_equal(gopher.gopher_name)
	gopher.satiety = 3.1005
	simulation.advance(200)
	assert_array(_types(simulation.log_events)).is_equal([Event.Type.HUNGRY, Event.Type.HUNGRY])


# GOP-29, GOP-31, GOP-32
func test_starving_gopher_leaves_the_colony_at_the_end_of_the_tick() -> void:
	var simulation := _empty()
	var gopher := _add(simulation, Vector2(50, 30), 5000, 0.0015)
	simulation.advance()
	assert_int(simulation.population()).is_equal(1)
	var at := gopher.position
	simulation.advance()
	assert_int(simulation.population()).is_equal(0)
	assert_bool(gopher.alive).is_false()
	assert_vector(gopher.position).is_equal(at)
	assert_object(simulation.colony.by_id(gopher.id)).is_null()
	assert_array(_types(simulation.log_events)).is_equal([Event.Type.HUNGRY, Event.Type.STARVED])
	assert_array(_types(gopher.timeline)).is_equal([Event.Type.HUNGRY, Event.Type.STARVED])


# GOP-32
func test_starving_in_the_first_hungry_tick_reports_only_the_death() -> void:
	var simulation := _empty()
	_add(simulation, Vector2(50, 30), 5000, 0.0005)
	simulation.advance()
	assert_array(_types(simulation.log_events)).is_equal([Event.Type.STARVED])


# GOP-22, GOP-32
func test_stage_changes_are_reported_with_the_new_stage() -> void:
	var simulation := _empty()
	var gopher := _add(simulation, Vector2(50, 30), 999, 10.0)
	simulation.advance(2001)
	assert_array(_types(gopher.timeline)).is_equal(
		[Event.Type.STAGE_CHANGED, Event.Type.STAGE_CHANGED, Event.Type.STAGE_CHANGED]
	)
	assert_int(gopher.timeline[0].detail).is_equal(Gopher.Stage.CHILD)
	assert_int(gopher.timeline[0].tick).is_equal(1)
	assert_int(gopher.timeline[2].detail).is_equal(Gopher.Stage.ADULT)


# SIM-09: na ordem de nascimento.
func test_events_keep_the_order_in_which_they_happened() -> void:
	var simulation := _empty()
	var first := _add(simulation, Vector2(20, 30), 5000, 0.0005)
	var second := _add(simulation, Vector2(50, 30), 999, 10.0)
	var third := _add(simulation, Vector2(80, 30), 5000, 3.0)
	simulation.advance()
	var ids: Array[int] = []
	for event in simulation.log_events:
		ids.append(event.subject_id)
	assert_array(ids).is_equal([first.id, second.id, third.id])


# SIM-10
func test_who_dies_in_the_tick_is_no_obstacle_for_the_next() -> void:
	var simulation := _empty()
	_add(simulation, Vector2(53.21, 30), 5000, 0.0005)
	var walker := _add(simulation, Vector2(50, 30), 5000, 10.0)
	walker.speed = Gopher.Speed.FAST
	walker.direction = 0.0
	simulation.colony.act(simulation.colony.members[0])
	simulation.colony.try_step(walker)
	assert_float(walker.position.x).is_equal_approx(50.05, 0.0001)


# GOP-05, GOP-31: o nome de quem morreu volta, e volta com numeral.
func test_names_of_the_dead_are_released() -> void:
	var simulation := _empty()
	var seen := {}
	var numbered := 0
	for i in 300:
		var gopher := _add(simulation, Vector2(50, 30), 5000, 0.0005)
		assert_bool(seen.has(gopher.gopher_name)).is_false()
		seen[gopher.gopher_name] = true
		if gopher.gopher_name.ends_with(" II"):
			numbered += 1
		simulation.advance()
	assert_int(numbered).is_greater(0)


func test_the_log_keeps_only_the_last_events() -> void:
	var simulation := _empty()
	for i in 230:
		_add(simulation, Vector2(50, 30), 5000, 0.0005)
		simulation.advance()
	assert_int(simulation.log_events.size()).is_equal(Simulation.LOG_LIMIT)
	assert_int(simulation.log_events[-1].tick).is_equal(230)


# SIM-02
func test_same_seed_tells_the_same_story() -> void:
	var first := Simulation.new(42)
	var second := Simulation.new(42)
	for i in 10:
		first.advance(600)
		second.advance(600)
		assert_int(first.population()).is_equal(second.population())
	for i in first.colony.members.size():
		assert_vector(first.colony.members[i].position).is_equal(second.colony.members[i].position)
		assert_float(first.colony.members[i].satiety).is_equal(second.colony.members[i].satiety)
	assert_int(first.log_events.size()).is_equal(second.log_events.size())


# SIM-03: de um em um ou aos saltos, a história é a mesma.
func test_batches_of_ticks_do_not_change_the_story() -> void:
	var slow := Simulation.new(9)
	var fast := Simulation.new(9)
	for i in 2000:
		slow.advance()
	for i in 500:
		fast.advance(4)
	assert_int(slow.population()).is_equal(fast.population())
	assert_vector(slow.colony.members[0].position).is_equal(fast.colony.members[0].position)


func _set_chat_rolls(rng: RandomNumberGenerator, liked: bool) -> void:
	# Posiciona a sequência de semente fixa antes de dois resultados inequívocos.
	rng.seed = 48
	while true:
		var saved := rng.state
		var a := rng.randf()
		var b := rng.randf()
		if (liked and a < 0.6 and b < 0.6) or (not liked and a > 0.8 and b > 0.8):
			rng.state = saved
			return


# SIM-09, GOP-32, REP-01
func test_chat_completion_pairs_then_birth_shares_events_before_the_child_acts() -> void:
	var simulation := _empty()
	var colony := simulation.colony
	var a := _add(simulation, Vector2(48.4, 30), 5001, 10)
	var b := _add(simulation, Vector2(51.6, 30), 5001, 10)
	var outsider := _add(simulation, Vector2(80, 30), 5001, 10)
	outsider.exiled = true
	a.gopher_name = "Ana"
	b.gopher_name = "Beto"
	a.change_affinity(b.id, 25)
	b.change_affinity(a.id, 25)
	colony.social.start_conversation(a, b)
	colony.social.conversations[0].end_tick = 1
	_set_chat_rolls(simulation.rng, true)
	simulation.advance()
	(
		assert_array(_types(simulation.log_events))
		. override_failure_message(
			"O Log deve registrar o Casal seguido pelo nascimento no mesmo Tick"
		)
		. is_equal([Event.Type.COUPLE, Event.Type.BIRTH])
	)
	var child := colony.members[-1]
	var pairing := simulation.log_events[0]
	var birth := simulation.log_events[1]
	assert_int(child.age).override_failure_message("Filhote agiu antes do Tick seguinte").is_equal(
		0
	)
	assert_int(pairing.tick).override_failure_message("Tick do Casal incorreto").is_equal(1)
	assert_int(birth.tick).override_failure_message("Tick do nascimento incorreto").is_equal(1)
	assert_array(a.timeline).override_failure_message("Linha do tempo de Ana incorreta").is_equal(
		[pairing, birth]
	)
	assert_array(b.timeline).override_failure_message("Linha do tempo de Beto incorreta").is_equal(
		[pairing, birth]
	)
	(
		assert_array(child.timeline)
		. override_failure_message("Linha do tempo do Filhote incorreta")
		. is_equal([birth])
	)
	(
		assert_array(outsider.timeline)
		. override_failure_message("Terceiro recebeu os Eventos")
		. is_empty()
	)
	(
		assert_array(pairing.others)
		. override_failure_message("Participante do Casal incorreto")
		. is_equal([{"id": b.id, "name": "Beto"}])
	)
	(
		assert_array(birth.others)
		. override_failure_message("Participantes do nascimento incorretos")
		. is_equal([{"id": b.id, "name": "Beto"}, {"id": child.id, "name": child.gopher_name}])
	)
	var message := birth.message()
	b.satiety = 0
	simulation.advance()
	assert_int(child.age).override_failure_message("Filhote não agiu no Tick seguinte").is_equal(1)
	assert_str(birth.message()).override_failure_message("A saída alterou o Evento").is_equal(
		message
	)
	(
		assert_object(colony.family.couple_of(a))
		. override_failure_message("Casal foi refeito após a morte")
		. is_null()
	)


# SIM-09, REP-01
func test_love_without_a_completed_eligible_conversation_never_pairs() -> void:
	var simulation := _empty()
	var colony := simulation.colony
	var a := _add(simulation, Vector2(20, 30), 5001, 10)
	var b := _add(simulation, Vector2(80, 30), 5001, 10)
	a.change_affinity(b.id, 60)
	b.change_affinity(a.id, 60)
	simulation.advance()
	(
		assert_array(colony.family.couples)
		. override_failure_message("Amor sozinho formou Casal")
		. is_empty()
	)
	colony.social.refuse(a, b)
	simulation.advance()
	assert_array(colony.family.couples).override_failure_message("Recusa formou Casal").is_empty()
	colony.social.start_conversation(a, b)
	colony.social.cancel_conversation(a)
	simulation.advance()
	(
		assert_array(colony.family.couples)
		. override_failure_message("Cancelamento formou Casal")
		. is_empty()
	)
	colony.social.start_conversation(a, b)
	colony.social.conversations[0].end_tick = simulation.tick + 1
	_set_chat_rolls(simulation.rng, false)
	simulation.advance()
	(
		assert_array(colony.family.couples)
		. override_failure_message("Desgosto ainda formou Casal")
		. is_empty()
	)
	a.change_affinity(b.id, 60)
	b.change_affinity(a.id, 60)
	simulation.advance()
	(
		assert_array(colony.family.couples)
		. override_failure_message("Reutilizou uma Conversa anterior")
		. is_empty()
	)


# SIM-08, REP-04
func test_one_birth_fills_the_last_slot_released_before_cleanup(
	departed: bool, _test_parameters := [[false], [true]]
) -> void:
	var simulation := _empty()
	var colony := simulation.colony
	for x in [20, 60]:
		var a := _add(simulation, Vector2(x, 30), 5001, 10)
		var b := _add(simulation, Vector2(x + 3.2, 30), 5001, 10)
		a.change_affinity(b.id, 60)
		b.change_affinity(a.id, 60)
		colony.family.pair(a, b)
	while colony.members.size() < Colony.MAX_GOPHERS:
		_add(simulation, Vector2(90, 50), 0, 10)
	var first := colony.family.couples[0]
	var second := colony.family.couples[1]
	(
		assert_bool(colony.family.can_breed(first))
		. override_failure_message("Reproduz com 200 vivos")
		. is_false()
	)
	var absent := colony.members[-1]
	if departed:
		absent.left = true
	else:
		absent.alive = false
	(
		assert_bool(colony.family.can_breed(first))
		. override_failure_message("Recusa vaga com 199 vivos")
		. is_true()
	)
	colony.family.update()
	(
		assert_int(simulation.population())
		. override_failure_message("Vaga não foi preenchida uma vez")
		. is_equal(200)
	)
	(
		assert_int(first.last_birth_tick)
		. override_failure_message("Primeiro Casal não teve Filhote")
		. is_equal(0)
	)
	(
		assert_int(second.last_birth_tick)
		. override_failure_message("Segundo Casal também reproduziu")
		. is_equal(-1)
	)
	for member in colony.members.slice(0, 4):
		var expected := 7.0 if member.id <= 2 else 10.0
		(
			assert_float(member.satiety)
			. override_failure_message("Cobrou custo do Casal errado")
			. is_equal(expected)
		)
