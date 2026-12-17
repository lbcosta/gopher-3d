class_name PlantShapes
extends RefCounted
# ART-01, ART-09, ART-13, DES-06: monta e guarda em cache as malhas esculpidas de cada Planta
# por tipo e Fase, sempre numa superfície única com cores nos vértices e um material acetinado.

# Semente discreta e fosca, em tom terroso próximo do gramado, com torrões pequenos.
const _COLOR_SEED_BASE := Color(0.37, 0.45, 0.24)
const _COLOR_SEED_TOP := Color(0.45, 0.39, 0.25)
const _COLOR_SEED_CLOD_A := Color(0.41, 0.34, 0.22)
const _COLOR_SEED_CLOD_B := Color(0.48, 0.41, 0.26)

const _COLOR_SOIL_BASE := Color(0.36, 0.34, 0.20)
const _COLOR_SOIL_WARM := Color(0.45, 0.33, 0.21)

const _COLOR_POTATO_BASE := Color(0.69, 0.51, 0.25)
const _COLOR_POTATO_TOP := Color(0.89, 0.72, 0.39)
const _COLOR_POTATO_LEAF_BASE := Color(0.19, 0.39, 0.14)
const _COLOR_POTATO_LEAF_TIP := Color(0.33, 0.56, 0.19)
const _COLOR_CREAM := Color(0.96, 0.93, 0.83)
const _COLOR_POLLEN := Color(0.94, 0.77, 0.27)

const _COLOR_CARROT_BASE := Color(0.81, 0.33, 0.09)
const _COLOR_CARROT_TOP := Color(0.96, 0.52, 0.14)
const _COLOR_CARROT_STEM := Color(0.19, 0.52, 0.19)
const _COLOR_CARROT_LEAF := Color(0.33, 0.69, 0.24)

const _COLOR_RADISH_WHITE := Color(0.95, 0.85, 0.83)
const _COLOR_RADISH_ROSE := Color(0.86, 0.19, 0.42)
const _COLOR_RADISH_TOP := Color(0.94, 0.35, 0.55)
const _COLOR_RADISH_LEAF_BASE := Color(0.16, 0.43, 0.20)
const _COLOR_RADISH_LEAF_TIP := Color(0.26, 0.57, 0.25)

const _COLOR_GRASS_BASE := Color(0.25, 0.47, 0.16)
const _COLOR_GRASS_MID := Color(0.57, 0.75, 0.23)
const _COLOR_GRASS_TIP := Color(0.82, 0.88, 0.32)
const _COLOR_GRASS_WHEAT := Color(0.86, 0.80, 0.35)

# Trevo em verde fresco menos azulado, ainda distinto do gramado mais amarelado.
const _COLOR_CLOVER_BASE := Color(0.16, 0.48, 0.19)
const _COLOR_CLOVER_TIP := Color(0.25, 0.61, 0.24)
const _COLOR_CLOVER_MARK := Color(0.57, 0.81, 0.38)
const _COLOR_CLOVER_STEM := Color(0.18, 0.45, 0.18)

const _COLOR_ALFALFA_STEM := Color(0.22, 0.49, 0.24)
const _COLOR_ALFALFA_LEAF := Color(0.34, 0.63, 0.30)
const _COLOR_ALFALFA_DEEP := Color(0.45, 0.22, 0.71)
const _COLOR_ALFALFA_VIOLET := Color(0.62, 0.38, 0.86)
const _COLOR_ALFALFA_LAVENDER := Color(0.83, 0.66, 0.96)

static var _cache: Dictionary = {}
static var _seed_mesh: ArrayMesh
static var _material: StandardMaterial3D
static var _builders_ready: bool = false
static var _grow_builders: Array[Callable] = []
static var _ready_builders: Array[Callable] = []
static var _bead_sphere: SphereMesh


# Devolve a malha em cache para o tipo e a Fase; a semente é compartilhada entre os seis tipos.
static func mesh(kind: int, stage: int) -> ArrayMesh:
	_ensure_builders()
	if stage == World.PlantStage.SEED:
		return _seed_mesh
	return _cache[Vector2i(kind, stage)]


# Um material PBR acetinado suave com cor por vértice, compartilhado por todas as Plantas (DES-06).
static func material() -> Material:
	if _material != null:
		return _material
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.albedo_color = Color.WHITE
	_material.roughness = 0.58
	_material.metallic_specular = 0.36
	_material.metallic = 0.0
	return _material


static func _ensure_builders() -> void:
	if _builders_ready:
		return
	_builders_ready = true
	_bead_sphere = SphereMesh.new()
	_bead_sphere.radius = 0.5
	_bead_sphere.height = 1.0
	_bead_sphere.radial_segments = 10
	_bead_sphere.rings = 5

	_grow_builders.resize(World.Kind.size())
	_grow_builders[World.Kind.POTATO] = _build_potato_sprout
	_grow_builders[World.Kind.CARROT] = _build_carrot_sprout
	_grow_builders[World.Kind.RADISH] = _build_radish_sprout
	_grow_builders[World.Kind.GRASS] = _build_grass_sprout
	_grow_builders[World.Kind.CLOVER] = _build_clover_sprout
	_grow_builders[World.Kind.ALFALFA] = _build_alfalfa_sprout

	_ready_builders.resize(World.Kind.size())
	_ready_builders[World.Kind.POTATO] = _build_potato_ready
	_ready_builders[World.Kind.CARROT] = _build_carrot_ready
	_ready_builders[World.Kind.RADISH] = _build_radish_ready
	_ready_builders[World.Kind.GRASS] = _build_grass_ready
	_ready_builders[World.Kind.CLOVER] = _build_clover_ready
	_ready_builders[World.Kind.ALFALFA] = _build_alfalfa_ready

	# Pré-aquece todas as malhas uma vez para não gerar geometria no meio de um Frame.
	_seed_mesh = _build_seed()
	for kind: int in World.Kind.values():
		_cache[Vector2i(kind, World.PlantStage.GROWING)] = _grow_builders[kind].call()
		_cache[Vector2i(kind, World.PlantStage.READY)] = _ready_builders[kind].call()


