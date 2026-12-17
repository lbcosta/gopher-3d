extends GdUnitTestSuite
# Configuração do projeto que o resto do jogo supõe.


# SIM-01
func test_physics_runs_at_sixty_ticks_per_second() -> void:
	(
		assert_int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second"))
		. override_failure_message("o Tick real precisa ser de 60 Hz")
		. is_equal(60)
	)


# UI-01
func test_window_opens_maximized_with_the_game_title() -> void:
	assert_str(ProjectSettings.get_setting("application/config/name")).is_equal("Gopher 3D")
	assert_int(ProjectSettings.get_setting("display/window/size/mode")).is_equal(
		DisplayServer.WINDOW_MODE_MAXIMIZED
	)
