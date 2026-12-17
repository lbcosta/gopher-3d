extends GdUnitTestSuite

const MAIN := preload("res://scenes/main.tscn")


func _open(rng_seed: int, gophers: int) -> Game:
	var game: Game = auto_free(MAIN.instantiate())
	game.rng_seed = rng_seed
	game.initial_gophers = gophers
	add_child(game)
	# O teste avança à mão, para não depender do relógio.
	game.set_physics_process(false)
	return game


func test_main_scene_is_the_one_the_project_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_str(ResourceUID.ensure_path(path)).is_equal("res://scenes/main.tscn")


func test_game_builds_the_simulation_it_was_asked_for() -> void:
	var game := _open(9, 12)
	assert_int(game.simulation.population()).is_equal(12)
	assert_int(game.simulation.rng.seed).is_equal(9)


func test_game_without_a_seed_draws_one() -> void:
	assert_int(_open(0, 1).simulation.rng.seed).is_not_equal(_open(0, 1).simulation.rng.seed)


# SIM-01, SIM-03
func test_time_scale_is_the_number_of_ticks_per_real_tick(
	time_scale: int, _test_parameters := [[0], [1], [2], [4]]
) -> void:
	var game := _open(1, 1)
	game.time_scale = time_scale
	for i in 5:
		game._physics_process(1.0 / 60.0)
	assert_int(game.simulation.tick).is_equal(5 * time_scale)


func test_tick_samples_are_taken_only_while_measuring() -> void:
	var game := _open(1, 1)
	game._physics_process(1.0 / 60.0)
	assert_int(game.tick_samples.size()).is_equal(0)
	game.measuring = true
	game._physics_process(1.0 / 60.0)
	game._physics_process(1.0 / 60.0)
	assert_int(game.tick_samples.size()).is_equal(2)


# UI-02
func test_camera_looks_at_the_ground_point_from_the_asked_distance() -> void:
	var game := _open(1, 1)
	var camera: Camera3D = game.get_node("Camera")
	game.look_at_ground(Vector2(20, 40), 80.0)
	var focus := Vector3(20, 0, 40)
	assert_float(camera.global_position.distance_to(focus)).is_equal_approx(80.0, 0.01)
	var forward := -camera.global_transform.basis.z
	assert_vector(forward).is_equal_approx(
		(focus - camera.global_position).normalized(), Vector3.ONE * 0.001
	)
	assert_float(rad_to_deg(asin(-forward.y))).is_equal_approx(55.0, 0.01)
	assert_float(camera.global_position.z).is_greater(40.0)
	assert_float(camera.fov).is_equal_approx(30.0, 0.001)
