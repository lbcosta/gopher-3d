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


# GOP-32
func test_family_events_append_info_types_and_name_every_participant() -> void:
	var pairing := _event(Event.Type.COUPLE)
	(
		assert_array(pairing.others)
		. override_failure_message("Evento começa com participantes extras")
		. is_empty()
	)
	pairing.others = [{"id": 2, "name": "Beto"}]
	var birth := _event(Event.Type.BIRTH)
	birth.others = [{"id": 2, "name": "Beto"}, {"id": 3, "name": "Caio"}]
	assert_int(pairing.type).override_failure_message("ID de COUPLE incorreto").is_equal(6)
	assert_int(birth.type).override_failure_message("ID de BIRTH incorreto").is_equal(7)
	for event in [pairing, birth]:
		(
			assert_int(event.severity())
			. override_failure_message("Gravidade familiar incorreta")
			. is_equal(Event.Severity.INFO)
		)
	assert_str(pairing.message()).override_failure_message("Mensagem de Casal incorreta").is_equal(
		"Ana e Beto formaram um Casal"
	)
	(
		assert_str(birth.message())
		. override_failure_message("Mensagem de nascimento incorreta")
		. is_equal("Ana e Beto tiveram Caio")
	)
