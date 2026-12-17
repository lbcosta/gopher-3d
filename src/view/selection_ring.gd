class_name SelectionRing
extends MeshInstance3D
# ART-11, UI-06: aro de resina creme dourado com volume, acabamento satinado e sombra de contato.

const INNER_RADIUS_FACTOR := 1.05
const OUTER_RADIUS_FACTOR := 1.40
const HEIGHT_SCALE := 1.05
const _GROUND_SEAT_RATIO := 0.80
const _CONTACT_Y := 0.015
const _CONTACT_PAD := 0.45
const _RINGS := 64
const _RING_SEGMENTS := 28

const _RING_SHADER := preload("res://shaders/selection_ring.gdshader")
const _CONTACT_SHADER := preload("res://shaders/ring_contact_shadow.gdshader")

var _contact_shadow: MeshInstance3D = null


func _ready() -> void:
	_ensure_mesh()
	visible = false


func show_for(gopher: Gopher) -> void:
	_ensure_mesh()
	if gopher == null or not gopher.is_present():
		visible = false
		return
	visible = true
	var radius := gopher.hit_radius
	var half_height := (OUTER_RADIUS_FACTOR - INNER_RADIUS_FACTOR) * 0.5 * HEIGHT_SCALE * radius
	var ring_y := half_height * _GROUND_SEAT_RATIO
	scale = Vector3(radius, radius * HEIGHT_SCALE, radius)
	position = Vector3(gopher.position.x, ring_y, gopher.position.y)
	if _contact_shadow != null:
		_contact_shadow.position = Vector3(0.0, (_CONTACT_Y - ring_y) / scale.y, 0.0)


func _ensure_mesh() -> void:
	if mesh != null:
		return
	var torus := TorusMesh.new()
	torus.inner_radius = INNER_RADIUS_FACTOR
	torus.outer_radius = OUTER_RADIUS_FACTOR
	torus.rings = _RINGS
	torus.ring_segments = _RING_SEGMENTS
	var material := ShaderMaterial.new()
	material.shader = _RING_SHADER
	torus.material = material
	mesh = torus
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadow"
	var quad_half := OUTER_RADIUS_FACTOR + _CONTACT_PAD
	var plane := PlaneMesh.new()
	plane.size = Vector2(quad_half * 2.0, quad_half * 2.0)
	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = _CONTACT_SHADER
	shadow_mat.set_shader_parameter("mid_radius", (INNER_RADIUS_FACTOR + OUTER_RADIUS_FACTOR) * 0.5)
	shadow_mat.set_shader_parameter(
		"tube_radius", (OUTER_RADIUS_FACTOR - INNER_RADIUS_FACTOR) * 0.5
	)
	shadow_mat.set_shader_parameter("quad_half_extent", quad_half)
	plane.material = shadow_mat
	_contact_shadow.mesh = plane
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)
