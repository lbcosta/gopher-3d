class_name GopherShapes
extends RefCounted
# ART-01, ART-06, ART-07, ART-13, DES-06: monta e guarda em cache as malhas de resina
# da Figurinha do Gopher por Fase, Cor e Humor, em escala de adulto com frente em +x.

const _ADULT_HEIGHT := 3.52
const _BABY_HEIGHT := 3.18

const _COLOR_EYE_WHITE := Color(0.95, 0.94, 0.90)
const _COLOR_PUPIL := Color(0.10, 0.10, 0.14)
const _COLOR_GLINT := Color(0.97, 0.96, 0.93)
const _COLOR_CLOSED_EYE := Color(0.16, 0.13, 0.12)
# Marrom bem escuro para sobrancelhas de Humor terem contraste também no Gopher Cacau.
const _COLOR_BROW := Color(0.18, 0.12, 0.09)
const _COLOR_SNOUT := Color(0.88, 0.74, 0.56)
const _COLOR_ELDER_SNOUT := Color(0.75, 0.76, 0.77)
const _COLOR_ELDER_BROW := Color(0.72, 0.73, 0.75)
const _COLOR_NOSE := Color(0.17, 0.12, 0.10)
const _COLOR_TOOTH := Color(0.96, 0.94, 0.88)
const _COLOR_LIMB := Color(0.89, 0.76, 0.59)
const _COLOR_BELLY_TINT := Color(0.96, 0.92, 0.84)
const _COLOR_ELDER_BELLY_TINT := Color(0.84, 0.85, 0.84)
const _COLOR_INNER_EAR_TINT := Color(0.95, 0.89, 0.80)

# Pivô e inclinação suave do tronco curvado do idoso, mantendo a cabeça erguida (ART-07).
const _ELDER_STOOP_PIVOT := Vector3(0.0, 1.35, 0.0)
const _ELDER_STOOP_PITCH := -0.035
const _ELDER_STOOP_SHIFT := Vector3(0.055, -0.02, 0.0)
const _ELDER_HEAD_PIVOT := Vector3(0.0, 2.25, 0.0)
const _ELDER_HEAD_PITCH := 0.085
const _ELDER_HEAD_SHIFT := Vector3(0.075, -0.015, 0.0)

# Tabelas indexadas por Mind.Mood: EXILED, ANGRY, HUNGRY, LONELY, IN_LOVE, HAPPY, SLEEPY, NEUTRAL.
const _MOOD_PUPIL_FACTOR: Array[float] = [0.68, 0.90, 0.58, 0.90, 1.32, 1.02, 0.96, 1.0]
const _MOOD_GAZE_PITCH: Array[float] = [0.08, 0.42, 0.56, 0.14, 0.58, 0.54, 0.28, 0.54]
const _MOOD_GLINT_Y: Array[float] = [-0.14, -0.10, 0.36, -0.08, 0.42, 0.46, -0.10, 0.42]
const _MOOD_GLINT_Z: Array[float] = [-0.24, -0.24, -0.26, -0.24, -0.24, -0.24, -0.24, -0.24]

static var _body_cache: Dictionary = {}
static var _face_cache: Dictionary = {}
static var _material: StandardMaterial3D
static var _eyelid_materials: Dictionary = {}
static var _primitives_ready: bool = false

static var _adult_bean: ArrayMesh
static var _elder_bean: ArrayMesh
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
static var _eyelid_cap: ArrayMesh
static var _happy_lid_cap: ArrayMesh
static var _hungry_brow_arc: ArrayMesh
static var _sad_brow_arc: ArrayMesh
static var _elder_brow_arc: ArrayMesh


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


