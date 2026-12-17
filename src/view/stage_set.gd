class_name StageSet
extends Node3D
# ART-01, ART-05: cenário físico da Maquete sobre uma mesa de madeira,
# montado por código com mesa, base pintada arredondada, gramado e decorações na margem.

const TABLE_Y := -5.0
const MARGIN := 7.0

const _TABLE_SIZE := Vector3(560.0, 4.0, 420.0)
const _TABLE_BEVEL := 0.6
const _BASE_HEIGHT := 4.55
const _BASE_BEVEL := 1.5
const _GROUND_INSET := 1.45
const _GROUND_THICKNESS := 1.4
const _GROUND_TOP_BEVEL := 0.45

const _WOOD_TABLE_SHADER := preload("res://shaders/wood_table.gdshader")
const _PAINTED_WOOD_SHADER := preload("res://shaders/painted_wood.gdshader")
const _PAINTED_LAWN_SHADER := preload("res://shaders/painted_lawn.gdshader")

# Tabela manual de decorações em 5 conjuntos hierárquicos na margem, deixando grandes espaços
# livres e mantendo a borda frontal baixa para nunca tapar os Gophers.
const _DECORATIONS: Array[Dictionary] = [
	# Conjunto 1 (canto traseiro esquerdo): árvore alta de ~9,5 cm, pedras dominantes, tufos e flores.
	{"name": "TreeCorner", "kind": "tree", "pos": Vector2(-3.5, -3.5), "rot": 0.45, "seed": 11},
	{
		"name": "RockBackLeftHero",
		"kind": "rock",
		"pos": Vector2(2.4, -3.5),
		"size": Vector3(2.9, 1.65, 2.4),
		"rot": 0.22,
		"seed": 21,
		"color": Color(0.58, 0.55, 0.50),
	},
	{
		"name": "RockBackLeftSmall",
		"kind": "rock",
		"pos": Vector2(5.1, -2.5),
		"size": Vector3(1.3, 0.80, 1.15),
		"rot": -0.45,
		"seed": 22,
		"color": Color(0.67, 0.62, 0.55),
	},
	{"name": "TuftBackLeft", "kind": "tuft", "pos": Vector2(0.3, -4.6), "rot": 0.8, "seed": 31},
	{
		"name": "FlowerBackLeft",
		"kind": "flower",
		"pos": Vector2(6.8, -3.7),
		"rot": 0.25,
		"seed": 41,
		"petal": Color(0.96, 0.88, 0.67),
	},
	{
		"name": "RockLeftTopHero",
		"kind": "rock",
		"pos": Vector2(-3.6, 2.6),
		"size": Vector3(2.35, 1.35, 2.7),
		"rot": 0.16,
		"seed": 23,
		"color": Color(0.55, 0.53, 0.49),
	},
	{"name": "TuftLeftTop", "kind": "tuft", "pos": Vector2(-2.3, 5.1), "rot": 1.4, "seed": 32},
	{
		"name": "FlowerLeftTop",
		"kind": "flower",
		"pos": Vector2(-4.4, 6.2),
		"rot": 1.1,
		"seed": 42,
		"petal": Color(0.90, 0.48, 0.39),
	},
	# Conjunto 2 (canto traseiro direito): pedra grande dominante com escolta de seixo, tufo e flores.
	{
		"name": "RockBackRightHero",
		"kind": "rock",
		"pos": Vector2(88.5, -3.5),
		"size": Vector3(3.0, 1.75, 2.5),
		"rot": -0.18,
		"seed": 26,
		"color": Color(0.57, 0.54, 0.50),
	},
	{
		"name": "RockBackRightSmall",
		"kind": "rock",
		"pos": Vector2(91.7, -2.6),
		"size": Vector3(1.4, 0.85, 1.25),
		"rot": 0.55,
		"seed": 27,
		"color": Color(0.68, 0.63, 0.56),
	},
	{"name": "TuftBackRight", "kind": "tuft", "pos": Vector2(93.9, -4.2), "rot": 0.5, "seed": 34},
	{
		"name": "FlowerBackRight",
		"kind": "flower",
		"pos": Vector2(85.5, -2.7),
		"rot": 1.6,
		"seed": 44,
		"petal": Color(0.58, 0.66, 0.89),
	},
	# Conjunto 3 (lateral direita média): conjunto assimétrico com pedra dominante.
	{
		"name": "RockRightMidHero",
		"kind": "rock",
		"pos": Vector2(103.5, 29.5),
		"size": Vector3(2.4, 1.45, 2.9),
		"rot": 0.14,
		"seed": 29,
		"color": Color(0.56, 0.54, 0.49),
	},
	{
		"name": "RockRightMidSmall",
		"kind": "rock",
		"pos": Vector2(102.7, 32.8),
		"size": Vector3(1.35, 0.80, 1.25),
		"rot": -0.4,
		"seed": 30,
		"color": Color(0.66, 0.62, 0.55),
	},
	{"name": "TuftRightMid", "kind": "tuft", "pos": Vector2(104.2, 34.7), "rot": 1.9, "seed": 35},
	# Conjunto 4 (canto frontal esquerdo): perfil baixo para emoldurar sem tapar o Chão.
	{
		"name": "RockFrontLeftHero",
		"kind": "rock",
		"pos": Vector2(-3.5, 63.2),
		"size": Vector3(2.5, 0.85, 2.1),
		"rot": 0.20,
		"seed": 51,
		"color": Color(0.62, 0.59, 0.53),
	},
	{
		"name": "FlowerFrontLeft",
		"kind": "flower",
		"pos": Vector2(1.8, 63.5),
		"rot": 0.5,
		"seed": 46,
		"petal": Color(0.95, 0.82, 0.44),
	},
	# Conjunto 5 (canto frontal direito): perfil baixo com pedra larga e florzinhas.
	{
		"name": "RockFrontRightHero",
		"kind": "rock",
		"pos": Vector2(103.2, 63.2),
		"size": Vector3(2.35, 0.80, 2.0),
		"rot": -0.22,
		"seed": 52,
		"color": Color(0.58, 0.55, 0.50),
	},
	{
		"name": "TuftFrontRight",
		"kind": "tuft",
		"pos": Vector2(99.6, 63.7),
		"rot": 0.1,
		"scale_y": 0.68,
		"seed": 37,
	},
	{
		"name": "FlowerFrontRight",
		"kind": "flower",
		"pos": Vector2(97.1, 63.5),
		"rot": 1.2,
		"seed": 47,
		"petal": Color(0.96, 0.89, 0.68),
	},
]

