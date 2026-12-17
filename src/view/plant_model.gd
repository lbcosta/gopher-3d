class_name PlantModel
extends Node3D
# PLA-01, PLA-02, DES-06, ART-09, ART-13: exibe uma Planta com uma única malha compartilhada,
# variação determinística de rumo e escala pela posição e crescimento suave na troca de Fase.

const GROW_FRAMES := 20

const _GROW_START_SCALE := 0.60
const _SCALE_VARIATION := 0.08

var _mesh: MeshInstance3D
var _mesh_ready: bool = false
var _current_kind: int = -1
var _current_stage: int = -1
var _last_position: Vector2 = Vector2(INF, INF)
var _base_scale: float = 1.0
var _grow_step: int = GROW_FRAMES


func _ready() -> void:
	_ensure_mesh()


func show_plant(plant: Plant) -> void:
	_ensure_mesh()
	var pos := plant.position
	if pos != _last_position:
		_last_position = pos
		position = Vector3(pos.x, 0.0, pos.y)
		var variation := _variation_from_position(pos)
		_mesh.rotation.y = variation.x
		_base_scale = variation.y
		_apply_scale()

	var stage := plant.stage()
	if stage != _current_stage or plant.kind != _current_kind:
		var first_show := _current_stage == -1
		_current_kind = plant.kind
		_current_stage = stage
		_mesh.mesh = PlantShapes.mesh(plant.kind, stage)
		_grow_step = GROW_FRAMES if first_show else 0
		_apply_scale()
		return

	if _grow_step < GROW_FRAMES:
		_grow_step += 1
		_apply_scale()


func _apply_scale() -> void:
	var t := float(_grow_step) / float(GROW_FRAMES)
	var eased := 1.0 - (1.0 - t) * (1.0 - t)
	var factor := lerpf(_GROW_START_SCALE, 1.0, eased)
	_mesh.scale = Vector3.ONE * (_base_scale * factor)


func _ensure_mesh() -> void:
	if _mesh_ready:
		return
	_mesh_ready = true
	_mesh = get_node_or_null("Mesh")
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		_mesh.name = "Mesh"
		add_child(_mesh)
	_mesh.material_override = PlantShapes.material()


static func _variation_from_position(pos: Vector2) -> Vector2:
	# Rumo [0, TAU) e variação de até 8% derivados só da posição para evitar cópias idênticas.
	var yaw_hash := fposmod(sin(pos.x * 12.9898 + pos.y * 78.233) * 43758.5453, 1.0)
	var scale_hash := fposmod(sin(pos.x * 39.3468 + pos.y * 11.135) * 43758.5453, 1.0)
	return Vector2(yaw_hash * TAU, 1.0 + _SCALE_VARIATION * sin(scale_hash * TAU))
