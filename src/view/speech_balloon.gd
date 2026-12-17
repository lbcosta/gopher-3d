class_name SpeechBalloon
extends Node3D
# SOC-05, ART-11, DES-06: balão de papel grosso com ícone em relevo sobre a cabeça da Figurinha.
# Fica voltado para a câmera, compartilha malhas e material e cresce/encolhe em poucos Frames.

enum Icon { NONE, TALKING, HEART, BOLT }

const RESULT_TICKS := 90

const _BALLOON_HALF_W := 1.18
const _BALLOON_HALF_H := 0.84
const _BALLOON_CORNER_R := 0.56
const _BALLOON_TAIL_HALF_W := 0.34
const _BALLOON_TAIL_DROP := 0.36
const _BALLOON_HALF_DEPTH := 0.12
const _BALLOON_BEVEL := 0.052
const _BALLOON_CENTER_Y := _BALLOON_HALF_H + _BALLOON_TAIL_DROP

const _ICON_HALF_DEPTH := 0.085
const _ICON_BEVEL := 0.032
const _ICON_Z := _BALLOON_HALF_DEPTH + 0.035

const _OPEN_DURATION := 0.13
const _CLOSE_DURATION := 0.10
const _PULSE_DURATION := 0.16
const _MIN_FRAME_STEP := 1.0 / 8.0
const _OVERSHOOT := 0.08
const _PULSE_AMP := 0.12
const _WORLD_SCALE := 1.0

# Creme quente calibrado para compensar o céu azulado e igualar o tom de papel do Painel.
const _COLOR_PAPER_FRONT := Color("FFF0CA")
const _COLOR_PAPER_EDGE := Color("D6B889")
const _COLOR_PAPER_BACK := Color("EBD4A9")
const _COLOR_DOT := Color("563A26")
const _COLOR_HEART_TOP := Color("E64556")
const _COLOR_HEART_BOTTOM := Color("BE2436")
const _COLOR_HEART_EDGE := Color("941A29")
const _COLOR_BOLT_TOP := Color("F5AE18")
const _COLOR_BOLT_BOTTOM := Color("CF7108")
const _COLOR_BOLT_EDGE := Color("9F5105")

static var _meshes: Dictionary = {}
static var _material: StandardMaterial3D
static var _camera_fallback_basis: Basis = Basis(Vector3.RIGHT, -deg_to_rad(View.PITCH))

var icon: int = Icon.NONE

var _mesh_instance: MeshInstance3D
var _anim_t: float = 0.0
var _pulse_t: float = 0.0


func _ready() -> void:
	_ensure_visual()
	visible = icon != Icon.NONE
	set_process(visible)


func _process(delta: float) -> void:
	var opening := icon != Icon.NONE
	var step := maxf(delta / (_OPEN_DURATION if opening else _CLOSE_DURATION), _MIN_FRAME_STEP)
	if opening:
		_anim_t = minf(1.0, _anim_t + step)
	else:
		_anim_t = maxf(0.0, _anim_t - step)
	if _pulse_t > 0.0:
		_pulse_t = maxf(0.0, _pulse_t - maxf(delta / _PULSE_DURATION, _MIN_FRAME_STEP))
	if not opening and _anim_t <= 0.001:
		visible = false
		set_process(false)
		return
	_apply_transform()


func set_icon(new_icon: int) -> void:
	_ensure_visual()
	if new_icon == icon:
		if visible:
			_apply_transform()
		return
	var previous := icon
	icon = new_icon
	if icon == Icon.NONE:
		if visible:
			set_process(true)
		return
	_mesh_instance.mesh = _mesh_for(icon)
	if previous == Icon.NONE and not visible:
		_anim_t = 0.0
	elif previous != Icon.NONE:
		_pulse_t = 1.0
	visible = true
	set_process(true)
	_apply_transform()


func hide_immediately() -> void:
	icon = Icon.NONE
	_anim_t = 0.0
	_pulse_t = 0.0
	visible = false
	set_process(false)


func _apply_transform() -> void:
	var scale_factor := _current_scale()
	var cam_basis := _camera_basis()
	var target_scale := Vector3.ONE * maxf(scale_factor * _WORLD_SCALE, 0.001)
	if is_inside_tree():
		global_basis = cam_basis * Basis.from_scale(target_scale)
	else:
		basis = cam_basis * Basis.from_scale(target_scale)


