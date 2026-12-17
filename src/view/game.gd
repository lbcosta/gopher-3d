class_name Game
extends Node3D

# SIM-03, UI-01, UI-12: velocidades permitidas e atalhos de teclado.
const _SPEED_MULTIPLIERS := [1, 2, 4]
const _SPEED_KEYS := {
	KEY_1: 1,
	KEY_KP_1: 1,
	KEY_2: 2,
	KEY_KP_2: 2,
	KEY_3: 4,
	KEY_KP_3: 4,
}

var rng_seed: int = 0
var initial_gophers: int = Simulation.INITIAL_GOPHERS
var time_scale: int = 1
var simulation: Simulation
var selection: Selection = Selection.new()
var lens: Lens = Lens.new()
var tick_samples: PackedFloat64Array = PackedFloat64Array()
var measuring: bool = false

var _last_speed: int = 1
var _window_mode_before_fullscreen: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_MAXIMIZED
var _mouse_inside: bool = true

@onready var _camera: CameraRig = $Camera
@onready var _sun: DirectionalLight3D = $Sun
@onready var _diorama: Diorama = $Diorama
@onready var _selection_ring: SelectionRing = $SelectionRing
@onready var _name_tag: NameTag = $NameTag
@onready var _hud: Hud = $Hud


func _ready() -> void:
	var actual_seed := rng_seed if rng_seed != 0 else _draw_seed()
	simulation = Simulation.new(actual_seed, initial_gophers)
	selection.changed.connect(_on_selection_changed)
	_hud.name_clicked.connect(_on_hud_name_clicked)
	lens.update(_camera, _sun, selection.selected)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_mouse_inside = false
	elif what == NOTIFICATION_WM_MOUSE_ENTER:
		_mouse_inside = true


# SIM-01, SIM-03: todo estado muda em Ticks fixos; time_scale define quantos Ticks por Tick real.
func _physics_process(_delta: float) -> void:
	if simulation == null or time_scale <= 0:
		return
	if measuring:
		var start_usec := Time.get_ticks_usec()
		simulation.advance(time_scale)
		var elapsed_ms := float(Time.get_ticks_usec() - start_usec) / 1000.0
		var per_tick_ms := elapsed_ms / float(time_scale)
		for _i in time_scale:
			tick_samples.append(per_tick_ms)
	else:
		simulation.advance(time_scale)


# SIM-01, UI-05, UI-06: o Frame só lê o estado atual da Simulação e atualiza Maquete, Hover e Anel.
func _process(_delta: float) -> void:
	if simulation == null:
		return
	_diorama.sync(simulation)
	lens.update(_camera, _sun, selection.selected)
	_update_hover()
	_name_tag.show_for(selection.hovered)
	_selection_ring.show_for(selection.selected)
	_hud.sync(self)


# UI-01, UI-06, UI-12: clique esquerdo seleciona; teclas mudam Velocidade de jogo e tela cheia.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_inside = true
		return
	if event is InputEventMouseButton:
		var button_event := event as InputEventMouseButton
		if button_event.button_index == MOUSE_BUTTON_LEFT and button_event.pressed:
			if simulation != null:
				var picked := Selection.pick(simulation.colony, _camera, button_event.position)
				selection.click(picked)
				_mark_input_handled()
		return
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var key := key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
	if key == KEY_SPACE:
		toggle_pause()
		_mark_input_handled()
	elif _SPEED_KEYS.has(key):
		set_speed(_SPEED_KEYS[key])
		_mark_input_handled()
	elif key == KEY_F11:
		_toggle_fullscreen()
		_mark_input_handled()


# UI-02: repassa o enquadramento manual para o CameraRig.
func look_at_ground(focus: Vector2, distance: float) -> void:
	_camera.focus = focus
	_camera.distance = distance


# UI-04, UI-06: seleciona o Gopher na posição dada da Colônia, se existir.
func select_by_index(index: int) -> void:
	if simulation == null or index < 0 or index >= simulation.colony.members.size():
		return
	var gopher := simulation.colony.members[index]
	selection.select(gopher)
	_camera.following = gopher


# SIM-03, UI-12: pausa ou retoma na última Velocidade de jogo usada.
func toggle_pause() -> void:
	if time_scale > 0:
		_last_speed = time_scale
		time_scale = 0
	else:
		time_scale = _last_speed


# SIM-03, UI-12: escolhe 1x, 2x ou 4x; se estava pausado, retoma nela.
func set_speed(multiplier: int) -> void:
	if multiplier not in _SPEED_MULTIPLIERS:
		return
	_last_speed = multiplier
	time_scale = multiplier


func _on_selection_changed(gopher: Gopher) -> void:
	_camera.following = gopher


# UI-04, UI-08, UI-10: clicar num nome seleciona quem ainda está na Colônia e retoma o seguir.
func _on_hud_name_clicked(gopher_id: int) -> void:
	if simulation == null:
		return
	var gopher := simulation.colony.by_id(gopher_id)
	if gopher == null:
		return
	selection.select(gopher)
	_camera.following = gopher


func _update_hover() -> void:
	var viewport := get_viewport()
	if viewport == null or not _mouse_inside or viewport.gui_get_hovered_control() != null:
		selection.hovered = null
		return
	var mouse_pos := viewport.get_mouse_position()
	if not viewport.get_visible_rect().has_point(mouse_pos):
		selection.hovered = null
		return
	selection.hovered = Selection.pick(simulation.colony, _camera, mouse_pos)


func _toggle_fullscreen() -> void:
	# UI-01: alterna entre tela cheia e o modo de janela em que o jogo estava.
	var current := DisplayServer.window_get_mode()
	if (
		current == DisplayServer.WINDOW_MODE_FULLSCREEN
		or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	):
		DisplayServer.window_set_mode(_window_mode_before_fullscreen)
	else:
		_window_mode_before_fullscreen = current
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


static func _draw_seed() -> int:
	var drawer := RandomNumberGenerator.new()
	drawer.randomize()
	var drawn := drawer.randi()
	while drawn == 0:
		drawn = drawer.randi()
	return drawn
