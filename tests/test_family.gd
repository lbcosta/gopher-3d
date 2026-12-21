extends GdUnitTestSuite

const CENTER := Vector2(50, 30)
const SAMPLE_SIZE := 10000
const LEVEL_COUNTS := [7, 3, 3, 3, 3, 3]

var _simulation: Simulation
var _colony: Colony
var _family: Family
var _a: Gopher
var _b: Gopher


func before_test() -> void:
	_simulation = Simulation.new(42, 0)
	_colony = _simulation.colony
	_family = _colony.family
	for plant in _simulation.world.plants.duplicate():
		_simulation.world.remove_plant(plant)
	_a = _adult(CENTER - Vector2(1.625, 0))
	_b = _adult(CENTER + Vector2(1.625, 0))


func _adult(position: Vector2) -> Gopher:
	var gopher := _colony.new_gopher()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.lifespan = 0
	gopher.speed = Gopher.Speed.FAST
	gopher.set_age(5001)
	gopher.position = position
	_colony.add(gopher)
	return gopher


func _love(a: Gopher, b: Gopher) -> void:
	a.change_affinity(b.id, Social.LOVE_AT)
	b.change_affinity(a.id, Social.LOVE_AT)


func _pair() -> Couple:
	_love(_a, _b)
	_family.pair(_a, _b)
	return _family.couple_of(_a)


func _check(value: bool, message: String) -> void:
	assert_bool(value).override_failure_message(message).is_true()


# REP-01, REP-04
func test_colony_owns_its_family_and_couple_stores_ids() -> void:
	var other := Simulation.new(42, 0)
	_check(_family != other.colony.family and _family.couples.is_empty(), "Família compartilhada")
	var couple := _pair()
	_check(couple.a_id == _a.id and couple.b_id == _b.id, "IDs do Casal incorretos")
	_check(couple.last_birth_tick < 0, "Casal novo já registra nascimento")


# REP-01
func test_pairing_requires_present_unpaired_adults_in_mutual_love() -> void:
	var outsider := Gopher.new()
	outsider.id = _b.id
	outsider.stage = Gopher.Stage.ADULT
	_a.change_affinity(_b.id, 50)
	_b.change_affinity(_a.id, 49)
	_check(not _family.can_pair(_a, _b), "Aceitou amor unilateral")
	_b.change_affinity(_a.id, 1)
	_check(_family.couple_of(_a) == null, "Gopher solteiro já tem Casal")
	_check(not _family.can_pair(_a, _a), "Aceitou o mesmo Gopher")
	_check(not _family.can_pair(_a, outsider), "Aceitou Gopher de fora")
	for stage in [Gopher.Stage.BABY, Gopher.Stage.CHILD, Gopher.Stage.TEEN, Gopher.Stage.ELDER]:
		_b.stage = stage
		_check(not _family.can_pair(_a, _b), "Aceitou Gopher fora da fase adulta")
	_b.stage = Gopher.Stage.ADULT
	_b.exiled = true
	_check(not _family.can_pair(_a, _b), "Aceitou Gopher em Expulsão")
	_b.exiled = false
	_b.left = true
	_check(not _family.can_pair(_a, _b), "Aceitou Gopher que saiu")
	_b.left = false
	_b.alive = false
	_check(not _family.can_pair(_a, _b), "Aceitou Gopher morto")
	_b.alive = true
	_check(_family.can_pair(_a, _b), "Recusou adultos com Afinidade mútua de 50")
	_family.pair(_a, _b)
	_family.pair(_b, _a)
	var third := _adult(CENTER + Vector2(15, 0))
	_love(third, _a)
	_check(not _family.can_pair(third, _a), "Aceitou Gopher já em Casal")
	_check(_family.couples.size() == 1, "Duplicou o Casal")
	_check(_a.mate == _b.id and _b.mate == _a.id, "IDs de par não são recíprocos")
	_check(_family.couple_of(_a) == _family.couple_of(_b), "Casal com instâncias distintas")


# REP-02
func test_parents_and_siblings_cannot_pair() -> void:
	_love(_a, _b)
	_check(_family.can_pair(_a, _b), "Ancestralidade vazia bloqueou o Casal")
	_b.parent_ids = PackedInt32Array([_a.id])
	_check(not _family.can_pair(_a, _b), "Aceitou pai e Filhote")
	_check(not _family.can_pair(_b, _a), "Aceitou Filhote e pai")
	_a.parent_ids = PackedInt32Array([10, 11])
	_b.parent_ids = PackedInt32Array([10, 12])
	_check(not _family.can_pair(_a, _b), "Aceitou meio-irmãos")
	_b.parent_ids = PackedInt32Array([11, 10])
	_check(not _family.can_pair(_a, _b), "Aceitou irmãos")