func _current_scale() -> float:
	if icon != Icon.NONE:
		var t := clampf(_anim_t, 0.0, 1.0)
		# Curva suave com leve estalo elástico de papel cartão ao abrir.
		var inv := 1.0 - t
		var eased := 1.0 - inv * inv * inv + sin(t * PI) * _OVERSHOOT * (1.0 - t * 0.5)
		var pulse := 1.0 + sin(_pulse_t * PI) * _PULSE_AMP
		return eased * pulse
	var t := clampf(_anim_t, 0.0, 1.0)
	return t * t


func _camera_basis() -> Basis:
	var viewport := get_viewport() if is_inside_tree() else null
	if viewport != null:
		var camera := viewport.get_camera_3d()
		if camera != null:
			return camera.global_basis.orthonormalized()
	return _camera_fallback_basis


func _ensure_visual() -> void:
	if _mesh_instance != null:
		return
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "Mesh"
	_mesh_instance.material_override = _shared_material()
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh_instance)


static func _shared_material() -> StandardMaterial3D:
	if _material != null:
		return _material
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.albedo_color = Color.WHITE
	# Papel cartão fosco com difusão envolvente para a luz quente do fim de tarde aquecer a face.
	_material.roughness = 0.84
	_material.metallic = 0.0
	_material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return _material


static func _mesh_for(target_icon: int) -> ArrayMesh:
	if _meshes.has(target_icon):
		return _meshes[target_icon]
	var parts: Array = [
		{
			"mesh": _balloon_body_mesh(),
			"transform": Transform3D(Basis.IDENTITY, Vector3(0.0, _BALLOON_CENTER_Y, 0.0)),
		}
	]
	if target_icon == Icon.TALKING:
		_append_talking_dots(parts)
	elif target_icon == Icon.HEART:
		_append_heart_icon(parts)
	elif target_icon == Icon.BOLT:
		_append_bolt_icon(parts)
	var built := Shapes.merge(parts)
	_meshes[target_icon] = built
	return built


static func _balloon_body_mesh() -> ArrayMesh:
	if _meshes.has(-1):
		return _meshes[-1]
	var outline := _make_balloon_outline()
	var body := _extrude_beveled(
		outline,
		_BALLOON_HALF_DEPTH,
		_BALLOON_BEVEL,
		_COLOR_PAPER_FRONT,
		_COLOR_PAPER_EDGE,
		_COLOR_PAPER_BACK
	)
	_meshes[-1] = body
	return body


static func _append_talking_dots(parts: Array) -> void:
	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.21
	dot_mesh.height = 0.42
	dot_mesh.radial_segments = 14
	dot_mesh.rings = 8
	var dot_scale := Basis.from_scale(Vector3(1.0, 1.0, 0.52))
	for x_offset: float in [-0.56, 0.0, 0.56]:
		(
			parts
			. append(
				{
					"mesh": dot_mesh,
					"transform":
					Transform3D(dot_scale, Vector3(x_offset, _BALLOON_CENTER_Y, _ICON_Z)),
					"color": _COLOR_DOT,
				}
			)
		)


static func _append_heart_icon(parts: Array) -> void:
	var outline := _make_heart_outline()
	var mesh := _extrude_beveled(
		outline,
		_ICON_HALF_DEPTH,
		_ICON_BEVEL,
		_COLOR_HEART_BOTTOM,
		_COLOR_HEART_EDGE,
		_COLOR_HEART_EDGE,
		_COLOR_HEART_TOP
	)
	(
		parts
		. append(
			{
				"mesh": mesh,
				"transform":
				Transform3D(Basis.IDENTITY, Vector3(0.0, _BALLOON_CENTER_Y - 0.03, _ICON_Z)),
			}
		)
	)


static func _append_bolt_icon(parts: Array) -> void:
	var outline := _make_bolt_outline()
	var mesh := _extrude_beveled(
		outline,
		_ICON_HALF_DEPTH,
		_ICON_BEVEL,
		_COLOR_BOLT_BOTTOM,
		_COLOR_BOLT_EDGE,
		_COLOR_BOLT_EDGE,
		_COLOR_BOLT_TOP
	)
	(
		parts
		. append(
			{
				"mesh": mesh,
				"transform": Transform3D(Basis.IDENTITY, Vector3(0.0, _BALLOON_CENTER_Y, _ICON_Z)),
			}
		)
	)


