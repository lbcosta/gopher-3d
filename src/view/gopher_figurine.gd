class_name GopherFigurine
extends Node3D
# GOP-14, GOP-24, DES-06, ART-13: desenho provisório de um Gopher com primitivas arredondadas
# compartilhadas entre instâncias. A frente da Figurinha aponta para +x com rotação zero.

const TURN_SPEED := 6.0

const _RADIAL_SEGMENTS := 24
const _RINGS := 12

# Malhas e materiais compartilhados entre todas as Figurinhas (DES-06).
static var _resources_ready: bool = false
static var _coat_materials: Array[StandardMaterial3D] = []
static var _belly_materials: Array[StandardMaterial3D] = []
static var _eye_material: StandardMaterial3D
static var _pupil_material: StandardMaterial3D
static var _snout_material: StandardMaterial3D
static var _nose_material: StandardMaterial3D
static var _tooth_material: StandardMaterial3D
static var _limb_material: StandardMaterial3D

static var _body_mesh: CapsuleMesh
static var _belly_mesh: CapsuleMesh
static var _eye_mesh: SphereMesh
static var _pupil_mesh: SphereMesh
static var _ear_mesh: SphereMesh
static var _inner_ear_mesh: SphereMesh
static var _snout_mesh: SphereMesh
static var _nose_mesh: SphereMesh
static var _tooth_mesh: CapsuleMesh
static var _arm_mesh: CapsuleMesh
static var _foot_mesh: SphereMesh
static var _tail_mesh: SphereMesh

var gopher_id: int = 0

var _built: bool = false
var _current_coat: int = -1
var _facing_deg: float = 0.0
var _coat_parts: Array[MeshInstance3D] = []
var _belly_part: MeshInstance3D


func _ready() -> void:
	_ensure_built()


func show_gopher(gopher: Gopher, snap: bool = false) -> void:
	_ensure_built()
	gopher_id = gopher.id
	position = Vector3(gopher.position.x, 0.0, gopher.position.y)
	scale = Vector3.ONE * gopher.scale
	_apply_coat(gopher.coat)
	_update_facing(gopher.direction, snap)


func _apply_coat(coat: int) -> void:
	if coat == _current_coat:
		return
	_current_coat = coat
	var coat_mat := _coat_materials[coat]
	for part in _coat_parts:
		part.material_override = coat_mat
	_belly_part.material_override = _belly_materials[coat]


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


func _ensure_built() -> void:
	if _built:
		return
	_ensure_shared_resources()
	_built = true
	_build_torso()
	_build_face()
	_build_ears()
	_build_limbs()


func _build_torso() -> void:
	var body := _add_part("Body", _body_mesh, null, Vector3(0.0, 1.80, 0.0))
	_coat_parts.append(body)
	_belly_part = _add_part(
		"Belly", _belly_mesh, null, Vector3(0.54, 1.38, 0.0), Vector3.ZERO, Vector3(0.75, 1.0, 0.95)
	)
	var tail := _add_part("Tail", _tail_mesh, null, Vector3(-1.06, 0.68, 0.0))
	_coat_parts.append(tail)


func _build_face() -> void:
	for side in [-1.0, 1.0]:
		var suffix := "L" if side < 0.0 else "R"
		_add_part(
			"Eye" + suffix,
			_eye_mesh,
			_eye_material,
			Vector3(0.90, 2.66, 0.45 * side),
			Vector3.ZERO,
			Vector3(0.78, 1.0, 1.0)
		)
		_add_part(
			"Pupil" + suffix,
			_pupil_mesh,
			_pupil_material,
			Vector3(1.18, 2.70, 0.42 * side),
			Vector3.ZERO,
			Vector3(0.70, 1.0, 1.0)
		)
		_add_part("Tooth" + suffix, _tooth_mesh, _tooth_material, Vector3(1.22, 1.88, 0.115 * side))
	_add_part(
		"Snout",
		_snout_mesh,
		_snout_material,
		Vector3(1.08, 2.15, 0.0),
		Vector3.ZERO,
		Vector3(0.85, 0.78, 1.32)
	)
	_add_part(
		"Nose",
		_nose_mesh,
		_nose_material,
		Vector3(1.30, 2.28, 0.0),
		Vector3.ZERO,
		Vector3(0.85, 0.72, 1.15)
	)