# --- Semente (compartilhada) ---


static func _build_seed() -> ArrayMesh:
	# Montinho baixo, largo e fosco de terra mexida com três torrões visíveis (sem cara de seixo).
	var parts: Array = []
	var mound := _make_soil_mound(1.16, 0.24, 1.06, _COLOR_SEED_BASE, _COLOR_SEED_TOP)
	_add_part(parts, mound, Transform3D.IDENTITY)
	var clods := [
		[Vector3(0.20, 0.11, 0.13), Vector3(0.32, 0.18, 0.27), 111, _COLOR_SEED_CLOD_A],
		[Vector3(-0.22, 0.09, -0.09), Vector3(0.28, 0.16, 0.25), 112, _COLOR_SEED_CLOD_B],
		[Vector3(-0.02, 0.13, -0.18), Vector3(0.24, 0.15, 0.22), 113, _COLOR_SEED_CLOD_A],
	]
	for spec in clods:
		var clod := _make_clod(spec[1], spec[2])
		_add_part(parts, clod, Transform3D(Basis.IDENTITY, spec[0]), spec[3])
	return Shapes.merge(parts)


# --- Batata (POTATO) ---


static func _build_potato_sprout() -> ArrayMesh:
	var parts: Array = []
	var mound := _make_soil_mound(0.84, 0.30, 0.78, _COLOR_SOIL_BASE, _COLOR_SOIL_WARM)
	_add_part(parts, mound, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, 0.0)))

	# Pontinha dourada de tubérculo começando a despontar na terra.
	var nub := _make_soil_mound(0.38, 0.28, 0.32, _COLOR_POTATO_BASE, _COLOR_POTATO_TOP)
	_add_part(parts, nub, Transform3D(Basis.IDENTITY, Vector3(0.17, 0.13, 0.15)))

	var stem := _make_curved_stem(0.48, 0.085, 0.06, 8)
	var stem_xform := Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.0, -0.06))
	_add_part(parts, stem, stem_xform, _COLOR_POTATO_LEAF_BASE)
	var apex := stem_xform * _stem_point(0.48, 0.06, 0.94)

	var leaf := _paint_leaf(
		_make_plump_leaf(0.46, 0.35, 0.13, 0.08, 0.04, 0.03, 0.0, 8),
		_COLOR_POTATO_LEAF_BASE,
		_COLOR_POTATO_LEAF_TIP,
		0.46
	)
	for i in 3:
		var yaw := float(i) * TAU / 3.0 + 0.4
		_add_part(parts, leaf, _leaf_xform(apex, yaw, 0.32, 0.0, Vector3.ONE))
	return Shapes.merge(parts)


static func _build_potato_ready() -> ArrayMesh:
	# Folhagem baixa e cheia com tubérculos dourados grandes bem à mostra de cima.
	var parts: Array = []
	var mound := _make_soil_mound(1.48, 0.36, 1.40, _COLOR_SOIL_BASE, _COLOR_SOIL_WARM)
	_add_part(parts, mound, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)))

	var hero_tuber := _paint_vertical(
		Shapes.pebble(Vector3(1.08, 0.70, 0.84), 201),
		_COLOR_POTATO_BASE,
		_COLOR_POTATO_TOP,
		-0.32,
		0.35
	)
	_add_part(
		parts,
		hero_tuber,
		_xform(Vector3(0.36, 0.35, 0.28), Vector3(0.08, 0.36, -0.10), Vector3.ONE)
	)

	var side_tuber := _paint_vertical(
		Shapes.pebble(Vector3(0.68, 0.50, 0.56), 202),
		_COLOR_POTATO_BASE,
		_COLOR_POTATO_TOP,
		-0.24,
		0.25
	)
	_add_part(
		parts,
		side_tuber,
		_xform(Vector3(-0.34, 0.25, 0.40), Vector3(-0.08, -0.48, 0.08), Vector3.ONE)
	)

	# Ramos curtos ancorados no chão que sustentam a copa baixa atrás dos tubérculos.
	var stem := _make_curved_stem(0.68, 0.095, 0.10, 8)
	for spot in [
		[Vector3(-0.20, 0.0, -0.22), 2.4],
		[Vector3(0.14, 0.0, -0.32), 1.1],
		[Vector3(-0.42, 0.0, 0.02), 3.0],
	]:
		_add_part(
			parts, stem, Transform3D(Basis(Vector3.UP, spot[1]), spot[0]), _COLOR_POTATO_LEAF_BASE
		)

	var leaf := _paint_leaf(
		_make_plump_leaf(0.76, 0.55, 0.18, 0.12, 0.07, 0.04, 0.0, 8),
		_COLOR_POTATO_LEAF_BASE,
		_COLOR_POTATO_LEAF_TIP,
		0.76
	)
	var leaf_specs := [
		[Vector3(-0.20, 0.56, -0.20), 2.20, 0.24, 1.02],
		[Vector3(-0.22, 0.58, -0.18), 3.55, 0.18, 0.96],
		[Vector3(0.12, 0.56, -0.30), 0.95, 0.26, 0.98],
		[Vector3(0.16, 0.52, -0.28), -0.20, 0.16, 0.92],
		[Vector3(-0.40, 0.44, 0.02), 3.10, 0.12, 0.88],
		[Vector3(-0.08, 0.78, -0.26), 1.60, 0.34, 0.86],
		[Vector3(-0.18, 0.76, -0.20), 2.85, 0.30, 0.82],
		[Vector3(0.02, 0.42, -0.36), 1.45, 0.10, 0.94],
	]
	for spec in leaf_specs:
		_add_part(parts, leaf, _leaf_xform(spec[0], spec[1], spec[2], 0.0, Vector3.ONE * spec[3]))

	# Florzinha creme sustentada por haste própria que nasce do Chão, sem flutuar.
	var flower_stem := _make_curved_stem(1.12, 0.062, 0.10, 8)
	var flower_stem_xform := Transform3D(Basis(Vector3.UP, 2.2), Vector3(-0.08, 0.0, -0.18))
	_add_part(parts, flower_stem, flower_stem_xform, _COLOR_POTATO_LEAF_BASE)
	var flower_tip := flower_stem_xform * _stem_point(1.12, 0.10, 0.98)
	_append_small_blossom(parts, flower_tip, _COLOR_CREAM, _COLOR_POLLEN, 1.05)
	return Shapes.merge(parts)