var _built: bool = false


func _ready() -> void:
	if _built:
		return
	_built = true
	_build_table()
	_build_base()
	_build_ground()
	_build_decorations()


func _build_table() -> void:
	var table := MeshInstance3D.new()
	table.name = "Table"
	table.mesh = Shapes.rounded_box(_TABLE_SIZE, _TABLE_BEVEL, 4)
	var mat := ShaderMaterial.new()
	mat.shader = _WOOD_TABLE_SHADER
	table.material_override = mat
	table.position = Vector3(World.WIDTH * 0.5, TABLE_Y - _TABLE_SIZE.y * 0.5, World.DEPTH * 0.5)
	table.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(table)


func _build_base() -> void:
	var base := MeshInstance3D.new()
	base.name = "Base"
	var base_size := Vector3(World.WIDTH + MARGIN * 2.0, _BASE_HEIGHT, World.DEPTH + MARGIN * 2.0)
	base.mesh = Shapes.rounded_box(base_size, _BASE_BEVEL, 8)
	var mat := ShaderMaterial.new()
	mat.shader = _PAINTED_WOOD_SHADER
	mat.set_shader_parameter("bottom_y", TABLE_Y)
	mat.set_shader_parameter("top_y", TABLE_Y + _BASE_HEIGHT)
	base.material_override = mat
	base.position = Vector3(World.WIDTH * 0.5, TABLE_Y + _BASE_HEIGHT * 0.5, World.DEPTH * 0.5)
	add_child(base)


