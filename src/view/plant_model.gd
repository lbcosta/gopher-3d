class_name PlantModel
extends Node3D
# PLA-01, PLA-02, DES-06, ART-09, ART-13: desenho provisório das Plantas por Fase e tipo,
# compartilhando todas as malhas e materiais entre instâncias e reconstruindo só na troca de Fase.

const _RADIAL_SEGMENTS := 20
const _RINGS := 10

# Malhas, materiais e receitas de partes compartilhados entre todas as instâncias (DES-06).
static var _resources_ready: bool = false
static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}
static var _seed_parts: Array[Dictionary] = []
static var _growing_parts: Array[Dictionary] = []
static var _ready_parts: Array[Array] = []

var _current_kind: int = -1
var _current_stage: int = -1
var _visual: Node3D


func show_plant(plant: Plant) -> void:
	position = Vector3(plant.position.x, 0.0, plant.position.y)
	var stage := plant.stage()
	if stage == _current_stage and plant.kind == _current_kind:
		return
	_current_kind = plant.kind
	_current_stage = stage
	_rebuild_visual(plant.kind, stage)


func _rebuild_visual(kind: int, stage: int) -> void:
	_ensure_shared_resources()
	if _visual != null:
		remove_child(_visual)
		_visual.queue_free()
	_visual = Node3D.new()
	_visual.name = "Visual"
	var parts := _parts_for(kind, stage)
	for index in parts.size():
		var spec: Dictionary = parts[index]
		var instance := MeshInstance3D.new()
		instance.name = "Part%d" % index
		instance.mesh = spec["mesh"]
		instance.material_override = spec["material"]
		instance.position = spec["pos"]
		instance.rotation = spec["rot"]
		instance.scale = spec["scale"]
		_visual.add_child(instance)
	add_child(_visual)


static func _parts_for(kind: int, stage: int) -> Array[Dictionary]:
	if stage == World.PlantStage.SEED:
		return _seed_parts
	if stage == World.PlantStage.GROWING:
		return _growing_parts
	return _ready_parts[kind]


static func _ensure_shared_resources() -> void:
	if _resources_ready:
		return
	_resources_ready = true
	_create_materials()
	_create_meshes()
	_seed_parts = _build_seed_parts()
	_growing_parts = _build_growing_parts()
	_ready_parts.resize(World.Kind.size())
	_ready_parts[World.Kind.POTATO] = _build_potato_parts()
	_ready_parts[World.Kind.CARROT] = _build_carrot_parts()
	_ready_parts[World.Kind.RADISH] = _build_radish_parts()
	_ready_parts[World.Kind.GRASS] = _build_grass_parts()
	_ready_parts[World.Kind.CLOVER] = _build_clover_parts()
	_ready_parts[World.Kind.ALFALFA] = _build_alfalfa_parts()


static func _create_materials() -> void:
	_materials = {
		"soil": _satin_material(Color(0.42, 0.27, 0.16), 0.80),
		"seed": _satin_material(Color(0.76, 0.60, 0.36), 0.55),
		"sprout": _satin_material(Color(0.58, 0.82, 0.26), 0.45),
		"potato_tuber": _satin_material(Color(0.79, 0.60, 0.32), 0.55),
		"potato_leaf": _satin_material(Color(0.24, 0.50, 0.22), 0.48),
		"cream": _satin_material(Color(0.97, 0.95, 0.88), 0.38),
		"carrot_body": _satin_material(Color(0.95, 0.46, 0.10), 0.38),
		"carrot_leaf": _satin_material(Color(0.22, 0.66, 0.28), 0.45),
		"radish_bulb": _satin_material(Color(0.88, 0.20, 0.44), 0.34),
		"radish_leaf": _satin_material(Color(0.18, 0.48, 0.24), 0.46),
		"grass_outer": _satin_material(Color(0.58, 0.78, 0.22), 0.48),
		"grass_inner": _satin_material(Color(0.76, 0.86, 0.28), 0.44),
		"clover_leaf": _satin_material(Color(0.15, 0.62, 0.36), 0.42),
		"alfalfa_stem": _satin_material(Color(0.30, 0.60, 0.32), 0.48),
		"alfalfa_violet": _satin_material(Color(0.58, 0.30, 0.86), 0.38),
		"alfalfa_lavender": _satin_material(Color(0.76, 0.52, 0.95), 0.36),
	}


