extends GdUnitTestSuite


func _rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _colony(rng_seed: int, count: int) -> Colony:
	var rng := _rng(rng_seed)
	var colony := Colony.new(rng, World.new(rng))
	colony.populate(count)
	return colony


# GOP-05
func test_name_of_resolves_supplied_and_drawn_names() -> void:
	var colony := _colony(9, 0)
	var named := colony.new_gopher()
	named.gopher_name = "Nome fornecido"
	colony.add(named)
	var unnamed := colony.new_gopher()
	colony.add(unnamed)

	(
		assert_str(colony.name_of(named.id))
		. override_failure_message("O histórico deve guardar o nome fornecido na admissão.")
		. is_equal("Nome fornecido")
	)
	(
		assert_str(unnamed.gopher_name)
		. override_failure_message("A Colônia deve sortear um nome.")
		. is_not_empty()
	)
	(
		assert_str(colony.name_of(unnamed.id))
		. override_failure_message("O histórico deve guardar o nome sorteado na admissão.")
		. is_equal(unnamed.gopher_name)
	)
	for gopher: Gopher in [named, unnamed]:
		(
			assert_bool(colony.by_id(gopher.id) == gopher)
			. override_failure_message("O índice de vivos deve devolver o próprio Gopher.")
			. is_true()
		)


# GOP-05
func test_name_of_returns_empty_for_unknown_ids() -> void:
	var colony := _colony(10, 1)
	var other_colony := _colony(11, 2)
	var foreign_id := other_colony.members[1].id

	for id: int in [0, -1, foreign_id, foreign_id + 1]:
		(
			assert_str(colony.name_of(id))
			. override_failure_message("O ID %d não foi atribuído por esta Colônia." % id)
			. is_empty()
		)


# GOP-05, GOP-31
func test_name_history_survives_removal_and_name_reuse(
	departed: bool, _test_parameters := [[false], [true]]
) -> void:
	var colony := _colony(12, 0)
	var rng := _rng(13)
	# Reserva os outros nomes para que o próximo sorteio reutilize o nome liberado.
	for i in colony._names.size() - 1:
		colony._names.draw(rng)
	var gopher := colony.new_gopher()
	colony.add(gopher)
	var original_id := gopher.id
	var original_name := gopher.gopher_name
	var removed: WeakRef = weakref(gopher)
	gopher.alive = departed
	gopher.exiled = departed
	gopher.left = departed

	colony.remove_dead()
	gopher = null

	(
		assert_array(colony.members)
		. override_failure_message("A lista de membros deve ficar vazia.")
		. is_empty()
	)
	(
		assert_bool(colony._by_id.has(original_id))
		. override_failure_message("O ID removido deve sair do índice de vivos.")
		. is_false()
	)
	(
		assert_object(colony.by_id(original_id))
		. override_failure_message("A consulta de vivos deve devolver null para o ID removido.")
		. is_null()
	)
	(
		assert_str(colony.name_of(original_id))
		. override_failure_message("O nome original deve continuar no histórico após a remoção.")
		. is_equal(original_name)
	)
	(
		assert_object(removed.get_ref())
		. override_failure_message("A Colônia deve soltar todas as referências ao Gopher removido.")
		. is_null()
	)

	var successor := colony.new_gopher()
	colony.add(successor)
	(
		assert_int(successor.id)
		. override_failure_message("O sucessor deve receber outro ID.")
		. is_not_equal(original_id)
	)
	(
		assert_str(successor.gopher_name)
		. override_failure_message("O nome reutilizado deve receber o sufixo romano II.")
		. is_equal(original_name + " II")
	)
	(
		assert_str(colony.name_of(successor.id))
		. override_failure_message("O ID do sucessor deve resolver o nome com o sufixo.")
		. is_equal(successor.gopher_name)
	)
	(
		assert_str(colony.name_of(original_id))
		. override_failure_message("O ID removido deve continuar resolvendo o nome original.")
		. is_equal(original_name)
	)
	(
		assert_object(colony.by_id(original_id))
		. override_failure_message(
			"A reutilização do nome não deve restaurar o ID no índice de vivos."
		)
		. is_null()
	)


# SIM-07, GOP-04, GOP-05
func test_initial_gophers_have_distinct_names_and_cycle_the_palette() -> void:
	var colony := _colony(1, 40)
	assert_int(colony.members.size()).is_equal(40)
	var names := {}
	for i in colony.members.size():
		var gopher := colony.members[i]
		names[gopher.gopher_name] = true
		assert_int(gopher.id).is_equal(i + 1)
		assert_int(gopher.generation).is_equal(0)
		assert_bool(gopher.alive).is_true()
	assert_int(names.size()).is_equal(40)
	for start in [0, 7, 14, 21, 28]:
		var coats := {}
		for i in 7:
			coats[colony.members[start + i].coat] = true
		assert_int(coats.size()).is_equal(7)


