extends GdUnitTestSuite

const MAIN := preload("res://scenes/main.tscn")

var _game: Game


func before_test() -> void:
	_game = auto_free(MAIN.instantiate())
	_game.rng_seed = 1
	_game.initial_gophers = 3
	add_child(_game)
	_game.set_physics_process(false)


func _press(key: Key, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	_game._unhandled_input(event)


# UI-12, SIM-03
func test_number_keys_choose_the_speed() -> void:
	_press(KEY_2)
	assert_int(_game.time_scale).is_equal(2)
	_press(KEY_3)
	assert_int(_game.time_scale).is_equal(4)
	_press(KEY_1)
	assert_int(_game.time_scale).is_equal(1)
	_press(KEY_KP_3)
	assert_int(_game.time_scale).is_equal(4)


# UI-12
func test_space_pauses_and_resumes_at_the_last_speed() -> void:
	_press(KEY_3)
	_press(KEY_SPACE)
	assert_int(_game.time_scale).is_equal(0)
	_press(KEY_SPACE)
	assert_int(_game.time_scale).is_equal(4)
	_press(KEY_SPACE)
	_press(KEY_2)
	assert_int(_game.time_scale).is_equal(2)


func test_a_held_key_does_not_repeat() -> void:
	_press(KEY_SPACE)
	_press(KEY_SPACE, true)
	assert_int(_game.time_scale).is_equal(0)


# UI-01
func test_escape_does_nothing() -> void:
	_press(KEY_ESCAPE)
	assert_int(_game.time_scale).is_equal(1)
	assert_bool(_game.is_inside_tree()).is_true()


# SIM-04
func test_window_size_does_not_touch_the_simulation() -> void:
	var before := _game.simulation.colony.members[0].position
	get_window().size = Vector2i(640, 480)
	assert_vector(_game.simulation.colony.members[0].position).is_equal(before)
	assert_int(_game.simulation.tick).is_equal(0)
