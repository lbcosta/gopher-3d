class_name Game
extends Node3D

# UI-02 (provisório) e SIM-06: câmera inicial enquadrando a Maquete de 100 x 60 cm.
const CAMERA_FOV := 30.0
const CAMERA_PITCH_DEG := 55.0
const GROUND_CENTER := Vector2(50.0, 30.0)
const INITIAL_CAMERA_DISTANCE := 140.0

var rng_seed: int = 0
var initial_gophers: int = Simulation.INITIAL_GOPHERS
var time_scale: int = 1
var simulation: Simulation
var tick_samples: PackedFloat64Array = PackedFloat64Array()
var measuring: bool = false

@onready var _camera: Camera3D = $Camera
@onready var _diorama: Diorama = $Diorama


func _ready() -> void:
	var actual_seed := rng_seed if rng_seed != 0 else _draw_seed()
	simulation = Simulation.new(actual_seed, initial_gophers)
	_camera.fov = CAMERA_FOV
	look_at_ground(GROUND_CENTER, INITIAL_CAMERA_DISTANCE)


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


# SIM-01: o Frame só lê o estado atual da Simulação e atualiza o desenho da Maquete.
func _process(_delta: float) -> void:
	if simulation != null:
		_diorama.sync(simulation)


# UI-02: posiciona a câmera a distance cm do ponto do Chão, vinda do lado do z crescente.
func look_at_ground(focus: Vector2, distance: float) -> void:
	var pitch := deg_to_rad(CAMERA_PITCH_DEG)
	var target := Vector3(focus.x, 0.0, focus.y)
	var offset := Vector3(0.0, sin(pitch), cos(pitch)) * distance
	_camera.fov = CAMERA_FOV
	_camera.global_position = target + offset
	_camera.look_at(target, Vector3.UP)


static func _draw_seed() -> int:
	var drawer := RandomNumberGenerator.new()
	drawer.randomize()
	var drawn := drawer.randi()
	while drawn == 0:
		drawn = drawer.randi()
	return drawn