func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var margin_cover := MARGIN - _GROUND_INSET
	var width := World.WIDTH + margin_cover * 2.0
	var depth := World.DEPTH + margin_cover * 2.0
	ground.mesh = _make_ground_mesh(width, depth, _BASE_BEVEL, _GROUND_TOP_BEVEL, _GROUND_THICKNESS)
	var mat := ShaderMaterial.new()
	mat.shader = _PAINTED_LAWN_SHADER
	mat.set_shader_parameter("world_size", Vector2(World.WIDTH, World.DEPTH))
	ground.material_override = mat
	ground.position = Vector3(World.WIDTH * 0.5, 0.0, World.DEPTH * 0.5)
	# A base abaixo já projeta a sombra na mesa; desligar aqui evita auto-sombreamento no gramado.
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _build_decorations() -> void:
	var container := Node3D.new()
	container.name = "Decorations"
	add_child(container)

	var rock_mat := _vertex_material(0.68)
	var foliage_mat := _vertex_material(0.54)
	var flower_mat := _vertex_material(0.42)
	var tuft_mesh := _make_tuft_mesh()

	for spec in _DECORATIONS:
		var instance := MeshInstance3D.new()
		instance.name = spec["name"]
		var pos: Vector2 = spec["pos"]
		var rot_y: float = spec.get("rot", 0.0)
		var kind: String = spec["kind"]

		if kind == "tree":
			instance.mesh = _make_tree_mesh(int(spec["seed"]))
			instance.material_override = foliage_mat
			instance.position = Vector3(pos.x, 0.0, pos.y)
		elif kind == "rock":
			var rock_size: Vector3 = spec["size"]
			var rock_mesh := Shapes.pebble(rock_size, int(spec["seed"]))
			# Afunda levemente a barriga inferior para a pedra assentar firme no gramado.
			var sunk_y := rock_size.y * 0.26
			instance.mesh = (
				Shapes
				. merge(
					[
						{
							"mesh": rock_mesh,
							"transform": Transform3D(Basis.IDENTITY, Vector3(0.0, sunk_y, 0.0)),
							"color": spec["color"],
						}
					]
				)
			)
			instance.material_override = rock_mat
			instance.position = Vector3(pos.x, 0.0, pos.y)
		elif kind == "tuft":
			instance.mesh = tuft_mesh
			instance.material_override = foliage_mat
			instance.position = Vector3(pos.x, 0.0, pos.y)
			var scale_y: float = spec.get("scale_y", 1.0)
			if not is_equal_approx(scale_y, 1.0):
				instance.scale = Vector3(1.0, scale_y, 1.0)
		elif kind == "flower":
			instance.mesh = _make_flower_mesh(spec["petal"], int(spec["seed"]))
			instance.material_override = flower_mat
			instance.position = Vector3(pos.x, 0.0, pos.y)

		instance.rotation.y = rot_y
		container.add_child(instance)


