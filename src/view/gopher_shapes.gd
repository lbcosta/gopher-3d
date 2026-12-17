class_name GopherShapes
extends RefCounted
# ART-01, ART-06, ART-07, ART-13, DES-06: monta e guarda em cache as malhas de resina
# da Figurinha do Gopher por Fase e Cor, sempre em escala de adulto com frente em +x.

const _ADULT_HEIGHT := 3.52
const _BABY_HEIGHT := 3.18

const _COLOR_EYE_WHITE := Color(0.95, 0.94, 0.90)
const _COLOR_PUPIL := Color(0.10, 0.10, 0.14)
const _COLOR_GLINT := Color(0.97, 0.96, 0.93)
const _COLOR_CLOSED_EYE := Color(0.16, 0.13, 0.12)
const _COLOR_SNOUT := Color(0.88, 0.74, 0.56)
const _COLOR_NOSE := Color(0.17, 0.12, 0.10)
const _COLOR_TOOTH := Color(0.96, 0.94, 0.88)
const _COLOR_LIMB := Color(0.89, 0.76, 0.59)
const _COLOR_BELLY_TINT := Color(0.96, 0.92, 0.84)
const _COLOR_INNER_EAR_TINT := Color(0.95, 0.89, 0.80)

static var _body_cache: Dictionary = {}
static var _face_cache: Dictionary = {}
static var _material: StandardMaterial3D
static var _primitives_ready: bool = false

static var _adult_bean: ArrayMesh
static var _baby_bean: ArrayMesh
static var _snout_sphere: SphereMesh
static var _nose_sphere: SphereMesh
static var _tooth_capsule: CapsuleMesh
static var _ear_sphere: SphereMesh
static var _inner_ear_sphere: SphereMesh
static var _tail_capsule: CapsuleMesh
static var _hand_capsule: CapsuleMesh
static var _foot_sphere: SphereMesh
static var _eye_sphere: SphereMesh
static var _pupil_sphere: SphereMesh
static var _glint_sphere: SphereMesh
static var _closed_eye_arc: ArrayMesh


# Malha do boneco sem os olhos, numa superfície só com as cores nos vértices.
static func body(stage: int, coat: int) -> ArrayMesh:
	var normalized_stage := _normalize_stage(stage)
	var key := Vector2i(normalized_stage, coat)
	if _body_cache.has(key):
		return _body_cache[key]
	_ensure_primitives()
	var built := _build_body(normalized_stage, coat)
	_body_cache[key] = built
	return built


# Olhos e pálpebras numa malha separada para o Humor trocar na E3.
static func face(stage: int) -> ArrayMesh:
	var key := _face_stage_key(stage)
	if _face_cache.has(key):
		return _face_cache[key]
	_ensure_primitives()
	var built: ArrayMesh
	if key == Gopher.Stage.BABY:
		built = _build_baby_face()
	elif key == Gopher.Stage.CHILD:
		built = _build_open_face(1.10)
	else:
		built = _build_open_face(1.0)
	_face_cache[key] = built
	return built


# Um material de resina pintada compartilhado por todas as Figurinhas (DES-06).
static func material() -> Material:
	if _material != null:
		return _material
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.albedo_color = Color.WHITE
	_material.roughness = 0.45
	_material.metallic = 0.0
	_material.clearcoat_enabled = true
	_material.clearcoat = 0.25
	_material.clearcoat_roughness = 0.34
	return _material


static func _face_stage_key(stage: int) -> int:
	if stage == Gopher.Stage.BABY:
		return Gopher.Stage.BABY
	if stage == Gopher.Stage.CHILD:
		return Gopher.Stage.CHILD
	return Gopher.Stage.ADULT


static func _normalize_stage(stage: int) -> int:
	if stage == Gopher.Stage.BABY:
		return Gopher.Stage.BABY
	if stage == Gopher.Stage.CHILD:
		return Gopher.Stage.CHILD
	if stage == Gopher.Stage.TEEN:
		return Gopher.Stage.TEEN
	return Gopher.Stage.ADULT


