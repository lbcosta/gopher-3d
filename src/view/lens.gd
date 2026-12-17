class_name Lens
extends RefCounted
# ART-03, ART-04: profundidade de campo tilt-shift via CameraAttributesPractical e alcance
# dinâmico da sombra direcional derivado da distância da câmera a cada Frame.

const _SHARP_HALF_RATIO := 0.115
const _NEAR_TRANSITION_RATIO := 0.16
const _FAR_TRANSITION_RATIO := 0.18
const _BLUR_AMOUNT_NEAR := 0.095
const _BLUR_AMOUNT_FAR := 0.075
const _SHADOW_FADE_START := 0.90
const _SHADOW_PADDING := 10.0

var enabled: bool = true

var _attributes: CameraAttributesPractical = CameraAttributesPractical.new()


func update(camera: CameraRig, sun: DirectionalLight3D = null) -> void:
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
	var focus_distance := camera.distance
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


static func _update_shadow_reach(camera: CameraRig, sun: DirectionalLight3D) -> void:
	# Calcula a profundidade até o topo visível da mesa para não desperdiçar resolução de perto
	# nem deixar a borda traseira sem sombra no afastamento máximo.
	var pitch := deg_to_rad(View.PITCH)
	var half_fov := deg_to_rad(camera.fov) * 0.5
	var top_angle := maxf(pitch - half_fov, 0.15)
	var camera_height := camera.distance * sin(pitch) - StageSet.TABLE_Y
	var visible_far := (camera_height / sin(top_angle)) * cos(half_fov)
	sun.directional_shadow_fade_start = _SHADOW_FADE_START
	sun.directional_shadow_max_distance = visible_far / _SHADOW_FADE_START + _SHADOW_PADDING
