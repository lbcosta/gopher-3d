class_name GopherFigurine
extends Node3D
# ART-06, ART-07, ART-08, ART-13, GOP-14, GOP-24, DES-06: Figurinha de resina do Gopher.
# A raiz guarda posição, rumo e escala; só o nó Model balança, respira e tomba.

const TURN_SPEED := 6.0
const DEATH_TICKS := 120

const _WALK_PHASE_PER_CM := 2.4
const _WALK_HOP_HEIGHT := 0.16
const _WALK_SQUASH_AMP := 0.038
const _WALK_ROLL_AMP := 0.08
const _WALK_PITCH_AMP := 0.035
const _WALK_BLEND_RISE := 6.0
const _WALK_BLEND_FALL := 0.12
const _BREATH_SPEED := TAU / 150.0
const _BREATH_AMP := 0.018
const _MAX_SQUASH := 0.055
const _DEATH_SINK_CLEARANCE := 0.25
const _DEFAULT_HALF_WIDTH := 1.22

var gopher_id: int = 0

var _model: Node3D
var _body: MeshInstance3D
var _face: MeshInstance3D
var _nodes_ready: bool = false

var _current_stage: int = -1
var _current_coat: int = -1
var _current_mood: int = Mind.Mood.NEUTRAL
var _facing_deg: float = 0.0

var _has_anim_pos: bool = false
var _last_anim_pos: Vector2 = Vector2.ZERO
var _has_tick: bool = false
var _last_tick: int = 0
var _walk_phase: float = 0.0
var _walk_blend: float = 0.0
var _phase_offset: float = 0.0

var _dying: bool = false
var _death_start_tick: int = 0
var _death_side: float = 1.0
var _death_start_y: float = 0.0
var _death_start_rot: Quaternion = Quaternion.IDENTITY
var _death_start_scale: Vector3 = Vector3.ONE
var _death_tip_y: float = _DEFAULT_HALF_WIDTH
var _death_sink_y: float = -(_DEFAULT_HALF_WIDTH + _DEATH_SINK_CLEARANCE)


func _ready() -> void:
	_ensure_nodes()


func show_gopher(gopher: Gopher, snap: bool = false) -> void:
	_ensure_nodes()
	gopher_id = gopher.id
	position = Vector3(gopher.position.x, 0.0, gopher.position.y)
	scale = Vector3.ONE * gopher.scale
	_apply_appearance(gopher.stage, gopher.coat)
	_update_facing(gopher.direction, snap)
	if snap or not _has_anim_pos:
		_last_anim_pos = gopher.position
		_has_anim_pos = true
		_walk_blend = 0.0
		_phase_offset = fmod(float(gopher.id) * 1.6180339887, 1.0) * TAU


# ART-06, CMP-10: troca a malha do rosto quando o Humor muda, reaproveitando o cache.
func show_mood(mood: int) -> void:
	_ensure_nodes()
	if mood == _current_mood and _face.mesh != null:
		return
	_current_mood = mood
	if _current_stage >= 0:
		_face.mesh = GopherShapes.face(_current_stage, _current_mood)
		_apply_face_materials()


# ART-08: atualiza a pose do Model para este Tick. Parado no mesmo Tick, nada se mexe.
func animate(tick: int) -> void:
	_ensure_nodes()
	if _dying:
		_animate_death(tick)
		return
	var current_pos := Vector2(position.x, position.z)
	var dist := current_pos.distance_to(_last_anim_pos) if _has_anim_pos else 0.0
	_last_anim_pos = current_pos
	_has_anim_pos = true

	if _has_tick and tick == _last_tick and dist <= 0.0001:
		return
	var dt_ticks := maxi(tick - _last_tick, 0) if _has_tick else 0
	_last_tick = tick
	_has_tick = true

	if dist > 0.0001:
		_walk_phase += dist * _WALK_PHASE_PER_CM
		_walk_blend = minf(1.0, _walk_blend + dist * _WALK_BLEND_RISE)
	elif dt_ticks > 0:
		_walk_blend = maxf(0.0, _walk_blend - float(dt_ticks) * _WALK_BLEND_FALL)

	var stride_wave := sin(_walk_phase)
	var hop := absf(stride_wave) * _WALK_HOP_HEIGHT * _walk_blend
	var walk_squash := -cos(2.0 * _walk_phase) * _WALK_SQUASH_AMP * _walk_blend
	var breath := sin(float(tick) * _BREATH_SPEED + _phase_offset) * _BREATH_AMP
	var sy := 1.0 + clampf(breath + walk_squash, -_MAX_SQUASH, _MAX_SQUASH)
	# Mantém sx * sy * sz = 1 para o achatamento parecer resina elástica com volume fixo.
	var sxz := 1.0 / sqrt(sy)
	var roll := stride_wave * _WALK_ROLL_AMP * _walk_blend
	var pitch := -absf(stride_wave) * _WALK_PITCH_AMP * _walk_blend

	_model.position = Vector3(0.0, hop, 0.0)
	_model.transform.basis = (
		Basis.from_euler(Vector3(roll, 0.0, pitch)) * Basis.from_scale(Vector3(sxz, sy, sxz))
	)


