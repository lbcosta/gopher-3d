class_name ProfilePanel
extends PanelContainer
# UI-07, UI-08, UI-09: ficha lateral do Gopher selecionado, com saída e Linha do tempo rolável.

signal name_clicked(gopher_id: int)

var _last_gopher: Gopher = null
var _last_name: String = ""
var _last_generation: int = -1
var _last_stage: int = -1
var _last_age_second: int = -1
var _last_coat: int = -1
var _last_speed: int = -1
var _last_alive: bool = true
var _last_timeline_size: int = -1
var _last_timeline_event: Event = null

@onready var _gopher_name: Label = $Content/GopherName
@onready var _summary: Label = $Content/Summary
@onready var _traits: Label = $Content/Traits
@onready var _departure: Label = $Content/Departure
@onready var _satiety: ProgressBar = $Content/Satiety
@onready var _timeline_lines: RichTextLabel = $Content/TimelineLines


func _ready() -> void:
	_satiety.min_value = 0.0
	_satiety.max_value = Gopher.MAX_SATIETY
	_timeline_lines.get_v_scroll_bar().focus_mode = Control.FOCUS_NONE
	_timeline_lines.meta_clicked.connect(_on_meta_clicked)
	visible = false


func sync(gopher: Gopher) -> void:
	if gopher == null:
		if visible:
			visible = false
		_last_gopher = null
		return

	if not visible:
		visible = true

	var selection_changed := gopher != _last_gopher
	_last_gopher = gopher

	if selection_changed or gopher.gopher_name != _last_name:
		_last_name = gopher.gopher_name
		_gopher_name.text = gopher.gopher_name

	@warning_ignore("integer_division")
	var age_second := maxi(0, gopher.age) / Simulation.TICKS_PER_SECOND
	if (
		selection_changed
		or gopher.generation != _last_generation
		or gopher.stage != _last_stage
		or age_second != _last_age_second
	):
		_last_generation = gopher.generation
		_last_stage = gopher.stage
		_last_age_second = age_second
		var summary := Texts.summary_text(gopher)
		if summary != _summary.text:
			_summary.text = summary

	if selection_changed or gopher.coat != _last_coat or gopher.speed != _last_speed:
		_last_coat = gopher.coat
		_last_speed = gopher.speed
		var traits := Texts.traits_text(gopher)
		if traits != _traits.text:
			_traits.text = traits

	var timeline_size := gopher.timeline.size()
	var last_event: Event = gopher.timeline[timeline_size - 1] if timeline_size > 0 else null
	var timeline_changed := (
		selection_changed
		or timeline_size != _last_timeline_size
		or last_event != _last_timeline_event
	)

	if selection_changed or gopher.alive != _last_alive or (not gopher.alive and timeline_changed):
		_last_alive = gopher.alive
		_departure.visible = not gopher.alive
		if not gopher.alive:
			var departure := Texts.departure_text(gopher)
			if departure != _departure.text:
				_departure.text = departure

	if selection_changed or not is_equal_approx(_satiety.value, gopher.satiety):
		_satiety.value = gopher.satiety

	if timeline_changed:
		_last_timeline_size = timeline_size
		_last_timeline_event = last_event
		var formatted := PackedStringArray()
		for event in gopher.timeline:
			formatted.append(Texts.event_bbcode(event))
		var joined := "\n".join(formatted)
		if joined != _timeline_lines.text:
			_timeline_lines.text = joined


func _on_meta_clicked(meta: Variant) -> void:
	name_clicked.emit(int(meta))