# Olhos e sobrancelhas na superfície 0; pálpebras (quando há) na superfície 1 em branco por vértice.
static func face(stage: int, mood: int = Mind.Mood.NEUTRAL) -> ArrayMesh:
	var stage_key := _face_stage_key(stage)
	# O bebê tem sempre os olhos fechados, seja qual for o Humor (ART-07).
	var mood_key := Mind.Mood.NEUTRAL if stage_key == Gopher.Stage.BABY else mood
	var key := Vector2i(stage_key, mood_key)
	if _face_cache.has(key):
		return _face_cache[key]
	_ensure_primitives()
	var built: ArrayMesh
	if stage_key == Gopher.Stage.BABY:
		built = _build_baby_face()
	else:
		var eye_scale := 1.10 if stage_key == Gopher.Stage.CHILD else 1.0
		built = _build_mood_face(eye_scale, mood_key, stage_key == Gopher.Stage.ELDER)
	_face_cache[key] = built
	return built


# Um material de resina pintada compartilhado por todas as Figurinhas (DES-06).
static func material() -> Material:
	if _material != null:
		return _material
	_material = _make_resin_material(Color.WHITE)
	return _material


# Um material compartilhado por Cor para pintar as pálpebras como pele um pouco mais escura.
static func eyelid_material(coat: int) -> Material:
	if _eyelid_materials.has(coat):
		return _eyelid_materials[coat]
	var lid_color := Palette.COATS[coat].darkened(0.14)
	var mat := _make_resin_material(lid_color)
	_eyelid_materials[coat] = mat
	return mat


