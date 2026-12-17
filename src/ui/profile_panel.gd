class_name ProfilePanel
extends PanelContainer
# UI-07, UI-08, UI-09: ficha lateral do Gopher selecionado, com saída e Linha do tempo rolável.

signal name_clicked(gopher_id: int)

const _WINDOW_MARGIN := 16.0
const _CONTENT_FIT_PAD := 2.0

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

@onready var _content: VBoxContainer = $Content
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
	_lock_inner_width()
	var viewport := get_viewport()
	if viewport != null:
		viewport.size_changed.connect(_fit_height)
	visible = false


func sync(gopher: Gopher) -> void:
	if gopher == null:
		if visible:
			visible = false
		_last_gopher = null
		return

	var became_visible := not visible
	if became_visible:
		visible = true

	var selection_changed := gopher != _last_gopher
	var layout_changed := became_visible or selection_changed
	_last_gopher = gopher

	if selection_changed or gopher.gopher_name != _last_name:
		_last_name = gopher.gopher_name
		_gopher_name.text = gopher.gopher_name
		layout_changed = true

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
			layout_changed = true

	if selection_changed or gopher.coat != _last_coat or gopher.speed != _last_speed:
		_last_coat = gopher.coat
		_last_speed = gopher.speed
		var traits := Texts.traits_text(gopher)
		if traits != _traits.text:
			_traits.text = traits
			layout_changed = true

	var timeline_size := gopher.timeline.size()
	var last_event: Event = gopher.timeline[timeline_size - 1] if timeline_size > 0 else null
	var timeline_changed := (
		selection_changed
		or timeline_size != _last_timeline_size
		or last_event != _last_timeline_event
	)

	if selection_changed or gopher.alive != _last_alive or (not gopher.alive and timeline_changed):
		_last_alive = gopher.alive
		var show_departure := not gopher.alive
		if _departure.visible != show_departure:
			_departure.visible = show_departure
			layout_changed = true
		if show_departure:
			var departure := Texts.departure_text(gopher)
			if departure != _departure.text:
				_departure.text = departure
				layout_changed = true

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
			layout_changed = true

	if layout_changed:
		_fit_height()


# Fixa a largura interna dos textos com quebra para que a altura medida não infle no primeiro Frame.
func _lock_inner_width() -> void:
	var style := get_theme_stylebox("panel")
	var pad_x := style.get_minimum_size().x if style != null else 0.0
	var inner_w := maxf(1.0, custom_minimum_size.x - pad_x)
	for control: Control in [_gopher_name, _summary, _traits, _departure, _timeline_lines]:
		control.custom_minimum_size.x = inner_w


# Ajusta a altura do Painel ao conteúdo até o limite da janela menos margens, sem tremer.
func _fit_height() -> void:
	if not visible:
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var view_height := viewport.get_visible_rect().size.y
	if view_height <= 0.0:
		return
	var max_panel_h := maxf(0.0, view_height - _WINDOW_MARGIN * 2.0)

	_timeline_lines.custom_minimum_size.y = 0.0
	var base_h := _measure_base_height()
	var max_timeline_h := maxf(0.0, max_panel_h - base_h)

	var content_h := 0.0
	if not _timeline_lines.text.is_empty():
		content_h = float(_timeline_lines.get_content_height()) + _CONTENT_FIT_PAD
	var timeline_h := floorf(minf(content_h, max_timeline_h))
	_timeline_lines.custom_minimum_size.y = timeline_h

	var panel_h := ceilf(minf(base_h + timeline_h, max_panel_h))
	offset_top = _WINDOW_MARGIN
	offset_bottom = _WINDOW_MARGIN + panel_h
	size = Vector2(custom_minimum_size.x, panel_h)


func _measure_base_height() -> float:
	var style := get_theme_stylebox("panel")
	var total := style.get_minimum_size().y if style != null else 0.0
	var sep := float(_content.get_theme_constant("separation"))
	var visible_count := 0
	for child in _content.get_children():
		if not child is Control:
			continue
		var control := child as Control
		if not control.visible:
			continue
		if visible_count > 0:
			total += sep
		visible_count += 1
		if control == _timeline_lines:
			continue
		total += control.get_combined_minimum_size().y
	return total


func _on_meta_clicked(meta: Variant) -> void:
	name_clicked.emit(int(meta))