# Contorno CCW de retângulo bem arredondado com pontinha suave centralizada na base.
static func _make_balloon_outline() -> PackedVector2Array:
	var points := PackedVector2Array()
	var rx := _BALLOON_HALF_W - _BALLOON_CORNER_R
	var ry := _BALLOON_HALF_H - _BALLOON_CORNER_R
	var corner_steps := 7

	# Começa no canto inferior direito do trecho plano da base e segue CCW.
	# Canto inferior direito (-PI/2 até 0).
	_append_arc(points, Vector2(rx, -ry), _BALLOON_CORNER_R, -PI * 0.5, 0.0, corner_steps)
	# Canto superior direito (0 até PI/2).
	_append_arc(points, Vector2(rx, ry), _BALLOON_CORNER_R, 0.0, PI * 0.5, corner_steps)
	# Canto superior esquerdo (PI/2 até PI).
	_append_arc(points, Vector2(-rx, ry), _BALLOON_CORNER_R, PI * 0.5, PI, corner_steps)
	# Canto inferior esquerdo (PI até 3*PI/2).
	_append_arc(points, Vector2(-rx, -ry), _BALLOON_CORNER_R, PI, PI * 1.5, corner_steps)

	# Pontinha arredondada na base, indo de x = -tail_w até x = +tail_w.
	var base_y := -_BALLOON_HALF_H
	var tail_steps := 12
	for i in range(1, tail_steps):
		var u := float(i) / float(tail_steps)
		var x := lerpf(-_BALLOON_TAIL_HALF_W, _BALLOON_TAIL_HALF_W, u)
		# Curva em sino suave (sin^1.6) para a ponta nascer orgânica e sem quina viva.
		var drop := pow(sin(u * PI), 1.65) * _BALLOON_TAIL_DROP
		points.append(Vector2(x, base_y - drop))
	return _dedupe_outline(points)


static func _make_heart_outline() -> PackedVector2Array:
	var raw := PackedVector2Array()
	var samples := 36
	for i in samples:
		# Percorre em sentido anti-horário no plano XY (t decrescente).
		var t := TAU * (1.0 - float(i) / float(samples))
		var s := sin(t)
		var x := 16.0 * s * s * s
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		# Escala para ~1,16 cm de largura e ~1,06 cm de altura, gordinho e legível na vista média.
		raw.append(Vector2(x * 0.0365, (y + 2.0) * 0.0365))
	return _dedupe_outline(_smooth_corners(raw, 1))


static func _make_bolt_outline() -> PackedVector2Array:
	var raw := PackedVector2Array(
		[
			Vector2(0.20, 0.58),
			Vector2(-0.18, 0.58),
			Vector2(-0.42, -0.02),
			Vector2(-0.04, -0.02),
			Vector2(-0.24, -0.58),
			Vector2(0.42, 0.08),
			Vector2(0.04, 0.08),
		]
	)
	return _dedupe_outline(_smooth_corners(raw, 1, 0.14))


static func _append_arc(
	points: PackedVector2Array,
	center: Vector2,
	radius: float,
	start_angle: float,
	end_angle: float,
	steps: int
) -> void:
	for i in steps + 1:
		var a := lerpf(start_angle, end_angle, float(i) / float(steps))
		points.append(center + Vector2(cos(a), sin(a)) * radius)


static func _smooth_corners(
	points: PackedVector2Array, passes: int, ratio: float = 0.20
) -> PackedVector2Array:
	var current := points
	for _p in passes:
		var next := PackedVector2Array()
		var n := current.size()
		for i in n:
			var prev := current[(i - 1 + n) % n]
			var curr := current[i]
			var nxt := current[(i + 1) % n]
			next.append(curr.lerp(prev, ratio))
			next.append(curr.lerp(nxt, ratio))
		current = next
	return current


static func _dedupe_outline(points: PackedVector2Array) -> PackedVector2Array:
	var cleaned := PackedVector2Array()
	for pt in points:
		if cleaned.is_empty() or cleaned[cleaned.size() - 1].distance_squared_to(pt) > 0.00005:
			cleaned.append(pt)
	while (
		cleaned.size() > 2
		and cleaned[0].distance_squared_to(cleaned[cleaned.size() - 1]) <= 0.00005
	):
		cleaned.remove_at(cleaned.size() - 1)
	return cleaned


