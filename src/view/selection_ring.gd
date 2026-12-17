class_name SelectionRing
extends MeshInstance3D
# UI-06: Anel no Chão em volta do Gopher selecionado, acompanhando o Raio de colisão.

const INNER_RADIUS_FACTOR := 1.10
const OUTER_RADIUS_FACTOR := 1.32
const HEIGHT_SCALE := 0.5
const GROUND_OFFSET := 0.03
const _RINGS := 48
const _RING_SEGMENTS := 16


func _ready() -> void:
	_ensure_mesh()
	visible = false


func show_for(gopher: Gopher) -> void:
	_ensure_mesh()
	if gopher == null or not gopher.alive:
		visible = false
		return
	visible = true
	var radius := gopher.hit_radius
	var half_height := (OUTER_RADIUS_FACTOR - INNER_RADIUS_FACTOR) * 0.5 * HEIGHT_SCALE * radius
	scale = Vector3(radius, radius * HEIGHT_SCALE, radius)
	position = Vector3(gopher.position.x, half_height + GROUND_OFFSET, gopher.position.y)


func _ensure_mesh() -> void:
	if mesh != null:
		return
	var torus := TorusMesh.new()
	torus.inner_radius = INNER_RADIUS_FACTOR
	torus.outer_radius = OUTER_RADIUS_FACTOR
	torus.rings = _RINGS
	torus.ring_segments = _RING_SEGMENTS
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.92, 0.48)
	material.roughness = 0.35
	material.metallic = 0.0
	material.emission_enabled = true
	material.emission = Color(1.0, 0.88, 0.40)
	material.emission_energy_multiplier = 0.35
	torus.material = material
	mesh = torus
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
