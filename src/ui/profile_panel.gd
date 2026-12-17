class_name ProfilePanel
extends PanelContainer
# UI-07..UI-09, CMP-10: ficha lateral do Gopher selecionado, com Humor, Intenção e Linha do tempo.

signal name_clicked(gopher_id: int)

const _WINDOW_MARGIN := 16.0
const _CONTENT_FIT_PAD := 2.0
const _MIN_TIMELINE_LINES := 3

var _inner_width: float = 1.0
var _last_gopher: Gopher = null
var _last_name: String = ""
var _last_generation: int = -1
var _last_stage: int = -1
var _last_age_second: int = -1
var _last_coat: int = -1
var _last_speed: int = -1
var _last_metabolism: int = -1
var _last_lifespan_level: int = -1
var _last_generosity: int = -1
var _last_neediness: int = -1
var _last_mood: int = -1
var _last_intent: int = -1
var _last_present: bool = true
var _last_timeline_size: int = -1
var _last_timeline_event: Event = null

@onready var _content: VBoxContainer = $Content
@onready var _gopher_name: Label = $Content/GopherName
@onready var _summary: Label = $Content/Summary
@onready var _traits: Label = $Content/Traits
@onready var _departure: Label = $Content/Departure
@onready var _mood: Label = $Content/Mood
@onready var _satiety: ProgressBar = $Content/SatietyBox/Satiety
@onready var _loneliness_box: VBoxContainer = $Content/LonelinessBox
@onready var _loneliness: ProgressBar = $Content/LonelinessBox/Loneliness
@onready var _intent: Label = $Content/Intent
@onready var _bonds: RichTextLabel = $Content/Bonds
@onready var _timeline_lines: RichTextLabel = $Content/TimelineLines


func _ready() -> void:
	_satiety.min_value = 0.0
	_satiety.max_value = Gopher.MAX_SATIETY
	_loneliness.min_value = 0.0
	_loneliness.max_value = Gopher.MAX_LONELINESS
	_bonds.get_v_scroll_bar().focus_mode = Control.FOCUS_NONE
	_bonds.meta_clicked.connect(_on_meta_clicked)
	_timeline_lines.get_v_scroll_bar().focus_mode = Control.FOCUS_NONE
	_timeline_lines.meta_clicked.connect(_on_meta_clicked)
	_lock_inner_width()
	var viewport := get_viewport()
	if viewport != null:
		viewport.size_changed.connect(_fit_height)
	visible = false


func sync(gopher: Gopher, mood: int = Mind.Mood.NEUTRAL, colony: Colony = null) -> void:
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

	if _sync_identity(gopher, selection_changed):
		layout_changed = true
	if _sync_traits(gopher, selection_changed):
		layout_changed = true

	var timeline_size := gopher.timeline.size()
	var last_event: Event = gopher.timeline[timeline_size - 1] if timeline_size > 0 else null
	var timeline_changed := (
		selection_changed
		or timeline_size != _last_timeline_size
		or last_event != _last_timeline_event
	)

	if _sync_live_state(gopher, mood, selection_changed, timeline_changed):
		layout_changed = true

	if selection_changed or not is_equal_approx(_satiety.value, gopher.satiety):
		_satiety.value = gopher.satiety

	var show_loneliness := gopher.can_speak()
	if _loneliness_box.visible != show_loneliness:
		_loneliness_box.visible = show_loneliness
		layout_changed = true
	if (
		show_loneliness
		and (selection_changed or not is_equal_approx(_loneliness.value, gopher.loneliness))
	):
		_loneliness.value = gopher.loneliness

	if _sync_bonds(gopher, colony):
		layout_changed = true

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


func _sync_identity(gopher: Gopher, selection_changed: bool) -> bool:
	var changed := false
	if selection_changed or gopher.gopher_name != _last_name:
		_last_name = gopher.gopher_name
		_gopher_name.text = gopher.gopher_name
		changed = true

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
			changed = true
	return changed


func _sync_traits(gopher: Gopher, selection_changed: bool) -> bool:
	if not (
		selection_changed
		or gopher.coat != _last_coat
		or gopher.speed != _last_speed
		or gopher.metabolism != _last_metabolism
		or gopher.lifespan_level != _last_lifespan_level
		or gopher.generosity != _last_generosity
		or gopher.neediness != _last_neediness
	):
		return false
	_last_coat = gopher.coat
	_last_speed = gopher.speed
	_last_metabolism = gopher.metabolism
	_last_lifespan_level = gopher.lifespan_level
	_last_generosity = gopher.generosity
	_last_neediness = gopher.neediness
	var traits := Texts.traits_text(gopher)
	if traits == _traits.text:
		return false
	_traits.text = traits
	return true


