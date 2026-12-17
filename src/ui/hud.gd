class_name Hud
extends CanvasLayer
# UI-07..UI-12: coordena barra de status, Log e Painel sobre a Maquete.

signal name_clicked(gopher_id: int)

@onready var _status_bar: StatusBar = $StatusBar
@onready var _event_log: EventLog = $EventLog
@onready var _profile_panel: ProfilePanel = $ProfilePanel


func _ready() -> void:
	_event_log.name_clicked.connect(_on_name_clicked)
	_profile_panel.name_clicked.connect(_on_name_clicked)


func sync(game: Game) -> void:
	if game == null or game.simulation == null:
		return
	_status_bar.sync(game.simulation.tick, game.time_scale, game.simulation.population())
	_event_log.sync(game.simulation.log_events)
	var selected := game.selection.selected
	var mood := (
		game.simulation.colony.mind.mood_of(selected)
		if selected != null and selected.is_present()
		else Mind.Mood.NEUTRAL
	)
	_profile_panel.sync(selected, mood, game.simulation.colony)


func _on_name_clicked(gopher_id: int) -> void:
	name_clicked.emit(gopher_id)