# REP-03
func test_couple_outlasts_love_and_age_but_ends_on_removal() -> void:
	var couple := _pair()
	_a.lifespan = 6000
	_a.set_age(5002)
	_a.change_affinity(_b.id, -50)
	_family.update()
	_check(_family.couple_of(_a) == couple, "Velhice ou perda de amor desfez o Casal")
	_check(not _family.can_breed(couple), "Idoso ainda pode reproduzir")
	_a.child_ids = PackedInt32Array([300])
	_b.parent_ids = PackedInt32Array([400])
	_a.left = true
	_colony.remove_dead()
	_check(_family.couples.is_empty() and _a.mate == 0 and _b.mate == 0, "Casal sobreviveu à saída")
	_check(_a.child_ids.has(300) and _b.parent_ids.has(400), "Perdeu IDs históricos")
	_check(_colony.name_of(_a.id) == _a.gopher_name, "Perdeu o nome histórico")
	var third := _adult(CENTER + Vector2(15, 0))
	_love(_b, third)
	_family.pair(_b, third)
	_check(_b.mate == third.id, "Adulto que ficou não formou outro Casal")
	third.satiety = 0
	_simulation.advance()
	_check(
		_family.couples.is_empty() and third.mate == 0 and _b.mate == 0, "Morte não desfez Casal"
	)


# REP-04
func test_breeding_checks_both_parents_and_the_couples_own_interval() -> void:
	var couple := _pair()
	_colony.put(_b, CENTER + Vector2(30, 0))
	_a.satiety = 7
	_b.satiety = 6.99
	_check(not _family.can_breed(couple), "Aceitou Saciedade de 6,99")
	_b.satiety = 7
	_check(_family.can_breed(couple), "Exigiu contato ou intervalo para a primeira cria")
	couple.last_birth_tick = 10
	_simulation.world.tick = 3609
	_check(not _family.can_breed(couple), "Aceitou intervalo de 3599 Ticks")
	_simulation.world.tick = 3610
	_check(_family.can_breed(couple), "Recusou intervalo de 3600 Ticks")
	_a.exiled = true
	_check(not _family.can_breed(couple), "Aceitou pai em Expulsão")
	_a.exiled = false
	_b.left = true
	_check(not _family.can_breed(couple), "Aceitou pai ausente")
	_b.left = false
	_check(not _family.can_breed(Couple.new(_a.id, _b.id)), "Aceitou Casal sem registro")


# REP-04
func test_contact_uses_the_larger_step_in_either_order(
	reverse: bool, _test_parameters := [[false], [true]]
) -> void:
	_a.speed = Gopher.Speed.SLOW
	_love(_a, _b)
	_family.pair(_b if reverse else _a, _a if reverse else _b)
	_colony.put(_b, _b.position + Vector2(0.001, 0))
	_family.update()
	_check(_colony.members.size() == 2, "Nasceu fora do alcance")
	_colony.put(_b, CENTER + Vector2(1.625, 0))
	_family.update()
	_check(_colony.members.size() == 3, "Não nasceu no limite do maior Passo")


# REP-05
func test_blocked_birth_retries_without_spending_or_changing_family() -> void:
	var couple := _pair()
	var blockers: Array[Plant] = []
	for x in range(-4, 5, 2):
		for y in range(-4, 5, 2):
			blockers.append(_simulation.world.add_plant(World.Kind.GRASS, CENTER + Vector2(x, y)))
	_family.update()
	_check(_colony.members.size() == 2 and _colony.events.size() == 1, "Nascimento sem espaço")
	_check(_a.satiety == 10 and _b.satiety == 10, "Falha cobrou custo dos pais")
	_check(_a.child_ids.is_empty() and _b.child_ids.is_empty(), "Falha registrou Filhote")
	_check(_a.affinity.size() == 1 and _b.affinity.size() == 1, "Falha alterou Afinidades")
	_check(
		couple.last_birth_tick == -1 and _colony.name_of(3).is_empty(), "Falha reservou ID ou Tick"
	)
	for plant in blockers:
		_simulation.world.remove_plant(plant)
	_colony.put(_a, Vector2(1.6, 1.6))
	_colony.put(_b, Vector2(4.8, 1.6))
	var obstacle := _simulation.world.add_plant(World.Kind.GRASS, Vector2(5.7, 3))
	_simulation.world.tick += 1
	_family.update()
	_check(_colony.members.size() == 3, "Espaço liberado não permitiu nova tentativa")
	var child := _colony.members[-1]
	var radius := Gopher.HIT_RADIUS
	var position := child.position
	_check(position.distance_to((_a.position + _b.position) / 2) <= 4, "Nasceu longe dos pais")
	_check(position.x >= radius and position.y >= radius, "Raio adulto ultrapassa a borda")
	_check(position.x <= World.WIDTH - radius, "Raio adulto ultrapassa a largura")
	_check(position.y <= World.DEPTH - radius, "Raio adulto ultrapassa a profundidade")
	for parent in [_a, _b]:
		_check(position.distance_to(parent.position) >= radius * 2, "Nasceu sobre um dos pais")
	_check(
		position.distance_to(obstacle.position) >= radius + World.PLANT_RADIUS,
		"Nasceu sobre Planta"
	)
	_check(_a.satiety == 7 and _b.satiety == 7, "Custo pago pelos pais está incorreto")
	_check(couple.last_birth_tick == _simulation.world.tick, "Tick de nascimento incorreto")