func _sync_live_state(
	gopher: Gopher, mood: int, selection_changed: bool, timeline_changed: bool
) -> bool:
	var changed := false
	var present := gopher.is_present()
	var present_changed := selection_changed or present != _last_present
	if present_changed or (not present and timeline_changed):
		_last_present = present
		var show_departure := not present
		if _departure.visible != show_departure:
			_departure.visible = show_departure
			changed = true
		if show_departure:
			var departure := Texts.departure_text(gopher)
			if departure != _departure.text:
				_departure.text = departure
				changed = true

	# Quem deixou a Colônia não tem Humor nem Intenção atual (UI-07, UI-08).
	if _mood.visible != present:
		_mood.visible = present
		changed = true
	if _intent.visible != present:
		_intent.visible = present
		changed = true

	if present:
		if present_changed or mood != _last_mood:
			_last_mood = mood
			var mood_label := Texts.mood_text(mood)
			if mood_label != _mood.text:
				_mood.text = mood_label
				changed = true
		if present_changed or gopher.intent != _last_intent:
			_last_intent = gopher.intent
			var intent_label := Texts.intent_text(gopher.intent)
			if intent_label != _intent.text:
				_intent.text = intent_label
				changed = true
	return changed


func _sync_bonds(gopher: Gopher, colony: Colony) -> bool:
	var bbcode := Texts.bonds_bbcode(gopher, colony)
	var show_bonds := not bbcode.is_empty()
	var changed := false
	if _bonds.visible != show_bonds:
		_bonds.visible = show_bonds
		changed = true
	if bbcode != _bonds.text:
		_bonds.text = bbcode
		changed = true
	return changed


# Fixa a largura interna dos textos com quebra para que a altura medida não infle no primeiro Frame.
func _lock_inner_width() -> void:
	var style := get_theme_stylebox("panel")
	var pad_x := style.get_minimum_size().x if style != null else 0.0
	_inner_width = maxf(1.0, custom_minimum_size.x - pad_x)
	for control: Control in [
		_gopher_name,
		_summary,
		_traits,
		_departure,
		_mood,
		_intent,
		_bonds,
		_timeline_lines,
	]:
		control.custom_minimum_size.x = _inner_width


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
	var min_timeline_h := _min_timeline_height()
	var max_timeline_h := maxf(min_timeline_h, max_panel_h - base_h)

	# Mede sempre na largura interna sem barra de rolagem para não quebrar uma linha a mais.
	_timeline_lines.scroll_active = false
	_timeline_lines.size = Vector2(_inner_width, max_timeline_h)
	var content_h := 0.0
	if not _timeline_lines.text.is_empty():
		content_h = float(_timeline_lines.get_content_height()) + _CONTENT_FIT_PAD
	_timeline_lines.scroll_active = content_h > max_timeline_h
	var timeline_h := floorf(minf(content_h, max_timeline_h))
	_timeline_lines.custom_minimum_size.y = timeline_h

	var panel_h := ceilf(minf(base_h + timeline_h, max_panel_h))
	offset_top = _WINDOW_MARGIN
	offset_bottom = _WINDOW_MARGIN + panel_h
	size = Vector2(custom_minimum_size.x, panel_h)


func _min_timeline_height() -> float:
	var font := _timeline_lines.get_theme_font("normal_font")
	var font_size := _timeline_lines.get_theme_font_size("normal_font_size")
	var line_sep := float(_timeline_lines.get_theme_constant("line_separation"))
	var line_h := font.get_height(font_size) if font != null else float(font_size)
	return ceilf(
		line_h * _MIN_TIMELINE_LINES + line_sep * (_MIN_TIMELINE_LINES - 1) + _CONTENT_FIT_PAD
	)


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
		if control == _bonds:
			_bonds.size = Vector2(_inner_width, 0.0)
			var bonds_h := ceilf(float(_bonds.get_content_height()) + _CONTENT_FIT_PAD)
			_bonds.custom_minimum_size.y = bonds_h
			total += bonds_h
			continue
		total += control.get_combined_minimum_size().y
	return total


func _on_meta_clicked(meta: Variant) -> void:
	name_clicked.emit(int(meta))
