class_name EventLog
extends PanelContainer
# UI-10: exibe os últimos View.LOG_LINES Eventos da Colônia no canto inferior esquerdo.

signal name_clicked(gopher_id: int)

var _synced: bool = false
var _last_count: int = -1
var _last_event: Event = null

@onready var _lines: RichTextLabel = $Content/Lines


func _ready() -> void:
	_lines.get_v_scroll_bar().focus_mode = Control.FOCUS_NONE
	_lines.meta_clicked.connect(_on_meta_clicked)


func sync(events: Array[Event]) -> void:
	var count := events.size()
	var last_event: Event = events[count - 1] if count > 0 else null
	if _synced and count == _last_count and last_event == _last_event:
		return
	_synced = true
	_last_count = count
	_last_event = last_event
	var start := maxi(0, count - View.LOG_LINES)
	var formatted := PackedStringArray()
	for i in range(start, count):
		formatted.append(Texts.event_bbcode(events[i]))
	_lines.text = "\n".join(formatted)


func _on_meta_clicked(meta: Variant) -> void:
	name_clicked.emit(int(meta))