static func _build_body(stage: int, coat: int) -> ArrayMesh:
	var coat_color := Palette.COATS[coat]
	var belly_color := coat_color.lerp(_COLOR_BELLY_TINT, 0.52)
	var inner_ear_color := coat_color.lerp(_COLOR_INNER_EAR_TINT, 0.56)
	var parts: Array = []

	if stage == Gopher.Stage.BABY:
		var baby_painted := _paint_bean(_baby_bean, coat_color, belly_color, true)
		parts.append({"mesh": baby_painted, "transform": Transform3D.IDENTITY})
		_append_snout_and_nose(parts, true)
		return Shapes.merge(parts)

	var adult_painted := _paint_bean(_adult_bean, coat_color, belly_color, false)
	parts.append({"mesh": adult_painted, "transform": Transform3D.IDENTITY})
	_append_snout_and_nose(parts, false)
	(
		parts
		. append(
			{
				"mesh": _tail_capsule,
				"transform":
				_xform(Vector3(-1.08, 0.50, 0.0), Vector3(0.0, 0.0, 1.02), Vector3.ONE),
				"color": coat_color,
			}
		)
	)

	if stage == Gopher.Stage.TEEN or stage == Gopher.Stage.ADULT:
		_append_ears(parts, coat_color, inner_ear_color)
		_append_teeth(parts)

	if stage == Gopher.Stage.ADULT:
		_append_limbs(parts)

	return Shapes.merge(parts)


static func _paint_bean(
	bean: ArrayMesh, coat_color: Color, belly_color: Color, is_baby: bool
) -> ArrayMesh:
	# Barriga pintada em degradê suave nos vértices do próprio feijão, alta e larga.
	var y_center := 1.08 if is_baby else 1.24
	var ry := 0.78 if is_baby else 0.90
	var rz := 0.84 if is_baby else 0.86
	return Shapes.colorize(
		bean,
		func(pos: Vector3, normal: Vector3) -> Color:
			var front := smoothstep(0.08, 0.50, normal.x)
			if front <= 0.001 or pos.x <= 0.0:
				return coat_color
			var dy := (pos.y - y_center) / ry
			var dz := pos.z / rz
			var dist := sqrt(dy * dy + dz * dz)
			var weight := (1.0 - smoothstep(0.56, 1.08, dist)) * front
			return coat_color.lerp(belly_color, weight)
	)


static func _append_snout_and_nose(parts: Array, is_baby: bool) -> void:
	var y_snout := 1.66 if is_baby else 1.84
	var x_snout := 1.04 if is_baby else 1.10
	var z_cheek := 0.15 if is_baby else 0.18
	var snout_scale := Vector3(0.74, 0.66, 0.86) if is_baby else Vector3(0.88, 0.76, 0.98)
	for side in [-1.0, 1.0]:
		(
			parts
			. append(
				{
					"mesh": _snout_sphere,
					"transform":
					_xform(Vector3(x_snout, y_snout, z_cheek * side), Vector3.ZERO, snout_scale),
					"color": _COLOR_SNOUT,
				}
			)
		)
	var nose_pos := Vector3(1.22, 1.79, 0.0) if is_baby else Vector3(1.36, 1.98, 0.0)
	var nose_scale := Vector3(0.74, 0.64, 1.06) if is_baby else Vector3(0.82, 0.70, 1.18)
	(
		parts
		. append(
			{
				"mesh": _nose_sphere,
				"transform": _xform(nose_pos, Vector3.ZERO, nose_scale),
				"color": _COLOR_NOSE,
			}
		)
	)


static func _append_ears(parts: Array, coat_color: Color, inner_color: Color) -> void:
	for side in [-1.0, 1.0]:
		var ear_rot := Vector3(-0.36 * side, -0.18 * side, 0.0)
		(
			parts
			. append(
				{
					"mesh": _ear_sphere,
					"transform":
					_xform(Vector3(-0.02, 3.22, 0.84 * side), ear_rot, Vector3(0.56, 0.96, 0.94)),
					"color": coat_color,
				}
			)
		)
		(
			parts
			. append(
				{
					"mesh": _inner_ear_sphere,
					"transform":
					_xform(Vector3(0.08, 3.21, 0.82 * side), ear_rot, Vector3(0.45, 0.82, 0.80)),
					"color": inner_color,
				}
			)
		)


