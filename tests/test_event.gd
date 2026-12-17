extends GdUnitTestSuite


func _event(type: int, detail: int = 0) -> Event:
	var event := Event.new()
	event.type = type
	event.subject_name = "Ana"
	event.detail = detail
	return event


# GOP-33
func test_each_event_has_its_severity() -> void:
	assert_int(_event(Event.Type.STAGE_CHANGED).severity()).is_equal(Event.Severity.INFO)
	assert_int(_event(Event.Type.HUNGRY).severity()).is_equal(Event.Severity.WARNING)
	assert_int(_event(Event.Type.STARVED).severity()).is_equal(Event.Severity.LOSS)


# GOP-32
func test_messages_name_the_gopher() -> void:
	assert_str(_event(Event.Type.STAGE_CHANGED, Gopher.Stage.CHILD).message()).is_equal(
		"Ana virou criança"
	)
	assert_str(_event(Event.Type.STAGE_CHANGED, Gopher.Stage.TEEN).message()).is_equal(
		"Ana virou adolescente"
	)
	assert_str(_event(Event.Type.STAGE_CHANGED, Gopher.Stage.ADULT).message()).is_equal(
		"Ana virou adulto"
	)
	assert_str(_event(Event.Type.HUNGRY).message()).is_equal("Ana está com Fome")
	assert_str(_event(Event.Type.STARVED).message()).is_equal("Ana morreu de fome")