static func _make_resin_material(albedo: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = albedo
	mat.roughness = 0.45
	mat.metallic = 0.0
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.25
	mat.clearcoat_roughness = 0.34
	return mat


static func _face_stage_key(stage: int) -> int:
	if stage == Gopher.Stage.BABY:
		return Gopher.Stage.BABY
	if stage == Gopher.Stage.CHILD:
		return Gopher.Stage.CHILD
	if stage == Gopher.Stage.ELDER:
		return Gopher.Stage.ELDER
	return Gopher.Stage.ADULT


static func _normalize_stage(stage: int) -> int:
	if stage == Gopher.Stage.BABY:
		return Gopher.Stage.BABY
	if stage == Gopher.Stage.CHILD:
		return Gopher.Stage.CHILD
	if stage == Gopher.Stage.TEEN:
		return Gopher.Stage.TEEN
	if stage == Gopher.Stage.ELDER:
		return Gopher.Stage.ELDER
	return Gopher.Stage.ADULT


static func _elder_stoop_xform() -> Transform3D:
	var to_pivot := Transform3D(Basis.IDENTITY, -_ELDER_STOOP_PIVOT)
	var rot := Transform3D(Basis(Vector3.BACK, _ELDER_STOOP_PITCH), Vector3.ZERO)
	var back := Transform3D(Basis.IDENTITY, _ELDER_STOOP_PIVOT + _ELDER_STOOP_SHIFT)
	return back * rot * to_pivot


static func _elder_head_xform() -> Transform3D:
	var to_pivot := Transform3D(Basis.IDENTITY, -_ELDER_HEAD_PIVOT)
	var rot := Transform3D(Basis(Vector3.BACK, _ELDER_HEAD_PITCH), Vector3.ZERO)
	var back := Transform3D(Basis.IDENTITY, _ELDER_HEAD_PIVOT + _ELDER_HEAD_SHIFT)
	return back * rot * to_pivot


static func _build_body(stage: int, coat: int) -> ArrayMesh:
	var is_elder := stage == Gopher.Stage.ELDER
	var coat_color := Palette.COATS[coat]
	var belly_tint := _COLOR_ELDER_BELLY_TINT if is_elder else _COLOR_BELLY_TINT
	var belly_weight := 0.78 if is_elder else 0.52
	var belly_color := coat_color.lerp(belly_tint, belly_weight)
	var inner_ear_color := coat_color.lerp(_COLOR_INNER_EAR_TINT, 0.56)
	var parts: Array = []

	if stage == Gopher.Stage.BABY:
		var baby_painted := _paint_bean(_baby_bean, coat_color, belly_color, true)
		parts.append({"mesh": baby_painted, "transform": Transform3D.IDENTITY})
		_append_snout_and_nose(parts, true, _COLOR_SNOUT, Transform3D.IDENTITY)
		return Shapes.merge(parts)

	var bean := _elder_bean if is_elder else _adult_bean
	var head_xform := _elder_head_xform() if is_elder else Transform3D.IDENTITY
	var snout_color := _COLOR_ELDER_SNOUT if is_elder else _COLOR_SNOUT
	var painted_bean := _paint_bean(bean, coat_color, belly_color, false)
	parts.append({"mesh": painted_bean, "transform": Transform3D.IDENTITY})
	_append_snout_and_nose(parts, false, snout_color, head_xform)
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

	if stage == Gopher.Stage.TEEN or stage == Gopher.Stage.ADULT or is_elder:
		_append_ears(parts, coat_color, inner_ear_color, head_xform)
		_append_teeth(parts, head_xform)

	if stage == Gopher.Stage.ADULT or is_elder:
		_append_limbs(parts, head_xform)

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


static func _append_snout_and_nose(
	parts: Array, is_baby: bool, snout_color: Color, head_xform: Transform3D
) -> void:
	var y_snout := 1.66 if is_baby else 1.84
	var x_snout := 1.04 if is_baby else 1.10
	var z_cheek := 0.15 if is_baby else 0.18
	var snout_scale := Vector3(0.74, 0.66, 0.86) if is_baby else Vector3(0.88, 0.76, 0.98)
	for side in [-1.0, 1.0]:
		var local := _xform(Vector3(x_snout, y_snout, z_cheek * side), Vector3.ZERO, snout_scale)
		parts.append({"mesh": _snout_sphere, "transform": head_xform * local, "color": snout_color})
	var nose_pos := Vector3(1.22, 1.79, 0.0) if is_baby else Vector3(1.36, 1.98, 0.0)
	var nose_scale := Vector3(0.74, 0.64, 1.06) if is_baby else Vector3(0.82, 0.70, 1.18)
	var nose_local := _xform(nose_pos, Vector3.ZERO, nose_scale)
	parts.append({"mesh": _nose_sphere, "transform": head_xform * nose_local, "color": _COLOR_NOSE})


static func _append_ears(
	parts: Array, coat_color: Color, inner_color: Color, head_xform: Transform3D
) -> void:
	for side in [-1.0, 1.0]:
		var ear_rot := Vector3(-0.36 * side, -0.18 * side, 0.0)
		var outer := _xform(Vector3(-0.02, 3.22, 0.84 * side), ear_rot, Vector3(0.56, 0.96, 0.94))
		var inner := _xform(Vector3(0.08, 3.21, 0.82 * side), ear_rot, Vector3(0.45, 0.82, 0.80))
		parts.append({"mesh": _ear_sphere, "transform": head_xform * outer, "color": coat_color})
		(
			parts
			. append(
				{
					"mesh": _inner_ear_sphere,
					"transform": head_xform * inner,
					"color": inner_color,
				}
			)
		)


static func _append_teeth(parts: Array, head_xform: Transform3D) -> void:
	for side in [-1.0, 1.0]:
		var local := _xform(
			Vector3(1.25, 1.50, 0.118 * side), Vector3(0.0, 0.0, 0.06), Vector3(0.70, 1.0, 1.0)
		)
		parts.append(
			{"mesh": _tooth_capsule, "transform": head_xform * local, "color": _COLOR_TOOTH}
		)


static func _append_limbs(parts: Array, head_xform: Transform3D) -> void:
	# Mãos acompanham levemente a inclinação do tronco do idoso; pés ficam firmes em y = 0.
	var hand_xform := (
		Transform3D.IDENTITY
		if head_xform == Transform3D.IDENTITY
		else Transform3D(Basis.IDENTITY, Vector3(0.05, -0.015, 0.0))
	)
	for side in [-1.0, 1.0]:
		var hand_local := _xform(
			Vector3(0.46, 1.38, 1.04 * side),
			Vector3(0.22 * side, 0.24 * side, -0.68),
			Vector3(0.96, 1.0, 0.88)
		)
		parts.append(
			{"mesh": _hand_capsule, "transform": hand_xform * hand_local, "color": _COLOR_LIMB}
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


static func _append_elder_brows(parts: Array, head_xform: Transform3D) -> void:
	# Sobrancelhas grisalhas finas e altas na testa, bem separadas do branco dos olhos (ART-07).
	for side: float in [-1.0, 1.0]:
		var brow_rot := (
			Basis(Vector3.UP, -0.30 * side)
			* Basis(Vector3.BACK, 0.34)
			* Basis(Vector3.RIGHT, PI + 0.12 * side)
		)
		var local := Transform3D(brow_rot, Vector3(0.79, 2.92, 0.43 * side))
		(
			parts
			. append(
				{
					"mesh": _elder_brow_arc,
					"transform": head_xform * local,
					"color": _COLOR_ELDER_BROW,
				}
			)
		)


static func _build_mood_face(eye_scale: float, mood: int, is_elder: bool) -> ArrayMesh:
	var parts: Array = []
	var lid_parts: Array = []
	var head_xform := _elder_head_xform() if is_elder else Transform3D.IDENTITY
	var wide := mood == Mind.Mood.HUNGRY or mood == Mind.Mood.IN_LOVE
	var scale_mult := 1.08 if wide else 1.0
	var s := eye_scale * scale_mult

	# Olhos nivelados no topo e levemente avançados para a testa não cortar o canto interno.
	var eye_x := (0.83 if eye_scale > 1.0 else 0.82) + (0.02 if wide else 0.0)
	var eye_y := 2.48 if eye_scale > 1.0 else 2.50
	var eye_z := 0.47 if eye_scale > 1.0 else 0.45
	var eye_radii := Vector3(0.72, 0.88, 0.86) * s
	var pupil_factor := _MOOD_PUPIL_FACTOR[mood]
	var pupil_scale := Vector3(0.48, 1.0, 1.0) * s * pupil_factor
	# Reduz o brilho proporcionalmente quando a pupila encolhe (ex.: faminto).
	var glint_factor := minf(1.0, pupil_factor)
	var glint_scale := Vector3(0.50, 1.0, 1.0) * s * glint_factor
	var gaze_pitch := _MOOD_GAZE_PITCH[mood]

	for side: float in [-1.0, 1.0]:
		var eye_rot := Basis(Vector3.UP, -0.26 * side) * Basis(Vector3.BACK, -0.10)
		var eye_frame := head_xform * Transform3D(eye_rot, Vector3(eye_x, eye_y, eye_z * side))
		var eye_xform := eye_frame * Transform3D(Basis.from_scale(eye_radii), Vector3.ZERO)
		parts.append({"mesh": _eye_sphere, "transform": eye_xform, "color": _COLOR_EYE_WHITE})

		# Pupila afastada com folga da superfície branca para não serrilhar nas bordas de perto.
		var gaze_rot := Basis(Vector3.UP, 0.14 * side) * Basis(Vector3.BACK, gaze_pitch)
		var pupil_center := gaze_rot * Vector3(0.35 * s, 0.0, -0.02 * side * s)
		var pupil_frame := eye_frame * Transform3D(gaze_rot, pupil_center)
		var pupil_xform := pupil_frame * Transform3D(Basis.from_scale(pupil_scale), Vector3.ZERO)
		parts.append({"mesh": _pupil_sphere, "transform": pupil_xform, "color": _COLOR_PUPIL})

		_append_glints(parts, pupil_frame, glint_scale, s, pupil_factor, mood)
		_append_mood_lids(parts, lid_parts, eye_frame, eye_radii, side, mood, s, is_elder)

	# Idoso só usa sobrancelhas grisalhas padrão quando o Humor não traz sobrancelha própria.
	if is_elder and not _mood_has_brows(mood):
		_append_elder_brows(parts, head_xform)

	var built := Shapes.merge(parts)
	if not lid_parts.is_empty():
		var lid_mesh := Shapes.merge(lid_parts)
		built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lid_mesh.surface_get_arrays(0))
	return built


static func _mood_has_brows(mood: int) -> bool:
	return (
		mood == Mind.Mood.HUNGRY
		or mood == Mind.Mood.ANGRY
		or mood == Mind.Mood.LONELY
		or mood == Mind.Mood.EXILED
	)


static func _append_glints(
	parts: Array,
	pupil_frame: Transform3D,
	glint_scale: Vector3,
	eye_scale: float,
	pupil_factor: float,
	mood: int
) -> void:
	if mood == Mind.Mood.EXILED:
		return
	# Brilhos afastados da superfície da pupila para ficarem nítidos e sem borda serrilhada.
	var pupil_rx := 0.26 * 0.48 * eye_scale * pupil_factor
	var pupil_r := 0.26 * eye_scale * pupil_factor
	var ny := _MOOD_GLINT_Y[mood]
	var nz := _MOOD_GLINT_Z[mood]
	var main_y := ny * pupil_r
	var main_z := nz * pupil_r
	var main_x := pupil_rx * sqrt(maxf(0.1, 1.0 - ny * ny - nz * nz)) + 0.015 * eye_scale
	var main_xform := (
		pupil_frame * Transform3D(Basis.from_scale(glint_scale), Vector3(main_x, main_y, main_z))
	)
	parts.append({"mesh": _glint_sphere, "transform": main_xform, "color": _COLOR_GLINT})

	if mood == Mind.Mood.IN_LOVE:
		# Segundo brilho menor no quadrante oposto da pupila dilatada (ART-06).
		var sec_y := -0.34 * pupil_r
		var sec_z := 0.34 * pupil_r
		var sec_x := pupil_rx * sqrt(maxf(0.1, 1.0 - 0.34 * 0.34 - 0.34 * 0.34)) + 0.015 * eye_scale
		var sec_xform := (
			pupil_frame
			* Transform3D(Basis.from_scale(glint_scale * 0.72), Vector3(sec_x, sec_y, sec_z))
		)
		parts.append({"mesh": _glint_sphere, "transform": sec_xform, "color": _COLOR_GLINT})


static func _append_mood_lids(
	parts: Array,
	lid_parts: Array,
	eye_frame: Transform3D,
	eye_radii: Vector3,
	side: float,
	mood: int,
	eye_scale: float,
	is_elder: bool
) -> void:
	var brow_color := _COLOR_ELDER_BROW if is_elder else _COLOR_BROW

	if mood == Mind.Mood.HAPPY:
		# Calota esférica envolvendo com folga toda a metade inferior da pupila, rente em Z
		# para as duas pálpebras ficarem separadas sobre o focinho sem a pupila furar o arco.
		var lid_rot := Basis(Vector3.UP, 0.04 * side) * Basis(Vector3.RIGHT, -0.04 * side)
		var lid_scale := eye_radii * Vector3(1.18, 1.03, 0.87)
		var lid_xform := (
			eye_frame * Transform3D(lid_rot * Basis.from_scale(lid_scale), Vector3.ZERO)
		)
		lid_parts.append({"mesh": _happy_lid_cap, "transform": lid_xform, "color": Color.WHITE})
		return

	if mood == Mind.Mood.HUNGRY:
		# Sobrancelha grossa e bem inclinada (ponta interna alta) acima do olho arregalado.
		var brow_rot := Basis(Vector3.RIGHT, 0.58 * side) * Basis(Vector3.BACK, 0.18)
		var brow_xform := (
			eye_frame
			* Transform3D(
				brow_rot * Basis.from_scale(Vector3.ONE * eye_scale),
				Vector3(0.16 * eye_scale, 0.60 * eye_scale, -0.02 * side * eye_scale)
			)
		)
		parts.append({"mesh": _hungry_brow_arc, "transform": brow_xform, "color": brow_color})
		return

	if mood == Mind.Mood.SLEEPY:
		# Na câmera a 55°, leve roll positivo mantém a borda horizontal e sem cara de bravo.
		_append_upper_lid(lid_parts, eye_frame, eye_radii, 0.56, 0.14 * side)
		return

	if mood == Mind.Mood.ANGRY:
		# Só o bravo inclina as pálpebras e sobrancelhas para o centro, formando o "V" (ART-06).
		_append_upper_lid(lid_parts, eye_frame, eye_radii, 0.44, -0.48 * side)
		var ridge_rot := Basis(Vector3.RIGHT, -0.52 * side) * Basis(Vector3.BACK, 0.20)
		var ridge_xform := (
			eye_frame
			* Transform3D(
				ridge_rot * Basis.from_scale(Vector3.ONE * eye_scale),
				Vector3(0.26 * eye_scale, 0.49 * eye_scale, -0.04 * side * eye_scale)
			)
		)
		parts.append({"mesh": _hungry_brow_arc, "transform": ridge_xform, "color": brow_color})
		return

	if mood == Mind.Mood.LONELY:
		# Olho aberto uns 2/3, pálpebra caindo para fora, pupila baixa e sobrancelha triste.
		_append_upper_lid(lid_parts, eye_frame, eye_radii, 0.72, 0.46 * side)
		var sad_rot := Basis(Vector3.RIGHT, 0.46 * side) * Basis(Vector3.BACK, 0.22)
		var sad_xform := (
			eye_frame
			* Transform3D(
				sad_rot * Basis.from_scale(Vector3.ONE * eye_scale),
				Vector3(0.20 * eye_scale, 0.54 * eye_scale, -0.02 * side * eye_scale)
			)
		)
		parts.append({"mesh": _sad_brow_arc, "transform": sad_xform, "color": brow_color})
		return

	if mood == Mind.Mood.EXILED:
		# Pálpebra pela metade, pupila pequena voltada para o Chão e sobrancelhas caídas para fora.
		_append_upper_lid(lid_parts, eye_frame, eye_radii, 0.50, 0.24 * side)
		var droop_rot := Basis(Vector3.RIGHT, 0.48 * side) * Basis(Vector3.BACK, 0.20)
		var droop_xform := (
			eye_frame
			* Transform3D(
				droop_rot * Basis.from_scale(Vector3.ONE * eye_scale),
				Vector3(0.23 * eye_scale, 0.52 * eye_scale, -0.02 * side * eye_scale)
			)
		)
		parts.append({"mesh": _sad_brow_arc, "transform": droop_xform, "color": brow_color})


static func _append_upper_lid(
	lid_parts: Array, eye_frame: Transform3D, eye_radii: Vector3, open_pitch: float, roll: float
) -> void:
	var lid_rot := Basis(Vector3.RIGHT, roll) * Basis(Vector3.BACK, open_pitch)
	# Folga extra no eixo frontal para a pupila nunca encostar ou furar a pálpebra perto da borda.
	var lid_scale := eye_radii * Vector3(1.09, 1.02, 1.01)
	var lid_xform := eye_frame * Transform3D(lid_rot * Basis.from_scale(lid_scale), Vector3.ZERO)
	lid_parts.append({"mesh": _eyelid_cap, "transform": lid_xform, "color": Color.WHITE})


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
	_adult_bean = _make_bean_mesh(false, false)
	_elder_bean = _make_bean_mesh(false, true)
	_baby_bean = _make_bean_mesh(true, false)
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
	_glint_sphere = _sphere(0.082, 10, 6)
	_closed_eye_arc = Shapes.tube_arc(0.34, 0.068, 1.65, 10, 8)
	_eyelid_cap = _make_eyelid_cap()
	_happy_lid_cap = _make_happy_lid_cap()
	_hungry_brow_arc = _make_centered_brow(0.42, 0.105, 1.25)
	_sad_brow_arc = _make_centered_brow(0.42, 0.068, 1.18)
	_elder_brow_arc = Shapes.tube_arc(0.36, 0.068, 1.18, 10, 8)


# Arco de sobrancelha virado para cima e centrado no próprio ponto médio para girar no lugar.
static func _make_centered_brow(
	arc_radius: float, tube_radius: float, angle_span: float
) -> ArrayMesh:
	var arc := Shapes.tube_arc(arc_radius, tube_radius, angle_span, 10, 8)
	return Shapes.deform(
		arc, func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y - arc_radius, -v.z)
	)