# GOP-01, REP-06
func test_make_child_returns_an_unadmitted_baby_of_the_next_generation() -> void:
	_a.generation = 4
	_b.generation = 7
	for child in [_family.make_child(_a, _b), _family.make_child(_b, _a)]:
		_check(child.generation == 8 and child.age == 0, "Geração ou Idade incorreta")
		_check(child.alive and child.stage == Gopher.Stage.BABY, "Filhote não nasceu bebê vivo")
		_check(
			child.satiety == Gopher.MAX_SATIETY and child.loneliness == 0,
			"Estado inicial incorreto"
		)
		_check(child.id == 0 and child.gopher_name.is_empty(), "Filhote foi admitido na construção")
	_check(
		_colony.members.size() == 2 and _colony.events.is_empty(), "Construção alterou a Colônia"
	)
	_check(_a.child_ids.is_empty() and _b.child_ids.is_empty(), "Construção alterou parentesco")
	_check(_a.satiety == 10 and _b.satiety == 10, "Construção cobrou custo dos pais")


# REP-09
func test_birth_draws_unique_names_and_reuses_them_with_roman_suffixes() -> void:
	var couple := _pair()
	var previous_bases := {}
	var reused := false
	for i in 100:
		_a.satiety = 10
		_b.satiety = 10
		_simulation.world.tick = i * Family.BREED_INTERVAL_TICKS
		_family.update()
		var child := _colony.members[-1]
		var name := child.gopher_name
		var base := name.get_slice(" ", 0)
		var uses: int = previous_bases.get(base, 0) + 1
		previous_bases[base] = uses
		var expected := base if uses == 1 else "%s %s" % [base, NameBook.roman(uses)]
		_check(not name.is_empty() and name == expected, "Nome ou sufixo romano incorreto")
		_check(name != _a.gopher_name and name != _b.gopher_name, "Nome vivo duplicado")
		_check(child.id > _b.id and _colony.name_of(child.id) == name, "ID ou histórico incorreto")
		reused = reused or uses > 1
		child.alive = false
		_colony.remove_dead()
	_check(reused and couple.last_birth_tick > 0, "A amostra não observou reutilização de nome")


# REP-10
func test_birth_records_the_four_affinities_and_family_ids() -> void:
	_pair()
	_family.update()
	var child := _colony.members[-1]
	_check(child.parent_ids == PackedInt32Array([_a.id, _b.id]), "IDs dos pais incorretos")
	for parent in [_a, _b]:
		_check(
			parent.child_ids == PackedInt32Array([child.id]), "ID do Filhote ausente ou duplicado"
		)
		_check(parent.affinity_for(child.id) == 50, "Afinidade do pai incorreta")
		_check(child.affinity_for(parent.id) == 50, "Afinidade do Filhote incorreta")


# REP-10, GOP-22, GOP-28, SOC-10, SOC-11
func test_elder_parent_gives_food_to_its_newborn() -> void:
	_pair()
	_family.update()
	var child := _colony.members[-1]
	_check(child.stage == Gopher.Stage.BABY, "O Filhote não nasceu")
	_a.lifespan = 10000
	_a.set_age(7999)
	_check(_a.stage == Gopher.Stage.ADULT, "O pai deveria ser adulto aos 7999 Ticks")
	_a.grow()
	_check(_a.stage == Gopher.Stage.ELDER, "O pai deveria ser idoso aos 8000 Ticks")
	_a.generosity = Gopher.Generosity.HIGH
	_a.satiety = 7.0
	child.satiety = 3.0
	child.position = _a.position
	_check(_a.affinity_for(child.id) == 50.0, "Afinidade inicial do pai incorreta")
	_check(child.affinity_for(_a.id) == 50.0, "Afinidade inicial do Filhote incorreta")
	_check(_colony.social.try_gift(_a, child), "O pai idoso não doou ao Filhote")
	_check(_a.satiety == 5.0 and child.satiety == 5.0, "Saciedade após a Doação incorreta")
	_check(_a.affinity_for(child.id) == 55.0, "Afinidade do pai após a Doação incorreta")
	_check(child.affinity_for(_a.id) == 70.0, "Afinidade do Filhote após a Doação incorreta")
	_check(_a.mate == _b.id, "A Doação alterou o ID do parceiro")
	_check(_a.child_ids == PackedInt32Array([child.id]), "A Doação alterou os IDs dos Filhotes")