static func _append_teeth(parts: Array) -> void:
	for side in [-1.0, 1.0]:
		(
			parts
			. append(
				{
					"mesh": _tooth_capsule,
					"transform":
					_xform(
						Vector3(1.25, 1.50, 0.118 * side),
						Vector3(0.0, 0.0, 0.06),
						Vector3(0.70, 1.0, 1.0)
					),
					"color": _COLOR_TOOTH,
				}
			)
		)


static func _append_limbs(parts: Array) -> void:
	for side in [-1.0, 1.0]:
		(
			parts
			. append(
				{
					"mesh": _hand_capsule,
					"transform":
					_xform(
						Vector3(0.46, 1.38, 1.04 * side),
						Vector3(0.22 * side, 0.24 * side, -0.68),
						Vector3(0.96, 1.0, 0.88)
					),
					"color": _COLOR_LIMB,
				}
			)
		)
		# Pés achatados com base exatamente em y = 0 para apoiar firme no Chão.
		(
			parts
			. append(
				{
					"mesh": _foot_sphere,
					"transform":
					_xform(
						Vector3(0.58, 0.221, 0.50 * side),
						Vector3(0.0, -0.22 * side, 0.0),
						Vector3(1.42, 0.65, 0.90)
					),
					"color": _COLOR_LIMB,
				}
			)
		)


static func _build_open_face(eye_scale: float) -> ArrayMesh:
	var parts: Array = []
	# Olhos de bola redondos e cheios (~72% da altura), quase sem tombar para trás para que o
	# topo de cada olho forme um arco redondo (∩ ∩) sem ser cortado em V pela testa (ART-06).
	var eye_y := 2.52 if eye_scale > 1.0 else 2.55
	var eye_z := 0.44 if eye_scale > 1.0 else 0.42
	var eye_x := 0.76 if eye_scale > 1.0 else 0.77
	var eye_radii := Vector3(0.80, 0.96, 0.92) * eye_scale
	var pupil_scale := Vector3(0.50, 1.0, 1.0) * eye_scale
	var glint_scale := Vector3(0.50, 1.0, 1.0) * eye_scale

	for side: float in [-1.0, 1.0]:
		var eye_rot := Basis(Vector3.UP, -0.09 * side) * Basis(Vector3.BACK, 0.14)
		var eye_frame := Transform3D(eye_rot, Vector3(eye_x, eye_y, eye_z * side))
		var eye_xform := eye_frame * Transform3D(Basis.from_scale(eye_radii), Vector3.ZERO)
		parts.append({"mesh": _eye_sphere, "transform": eye_xform, "color": _COLOR_EYE_WHITE})

		# Pupila grande (~48% do olho) voltada ~36° para cima na calota da bola branca,
		# encarando a câmera a 50° como um círculo cheio e curioso sem branco cobrindo o topo.
		var gaze_rot := Basis(Vector3.UP, -0.04 * side) * Basis(Vector3.BACK, 0.62)
		var pupil_center := gaze_rot * Vector3(0.37 * eye_scale, 0.0, -0.04 * side * eye_scale)
		var pupil_frame := Transform3D(gaze_rot, Vector3(eye_x, eye_y, eye_z * side) + pupil_center)
		var pupil_xform := pupil_frame * Transform3D(Basis.from_scale(pupil_scale), Vector3.ZERO)
		parts.append({"mesh": _pupil_sphere, "transform": pupil_xform, "color": _COLOR_PUPIL})

		# Ponto de brilho no alto, do mesmo lado nas duas pupilas, como reflexo da luz do estúdio.
		var glint_local := Vector3(0.11 * eye_scale, 0.115 * eye_scale, -0.06 * eye_scale)
		var glint_xform := pupil_frame * Transform3D(Basis.from_scale(glint_scale), glint_local)
		parts.append({"mesh": _glint_sphere, "transform": glint_xform, "color": _COLOR_GLINT})
	return Shapes.merge(parts)


