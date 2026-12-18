extends GdUnitTestSuite


# UI-09
func test_clock_shows_minutes_and_seconds(
	ticks: int,
	expected: String,
	_test_parameters := [
		[0, "0:00"], [59, "0:00"], [60, "0:01"], [3900, "1:05"], [36000, "10:00"], [222000, "61:40"]
	]
) -> void:
	assert_str(Texts.clock(ticks)).is_equal(expected)


# UI-12
func test_speed_labels() -> void:
	assert_str(Texts.speed_label(0)).is_equal("pausa")
	assert_str(Texts.speed_label(1)).is_equal("1x")
	assert_str(Texts.speed_label(4)).is_equal("4x")


# UI-10
func test_event_line_has_time_link_and_severity_color() -> void:
	var colors := {}
	for type in [Event.Type.STAGE_CHANGED, Event.Type.HUNGRY, Event.Type.STARVED]:
		var event := Event.new()
		event.type = type
		event.tick = 3900
		event.subject_id = 12
		event.subject_name = "Ana II"
		event.detail = Gopher.Stage.TEEN
		var line := Texts.event_bbcode(event)
		assert_str(line).contains("1:05 ")
		assert_str(line).contains("[url=12]Ana II[/url]")
		assert_str(line).starts_with("[color=#")
		colors[line.substr(0, line.find("]"))] = true
	assert_int(colors.size()).is_equal(3)


func test_names_cover_every_level() -> void:
	assert_int(Texts.STAGE_NAMES.size()).is_equal(Gopher.Stage.size())
	assert_int(Texts.SPEED_NAMES.size()).is_equal(Gopher.Speed.size())


# GOP-32, UI-10
func test_event_links_each_overlapping_name_once() -> void:
	var event := Event.new(Event.Type.BIRTH, 3900, 1, "Ana")
	event.others = [{"id": 2, "name": "Ana II"}, {"id": 3, "name": "Caio"}]
	var color := UiColors.SEVERITY[Event.Severity.INFO].to_html(false)
	var message := "[url=1]Ana[/url] e [url=2]Ana II[/url] tiveram [url=3]Caio[/url]"
	(
		assert_str(Texts.event_bbcode(event))
		. override_failure_message("Links sobrepostos ou tempo e cor incorretos")
		. is_equal("[color=#%s]1:05 %s[/color]" % [color, message])
	)