# --- Cenoura (CARROT) ---


static func _build_carrot_sprout() -> ArrayMesh:
	# Broto quase só de rama tenra, com apenas um fio laranja rente à terra.
	var parts: Array = []
	_add_part(
		parts,
		_make_soil_mound(0.68, 0.18, 0.68, _COLOR_SOIL_BASE, _COLOR_SOIL_WARM),
		Transform3D.IDENTITY
	)
	_add_part(parts, _make_carrot_body(0.16, 0.17, 12), Transform3D.IDENTITY)

	var sprig := _make_carrot_frond(0.64, 0.30, 0.25)
	for i in 4:
		var yaw := float(i) * TAU / 4.0 + 0.35
		var s := 0.92 + float(i % 2) * 0.12
		var xform := Transform3D(
			Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(s, s, s)), Vector3(0.0, 0.10, 0.0)
		)
		_add_part(parts, sprig, xform)
	return Shapes.merge(parts)


static func _build_carrot_ready() -> ArrayMesh:
	# Ombro cônico de cenoura mais estreito e alto com sulcos em anel, coroado por rama em pluma.
	var parts: Array = []
	_add_part(
		parts,
		_make_soil_mound(0.92, 0.20, 0.90, _COLOR_SOIL_BASE, _COLOR_SOIL_WARM),
		Transform3D.IDENTITY
	)

	var body_xform := _xform(Vector3.ZERO, Vector3(0.07, 0.0, -0.05), Vector3.ONE)
	_add_part(parts, _make_carrot_body(0.88, 0.39, 16), body_xform)

	var outer_frond := _make_carrot_frond(0.96, 0.72, 0.34)
	var inner_frond := _make_carrot_frond(1.06, 0.36, 0.29)
	var crown_origin := body_xform * Vector3(0.0, 0.78, 0.0)

	for i in 6:
		var yaw := float(i) * TAU / 6.0 + 0.25
		var s := 0.94 + float(i % 2) * 0.08
		_add_part(
			parts,
			outer_frond,
			Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(s, s, s)), crown_origin)
		)

	for i in 3:
		var yaw := float(i) * TAU / 3.0 + 0.78
		_add_part(
			parts,
			inner_frond,
			Transform3D(Basis(Vector3.UP, yaw), crown_origin + Vector3(0.0, 0.04, 0.0))
		)
	return Shapes.merge(parts)


static func _make_carrot_body(height: float, shoulder_r: float, segments: int) -> ArrayMesh:
	# Perfil cônico afinando para baixo dentro da terra e alargando no ombro arredondado no topo.
	var profile := PackedVector2Array(
		[
			Vector2(0.0, -0.22),
			Vector2(shoulder_r * 0.56, -0.04),
			Vector2(shoulder_r * 0.74, height * 0.24),
			Vector2(shoulder_r * 0.90, height * 0.56),
			Vector2(shoulder_r * 1.00, height * 0.80),
			Vector2(shoulder_r * 0.74, height * 0.94),
			Vector2(0.0, height),
		]
	)
	var raw := Shapes.lathe(profile, segments, 2)
	# Três sulcos horizontais suaves em anel característicos da cenoura esculpida.
	var sculpted := Shapes.deform(
		raw,
		func(v: Vector3) -> Vector3:
			var t := clampf(v.y / maxf(height, 0.01), 0.0, 1.0)
			var groove := pow(0.5 - 0.5 * cos(t * TAU * 3.0), 1.5) * sin(t * PI)
			var wave := 1.0 - 0.068 * groove
			return Vector3(v.x * wave, v.y, v.z * wave)
	)
	return _paint_vertical(sculpted, _COLOR_CARROT_BASE, _COLOR_CARROT_TOP, 0.0, height)