static func _make_eyelid_cap() -> ArrayMesh:
	# Calota superior com folga sobre a pupila e borda espessa para nunca furar nem serrilhar.
	var outer_r := 0.655
	var profile := PackedVector2Array(
		[
			Vector2(0.00, 0.02),
			Vector2(0.50, 0.01),
			Vector2(outer_r, 0.05),
			Vector2(outer_r * cos(0.28), outer_r * sin(0.28)),
			Vector2(outer_r * cos(0.62), outer_r * sin(0.62)),
			Vector2(outer_r * cos(0.96), outer_r * sin(0.96)),
			Vector2(outer_r * cos(1.28), outer_r * sin(1.28)),
			Vector2(0.00, outer_r),
		]
	)
	return Shapes.lathe(profile, 22, 2)


static func _make_happy_lid_cap() -> ArrayMesh:
	# Calota sobre a casca esférica de raio outer_r: o arco "^ ^" desliza pela esfera em vez de
	# transladar em Y, mantendo o raio constante na frente para a pupila nunca furar a pálpebra.
	var outer_r := 0.635
	var rim_y := 0.02
	var rim_r := sqrt(outer_r * outer_r - rim_y * rim_y)
	var profile := PackedVector2Array(
		[
			Vector2(0.00, -outer_r),
			Vector2(outer_r * cos(1.22), -outer_r * sin(1.22)),
			Vector2(outer_r * cos(0.84), -outer_r * sin(0.84)),
			Vector2(outer_r * cos(0.42), -outer_r * sin(0.42)),
			Vector2(rim_r, rim_y),
			Vector2(0.42, rim_y - 0.02),
			Vector2(0.00, rim_y - 0.02),
		]
	)
	var base := Shapes.lathe(profile, 24, 2)
	return Shapes.deform(
		base,
		func(v: Vector3) -> Vector3:
			var orig_r := v.length()
			if orig_r < 0.001:
				return v
			# Na frente, sobe a borda em arco "^ ^" girando sobre a esfera (mantém o raio).
			var rim := smoothstep(-0.36, rim_y, v.y)
			var front := smoothstep(-0.10, 0.35, v.x)
			# Parábola, de topo redondo: um arco em ponta pareceria uma mordida na pupila.
			var across := clampf(absf(v.z) / (outer_r * 0.96), 0.0, 1.0)
			var center_arch := 1.0 - across * across
			var lift := (0.28 * center_arch - 0.14 * (1.0 - center_arch)) * rim * front
			var shifted := Vector3(v.x, v.y + lift, v.z)
			return shifted.normalized() * orig_r
	)