static func _make_ground_mesh(
	width: float, depth: float, corner_radius: float, top_bevel: float, thickness: float
) -> ArrayMesh:
	# Mantém os cantos horizontais no mesmo raio da Base, achatando apenas o chanfro vertical.
	var source := Shapes.rounded_box(Vector3(width, corner_radius * 2.0, depth), corner_radius, 8)
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var lower_span := maxf(thickness - top_bevel, 0.05)
	var top_normal_scale := corner_radius / maxf(top_bevel, 0.01)
	var bot_normal_scale := corner_radius / lower_span

	for i in vertices.size():
		var v := vertices[i]
		var n := normals[i]
		if v.y >= 0.0:
			var t := v.y / corner_radius
			v.y = -top_bevel + t * top_bevel
			n.y *= top_normal_scale
		else:
			var t := -v.y / corner_radius
			v.y = -top_bevel - t * lower_span
			n.y *= bot_normal_scale
		vertices[i] = v
		normals[i] = n.normalized()

	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _vertex_material(roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = Color.WHITE
	mat.roughness = roughness
	mat.metallic = 0.0
	return mat


static func _make_tree_mesh(seed_value: int) -> ArrayMesh:
	# Árvore compacta de ~9,5 cm com tronco assentado e copa cheia contida na margem (raio <= 2,65).
	var trunk_profile := PackedVector2Array(
		[
			Vector2(0.0, -0.28),
			Vector2(1.02, -0.02),
			Vector2(0.74, 0.85),
			Vector2(0.56, 2.55),
			Vector2(0.68, 4.70),
			Vector2(0.0, 5.15),
		]
	)
	var trunk := Shapes.lathe(trunk_profile, 24)
	var parts: Array = [
		{
			"mesh": trunk,
			"transform": Transform3D.IDENTITY,
			"color": Color(0.42, 0.27, 0.16),
		},
	]

	var canopy_specs := [
		{
			"pos": Vector3(0.0, 6.25, 0.0),
			"size": Vector3(3.9, 3.2, 3.8),
			"seed": seed_value + 1,
			"color": Color(0.24, 0.50, 0.22),
		},
		{
			"pos": Vector3(-1.15, 5.55, 0.72),
			"size": Vector3(2.85, 2.45, 2.75),
			"seed": seed_value + 2,
			"color": Color(0.20, 0.44, 0.21),
		},
		{
			"pos": Vector3(1.15, 5.75, 0.65),
			"size": Vector3(2.8, 2.45, 2.7),
			"seed": seed_value + 3,
			"color": Color(0.30, 0.57, 0.25),
		},
		{
			"pos": Vector3(0.12, 5.65, -1.10),
			"size": Vector3(3.0, 2.5, 2.75),
			"seed": seed_value + 4,
			"color": Color(0.22, 0.47, 0.21),
		},
		{
			"pos": Vector3(-0.78, 7.15, -0.52),
			"size": Vector3(2.8, 2.35, 2.7),
			"seed": seed_value + 5,
			"color": Color(0.29, 0.56, 0.24),
		},
		{
			"pos": Vector3(0.75, 7.25, 0.45),
			"size": Vector3(2.65, 2.25, 2.6),
			"seed": seed_value + 6,
			"color": Color(0.37, 0.63, 0.26),
		},
		{
			"pos": Vector3(-0.10, 8.25, 0.08),
			"size": Vector3(2.85, 2.35, 2.75),
			"seed": seed_value + 7,
			"color": Color(0.43, 0.67, 0.28),
		},
	]
	for puff in canopy_specs:
		(
			parts
			. append(
				{
					"mesh": Shapes.pebble(puff["size"], puff["seed"]),
					"transform": Transform3D(Basis.IDENTITY, puff["pos"]),
					"color": puff["color"],
				}
			)
		)

	# Frutinhos creme-dourado discretos aninhados na superfície externa da copa.
	var bud := Shapes.pebble(Vector3(0.44, 0.40, 0.44), seed_value + 9)
	for bud_pos in [
		Vector3(1.45, 6.75, 1.15),
		Vector3(-1.35, 6.45, 1.25),
		Vector3(0.42, 8.45, 1.05),
		Vector3(-0.85, 8.05, 0.85),
	]:
		(
			parts
			. append(
				{
					"mesh": bud,
					"transform": Transform3D(Basis.IDENTITY, bud_pos),
					"color": Color(0.96, 0.84, 0.56),
				}
			)
		)

	return Shapes.merge(parts)


static func _make_tuft_mesh() -> ArrayMesh:
	var blade_profile := PackedVector2Array(
		[
			Vector2(0.0, -0.18),
			Vector2(0.26, 0.02),
			Vector2(0.22, 0.62),
			Vector2(0.14, 1.20),
			Vector2(0.0, 1.44),
		]
	)
	var blade := Shapes.lathe(blade_profile, 14)
	var parts: Array = []
	var colors := [
		Color(0.27, 0.53, 0.23),
		Color(0.34, 0.60, 0.26),
		Color(0.42, 0.66, 0.28),
	]
	for i in 5:
		var angle := float(i) * TAU / 5.0
		var tilt := 0.34 + float(i % 2) * 0.12
		var scale_y := 0.82 + float(i % 3) * 0.16
		var basis := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, tilt)
		basis = basis.scaled(Vector3(1.0, scale_y, 1.0))
		var offset := Vector3(cos(angle), -0.05, sin(angle)) * 0.18
		(
			parts
			. append(
				{
					"mesh": blade,
					"transform": Transform3D(basis, offset),
					"color": colors[i % colors.size()],
				}
			)
		)
	var center_basis := Basis.from_scale(Vector3(1.05, 1.10, 1.05))
	(
		parts
		. append(
			{
				"mesh": blade,
				"transform": Transform3D(center_basis, Vector3(0.0, -0.04, 0.0)),
				"color": Color(0.44, 0.68, 0.29),
			}
		)
	)
	return Shapes.merge(parts)