static func _make_carrot_frond(height: float, bend: float, leaflet_len: float) -> ArrayMesh:
	# Pluma arqueada da rama com pares de folíolos cheios ao longo da haste até a ponta.
	var parts: Array = []
	_add_part(
		parts, _make_curved_stem(height, 0.065, bend, 8), Transform3D.IDENTITY, _COLOR_CARROT_STEM
	)

	var leaflet := _paint_leaf(
		_make_plump_leaf(
			leaflet_len, leaflet_len * 0.52, leaflet_len * 0.38, 0.04, 0.02, 0.01, 0.0, 8, 2
		),
		_COLOR_CARROT_STEM,
		_COLOR_CARROT_LEAF,
		leaflet_len
	)
	var levels := [0.46, 0.74, 0.94]
	for idx in levels.size():
		var t: float = levels[idx]
		var pt := _stem_point(height, bend, t)
		var sc := 1.08 - float(idx) * 0.16
		for side: float in [-1.0, 1.0]:
			_add_part(
				parts,
				leaflet,
				_leaf_xform(pt, side * 0.82, 0.24 - float(idx) * 0.10, 0.0, Vector3.ONE * sc)
			)
	_add_part(
		parts,
		leaflet,
		_leaf_xform(_stem_point(height, bend, 1.0), 0.0, 0.04, 0.0, Vector3.ONE * 0.82)
	)
	return Shapes.merge(parts)


# --- Rabanete (RADISH) ---


static func _build_radish_sprout() -> ArrayMesh:
	# Broto quase só de folhas verdes jovens, com apenas um fio rosa rente à terra.
	var parts: Array = []
	_add_part(
		parts,
		_make_soil_mound(0.68, 0.18, 0.68, _COLOR_SOIL_BASE, _COLOR_SOIL_WARM),
		Transform3D.IDENTITY
	)
	_add_part(parts, _make_radish_bulb(0.17, 0.19, 12), Transform3D.IDENTITY)

	var petiole := _make_curved_stem(0.24, 0.056, 0.08, 6)
	var leaf := _paint_leaf(
		_make_plump_leaf(0.48, 0.36, 0.13, 0.08, 0.04, 0.03, 0.0, 8),
		_COLOR_RADISH_LEAF_BASE,
		_COLOR_RADISH_LEAF_TIP,
		0.48
	)
	for i in 3:
		var yaw := float(i) * TAU / 3.0 + 0.5
		var p_xform := Transform3D(Basis(Vector3.UP, yaw), Vector3(0.0, 0.10, 0.0))
		_add_part(parts, petiole, p_xform, _COLOR_RADISH_LEAF_BASE)
		_add_part(
			parts,
			leaf,
			_leaf_xform(p_xform * _stem_point(0.24, 0.08, 0.95), yaw, 0.42, 0.0, Vector3.ONE)
		)
	return Shapes.merge(parts)


static func _build_radish_ready() -> ArrayMesh:
	# Bulbo rosa-magenta bem gordo e aberto de cima, emoldurado por folhas largas que abrem para fora.
	var parts: Array = []
	_add_part(
		parts,
		_make_soil_mound(1.16, 0.20, 1.14, _COLOR_SOIL_BASE, _COLOR_SOIL_WARM),
		Transform3D(Basis.IDENTITY, Vector3(0.0, -0.01, 0.0))
	)
	_add_part(parts, _make_radish_bulb(0.92, 0.59, 16), Transform3D.IDENTITY)

	var outer_leaf := _paint_leaf(
		_make_plump_leaf(0.72, 0.56, 0.17, 0.12, 0.08, 0.05, 0.0, 8),
		_COLOR_RADISH_LEAF_BASE,
		_COLOR_RADISH_LEAF_TIP,
		0.72
	)
	var petiole := _make_curved_stem(0.24, 0.072, 0.14, 8)
	# Quatro folhas largas em coroa regular abrindo para fora sem cruzar o bulbo.
	for i in 4:
		var yaw := float(i) * TAU / 4.0 + 0.35
		var dir := _yaw_dir(yaw)
		var p_xform := Transform3D(Basis(Vector3.UP, yaw), dir * 0.10 + Vector3(0.0, 0.78, 0.0))
		_add_part(parts, petiole, p_xform, _COLOR_RADISH_LEAF_BASE)
		_add_part(
			parts,
			outer_leaf,
			_leaf_xform(p_xform * _stem_point(0.24, 0.14, 0.96), yaw, 0.20, 0.0, Vector3.ONE)
		)

	# Duas folhas menores mais eretas no miolo, nascendo e abrindo no mesmo sentido.
	var top_leaf := _paint_leaf(
		_make_plump_leaf(0.48, 0.36, 0.14, 0.08, 0.04, 0.04, 0.0, 8),
		_COLOR_RADISH_LEAF_BASE,
		_COLOR_RADISH_LEAF_TIP,
		0.48
	)
	for i in 2:
		var yaw := 0.85 + float(i) * PI
		var attach := _yaw_dir(yaw) * 0.08 + Vector3(0.0, 0.88, 0.0)
		_add_part(parts, top_leaf, _leaf_xform(attach, yaw, 0.94, 0.0, Vector3.ONE))
	return Shapes.merge(parts)


static func _make_radish_bulb(height: float, radius: float, segments: int) -> ArrayMesh:
	var profile := PackedVector2Array(
		[
			Vector2(0.0, -0.18),
			Vector2(radius * 0.56, -0.06),
			Vector2(radius * 0.94, height * 0.26),
			Vector2(radius * 1.00, height * 0.54),
			Vector2(radius * 0.84, height * 0.80),
			Vector2(radius * 0.46, height * 0.95),
			Vector2(0.0, height),
		]
	)
	var raw := Shapes.lathe(profile, segments, 2)
	# Gradiente típico do rabanete: barriga creme junto ao chão subindo para rosa-magenta intenso.
	return Shapes.colorize(
		raw,
		func(pos: Vector3, normal: Vector3) -> Color:
			var t := clampf(pos.y / maxf(height, 0.01), 0.0, 1.0)
			var rose_t := smoothstep(0.08, 0.30, t)
			var base := _COLOR_RADISH_WHITE.lerp(_COLOR_RADISH_ROSE, rose_t)
			var top_t := smoothstep(0.52, 1.0, t) * 0.65 + clampf(normal.y, 0.0, 1.0) * 0.35
			return base.lerp(_COLOR_RADISH_TOP, top_t * rose_t)
	)