static func _make_bean_mesh(is_baby: bool, is_elder: bool) -> ArrayMesh:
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
		base_mesh,
		func(v: Vector3) -> Vector3: return _deform_bean_point(v, height, is_baby, is_elder)
	)


static func _deform_bean_point(v: Vector3, height: float, is_baby: bool, is_elder: bool) -> Vector3:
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
		if not is_baby:
			# Recua suavemente a testa entre os olhos para o topo deles ficar nivelado.
			var brow_y := sin(clampf((t - 0.58) / 0.40, 0.0, 1.0) * PI)
			var brow_center := 1.0 - smoothstep(0.0, 0.68, absf(z))
			front_sculpt -= 0.25 * front_factor * brow_y * brow_center
	var point := Vector3(x + back_arch + head_nod + back_swell + front_sculpt, v.y, z)
	if not is_elder:
		return point
	# Costas suavemente curvadas com cabeça erguida para não apontar o rosto para o Chão (ART-07).
	var upper := smoothstep(0.28, 0.85, t)
	var head_blend := smoothstep(0.46, 0.82, t)
	var stooped := (_elder_stoop_xform() * point).lerp(_elder_head_xform() * point, head_blend)
	var blended := point.lerp(stooped, upper)
	if v.x < 0.0:
		var hump := clampf(-v.x / 1.15, 0.0, 1.0) * sin(clampf((t - 0.25) / 0.65, 0.0, 1.0) * PI)
		blended.x -= 0.16 * hump
	return blended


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
