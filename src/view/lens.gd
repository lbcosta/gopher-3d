class_name Lens
extends RefCounted
# ART-03, ART-04: profundidade de campo tilt-shift via CameraAttributesPractical e alcance
# dinâmico da sombra direcional derivado da distância da câmera a cada Frame.

const _SHARP_HALF_RATIO := 0.115
const _NEAR_TRANSITION_RATIO := 0.16
const _FAR_TRANSITION_RATIO := 0.18
const _BLUR_AMOUNT_NEAR := 0.095
const _BLUR_AMOUNT_FAR := 0.075
const _SHADOW_FADE_START := 0.94
const _SHADOW_PADDING := 8.0
const _SHADOW_BIAS_NEAR := 0.05
const _SHADOW_BIAS_FAR := 0.14
const _SHADOW_NORMAL_BIAS_NEAR := 1.7
const _SHADOW_NORMAL_BIAS_FAR := 2.8

var enabled: bool = true

var _attributes: CameraAttributesPractical = CameraAttributesPractical.new()


func update(camera: CameraRig, sun: DirectionalLight3D = null, target: Gopher = null) -> void:
	if camera == null:
		return
	if sun != null:
		_update_shadow_reach(camera, sun)
	if camera.attributes != _attributes:
		camera.attributes = _attributes
	if not enabled:
		_attributes.dof_blur_near_enabled = false
		_attributes.dof_blur_far_enabled = false
		return
	var focus_distance := _focus_distance(camera, target)
	var zoom_t := clampf(
		(focus_distance - View.ZOOM_MIN) / (View.ZOOM_MAX - View.ZOOM_MIN), 0.0, 1.0
	)
	_attributes.dof_blur_near_enabled = true
	_attributes.dof_blur_far_enabled = true
	_attributes.dof_blur_near_distance = maxf(0.1, focus_distance * (1.0 - _SHARP_HALF_RATIO))
	_attributes.dof_blur_far_distance = focus_distance * (1.0 + _SHARP_HALF_RATIO)
	_attributes.dof_blur_near_transition = focus_distance * _NEAR_TRANSITION_RATIO
	_attributes.dof_blur_far_transition = focus_distance * _FAR_TRANSITION_RATIO
	_attributes.dof_blur_amount = lerpf(_BLUR_AMOUNT_NEAR, _BLUR_AMOUNT_FAR, zoom_t)


# ART-04: com um Gopher selecionado presente, o foco acompanha ele mesmo fora do centro da vista.
static func _focus_distance(camera: CameraRig, target: Gopher) -> float:
	if target != null and target.is_present():
		var spot := Vector3(target.position.x, target.hit_radius, target.position.y)
		var depth := (spot - camera.global_position).dot(-camera.global_basis.z)
		if depth > 1.0:
			return depth
	return camera.distance


static func _update_shadow_reach(camera: CameraRig, sun: DirectionalLight3D) -> void:
	# Calcula a profundidade até o topo visível do gramado (e da mesa no afastamento)
	# para concentrar a resolução da sombra de perto sem cortar a borda traseira de longe.
	var pitch := deg_to_rad(View.PITCH)
	var half_fov := deg_to_rad(camera.fov) * 0.5
	var top_angle := maxf(pitch - half_fov, 0.15)
	var zoom_t := clampf(
		(camera.distance - View.ZOOM_MIN) / (View.ZOOM_MAX - View.ZOOM_MIN), 0.0, 1.0
	)
	var floor_y := lerpf(0.0, StageSet.TABLE_Y, smoothstep(0.35, 0.85, zoom_t))
	var camera_height := camera.distance * sin(pitch) - floor_y
	var visible_far := (camera_height / sin(top_angle)) * cos(half_fov)
	sun.directional_shadow_fade_start = _SHADOW_FADE_START
	sun.directional_shadow_max_distance = visible_far / _SHADOW_FADE_START + _SHADOW_PADDING
	# Escala os vieses com a distância para evitar pontilhado em peças finas de perto e acne de longe.
	sun.shadow_bias = lerpf(_SHADOW_BIAS_NEAR, _SHADOW_BIAS_FAR, zoom_t)
	sun.shadow_normal_bias = lerpf(_SHADOW_NORMAL_BIAS_NEAR, _SHADOW_NORMAL_BIAS_FAR, zoom_t)