# --- Capim (GRASS) ---


static func _build_grass_sprout() -> ArrayMesh:
	var parts: Array = []
	for spec in [
		[1.08, 0.145, 0.22, 0.2, 0.05],
		[0.96, 0.14, 0.26, 1.75, 0.09],
		[0.90, 0.14, 0.24, 3.35, 0.09],
		[0.94, 0.14, 0.25, 4.95, 0.09],
	]:
		var blade := _make_grass_blade(spec[0], spec[1], spec[2], _COLOR_GRASS_TIP, 8)
		var yaw: float = spec[3]
		var off: float = spec[4]
		_add_part(parts, blade, Transform3D(Basis(Vector3.UP, yaw), _yaw_dir(yaw) * off))
	return Shapes.merge(parts)


static func _build_grass_ready() -> ArrayMesh:
	# Tufo alto (~2,6 cm) de lâminas gordinhas, arredondadas e curvadas em chafariz para fora.
	var parts: Array = []
	for i in 6:
		var yaw := float(i) * TAU / 6.0 + 0.18
		var h := 1.66 + float(i % 3) * 0.16
		var bend := 0.56 + float(i % 2) * 0.08
		var tip_col := _COLOR_GRASS_WHEAT if i % 3 == 0 else _COLOR_GRASS_TIP
		var blade := _make_grass_blade(h, 0.215, bend, tip_col, 8)
		_add_part(parts, blade, Transform3D(Basis(Vector3.UP, yaw), _yaw_dir(yaw) * 0.15))

	for i in 4:
		var yaw := float(i) * TAU / 4.0 + 0.62
		var h := 2.18 + float(i % 2) * 0.18
		var bend := 0.40 + float(i % 2) * 0.06
		var blade := _make_grass_blade(h, 0.205, bend, _COLOR_GRASS_TIP, 8)
		_add_part(parts, blade, Transform3D(Basis(Vector3.UP, yaw), _yaw_dir(yaw) * 0.09))

	for spec in [
		[2.66, 0.22, 0.45, 0.04, _COLOR_GRASS_TIP],
		[2.52, 0.26, 2.65, 0.05, _COLOR_GRASS_WHEAT],
		[2.42, 0.24, 4.70, 0.05, _COLOR_GRASS_TIP],
	]:
		var blade := _make_grass_blade(spec[0], 0.195, spec[1], spec[4], 8)
		var yaw: float = spec[2]
		var off: float = spec[3]
		_add_part(parts, blade, Transform3D(Basis(Vector3.UP, yaw), _yaw_dir(yaw) * off))
	return Shapes.merge(parts)


static func _make_grass_blade(
	height: float, base_radius: float, bend: float, tip_color: Color, segments: int
) -> ArrayMesh:
	var blade := _make_curved_blade(height, base_radius, bend, 0.68, segments)
	return Shapes.colorize(
		blade,
		func(pos: Vector3, _normal: Vector3) -> Color:
			var t := clampf(pos.y / maxf(height, 0.01), 0.0, 1.0)
			if t < 0.50:
				return _COLOR_GRASS_BASE.lerp(_COLOR_GRASS_MID, smoothstep(0.0, 0.50, t))
			return _COLOR_GRASS_MID.lerp(tip_color, smoothstep(0.45, 1.0, t))
	)


# --- Trevo (CLOVER) ---


static func _build_clover_sprout() -> ArrayMesh:
	var parts: Array = []
	var lobe := _make_clover_lobe(0.36, 0.30, 0.12)
	_append_clover_leaf(parts, lobe, Vector3.ZERO, 0.54, 0.08, 0.45, 0.12, 0.10, 1.0)
	return Shapes.merge(parts)


static func _build_clover_ready() -> ArrayMesh:
	# Cinco folhas de trevo separadas em alturas diferentes, viradas para cima, cada uma com
	# três lóbulos redondos e grossos encontrando-se no centro e mostrando a marca clara.
	var parts: Array = []
	var lobe := _make_clover_lobe(0.48, 0.41, 0.15)
	for spec in [
		[Vector3(0.0, 0.0, 0.0), 1.00, 0.06, 0.35, 0.08, 1.04],
		[Vector3(-0.14, 0.0, 0.10), 0.70, 0.44, 2.48, 0.18, 0.92],
		[Vector3(0.14, 0.0, 0.10), 0.58, 0.46, -0.62, 0.20, 0.88],
		[Vector3(-0.12, 0.0, -0.12), 0.82, 0.42, 3.85, 0.16, 0.90],
		[Vector3(0.12, 0.0, -0.12), 0.74, 0.42, 0.78, 0.16, 0.88],
	]:
		_append_clover_leaf(parts, lobe, spec[0], spec[1], spec[2], spec[3], spec[4], 0.10, spec[5])

	# Florzinha creme de trevo sobre haste própria entre as folhas de trás.
	var flower_stem := _make_curved_stem(1.14, 0.055, 0.22, 8)
	var stem_xform := Transform3D(Basis(Vector3.UP, 1.38), Vector3(0.10, 0.0, -0.12))
	_add_part(parts, flower_stem, stem_xform, _COLOR_CLOVER_STEM)
	_append_small_blossom(
		parts, stem_xform * _stem_point(1.14, 0.22, 0.98), _COLOR_CREAM, _COLOR_POLLEN, 0.96
	)
	return Shapes.merge(parts)


