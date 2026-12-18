extends GdUnitTestSuite


func _mind() -> Mind:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return Mind.new(World.new(rng))


func _adult() -> Gopher:
	var gopher := Gopher.new()
	gopher.maturity = PackedInt32Array([1, 2, 3])
	gopher.lifespan = 10000
	gopher.set_age(2000)
	gopher.satiety = 5.0
	return gopher


# CMP-09
func test_a_gopher_with_nothing_going_on_is_neutral() -> void:
	assert_int(_mind().mood_of(_adult())).is_equal(Mind.Mood.NEUTRAL)


# CMP-09
func test_eating_makes_it_happy_for_a_while() -> void:
	var mind := _mind()
	var gopher := _adult()
	gopher.eat(1.0)
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.HAPPY)
	gopher.set_age(2000 + Mind.HAPPY_TICKS - 1)
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.HAPPY)
	gopher.set_age(2000 + Mind.HAPPY_TICKS)
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.NEUTRAL)


# CMP-09: vale a primeira linha verdadeira da tabela.
func test_the_first_true_line_wins() -> void:
	var mind := _mind()
	var gopher := _adult()
	gopher.set_age(8000)
	assert_int(gopher.stage).is_equal(Gopher.Stage.ELDER)
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.SLEEPY)
	gopher.satiety = 1.0
	gopher.eat(0.5)
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.HUNGRY)
	gopher.eat(5.0)
	assert_int(mind.mood_of(gopher)).is_equal(Mind.Mood.HAPPY)


# CMP-09: quem acabou de nascer não comeu nada.
func test_a_newborn_is_not_happy_by_accident() -> void:
	assert_int(_mind().mood_of(Gopher.new())).is_equal(Mind.Mood.NEUTRAL)


# ART-06, ART-07, DES-06
func test_each_mood_has_its_own_face_except_for_babies() -> void:
	var faces := {}
	var baby_faces := {}
	for mood: int in Mind.Mood.values():
		faces[GopherShapes.face(Gopher.Stage.ADULT, mood)] = true
		baby_faces[GopherShapes.face(Gopher.Stage.BABY, mood)] = true
		assert_object(GopherShapes.face(Gopher.Stage.ADULT, mood)).is_same(
			GopherShapes.face(Gopher.Stage.ADULT, mood)
		)
	assert_int(faces.size()).is_equal(Mind.Mood.size())
	assert_int(baby_faces.size()).is_equal(1)


# CMP-10
func test_the_diorama_shows_the_mood_on_the_face() -> void:
	var simulation := Simulation.new(1, 5)
	var diorama: Diorama = auto_free(Diorama.new())
	add_child(diorama)
	var gopher := simulation.colony.members[0]
	gopher.maturity = PackedInt32Array([1, 2, 3])
	gopher.lifespan = 10000
	gopher.set_age(2000)
	for satiety in [1.0, 5.0]:
		gopher.satiety = satiety
		diorama.sync(simulation)
		var face: MeshInstance3D = diorama.figurine_of(gopher.id).get_node("Model/Face")
		var mood := simulation.colony.mind.mood_of(gopher)
		assert_object(face.mesh).is_same(GopherShapes.face(Gopher.Stage.ADULT, mood))


# ART-07
func test_the_elder_is_not_an_adult() -> void:
	assert_object(GopherShapes.body(Gopher.Stage.ELDER, Gopher.Coat.CHERRY)).is_not_same(
		GopherShapes.body(Gopher.Stage.ADULT, Gopher.Coat.CHERRY)
	)


# CMP-09: há um nome para cada Humor e cada Intenção.
func test_every_mood_and_intent_has_a_name() -> void:
	assert_int(Texts.MOOD_NAMES.size()).is_equal(Mind.Mood.size())
	assert_int(Texts.INTENT_NAMES.size()).is_equal(Mind.Intent.size())


# CMP-09
func test_in_love_uses_conversation_and_partner_proximity_in_priority_order() -> void:
	var simulation := Simulation.new(19, 0)
	var colony := simulation.colony
	var a := _adult()
	var mate := _adult()
	var rival := _adult()
	a.position = Vector2(20, 30)
	mate.position = Vector2(25, 30)
	rival.position = Vector2(24, 30)
	for gopher in [a, mate, rival]:
		colony.add(gopher)
	a.change_affinity(mate.id, 60)
	mate.change_affinity(a.id, 60)
	colony.social.start_conversation(a, mate)
	(
		assert_int(colony.mind.mood_of(a))
		. override_failure_message("Conversa com quem ama não mudou Humor")
		. is_equal(Mind.Mood.IN_LOVE)
	)
	colony.social.cancel_conversation(a)
	colony.family.pair(a, mate)
	a.change_affinity(mate.id, -60)
	a.last_joy_age = a.age
	(
		assert_int(colony.mind.mood_of(a))
		. override_failure_message("Par a 5 cm não venceu Feliz")
		. is_equal(Mind.Mood.IN_LOVE)
	)
	colony.put(mate, Vector2(25.01, 30))
	(
		assert_int(colony.mind.mood_of(a))
		. override_failure_message("Par longe ainda mudou Humor")
		. is_equal(Mind.Mood.HAPPY)
	)
	colony.put(mate, Vector2(25, 30))
	a.set_age(8000)
	a.loneliness = 7
	(
		assert_int(colony.mind.mood_of(a))
		. override_failure_message("Apaixonado venceu Solitário")
		. is_equal(Mind.Mood.LONELY)
	)
	a.satiety = 2
	(
		assert_int(colony.mind.mood_of(a))
		. override_failure_message("Apaixonado venceu Faminto")
		. is_equal(Mind.Mood.HUNGRY)
	)
	a.change_affinity(rival.id, -90)
	assert_int(colony.mind.mood_of(a)).override_failure_message("Apaixonado venceu Bravo").is_equal(
		Mind.Mood.ANGRY
	)
	a.exiled = true
	(
		assert_int(colony.mind.mood_of(a))
		. override_failure_message("Apaixonado venceu Exilado")
		. is_equal(Mind.Mood.EXILED)
	)
	a.exiled = false
	a.change_affinity(rival.id, 90)
	a.satiety = 8
	a.loneliness = 0
	(
		assert_int(colony.mind.mood_of(a))
		. override_failure_message("Sonolento venceu Apaixonado")
		. is_equal(Mind.Mood.IN_LOVE)
	)


# CMP-03
func test_seeking_and_wandering_have_distinct_labels() -> void:
	(
		assert_str(Texts.intent_text(Mind.Intent.SEEK_MATE))
		. override_failure_message("Rótulo do par incorreto")
		. is_equal("Quer: encontrar o par")
	)
	(
		assert_str(Texts.intent_text(Mind.Intent.WANDER))
		. override_failure_message("Rótulo de Vagar incorreto")
		. is_equal("Quer: vagar")
	)