static func _build_baby_face() -> ArrayMesh:
	var parts: Array = []
	for side in [-1.0, 1.0]:
		# Dois arcos fechados e arredondados acompanhando a bochecha do feijão bebê (ART-07).
		var arc_rot := Vector3(0.0, -0.32 * side, 0.14)
		var arc_xform := _xform(Vector3(0.84, 2.50, 0.44 * side), arc_rot, Vector3(0.85, 1.0, 1.0))
		parts.append({"mesh": _closed_eye_arc, "transform": arc_xform, "color": _COLOR_CLOSED_EYE})
	return Shapes.merge(parts)


static func _ensure_primitives() -> void:
	if _primitives_ready:
		return
	_primitives_ready = true
	_adult_bean = _make_bean_mesh(false)
	_baby_bean = _make_bean_mesh(true)
	_snout_sphere = _sphere(0.31, 14, 8)
	_nose_sphere = _sphere(0.15, 12, 6)
	_tooth_capsule = _capsule(0.118, 0.54, 10, 6)
	_ear_sphere = _sphere(0.33, 12, 7)
	_inner_ear_sphere = _sphere(0.20, 10, 6)
	_tail_capsule = _capsule(0.20, 0.56, 10, 6)
	_hand_capsule = _capsule(0.22, 0.78, 10, 6)
	_foot_sphere = _sphere(0.34, 12, 7)
	_eye_sphere = _sphere(0.54, 18, 10)
	_pupil_sphere = _sphere(0.26, 14, 8)
	_glint_sphere = _sphere(0.075, 10, 6)
	_closed_eye_arc = Shapes.tube_arc(0.34, 0.068, 1.65, 10, 8)


static func _make_bean_mesh(is_baby: bool) -> ArrayMesh:
	var height := _BABY_HEIGHT if is_baby else _ADULT_HEIGHT
	var profile: PackedVector2Array
	if is_baby:
		profile = PackedVector2Array(
			[
				Vector2(0.00, 0.00),
				Vector2(0.76, 0.02),
				Vector2(1.12, 0.34),
				Vector2(1.22, 0.96),
				Vector2(1.18, 1.64),
				Vector2(1.06, 2.26),
				Vector2(0.84, 2.78),
				Vector2(0.46, 3.08),
				Vector2(0.00, height),
			]
		)
	else:
		profile = PackedVector2Array(
			[
				Vector2(0.00, 0.00),
				Vector2(0.72, 0.02),
				Vector2(1.06, 0.30),
				Vector2(1.18, 0.88),
				Vector2(1.16, 1.46),
				Vector2(1.11, 2.02),
				Vector2(1.04, 2.52),
				Vector2(0.94, 2.98),
				Vector2(0.64, 3.38),
				Vector2(0.00, height),
			]
		)
	var segments := 22 if is_baby else 28
	var base_mesh := Shapes.lathe(profile, segments)
	# Deforma o torno em feijão: costas curvadas para trás embaixo e cabeça voltada à frente.
	return Shapes.deform(
		base_mesh, func(v: Vector3) -> Vector3: return _deform_bean_point(v, height)
	)


static func _deform_bean_point(v: Vector3, height: float) -> Vector3:
	var t := clampf(v.y / height, 0.0, 1.0)
	var x := v.x * 0.94
	var z := v.z * 1.03
	var back_arch := -0.18 * sin(t * PI) * (1.0 - 0.45 * t)
	var head_nod := 0.16 * pow(t, 1.6) * sin(t * PI)
	var back_swell := 0.0
	if x < 0.0:
		var back_factor := clampf(-x / 1.15, 0.0, 1.0)
		back_swell = -0.12 * back_factor * sin(t * PI) * (1.0 - 0.5 * t)
	var front_sculpt := 0.0
	if x > 0.0:
		var front_factor := clampf(x / 1.15, 0.0, 1.0)
		front_sculpt = 0.055 * front_factor * sin(t * PI * 2.0)
	return Vector3(x + back_arch + head_nod + back_swell + front_sculpt, v.y, z)


static func _xform(pos: Vector3, rot: Vector3, part_scale: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(part_scale), pos)


static func _sphere(radius: float, segments: int, rings: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	return mesh


static func _capsule(radius: float, height: float, segments: int, rings: int) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = rings
	return mesh
