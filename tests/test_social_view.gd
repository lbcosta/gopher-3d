extends GdUnitTestSuite

const MAIN := preload("res://scenes/main.tscn")

var _game: Game
var _diorama: Diorama
var _a: Gopher
var _b: Gopher


func before_test() -> void:
	_game = auto_free(MAIN.instantiate())
	_game.rng_seed = 1
	_game.initial_gophers = 0
	add_child(_game)
	_game.set_physics_process(false)
	_game.set_process(false)
	_diorama = _game.get_node("Diorama")
	for plant in _game.simulation.world.plants.duplicate():
		_game.simulation.world.remove_plant(plant)
	_a = _add(Vector2(50, 30))
	_b = _add(Vector2(54, 30))


func _add(at: Vector2) -> Gopher:
	var gopher := _game.simulation.colony.new_gopher()
	gopher.maturity = PackedInt32Array([1000, 2000, 3000])
	gopher.lifespan = 0
	gopher.set_age(5001)
	gopher.satiety = 10.0
	gopher.position = at
	_game.simulation.colony.add(gopher)
	return gopher


func _icon_of(gopher: Gopher) -> int:
	var balloon := _diorama.figurine_of(gopher.id).find_child("Balloon", true, false)
	return SpeechBalloon.Icon.NONE if balloon == null else (balloon as SpeechBalloon).icon


func _find(node_name: String) -> Node:
	return _game.get_node("Hud").find_child(node_name, true, false)


# SOC-05, ART-11
func test_the_balloon_shows_the_talk_and_then_the_result() -> void:
	var simulation := _game.simulation
	_diorama.sync(simulation)
	assert_int(_icon_of(_a)).is_equal(SpeechBalloon.Icon.NONE)
	simulation.colony.social.start_conversation(_a, _b)
	simulation.advance()
	_diorama.sync(simulation)
	assert_int(_icon_of(_a)).is_equal(SpeechBalloon.Icon.TALKING)
	assert_int(_icon_of(_b)).is_equal(SpeechBalloon.Icon.TALKING)
	simulation.advance(Social.CONVERSATION_TICKS)
	_diorama.sync(simulation)
	for gopher: Gopher in [_a, _b]:
		var expected := (
			SpeechBalloon.Icon.HEART if gopher.last_chat_liked else SpeechBalloon.Icon.BOLT
		)
		assert_int(_icon_of(gopher)).is_equal(expected)
	simulation.advance(SpeechBalloon.RESULT_TICKS + 1)
	_diorama.sync(simulation)
	assert_int(_icon_of(_a)).is_equal(SpeechBalloon.Icon.NONE)


# ART-08
func test_the_exiled_goes_over_the_edge_and_down() -> void:
	_game.simulation.colony.put(_a, Vector2(50, 58))
	_a.exiled = true
	_a.think_in = 0
	_diorama.sync(_game.simulation)
	var figurine := _diorama.figurine_of(_a.id)
	for i in 400:
		_game.simulation.advance()
		if _a.left:
			break
	assert_bool(_a.left).is_true()
	_diorama.sync(_game.simulation)
	assert_object(_diorama.figurine_of(_a.id)).is_null()
	assert_int(_diorama.dying_count()).is_equal(1)
	_game.simulation.advance(GopherFigurine.LEAVE_TICKS - 20)
	_diorama.sync(_game.simulation)
	var body: Node3D = figurine.get_node("Model")
	assert_float(body.global_position.y).is_less(-1.0)
	assert_float(body.global_position.z).is_greater(World.DEPTH + 3.0)
	_game.simulation.advance(40)
	_diorama.sync(_game.simulation)
	assert_int(_diorama.dying_count()).is_equal(0)


# ART-11: se a Conversa nova é interrompida, o resultado da anterior não reaparece.
func test_an_interrupted_talk_does_not_show_the_old_result_again() -> void:
	var simulation := _game.simulation
	simulation.colony.social.start_conversation(_a, _b)
	simulation.advance(Social.CONVERSATION_TICKS + 1)
	_diorama.sync(simulation)
	assert_int(_icon_of(_a)).is_not_equal(SpeechBalloon.Icon.NONE)
	var other := _add(_a.position + Vector2(0, 5))
	simulation.colony.social.start_conversation(_a, other)
	_diorama.sync(simulation)
	assert_int(_icon_of(_a)).is_equal(SpeechBalloon.Icon.TALKING)
	simulation.colony.social.cancel_conversation(other)
	_diorama.sync(simulation)
	assert_int(_icon_of(_a)).is_equal(SpeechBalloon.Icon.NONE)


# ART-08: quem chega à borda de lado também passa da margem de 7 cm antes de descer.
func test_the_exiled_clears_the_base_even_at_an_angle() -> void:
	_game.simulation.colony.put(_a, Vector2(50, 58))
	_a.direction = 26.0
	_diorama.sync(_game.simulation)
	var figurine := _diorama.figurine_of(_a.id)
	_a.left = true
	_diorama.sync(_game.simulation)
	var body: Node3D = figurine.get_node("Model")
	for i in GopherFigurine.LEAVE_TICKS - 1:
		_game.simulation.advance()
		_diorama.sync(_game.simulation)
		if body.global_position.y < -0.5:
			break
	assert_float(body.global_position.y).is_less(-0.5)
	assert_float(body.global_position.z).is_greater(World.DEPTH + 7.0)


# UI-08
func test_panel_shows_loneliness_and_bonds() -> void:
	_a.loneliness = 4.0
	_game.select_by_index(0)
	_game._process(0.0)
	assert_float((_find("Loneliness") as ProgressBar).value).is_equal_approx(4.0, 0.05)
	assert_float((_find("Loneliness") as ProgressBar).max_value).is_equal(10.0)
	assert_bool(_find("Bonds").visible).is_false()
	var enemy := _add(Vector2(80, 30))
	_a.change_affinity(_b.id, 80.0)
	_a.change_affinity(enemy.id, -80.0)
	_game._process(0.0)
	var bonds: RichTextLabel = _find("Bonds")
	assert_bool(bonds.visible).is_true()
	assert_str(bonds.get_parsed_text()).contains("Ama: %s" % _b.gopher_name)
	assert_str(bonds.get_parsed_text()).contains("Odeia: %s" % enemy.gopher_name)
	assert_str(bonds.text).contains("[url=%d]" % _b.id)


# SOC-09: criança não sente Solidão.
func test_panel_hides_loneliness_from_children() -> void:
	_a.set_age(1200)
	_game.select_by_index(0)
	_game._process(0.0)
	assert_bool(_find("Loneliness").is_visible_in_tree()).is_false()


# UI-07
func test_panel_tells_how_the_gopher_left(
	how: String,
	expected: String,
	_test_parameters := [["exile", "Expulso aos"], ["lonely", "Morreu de solidão aos"]]
) -> void:
	_game.select_by_index(0)
	if how == "exile":
		for i in 4:
			_add(Vector2(8 + i * 10, 8)).change_affinity(_a.id, -90.0)
		_game.simulation.colony.put(_a, Vector2(50, 57))
		_game.simulation.advance(Social.EXILE_CHECK_TICKS + 500)
	else:
		_a.loneliness = 9.9999
		_game.simulation.advance(3)
	_game._process(0.0)
	assert_bool(_find("Departure").visible).is_true()
	assert_str(_find("Departure").text).starts_with(expected)
