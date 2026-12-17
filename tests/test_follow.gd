extends GdUnitTestSuite

const MAIN := preload("res://scenes/main.tscn")

var _game: Game
var _camera: CameraRig


func before_test() -> void:
	_game = auto_free(MAIN.instantiate())
	_game.rng_seed = 1
	_game.initial_gophers = 5
	add_child(_game)
	_game.set_physics_process(false)
	_camera = _game.get_node("Camera")
	_camera.distance = 60.0


func _run_camera(frames: int, delta: float = 1.0 / 60.0) -> void:
	for i in frames:
		_camera._process(delta)


# UI-04
func test_camera_glides_to_the_selected_gopher() -> void:
	_camera.focus = Vector2(50, 30)
	_game.select_by_index(0)
	var target := _game.simulation.colony.members[0].position
	var before := _camera.focus.distance_to(target)
	_run_camera(1)
	var after_one := _camera.focus.distance_to(target)
	assert_float(after_one).is_less(before)
	# Suave: não salta para o alvo num Frame.
	assert_float(after_one).is_greater(before * 0.5)
	_run_camera(300)
	assert_vector(_camera.focus).is_equal_approx(target, Vector2(0.1, 0.1))


# UI-04: o ritmo não depende do FPS.
func test_gliding_is_the_same_at_any_frame_rate() -> void:
	_game.select_by_index(0)
	_camera.focus = Vector2(50, 30)
	_run_camera(30, 1.0 / 60.0)
	var fast := _camera.focus
	_camera.focus = Vector2(50, 30)
	_run_camera(15, 1.0 / 30.0)
	assert_vector(_camera.focus).is_equal_approx(fast, Vector2(0.1, 0.1))


# UI-04
func test_dragging_stops_following_until_the_next_selection() -> void:
	_game.select_by_index(0)
	assert_object(_camera.following).is_same(_game.simulation.colony.members[0])
	_camera.zoom(1)
	assert_object(_camera.following).is_not_null()
	_camera.pan_pixels(Vector2(5, 0))
	assert_object(_camera.following).is_null()
	assert_object(_game.selection.selected).is_not_null()
	_game.select_by_index(1)
	assert_object(_camera.following).is_same(_game.simulation.colony.members[1])


# UI-06
func test_ring_shows_only_while_the_selected_gopher_lives() -> void:
	var ring: SelectionRing = _game.get_node("SelectionRing")
	_game._process(0.016)
	assert_bool(ring.visible).is_false()
	_game.select_by_index(2)
	_game._process(0.016)
	var gopher := _game.selection.selected
	assert_bool(ring.visible).is_true()
	assert_float(ring.global_position.x).is_equal_approx(gopher.position.x, 0.01)
	assert_float(ring.global_position.z).is_equal_approx(gopher.position.y, 0.01)
	gopher.satiety = 0.0001
	_game.simulation.advance()
	_game._process(0.016)
	assert_bool(ring.visible).is_false()
	# UI-07
	assert_object(_game.selection.selected).is_same(gopher)


# UI-05
func test_name_tag_shows_the_name_above_the_figurine() -> void:
	var tag: NameTag = _game.get_node("NameTag")
	var gopher := _game.simulation.colony.members[0]
	tag.show_for(gopher)
	assert_bool(tag.visible).is_true()
	assert_float(tag.global_position.y).is_greater(gopher.hit_radius * 2.0)
	assert_str(tag.shown_text()).is_equal(gopher.gopher_name)
	tag.show_for(null)
	assert_bool(tag.visible).is_false()


func test_selecting_an_index_that_does_not_exist_does_nothing() -> void:
	_game.select_by_index(99)
	assert_object(_game.selection.selected).is_null()


# ART-04: com um Gopher selecionado, ele fica na faixa nítida, mesmo fora do centro da vista.
func test_selected_gopher_stays_in_focus_after_the_camera_moves_away() -> void:
	var camera: CameraRig = _game.get_node("Camera")
	var gopher := _game.simulation.colony.members[0]
	gopher.position = Vector2(50, 8)
	_game.select_by_index(0)
	camera.following = null
	camera.distance = 60.0
	camera.focus = Vector2(50, 45)
	_game._process(0.016)
	var lens := camera.attributes as CameraAttributesPractical
	var spot := Vector3(gopher.position.x, 0.0, gopher.position.y)
	var depth := (spot - camera.global_position).dot(-camera.global_basis.z)
	assert_float(depth).is_between(lens.dof_blur_near_distance, lens.dof_blur_far_distance)