static func _create_meshes() -> void:
	_meshes = {
		"sphere_xs": _sphere(0.12),
		"sphere_sm": _sphere(0.22),
		"sphere_md": _sphere(0.32),
		"sphere_lg": _sphere(0.42),
		"sphere_xl": _sphere(0.56),
		"stem_sm": _capsule(0.075, 0.56),
		"stem_md": _capsule(0.095, 0.82),
		"stem_lg": _capsule(0.085, 1.15),
		"blade_md": _capsule(0.105, 1.50),
		"blade_lg": _capsule(0.105, 1.82),
	}


static func _build_seed_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(
		_part("sphere_lg", "soil", Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0))
	)
	parts.append(_part("sphere_xs", "seed", Vector3(0.12, 0.22, 0.08)))
	parts.append(_part("sphere_xs", "seed", Vector3(-0.13, 0.20, -0.06)))
	return parts


static func _build_growing_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(
		_part("sphere_lg", "soil", Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3(0.92, 0.42, 0.92))
	)
	parts.append(_part("stem_sm", "sprout", Vector3(0.0, 0.34, 0.0)))
	for side in [-1.0, 1.0]:
		parts.append(
			_part(
				"sphere_sm",
				"sprout",
				Vector3(0.24 * side, 0.62, 0.0),
				Vector3(0.0, 0.0, 0.42 * side),
				Vector3(1.20, 0.36, 0.78)
			)
		)
	return parts


static func _build_potato_parts() -> Array[Dictionary]:
	# Batata: montinho de terra com tubérculos dourados à mostra e folhagem baixa.
	var parts: Array[Dictionary] = []
	parts.append(
		_part("sphere_xl", "soil", Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3(1.08, 0.38, 1.08))
	)
	parts.append(
		_part(
			"sphere_md",
			"potato_tuber",
			Vector3(0.28, 0.24, 0.24),
			Vector3(0.0, 0.35, 0.0),
			Vector3(1.24, 0.80, 0.90)
		)
	)
	parts.append(
		_part(
			"sphere_sm",
			"potato_tuber",
			Vector3(-0.26, 0.19, 0.32),
			Vector3(0.0, -0.40, 0.0),
			Vector3(1.18, 0.82, 0.92)
		)
	)
	parts.append(
		_part(
			"sphere_md",
			"potato_leaf",
			Vector3(-0.14, 0.44, -0.22),
			Vector3.ZERO,
			Vector3(1.18, 0.82, 1.18)
		)
	)
	parts.append(
		_part(
			"sphere_md",
			"potato_leaf",
			Vector3(0.26, 0.38, -0.24),
			Vector3.ZERO,
			Vector3(0.95, 0.76, 0.95)
		)
	)
	parts.append(
		_part(
			"sphere_sm",
			"potato_leaf",
			Vector3(-0.42, 0.32, 0.04),
			Vector3.ZERO,
			Vector3(1.10, 0.82, 1.10)
		)
	)
	parts.append(_part("sphere_xs", "cream", Vector3(-0.08, 0.74, -0.20)))
	return parts


static func _build_carrot_parts() -> Array[Dictionary]:
	# Cenoura: ponta laranja bem visível de cima e rama verde em leque.
	var parts: Array[Dictionary] = []
	parts.append(
		_part("sphere_lg", "soil", Vector3(0.0, 0.03, 0.0), Vector3.ZERO, Vector3(1.10, 0.34, 1.10))
	)
	parts.append(
		_part(
			"sphere_lg",
			"carrot_body",
			Vector3(0.0, 0.34, 0.0),
			Vector3.ZERO,
			Vector3(0.96, 1.06, 0.96)
		)
	)
	parts.append(_part("stem_md", "carrot_leaf", Vector3(0.0, 1.02, 0.0)))
	for i in 4:
		var angle := float(i) * TAU / 4.0 + 0.4
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		parts.append(
			_part(
				"stem_md",
				"carrot_leaf",
				dir * 0.22 + Vector3(0.0, 0.94, 0.0),
				Vector3(sin(angle) * 0.42, 0.0, -cos(angle) * 0.42)
			)
		)
	return parts


static func _build_radish_parts() -> Array[Dictionary]:
	# Rabanete: bulbo rosa-magenta robusto no chão e três folhas largas abertas.
	var parts: Array[Dictionary] = []
	parts.append(
		_part("sphere_lg", "soil", Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3(1.0, 0.28, 1.0))
	)
	parts.append(
		_part(
			"sphere_lg",
			"radish_bulb",
			Vector3(0.0, 0.38, 0.0),
			Vector3.ZERO,
			Vector3(1.12, 0.96, 1.12)
		)
	)
	for i in 3:
		var angle := float(i) * TAU / 3.0
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		parts.append(
			_part(
				"sphere_md",
				"radish_leaf",
				dir * 0.42 + Vector3(0.0, 0.82, 0.0),
				Vector3(0.0, -angle, 0.22),
				Vector3(1.30, 0.32, 0.86)
			)
		)
	return parts


