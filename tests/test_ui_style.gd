extends GdUnitTestSuite

const MAIN := preload("res://scenes/main.tscn")
const FONT_PATH := "res://assets/fonts/Nunito.ttf"


func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func _contrast(a: Color, b: Color) -> float:
	var first := _luminance(a)
	var second := _luminance(b)
	return (maxf(first, second) + 0.05) / (minf(first, second) + 0.05)


func _base_font(font: Font) -> Font:
	while font is FontVariation:
		font = (font as FontVariation).base_font
	return font


# ART-12
func test_every_ink_is_readable_on_the_paper() -> void:
	var inks: Array[Color] = [UiColors.INK, UiColors.INK_SOFT]
	inks.append_array(UiColors.SEVERITY)
	for ink in inks:
		(
			assert_float(_contrast(UiColors.PAPER, ink))
			. override_failure_message("%s tem pouco contraste" % ink.to_html())
			. is_greater_equal(4.5)
		)


# GOP-33
func test_there_is_a_color_for_each_severity() -> void:
	assert_int(UiColors.SEVERITY.size()).is_equal(Event.Severity.size())


# ART-12: uma fonte só, embutida no jogo, em todos os textos.
func test_every_text_uses_the_embedded_font() -> void:
	var game: Game = auto_free(MAIN.instantiate())
	game.rng_seed = 1
	game.initial_gophers = 3
	add_child(game)
	game.set_physics_process(false)
	var hud: Node = game.get_node("Hud")
	var checked := 0
	for label: Label in hud.find_children("*", "Label", true, false):
		assert_str(_base_font(label.get_theme_font("font")).resource_path).is_equal(FONT_PATH)
		checked += 1
	for text: RichTextLabel in hud.find_children("*", "RichTextLabel", true, false):
		assert_str(_base_font(text.get_theme_font("normal_font")).resource_path).is_equal(FONT_PATH)
		checked += 1
	assert_int(checked).is_greater(4)
	assert_bool(FileAccess.file_exists("res://assets/fonts/OFL.txt")).is_true()


# UI-05, ART-11
func test_name_tag_shows_the_name_of_the_hovered_gopher() -> void:
	var game: Game = auto_free(MAIN.instantiate())
	game.rng_seed = 1
	game.initial_gophers = 3
	add_child(game)
	game.set_physics_process(false)
	var tag: NameTag = game.get_node("NameTag")
	var gopher := game.simulation.colony.members[0]
	tag.show_for(gopher)
	assert_str(tag.shown_text()).is_equal(gopher.gopher_name)
	tag.show_for(null)
	assert_str(tag.shown_text()).is_empty()


# UI-03: a roda sobre um cartão não aproxima a câmera.
func test_the_wheel_over_a_card_stays_in_it() -> void:
	var game: Game = auto_free(MAIN.instantiate())
	game.rng_seed = 1
	game.initial_gophers = 1
	add_child(game)
	game.set_physics_process(false)
	for card_name in ["StatusBar", "EventLog", "ProfilePanel"]:
		var card: Control = game.get_node("Hud").get_node(card_name)
		assert_bool(card.mouse_force_pass_scroll_events).is_false()
