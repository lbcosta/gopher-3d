class_name Event
extends RefCounted
# GOP-32, GOP-33: registro de acontecimentos da Colônia para o Log e Linhas do tempo.
# Guarda os IDs e nomes dos participantes, para não criar ciclos em RefCounted.

enum Type { STAGE_CHANGED, HUNGRY, STARVED, OLD_AGE, LONELINESS, EXILED, COUPLE, BIRTH }
enum Severity { INFO, WARNING, LOSS }

const _SEVERITY := {
	Type.STAGE_CHANGED: Severity.INFO,
	Type.HUNGRY: Severity.WARNING,
	Type.STARVED: Severity.LOSS,
	Type.OLD_AGE: Severity.LOSS,
	Type.LONELINESS: Severity.LOSS,
	Type.EXILED: Severity.LOSS,
	Type.COUPLE: Severity.INFO,
	Type.BIRTH: Severity.INFO,
}
const _STAGE_LABELS := {
	Gopher.Stage.BABY: "bebê",
	Gopher.Stage.CHILD: "criança",
	Gopher.Stage.TEEN: "adolescente",
	Gopher.Stage.ADULT: "adulto",
	Gopher.Stage.ELDER: "idoso",
}
const _MESSAGE_TEMPLATES := {
	Type.HUNGRY: "%s está com Fome",
	Type.STARVED: "%s morreu de fome",
	Type.OLD_AGE: "%s morreu de velhice",
	Type.LONELINESS: "%s morreu de solidão",
	Type.EXILED: "A Colônia expulsou %s",
}

var type: int = Type.STAGE_CHANGED
var tick: int = 0
var subject_id: int = 0
var subject_name: String = ""
var detail: int = 0
var others: Array[Dictionary] = []


func _init(
	event_type: int = Type.STAGE_CHANGED,
	event_tick: int = 0,
	id: int = 0,
	gopher_name: String = "",
	event_detail: int = 0
) -> void:
	type = event_type
	tick = event_tick
	subject_id = id
	subject_name = gopher_name
	detail = event_detail


func severity() -> int:
	return _SEVERITY.get(type, Severity.INFO)


func message(format_name: Callable = Callable()) -> String:
	var subject := _display_name(subject_id, subject_name, format_name)
	if type == Type.STAGE_CHANGED:
		return "%s virou %s" % [subject, _STAGE_LABELS.get(detail, "")]
	if type == Type.COUPLE or type == Type.BIRTH:
		var partner := _display_name(others[0]["id"], others[0]["name"], format_name)
		if type == Type.COUPLE:
			return "%s e %s formaram um Casal" % [subject, partner]
		var child := _display_name(others[1]["id"], others[1]["name"], format_name)
		return "%s e %s tiveram %s" % [subject, partner, child]
	var template: String = _MESSAGE_TEMPLATES.get(type, "")
	if template.is_empty():
		return ""
	return template % subject


static func _display_name(id: int, gopher_name: String, format_name: Callable) -> String:
	if format_name.is_valid() and not gopher_name.is_empty():
		return format_name.call(id, gopher_name)
	return gopher_name