# Extruda um contorno 2D CCW com chanfro arredondado dos dois lados e cor por vértice.
static func _extrude_beveled(
	outline: PackedVector2Array,
	half_depth: float,
	bevel: float,
	front_color: Color,
	edge_color: Color,
	back_color: Color,
	top_color: Color = Color(-1.0, 0.0, 0.0, 0.0)
) -> ArrayMesh:
	var n := outline.size()
	if n < 3:
		return ArrayMesh.new()
	var use_gradient := top_color.r >= 0.0
	var min_y := INF
	var max_y := -INF
	for pt in outline:
		min_y = minf(min_y, pt.y)
		max_y = maxf(max_y, pt.y)
	var span_y := maxf(max_y - min_y, 0.001)

	# Normal 2D externa por vértice (média das normais das arestas, limitada contra miter agudo).
	var out_normals := PackedVector2Array()
	out_normals.resize(n)
	for i in n:
		var prev := outline[(i - 1 + n) % n]
		var curr := outline[i]
		var nxt := outline[(i + 1) % n]
		var e0 := (curr - prev).normalized()
		var e1 := (nxt - curr).normalized()
		# Para contorno CCW, a normal externa da aresta (dx, dy) é (dy, -dx).
		var n0 := Vector2(e0.y, -e0.x)
		var n1 := Vector2(e1.y, -e1.x)
		var avg := n0 + n1
		out_normals[i] = avg.normalized() if avg.length_squared() > 0.0001 else n0

	# 6 anéis: frente (0), chanfro frente (1, 2), chanfro trás (3, 4), trás (5).
	var clamped_bevel := minf(bevel, half_depth * 0.95)
	var ring_specs := [
		{
			"z": half_depth,
			"out": 0.0,
			"nz": 1.0,
			"nr": 0.0,
			"mix": 0.0,
			"back": false,
		},
		{
			"z": half_depth - clamped_bevel * (1.0 - cos(PI * 0.25)),
			"out": clamped_bevel * sin(PI * 0.25),
			"nz": cos(PI * 0.25),
			"nr": sin(PI * 0.25),
			"mix": 0.35,
			"back": false,
		},
		{
			"z": half_depth - clamped_bevel,
			"out": clamped_bevel,
			"nz": 0.0,
			"nr": 1.0,
			"mix": 1.0,
			"back": false,
		},
		{
			"z": -half_depth + clamped_bevel,
			"out": clamped_bevel,
			"nz": 0.0,
			"nr": 1.0,
			"mix": 1.0,
			"back": true,
		},
		{
			"z": -half_depth + clamped_bevel * (1.0 - cos(PI * 0.25)),
			"out": clamped_bevel * sin(PI * 0.25),
			"nz": -cos(PI * 0.25),
			"nr": sin(PI * 0.25),
			"mix": 0.45,
			"back": true,
		},
		{
			"z": -half_depth,
			"out": 0.0,
			"nz": -1.0,
			"nr": 0.0,
			"mix": 0.0,
			"back": true,
		},
	]

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	for spec in ring_specs:
		var z: float = spec["z"]
		var out_dist: float = spec["out"]
		var nz: float = spec["nz"]
		var nr: float = spec["nr"]
		var edge_mix: float = spec["mix"]
		var is_back: bool = spec["back"]
		for i in n:
			var p := outline[i]
			var n2 := out_normals[i]
			var pos2 := p + n2 * out_dist
			vertices.append(Vector3(pos2.x, pos2.y, z))
			normals.append(Vector3(n2.x * nr, n2.y * nr, nz).normalized())
			var ty := (p.y - min_y) / span_y
			uvs.append(Vector2(p.x * 0.5 + 0.5, ty))
			var base_col := (
				back_color
				if is_back
				else (front_color.lerp(top_color, ty) if use_gradient else front_color)
			)
			colors.append(base_col.lerp(edge_color, edge_mix))

	# Paredes entre anéis consecutivos (face horária para fora).
	for r in ring_specs.size() - 1:
		var start_a := r * n
		var start_b := (r + 1) * n
		for i in n:
			var next_i := (i + 1) % n
			var a0 := start_a + i
			var a1 := start_a + next_i
			var b0 := start_b + i
			var b1 := start_b + next_i
			indices.append(a0)
			indices.append(b0)
			indices.append(a1)
			indices.append(a1)
			indices.append(b0)
			indices.append(b1)

	# Tampas frontal (anel 0, +Z) e traseira (anel 5, -Z) com triangulação exata de polígono.
	var cap_tris := Geometry2D.triangulate_polygon(outline)
	var back_offset := (ring_specs.size() - 1) * n
	for t in range(0, cap_tris.size(), 3):
		var i0 := cap_tris[t]
		var i1 := cap_tris[t + 1]
		var i2 := cap_tris[t + 2]
		var v0 := vertices[i0]
		var v1 := vertices[i1]
		var v2 := vertices[i2]
		var front_ok := (v2 - v0).cross(v1 - v0).z > 0.0
		if front_ok:
			indices.append(i0)
			indices.append(i1)
			indices.append(i2)
			indices.append(back_offset + i0)
			indices.append(back_offset + i2)
			indices.append(back_offset + i1)
		else:
			indices.append(i0)
			indices.append(i2)
			indices.append(i1)
			indices.append(back_offset + i0)
			indices.append(back_offset + i1)
			indices.append(back_offset + i2)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