# ART-08: inicia o tombo lateral seguido do afundamento no Chão, partindo da pose atual.
func die(tick: int) -> void:
	_ensure_nodes()
	if _dying:
		return
	_dying = true
	_death_start_tick = tick
	_death_side = 1.0 if (gopher_id % 2 == 0) else -1.0
	_death_start_y = _model.position.y
	_death_start_rot = _model.transform.basis.get_rotation_quaternion()
	_death_start_scale = _model.transform.basis.get_scale()
	var half_width := _body.get_aabb().size.z * 0.5 if _body.mesh != null else _DEFAULT_HALF_WIDTH
	_death_tip_y = half_width
	_death_sink_y = -(half_width + _DEATH_SINK_CLEARANCE)
	_animate_death(tick)


func is_gone(tick: int) -> bool:
	return _dying and (tick - _death_start_tick) >= DEATH_TICKS


func _animate_death(tick: int) -> void:
	var progress := clampf(float(tick - _death_start_tick) / float(DEATH_TICKS), 0.0, 1.0)
	var tip_t := clampf(progress * 2.0, 0.0, 1.0)
	var tip_ease := tip_t * tip_t * (3.0 - 2.0 * tip_t)
	var target_rot := Quaternion(Vector3.RIGHT, _death_side * (PI * 0.5))
	var rot := _death_start_rot.slerp(target_rot, tip_ease)
	var cur_scale := _death_start_scale.lerp(Vector3.ONE, tip_ease)
	var y := lerpf(_death_start_y, _death_tip_y, tip_ease)
	if progress > 0.5:
		var sink_t := clampf((progress - 0.5) * 2.0, 0.0, 1.0)
		var sink_ease := sink_t * sink_t
		y = lerpf(_death_tip_y, _death_sink_y, sink_ease)
	_model.position = Vector3(0.0, y, 0.0)
	_model.transform.basis = Basis(rot) * Basis.from_scale(cur_scale)


func _apply_appearance(stage: int, coat: int) -> void:
	var stage_changed := stage != _current_stage
	var coat_changed := coat != _current_coat
	if stage_changed or coat_changed:
		_body.mesh = GopherShapes.body(stage, coat)
	if stage_changed:
		_face.mesh = GopherShapes.face(stage, _current_mood)
	_current_stage = stage
	_current_coat = coat
	if stage_changed or coat_changed:
		_apply_face_materials()


func _apply_face_materials() -> void:
	if _face.mesh == null:
		return
	_face.set_surface_override_material(0, GopherShapes.material())
	if _face.mesh.get_surface_count() > 1 and _current_coat >= 0:
		_face.set_surface_override_material(1, GopherShapes.eyelid_material(_current_coat))


func _update_facing(target_deg: float, snap: bool) -> void:
	if snap:
		_facing_deg = wrapf(target_deg, 0.0, 360.0)
	else:
		# Caminho angular mais curto em graus, limitado a TURN_SPEED por chamada (GOP-14).
		var diff := wrapf(target_deg - _facing_deg + 180.0, 0.0, 360.0) - 180.0
		var step := clampf(diff, -TURN_SPEED, TURN_SPEED)
		_facing_deg = wrapf(_facing_deg + step, 0.0, 360.0)
	# Em Godot (Y para cima), rotacionar +x por -ângulo leva +x em direção a +z (GOP-14).
	rotation.y = -deg_to_rad(_facing_deg)


func _ensure_nodes() -> void:
	if _nodes_ready:
		return
	_nodes_ready = true
	_model = get_node_or_null("Model")
	if _model == null:
		_model = Node3D.new()
		_model.name = "Model"
		add_child(_model)
	_body = _model.get_node_or_null("Body")
	if _body == null:
		_body = MeshInstance3D.new()
		_body.name = "Body"
		_model.add_child(_body)
	_face = _model.get_node_or_null("Face")
	if _face == null:
		_face = MeshInstance3D.new()
		_face.name = "Face"
		_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_model.add_child(_face)
	var shared_material := GopherShapes.material()
	_body.material_override = shared_material
	# O rosto usa material por superfície para colorir pálpebras na Cor do Gopher.
	_face.material_override = null