func _set_traits(gopher: Gopher, level: int) -> void:
	gopher.coat = level
	gopher.speed = level
	gopher.lifespan_level = level
	gopher.generosity = level
	gopher.neediness = level
	gopher.metabolism = level


func _traits(gopher: Gopher) -> Array[int]:
	return [
		gopher.coat,
		gopher.speed,
		gopher.lifespan_level,
		gopher.generosity,
		gopher.neediness,
		gopher.metabolism
	]


# REP-07
func test_inheritance_is_independent_and_lifespan_has_fresh_reproducible_jitter() -> void:
	_set_traits(_a, 0)
	_set_traits(_b, 1)
	_simulation.rng.seed = 48
	var first_samples: Array[Array] = []
	var joint := {}
	var lifespans := [{}, {}, {}]
	for sample in SAMPLE_SIZE:
		var child := _family.make_child(_a, _b)
		var traits := _traits(child)
		if sample < 16:
			first_samples.append([traits, child.lifespan])
		for i in traits.size():
			for j in range(i + 1, traits.size()):
				if traits[i] == 0 and traits[j] == 0:
					var key := Vector2i(i, j)
					joint[key] = joint.get(key, 0) + 1
		var base: int = Gopher.LIFESPAN[child.lifespan_level]
		var lower := roundi(base * Gopher.LIFESPAN_JITTER_MIN)
		var upper := roundi(base * Gopher.LIFESPAN_JITTER_MAX)
		_check(child.lifespan >= lower and child.lifespan <= upper, "Longevidade fora dos limites")
		lifespans[child.lifespan_level][child.lifespan] = true
	for i in LEVEL_COUNTS.size():
		for j in range(i + 1, LEVEL_COUNTS.size()):
			var expected: float = (0.45 + 0.1 / LEVEL_COUNTS[i]) * (0.45 + 0.1 / LEVEL_COUNTS[j])
			var observed := float(joint.get(Vector2i(i, j), 0)) / SAMPLE_SIZE
			_check(
				absf(observed - expected) <= 0.025,
				"Traços herdados com frequência conjunta incorreta"
			)
	for values: Dictionary in lifespans:
		_check(values.size() > 1, "Longevidade se repetiu em todo o nível")
	_simulation.rng.seed = 48
	for expected in first_samples:
		var replay := _family.make_child(_a, _b)
		_check([_traits(replay), replay.lifespan] == expected, "A mesma semente mudou a Herança")


# REP-08
func test_each_level_has_its_expected_inheritance_and_mutation_frequency() -> void:
	_set_traits(_a, 0)
	_set_traits(_b, 1)
	var counts: Array[PackedInt32Array] = []
	for levels in LEVEL_COUNTS:
		var row := PackedInt32Array()
		row.resize(levels)
		counts.append(row)
	for i in SAMPLE_SIZE:
		var traits := _traits(_family.make_child(_a, _b))
		for trait_index in traits.size():
			counts[trait_index][traits[trait_index]] += 1
	for trait_index in counts.size():
		for level in LEVEL_COUNTS[trait_index]:
			var expected: float = 0.1 / LEVEL_COUNTS[trait_index] + (0.45 if level < 2 else 0.0)
			var observed := float(counts[trait_index][level]) / SAMPLE_SIZE
			_check(absf(observed - expected) <= 0.025, "Frequência do nível fora da tolerância")


# REP-05
func test_later_birth_avoids_a_newborn_from_the_same_tick() -> void:
	_pair()
	var c := _adult(_a.position)
	var d := _adult(_b.position)
	_love(c, d)
	var saved := _simulation.rng.state
	_family.update()
	_check(_colony.members.size() == 5, "Primeiro Filhote não nasceu")
	var first := _colony.members[-1]
	_family.pair(c, d)
	_simulation.rng.state = saved
	_family.update()
	_check(_colony.members.size() == 6, "Segundo Filhote não nasceu")
	var second := _colony.members[-1]
	var reach := first.hit_radius + Gopher.HIT_RADIUS
	_check(first.position.distance_to(second.position) >= reach, "Nasceu sobre o primeiro Filhote")
