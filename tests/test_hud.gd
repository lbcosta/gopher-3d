extends GdUnitTestSuite

const MAIN := preload("res://scenes/main.tscn")

var _game: Game
var _hud: Hud


func before_test() -> void:
	_game = auto_free(MAIN.instantiate())
	_game.rng_seed = 1
	_game.initial_gophers = 12
	add_child(_game)
	_game.set_physics_process(false)
	_hud = _game.get_node("Hud")


func _find(node_name: String) -> Node:
	return _hud.find_child(node_name, true, false)


# UI-11, UI-12
func test_status_shows_time_speed_and_population() -> void:
	_game.simulation.advance(3900)
	_game.set_speed(2)
	_hud.sync(_game)
	assert_str(_find("Clock").text).is_equal("1:05 · 2x")
	assert_str(_find("Population").text).is_equal("%d Gophers" % _game.simulation.population())
	_game.toggle_pause()
	_hud.sync(_game)
	assert_str(_find("Clock").text).is_equal("1:05 · pausa")


# UI-08
func test_panel_appears_only_with_a_selection() -> void:
	var panel: Control = _hud.get_node("ProfilePanel")
	_hud.sync(_game)
	assert_bool(panel.visible).is_false()
	var gopher := _game.simulation.colony.members[0]
	gopher.coat = Gopher.Coat.CHERRY
	gopher.speed = Gopher.Speed.FAST
	gopher.metabolism = Gopher.Metabolism.SLOW
	gopher.lifespan_level = Gopher.Lifespan.LONG
	gopher.generosity = Gopher.Generosity.HIGH
	gopher.neediness = Gopher.Neediness.LOW
	gopher.lifespan = 0
	gopher.maturity = PackedInt32Array([600, 1500, 2700])
	gopher.set_age(12000)
	gopher.satiety = 4.5
	_game.select_by_index(0)
	_hud.sync(_game)
	assert_bool(panel.visible).is_true()
	assert_str(_find("GopherName").text).is_equal(gopher.gopher_name)
	assert_str(_find("Summary").text).is_equal("Geração 0 · adulto · 3:20")
	(
		assert_str(_find("Traits").text)
		. is_equal(
			(
				"\n"
				. join(
					[
						"Cor: Cereja",
						"Velocidade: rápido",
						"Metabolismo: lento",
						"Longevidade: longa",
						"Generosidade: alta",
						"Carência: baixa",
					]
				)
			)
		)
	)
	assert_float((_find("Satiety") as ProgressBar).value).is_equal_approx(4.5, 0.05)
	assert_float((_find("Satiety") as ProgressBar).max_value).is_equal(10.0)
	assert_bool(_find("Departure").visible).is_false()
	_game.selection.click(null)
	_hud.sync(_game)
	assert_bool(panel.visible).is_false()


# UI-07, UI-09
func test_panel_keeps_who_died_with_the_cause_and_the_age() -> void:
	var gopher := _game.simulation.colony.members[0]
	gopher.maturity = PackedInt32Array([600, 1500, 2700])
	gopher.set_age(14999)
	gopher.satiety = 0.0001
	_game.select_by_index(0)
	_game.simulation.advance()
	_hud.sync(_game)
	assert_bool(_hud.get_node("ProfilePanel").visible).is_true()
	assert_bool(_find("Departure").visible).is_true()
	assert_str(_find("Departure").text).is_equal("Morreu de fome aos 4:10")
	var timeline: RichTextLabel = _find("TimelineLines")
	assert_str(timeline.get_parsed_text()).contains("0:00 %s morreu de fome" % gopher.gopher_name)


# UI-10
func test_log_shows_the_last_events_with_the_newest_below() -> void:
	for gopher in _game.simulation.colony.members:
		gopher.satiety = 3.0
	_game.simulation.advance(2)
	_hud.sync(_game)
	var lines: RichTextLabel = _find("Lines")
	var shown := lines.get_parsed_text().strip_edges().split("\n")
	assert_int(shown.size()).is_equal(View.LOG_LINES)
	var events := _game.simulation.log_events
	assert_str(shown[-1]).contains(events[-1].subject_name)
	assert_str(shown[0]).contains(events[-View.LOG_LINES].subject_name)


# UI-08, UI-10
func test_clicking_a_name_selects_who_is_still_in_the_colony() -> void:
	var gopher := _game.simulation.colony.members[4]
	_hud.name_clicked.emit(gopher.id)
	assert_object(_game.selection.selected).is_same(gopher)
	_hud.name_clicked.emit(99999)
	assert_object(_game.selection.selected).is_same(gopher)


# Espaço é pausa (UI-12): um controle com foco o engoliria.
func test_no_control_takes_the_keyboard() -> void:
	for control: Control in _hud.find_children("*", "Control", true, false):
		(
			assert_int(control.focus_mode)
			. override_failure_message("%s pega o foco do teclado" % control.name)
			. is_equal(Control.FOCUS_NONE)
		)


# UI-07, GOP-30
func test_panel_says_when_the_cause_was_old_age() -> void:
	var gopher := _game.simulation.colony.members[0]
	gopher.maturity = PackedInt32Array([600, 1500, 2700])
	gopher.lifespan = 15000
	gopher.set_age(14999)
	_game.select_by_index(0)
	_game.simulation.advance()
	_hud.sync(_game)
	assert_str(_find("Departure").text).is_equal("Morreu de velhice aos 4:10")


# UI-08, CMP-09, CMP-10
func test_panel_shows_the_mood_and_the_intent() -> void:
	var gopher := _game.simulation.colony.members[0]
	gopher.satiety = 1.0
	_game.select_by_index(0)
	_hud.sync(_game)
	assert_str(_find("Mood").text).is_equal("Humor: faminto")
	assert_str(_find("Intent").text).is_equal("Quer: vagar")
	gopher.alive = false
	_hud.sync(_game)
	assert_bool(_find("Mood").visible).is_false()
	assert_bool(_find("Intent").visible).is_false()


# UI-08: uma Linha do tempo maior que o Painel rola, e mostra a barra.
func test_a_long_timeline_scrolls() -> void:
	var gopher := _game.simulation.colony.members[0]
	for i in 60:
		gopher.timeline.append(
			Event.new(Event.Type.HUNGRY, i * 60, gopher.id, gopher.gopher_name, 0)
		)
	_game.select_by_index(0)
	var lines: RichTextLabel = _find("TimelineLines")
	for round in 3:
		_hud.sync(_game)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_bool(lines.get_v_scroll_bar().visible).is_true()
		assert_float(float(lines.get_content_height())).is_greater(lines.size.y)
		gopher.timeline.append(
			Event.new(Event.Type.HUNGRY, 4000 + round, gopher.id, gopher.gopher_name, 0)
		)