func _build_ears() -> void:
	for side in [-1.0, 1.0]:
		var suffix := "L" if side < 0.0 else "R"
		var ear := _add_part(
			"Ear" + suffix,
			_ear_mesh,
			null,
			Vector3(0.05, 3.24, 0.86 * side),
			Vector3(-0.35 * side, 0.0, 0.0),
			Vector3(0.65, 1.0, 0.95)
		)
		_coat_parts.append(ear)
		_add_part(
			"InnerEar" + suffix,
			_inner_ear_mesh,
			_snout_material,
			Vector3(0.16, 3.23, 0.85 * side),
			Vector3(-0.35 * side, 0.0, 0.0),
			Vector3(0.55, 0.85, 0.85)
		)


func _build_limbs() -> void:
	for side in [-1.0, 1.0]:
		var suffix := "L" if side < 0.0 else "R"
		var arm := _add_part(
			"Arm" + suffix,
			_arm_mesh,
			null,
			Vector3(0.28, 1.46, 1.10 * side),
			Vector3(0.35 * side, 0.0, -0.45)
		)
		_coat_parts.append(arm)
		# Pés com base exatamente em y = 0 para a Figurinha apoiar no Chão sem flutuar.
		_add_part(
			"Foot" + suffix,
			_foot_mesh,
			_limb_material,
			Vector3(0.36, 0.208, 0.50 * side),
			Vector3.ZERO,
			Vector3(1.25, 0.65, 0.85)
		)


func _add_part(
	part_name: String,
	mesh: Mesh,
	material: Material,
	pos: Vector3,
	rot: Vector3 = Vector3.ZERO,
	part_scale: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	if material != null:
		instance.material_override = material
	instance.position = pos
	instance.rotation = rot
	instance.scale = part_scale
	add_child(instance)
	return instance


static func _ensure_shared_resources() -> void:
	if _resources_ready:
		return
	_resources_ready = true
	_create_materials()
	_create_meshes()


static func _create_materials() -> void:
	_coat_materials.clear()
	_belly_materials.clear()
	for coat_color in Palette.COATS:
		_coat_materials.append(_satin_material(coat_color, 0.42))
		var belly_color := coat_color.lerp(Color(0.98, 0.95, 0.88), 0.58)
		_belly_materials.append(_satin_material(belly_color, 0.48))
	_eye_material = _satin_material(Color(0.97, 0.97, 0.96), 0.24)
	_pupil_material = _satin_material(Color(0.06, 0.06, 0.09), 0.14)
	_snout_material = _satin_material(Color(0.92, 0.82, 0.68), 0.50)
	_nose_material = _satin_material(Color(0.18, 0.13, 0.11), 0.28)
	_tooth_material = _satin_material(Color(0.98, 0.97, 0.92), 0.30)
	_limb_material = _satin_material(Color(0.86, 0.72, 0.56), 0.48)


static func _create_meshes() -> void:
	_body_mesh = _capsule(1.10, 3.20)
	_belly_mesh = _capsule(0.86, 2.00)
	_eye_mesh = _sphere(0.42)
	_pupil_mesh = _sphere(0.17)
	_ear_mesh = _sphere(0.34)
	_inner_ear_mesh = _sphere(0.20)
	_snout_mesh = _sphere(0.32)
	_nose_mesh = _sphere(0.16)
	_tooth_mesh = _capsule(0.095, 0.34)
	_arm_mesh = _capsule(0.23, 0.78)
	_foot_mesh = _sphere(0.32)
	_tail_mesh = _sphere(0.22)


static func _satin_material(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = 0.0
	return mat


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = _RADIAL_SEGMENTS
	mesh.rings = _RINGS
	return mesh


static func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = _RADIAL_SEGMENTS
	mesh.rings = _RINGS
	return mesh