static func _build_grass_parts() -> Array[Dictionary]:
	# Capim: tufo alto de lâminas arredondadas em verde-dourado que contrasta com o gramado.
	var parts: Array[Dictionary] = []
	for i in 5:
		var angle := float(i) * TAU / 5.0
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		parts.append(
			_part(
				"blade_md",
				"grass_outer",
				dir * 0.26 + Vector3(0.0, 0.70, 0.0),
				Vector3(sin(angle) * 0.32, 0.0, -cos(angle) * 0.32)
			)
		)
	parts.append(
		_part("blade_lg", "grass_inner", Vector3(0.06, 0.88, 0.04), Vector3(0.10, 0.0, -0.12))
	)
	parts.append(
		_part("blade_lg", "grass_inner", Vector3(-0.07, 0.86, -0.05), Vector3(-0.12, 0.0, 0.10))
	)
	return parts


static func _build_clover_parts() -> Array[Dictionary]:
	# Trevo: folhas redondas de três lóbulos bem legíveis de cima, com florzinha creme.
	var parts: Array[Dictionary] = []
	parts.append(_part("stem_sm", "clover_leaf", Vector3(0.0, 0.28, 0.0)))
	for i in 3:
		var angle := float(i) * TAU / 3.0 + 0.25
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		parts.append(
			_part(
				"sphere_md",
				"clover_leaf",
				dir * 0.36 + Vector3(0.0, 0.54, 0.0),
				Vector3.ZERO,
				Vector3(1.06, 0.34, 1.06)
			)
		)
	var sub_center := Vector3(-0.34, 0.30, 0.30)
	for i in 3:
		var angle := float(i) * TAU / 3.0 + 0.9
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		parts.append(
			_part(
				"sphere_sm",
				"clover_leaf",
				sub_center + dir * 0.22,
				Vector3.ZERO,
				Vector3(0.95, 0.34, 0.95)
			)
		)
	parts.append(
		_part(
			"sphere_xs",
			"cream",
			Vector3(0.36, 0.64, -0.26),
			Vector3.ZERO,
			Vector3(1.20, 1.20, 1.20)
		)
	)
	return parts


static func _build_alfalfa_parts() -> Array[Dictionary]:
	# Alfafa: ramos esguios com cachos de flores roxas e lilases no topo.
	var parts: Array[Dictionary] = []
	parts.append(
		_part("sphere_sm", "alfalfa_violet", Vector3(0.0, 1.22, 0.0), Vector3.ZERO, Vector3.ONE)
	)
	parts.append(_part("sphere_xs", "alfalfa_lavender", Vector3(0.0, 1.38, 0.0)))
	for i in 3:
		var angle := float(i) * TAU / 3.0 + 0.52
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		parts.append(
			_part(
				"stem_lg",
				"alfalfa_stem",
				dir * 0.22 + Vector3(0.0, 0.54, 0.0),
				Vector3(sin(angle) * 0.28, 0.0, -cos(angle) * 0.28)
			)
		)
		parts.append(
			_part(
				"sphere_sm",
				"alfalfa_stem",
				dir * 0.32 + Vector3(0.0, 0.28, 0.0),
				Vector3.ZERO,
				Vector3(1.05, 0.65, 1.05)
			)
		)
		parts.append(
			_part(
				"sphere_sm",
				"alfalfa_violet",
				dir * 0.38 + Vector3(0.0, 1.06, 0.0),
				Vector3.ZERO,
				Vector3(0.92, 0.92, 0.92)
			)
		)
		parts.append(
			_part(
				"sphere_xs",
				"alfalfa_lavender",
				dir * 0.42 + Vector3(0.0, 1.22, 0.0),
				Vector3.ZERO,
				Vector3(1.25, 1.25, 1.25)
			)
		)
	return parts


static func _part(
	mesh_key: String,
	mat_key: String,
	pos: Vector3,
	rot: Vector3 = Vector3.ZERO,
	part_scale: Vector3 = Vector3.ONE
) -> Dictionary:
	return {
		"mesh": _meshes[mesh_key],
		"material": _materials[mat_key],
		"pos": pos,
		"rot": rot,
		"scale": part_scale,
	}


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
