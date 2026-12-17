class_name Texts
extends RefCounted
# UI-07..UI-12, CMP-09, CMP-10: formatação de textos da interface e tabelas indexadas por enum.

const STAGE_NAMES: Array[String] = [
	"bebê",
	"criança",
	"adolescente",
	"adulto",
	"idoso",
]

const SPEED_NAMES: Array[String] = [
	"lento",
	"normal",
	"rápido",
]

const METABOLISM_NAMES: Array[String] = [
	"lento",
	"normal",
	"acelerado",
]

const LIFESPAN_NAMES: Array[String] = [
	"curta",
	"média",
	"longa",
]

const LEVEL_NAMES: Array[String] = [
	"baixa",
	"média",
	"alta",
]

const MOOD_NAMES: Array[String] = [
	"exilado",
	"bravo",
	"faminto",
	"solitário",
	"apaixonado",
	"feliz",
	"sonolento",
	"neutro",
]

const INTENT_NAMES: Array[String] = [
	"sair",
	"comer",
	"conversar",
	"vagar",
]

const DEPARTURE_CAUSES := {
	Event.Type.STARVED: "Morreu de fome",
	Event.Type.OLD_AGE: "Morreu de velhice",
}


# UI-09, UI-11: tempo de jogo em minutos e segundos ("0:00", "1:05", "61:40").
static func clock(ticks: int) -> String:
	@warning_ignore("integer_division")
	var total_seconds := maxi(0, ticks) / Simulation.TICKS_PER_SECOND
	@warning_ignore("integer_division")
	var minutes := total_seconds / 60
	var seconds := total_seconds % 60
	return "%d:%02d" % [minutes, seconds]


# UI-12: rótulo da Velocidade de jogo exibida ao lado do tempo.
static func speed_label(time_scale: int) -> String:
	if time_scale <= 0:
		return "pausa"
	return "%dx" % time_scale


# UI-11: contagem de população viva no singular ou plural.
static func population_label(count: int) -> String:
	if count == 1:
		return "1 Gopher"
	return "%d Gophers" % count


# UI-08: linha de resumo de Geração, Fase da vida e Idade do Gopher.
static func summary_text(gopher: Gopher) -> String:
	return (
		"Geração %d · %s · %s" % [gopher.generation, STAGE_NAMES[gopher.stage], clock(gopher.age)]
	)


# UI-08: lista de Cor e todos os Traços do Gopher, um por linha.
static func traits_text(gopher: Gopher) -> String:
	return (
		"\n"
		. join(
			[
				"Cor: %s" % Palette.COAT_NAMES[gopher.coat],
				"Velocidade: %s" % SPEED_NAMES[gopher.speed],
				"Metabolismo: %s" % METABOLISM_NAMES[gopher.metabolism],
				"Longevidade: %s" % LIFESPAN_NAMES[gopher.lifespan_level],
				"Generosidade: %s" % LEVEL_NAMES[gopher.generosity],
				"Carência: %s" % LEVEL_NAMES[gopher.neediness],
			]
		)
	)


# UI-08, CMP-10: rótulo do Humor atual do Gopher.
static func mood_text(mood: int) -> String:
	return "Humor: %s" % MOOD_NAMES[mood]


# UI-08: rótulo da Intenção atual do Gopher.
static func intent_text(intent: int) -> String:
	return "Quer: %s" % INTENT_NAMES[intent]


# UI-07: causa e Idade da saída de um Gopher que deixou a Colônia.
static func departure_text(gopher: Gopher) -> String:
	var cause := "Saiu da Colônia"
	for i in range(gopher.timeline.size() - 1, -1, -1):
		var event_type := gopher.timeline[i].type
		if DEPARTURE_CAUSES.has(event_type):
			cause = DEPARTURE_CAUSES[event_type]
			break
	return "%s aos %s" % [cause, clock(gopher.age)]


# UI-09, UI-10: linha de Evento em BBCode com tempo, nome clicável e cor da Gravidade.
static func event_bbcode(event: Event) -> String:
	var message := event.message()
	if not event.subject_name.is_empty():
		var name_pos := message.find(event.subject_name)
		if name_pos >= 0:
			var link := "[url=%d]%s[/url]" % [event.subject_id, event.subject_name]
			message = (
				message.substr(0, name_pos)
				+ link
				+ message.substr(name_pos + event.subject_name.length())
			)
	var color := UiColors.SEVERITY[event.severity()].to_html(false)
	return "[color=#%s]%s %s[/color]" % [color, clock(event.tick), message]