static func _make_flower_mesh(petal_color: Color, seed_value: int) -> ArrayMesh:
	var parts: Array = []
	var leaf_mesh := Shapes.pebble(Vector3(0.68, 0.24, 0.44), seed_value + 1)
	var petal_mesh := Shapes.pebble(Vector3(0.28, 0.18, 0.28), seed_value + 2)
	var center_mesh := Shapes.pebble(Vector3(0.24, 0.20, 0.24), seed_value + 3)
	var stem_profile := PackedVector2Array(
		[Vector2(0.0, -0.14), Vector2(0.09, -0.02), Vector2(0.08, 0.55), Vector2(0.0, 0.62)]
	)
	var stem_mesh := Shapes.lathe(stem_profile, 10)

	# Base de folhas arredondadas bem assentada no gramado.
	for i in 4:
		var angle := float(i) * TAU / 4.0 + 0.35
		var basis := Basis(Vector3.UP, angle) * Basis(Vector3.FORWARD, 0.12)
		var pos := Vector3(cos(angle) * 0.38, 0.07, sin(angle) * 0.38)
		(
			parts
			. append(
				{
					"mesh": leaf_mesh,
					"transform": Transform3D(basis, pos),
					"color": Color(0.26, 0.52, 0.24),
				}
			)
		)

	var blossoms := [
		{"offset": Vector3(-0.16, 0.56, 0.12), "scale": 1.0, "tilt": Vector3(0.15, 0.0, 0.12)},
		{"offset": Vector3(0.28, 0.42, -0.18), "scale": 0.82, "tilt": Vector3(-0.18, 0.4, -0.15)},
	]
	for blossom in blossoms:
		var pos: Vector3 = blossom["offset"]
		var s: float = blossom["scale"]
		var stem_xform := Transform3D(
			Basis.from_scale(Vector3(1.0, pos.y / 0.55, 1.0)), Vector3(pos.x, 0.0, pos.z)
		)
		parts.append({"mesh": stem_mesh, "transform": stem_xform, "color": Color(0.30, 0.56, 0.25)})

		var head_basis := Basis.from_euler(blossom["tilt"]).scaled(Vector3.ONE * s)
		(
			parts
			. append(
				{
					"mesh": center_mesh,
					"transform": Transform3D(head_basis, pos + Vector3(0.0, 0.05 * s, 0.0)),
					"color": Color(0.95, 0.78, 0.28),
				}
			)
		)
		for p in 5:
			var angle := float(p) * TAU / 5.0
			var local_dir := Vector3(cos(angle) * 0.22, 0.0, sin(angle) * 0.22)
			(
				parts
				. append(
					{
						"mesh": petal_mesh,
						"transform": Transform3D(head_basis, pos + head_basis * local_dir),
						"color": petal_color,
					}
				)
			)

	return Shapes.merge(parts)