static func _make_clover_lobe(length: float, width: float, thickness: float) -> ArrayMesh:
	# Lóbulo obovado bem redondo e gordinho que afina no encontro central, deixando os 3 lóbulos
	# bem recortados e distintos de cima, com entalhe suave e marca clara no miolo.
	var profile := PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(0.12, 0.12),
			Vector2(0.32, 0.38),
			Vector2(0.49, 0.68),
			Vector2(0.44, 0.88),
			Vector2(0.0, 1.0),
		]
	)
	var base := Shapes.lathe(profile, 10, 2)
	var sculpted := Shapes.deform(
		base,
		func(v: Vector3) -> Vector3:
			var u := clampf(v.y, 0.0, 1.0)
			var x := u * length
			var z := -v.z * width
			var y := v.x * thickness
			# Entalhe discreto de coração na ponta externa sem achatar o contorno redondo.
			var center_mask := exp(-pow(v.z * 3.8, 2.0))
			x -= 0.06 * length * pow(u, 3.2) * center_mask
			y += 0.03 * sin(u * PI) + 0.025 * (v.z * v.z * 4.0) * sin(u * PI)
			return Vector3(x, y, z)
	)
	return Shapes.colorize(
		sculpted,
		func(pos: Vector3, normal: Vector3) -> Color:
			var u := clampf(pos.x / maxf(length, 0.01), 0.0, 1.0)
			var base_col := _COLOR_CLOVER_BASE.lerp(_COLOR_CLOVER_TIP, smoothstep(0.12, 0.92, u))
			# Marca clara em arco no miolo de cada lóbulo, visível de cima.
			var v := absf(pos.z) / maxf(width * 0.5, 0.01)
			var ring := absf(u - 0.44 + v * v * 0.12)
			var mark := (1.0 - smoothstep(0.05, 0.18, ring)) * smoothstep(0.05, 0.55, normal.y)
			return base_col.lerp(_COLOR_CLOVER_MARK, mark * 0.80)
	)


static func _append_clover_leaf(
	parts: Array,
	lobe: ArrayMesh,
	base_pos: Vector3,
	height: float,
	bend: float,
	yaw: float,
	outward_tilt: float,
	cup_pitch: float,
	leaf_scale: float
) -> void:
	var stem_xform := Transform3D(Basis(Vector3.UP, yaw), base_pos)
	_add_part(parts, _make_curved_stem(height, 0.056, bend, 8), stem_xform, _COLOR_CLOVER_STEM)
	var apex := stem_xform * _stem_point(height, bend, 0.98)
	# Inclina a folha levemente para fora seguindo a curva da haste, mantendo a face voltada ao céu.
	var leaf_basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -outward_tilt)
	for i in 3:
		var local_yaw := float(i) * TAU / 3.0 + 0.52
		var local_basis := (
			Basis(Vector3.UP, local_yaw)
			* Basis(Vector3.BACK, cup_pitch)
			* Basis.from_scale(Vector3.ONE * leaf_scale)
		)
		_add_part(parts, lobe, Transform3D(leaf_basis * local_basis, apex))


# --- Alfafa (ALFALFA) ---


static func _build_alfalfa_sprout() -> ArrayMesh:
	var parts: Array = []
	var leaf := _paint_leaf(
		_make_plump_leaf(0.34, 0.24, 0.11, 0.05, 0.02, 0.02, 0.0, 8, 2),
		_COLOR_ALFALFA_STEM,
		_COLOR_ALFALFA_LEAF,
		0.34
	)
	for spec in [[0.92, 0.18, 0.4], [0.80, 0.24, 2.5], [0.74, 0.22, 4.6]]:
		var h: float = spec[0]
		var bend: float = spec[1]
		var yaw: float = spec[2]
		var s_xform := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
		_add_part(parts, _make_curved_stem(h, 0.064, bend, 8), s_xform, _COLOR_ALFALFA_STEM)
		var mid := s_xform * _stem_point(h, bend, 0.52)
		for side: float in [-1.0, 1.0]:
			_add_part(parts, leaf, _leaf_xform(mid, yaw + side * 0.9, 0.22, 0.0, Vector3.ONE))
		var tip := s_xform * _stem_point(h, bend, 1.0)
		_add_part(
			parts,
			_bead_sphere,
			_xform(tip + Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3(0.20, 0.24, 0.20)),
			_COLOR_ALFALFA_VIOLET
		)
	return Shapes.merge(parts)