# SIM-07
func test_initial_ages_and_satiety_are_spread_over_their_ranges() -> void:
	var colony := _colony(2, 200)
	var oldest := 0
	var stages := {}
	for gopher in colony.members:
		assert_int(gopher.age).is_between(0, floori(gopher.lifespan * 0.5))
		assert_float(gopher.satiety).is_between(6.0, 10.0)
		oldest = maxi(oldest, gopher.age)
		stages[gopher.stage] = true
	assert_int(oldest).is_greater(12000)
	assert_int(stages.size()).is_equal(4)


# GOP-02, GOP-10, GOP-11
func test_traits_are_drawn_evenly_and_inside_their_ranges() -> void:
	var colony := _colony(3, 0)
	var speeds := {}
	for i in 600:
		var gopher := colony.new_gopher()
		speeds[gopher.speed] = speeds.get(gopher.speed, 0) + 1
		assert_int(gopher.maturity[0]).is_between(600, 1200)
		assert_int(gopher.maturity[1]).is_between(1500, 2400)
		assert_int(gopher.maturity[2]).is_between(2700, 3600)
		assert_float(gopher.direction).is_between(0.0, 359.0)
		assert_float(gopher.direction).is_equal(floorf(gopher.direction))
	for speed: int in Gopher.Speed.values():
		assert_int(speeds[speed]).is_between(150, 250)


# GOP-01
func test_a_new_gopher_is_a_well_fed_baby() -> void:
	var gopher := _colony(4, 0).new_gopher()
	assert_int(gopher.age).is_equal(0)
	assert_int(gopher.stage).is_equal(Gopher.Stage.BABY)
	assert_float(gopher.satiety).is_equal(10.0)
	assert_float(gopher.hit_radius).is_equal_approx(0.56, 0.0001)


# GOP-12
func test_initial_gophers_do_not_overlap_each_other_or_the_plants() -> void:
	var colony := _colony(5, 40)
	for i in colony.members.size():
		var gopher := colony.members[i]
		var radius := gopher.hit_radius
		assert_float(gopher.position.x).is_between(radius, World.WIDTH - radius)
		assert_float(gopher.position.y).is_between(radius, World.DEPTH - radius)
		for j in i:
			var other := colony.members[j]
			assert_float(gopher.position.distance_to(other.position)).is_greater_equal(
				radius + other.hit_radius
			)
		for plant in colony.world.plants:
			assert_float(gopher.position.distance_to(plant.position)).is_greater_equal(
				radius + World.PLANT_RADIUS
			)


# SIM-08, GOP-05
func test_colony_never_passes_its_limit() -> void:
	var colony := _colony(6, 500)
	var next_id := colony.members[-1].id + 1
	var rejected := colony.new_gopher()
	rejected.gopher_name = "Nome rejeitado"
	colony.add(rejected)

	(
		assert_int(colony.members.size())
		. override_failure_message("A Colônia deve respeitar o limite de membros.")
		. is_equal(Colony.MAX_GOPHERS)
	)
	(
		assert_int(rejected.id)
		. override_failure_message("O Gopher rejeitado deve ficar sem ID.")
		. is_zero()
	)
	(
		assert_str(colony.name_of(next_id))
		. override_failure_message("O próximo ID livre deve continuar ausente do histórico.")
		. is_empty()
	)


# DES-04
func test_gophers_near_is_exact() -> void:
	var colony := _colony(7, 60)
	var out: Array = []
	var center := Vector2(40, 25)
	colony.gophers_near(center, 12.0, out)
	var expected := 0
	for gopher in colony.members:
		if gopher.position.distance_to(center) <= 12.0:
			expected += 1
			assert_bool(out.has(gopher)).is_true()
	assert_int(out.size()).is_equal(expected)


# SIM-02
func test_same_seed_gives_the_same_colony() -> void:
	var first := _colony(8, 40)
	var second := _colony(8, 40)
	for i in 40:
		assert_str(first.members[i].gopher_name).is_equal(second.members[i].gopher_name)
		assert_vector(first.members[i].position).is_equal(second.members[i].position)
		assert_int(first.members[i].coat).is_equal(second.members[i].coat)