static func _build_alfalfa_ready() -> ArrayMesh:
	# Ramos esguios (~2,2 cm) com folhas verdes e cachos cheios de flores roxas e lilases no alto.
	var parts: Array = []
	var base_leaf := _paint_leaf(
		_make_plump_leaf(0.58, 0.38, 0.15, 0.09, 0.05, 0.03, 0.0, 8),
		_COLOR_ALFALFA_STEM,
		_COLOR_ALFALFA_LEAF,
		0.58
	)
	var mid_leaf := _paint_leaf(
		_make_plump_leaf(0.40, 0.26, 0.12, 0.06, 0.03, 0.02, 0.0, 8, 2),
		_COLOR_ALFALFA_STEM,
		_COLOR_ALFALFA_LEAF,
		0.40
	)

	# Roseta baixa de folhas ancorando a alfafa no gramado.
	for i in 5:
		var yaw := float(i) * TAU / 5.0 + 0.3
		_add_part(
			parts, base_leaf, _leaf_xform(Vector3(0.0, 0.14, 0.0), yaw, 0.20, 0.0, Vector3.ONE)
		)

	for spec in [
		[1.84, 0.14, 0.40, 0.04, 1.24, 601],
		[1.60, 0.44, 1.55, 0.10, 1.08, 602],
		[1.52, 0.48, 3.05, 0.10, 1.06, 603],
		[1.64, 0.44, 4.45, 0.10, 1.10, 604],
		[1.42, 0.46, 5.75, 0.10, 1.02, 605],
	]:
		var h: float = spec[0]
		var bend: float = spec[1]
		var yaw: float = spec[2]
		var off: float = spec[3]
		var s_xform := Transform3D(Basis(Vector3.UP, yaw), _yaw_dir(yaw) * off)
		_add_part(parts, _make_curved_stem(h, 0.075, bend, 8), s_xform, _COLOR_ALFALFA_STEM)
		var mid := s_xform * _stem_point(h, bend, 0.52)
		for side: float in [-1.0, 1.0]:
			_add_part(parts, mid_leaf, _leaf_xform(mid, yaw + side * 0.95, 0.22, 0.0, Vector3.ONE))
		_append_purple_cluster(parts, s_xform * _stem_point(h, bend, 1.0), spec[4], spec[5])
	return Shapes.merge(parts)


static func _append_purple_cluster(
	parts: Array, tip: Vector3, cluster_scale: float, seed_value: int
) -> void:
	# Cacho de botões arredondados e lisos em camadas de roxo profundo até lilás claro no topo.
	var s := cluster_scale
	var base_size := Vector3(0.28, 0.25, 0.28) * s
	for i in 3:
		var angle := float(i) * TAU / 3.0 + float(seed_value) * 0.3
		var pos := tip + Vector3(cos(angle) * 0.13 * s, 0.03 * s, sin(angle) * 0.13 * s)
		_add_part(
			parts, _bead_sphere, _xform(pos, Vector3.ZERO, base_size * 0.98), _COLOR_ALFALFA_DEEP
		)
	for i in 2:
		var angle := float(i) * PI + float(seed_value) * 0.5 + 0.6
		var pos := tip + Vector3(cos(angle) * 0.09 * s, 0.18 * s, sin(angle) * 0.09 * s)
		_add_part(
			parts, _bead_sphere, _xform(pos, Vector3.ZERO, base_size * 0.94), _COLOR_ALFALFA_VIOLET
		)
	_add_part(
		parts,
		_bead_sphere,
		_xform(tip + Vector3(0.0, 0.29 * s, 0.0), Vector3.ZERO, base_size * 0.90),
		_COLOR_ALFALFA_LAVENDER
	)


# --- Oficina de formas orgânicas ---


static func _add_part(
	parts: Array, part_mesh: Mesh, xform: Transform3D, color: Color = Color.WHITE
) -> void:
	parts.append({"mesh": part_mesh, "transform": xform, "color": color})


static func _make_soil_mound(
	width: float, height: float, depth: float, bottom_color: Color, top_color: Color
) -> ArrayMesh:
	var half_h := height * 0.5
	var profile := PackedVector2Array(
		[
			Vector2(0.0, -half_h),
			Vector2(0.46, -half_h * 0.45),
			Vector2(0.50, 0.02),
			Vector2(0.36, half_h * 0.72),
			Vector2(0.0, half_h),
		]
	)
	var raw := Shapes.lathe(profile, 14, 2)
	var shaped := Shapes.deform(
		raw,
		func(v: Vector3) -> Vector3:
			var angle := atan2(v.z, v.x)
			var wobble := 1.0 + 0.05 * sin(angle * 3.0 + 0.7) + 0.03 * cos(angle * 5.0 - 0.4)
			return Vector3(v.x * width * wobble, v.y, v.z * depth * wobble)
	)
	return _paint_vertical(shaped, bottom_color, top_color, -half_h, half_h)


static func _make_clod(size: Vector3, seed_value: int) -> ArrayMesh:
	# Torrão de terra orgânico e liso com contorno levemente irregular.
	var profile := PackedVector2Array(
		[
			Vector2(0.0, -0.5),
			Vector2(0.44, -0.30),
			Vector2(0.50, 0.04),
			Vector2(0.38, 0.36),
			Vector2(0.0, 0.5),
		]
	)
	var raw := Shapes.lathe(profile, 10, 2)
	var phase := float(seed_value) * 1.37
	return Shapes.deform(
		raw,
		func(v: Vector3) -> Vector3:
			var angle := atan2(v.z, v.x)
			var bump := (
				1.0
				+ 0.11 * sin(angle * 2.0 + phase)
				+ 0.07 * cos(angle * 3.0 - phase * 0.7)
				+ 0.06 * sin(v.y * 5.0 + phase)
			)
			return Vector3(v.x * size.x * bump, v.y * size.y, v.z * size.z * bump)
	)


static func _append_small_blossom(
	parts: Array, center: Vector3, petal_color: Color, core_color: Color, blossom_scale: float
) -> void:
	var s := blossom_scale
	_add_part(
		parts,
		_bead_sphere,
		_xform(center + Vector3(0.0, 0.03 * s, 0.0), Vector3.ZERO, Vector3(0.14, 0.12, 0.14) * s),
		core_color
	)
	for i in 5:
		var angle := float(i) * TAU / 5.0
		var offset := Vector3(cos(angle) * 0.12 * s, 0.0, sin(angle) * 0.12 * s)
		_add_part(
			parts,
			_bead_sphere,
			_xform(center + offset, Vector3(0.0, -angle, 0.0), Vector3(0.16, 0.11, 0.14) * s),
			petal_color
		)


static func _make_plump_leaf(
	length: float,
	width: float,
	thickness: float,
	arch: float,
	droop: float,
	cup: float,
	notch: float = 0.0,
	segments: int = 8,
	subdivisions: int = 2
) -> ArrayMesh:
	# Folha volumosa com espessura e borda arredondada, estendendo-se de x = 0 até x = length.
	var profile := PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(0.24, 0.08),
			Vector2(0.46, 0.36),
			Vector2(0.50, 0.68),
			Vector2(0.38, 0.90),
			Vector2(0.0, 1.0),
		]
	)
	var base := Shapes.lathe(profile, segments, subdivisions)
	return Shapes.deform(
		base,
		func(v: Vector3) -> Vector3:
			var u := clampf(v.y, 0.0, 1.0)
			var x := u * length
			var z := -v.z * width
			var y := v.x * thickness
			if notch > 0.0:
				var center_mask := exp(-pow(v.z * 3.4, 2.0))
				x -= notch * length * pow(u, 3.0) * center_mask
			y += arch * sin(u * PI) - droop * u * u
			y += cup * (v.z * v.z * 4.0) * sin(u * PI)
			return Vector3(x, y, z)
	)


static func _make_curved_blade(
	height: float, base_radius: float, bend: float, flatten_z: float, segments: int
) -> ArrayMesh:
	# Lâmina espessa com ponta macia e arredondada para combinar com a estética de maquete.
	var profile := PackedVector2Array(
		[
			Vector2(0.0, -0.14),
			Vector2(base_radius * 1.06, -0.02),
			Vector2(base_radius * 0.96, height * 0.30),
			Vector2(base_radius * 0.72, height * 0.66),
			Vector2(base_radius * 0.42, height * 0.89),
			Vector2(0.0, height),
		]
	)
	var raw := Shapes.lathe(profile, segments, 2)
	return Shapes.deform(
		raw,
		func(v: Vector3) -> Vector3:
			var t := clampf(v.y / maxf(height, 0.01), 0.0, 1.0)
			var curve_x := bend * t * t
			var droop_y := -absf(bend) * 0.18 * t * t * t
			return Vector3(v.x + curve_x, v.y + droop_y, v.z * flatten_z)
	)


static func _make_curved_stem(
	height: float, radius: float, bend: float, segments: int
) -> ArrayMesh:
	var profile := PackedVector2Array(
		[
			Vector2(0.0, -0.14),
			Vector2(radius * 1.12, -0.02),
			Vector2(radius * 0.96, height * 0.45),
			Vector2(radius * 0.84, height * 0.92),
			Vector2(0.0, height),
		]
	)
	var raw := Shapes.lathe(profile, segments, 1)
	return Shapes.deform(
		raw,
		func(v: Vector3) -> Vector3:
			var t := clampf(v.y / maxf(height, 0.01), 0.0, 1.0)
			var curve_x := bend * t * t
			var droop_y := -absf(bend) * 0.14 * t * t * t
			return Vector3(v.x + curve_x, v.y + droop_y, v.z)
	)


static func _stem_point(height: float, bend: float, t: float) -> Vector3:
	return Vector3(bend * t * t, height * t - absf(bend) * 0.14 * t * t * t, 0.0)


# Em Godot (Y para cima), Basis(Vector3.UP, yaw) leva +X para (cos yaw, 0, -sin yaw).
static func _yaw_dir(yaw: float) -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


static func _paint_vertical(
	source: ArrayMesh, bottom_color: Color, top_color: Color, y_min: float, y_max: float
) -> ArrayMesh:
	var span := maxf(y_max - y_min, 0.01)
	return Shapes.colorize(
		source,
		func(pos: Vector3, normal: Vector3) -> Color:
			var t := clampf((pos.y - y_min) / span, 0.0, 1.0)
			var lit := clampf(normal.y * 0.5 + 0.5, 0.0, 1.0)
			return bottom_color.lerp(top_color, clampf(t * 0.80 + lit * 0.20, 0.0, 1.0))
	)


static func _paint_leaf(
	source: ArrayMesh, base_color: Color, tip_color: Color, length: float
) -> ArrayMesh:
	var span := maxf(length, 0.01)
	return Shapes.colorize(
		source,
		func(pos: Vector3, normal: Vector3) -> Color:
			var u := clampf(pos.x / span, 0.0, 1.0)
			var top_lit := clampf(normal.y * 0.5 + 0.5, 0.0, 1.0)
			return base_color.lerp(tip_color, clampf(u * 0.78 + top_lit * 0.22, 0.0, 1.0))
	)


static func _leaf_xform(
	pos: Vector3, yaw: float, pitch: float, roll: float, leaf_scale: Vector3
) -> Transform3D:
	# Rotaciona a folha (estendida em +x) em rumo Y, depois inclina para cima em Z e rola em X.
	var basis := (
		Basis(Vector3.UP, yaw)
		* Basis(Vector3.BACK, pitch)
		* Basis(Vector3.RIGHT, roll)
		* Basis.from_scale(leaf_scale)
	)
	return Transform3D(basis, pos)


static func _xform(pos: Vector3, rot: Vector3, part_scale: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(part_scale), pos)
