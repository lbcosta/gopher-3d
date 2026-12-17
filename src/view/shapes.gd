class_name Shapes
extends RefCounted
# ART-01, ART-13: oficina de malhas lisas com normais suaves e sem arestas vivas,
# compartilhada pela Maquete e pelas próximas issues visuais.

const _LATHE_SUBDIVISIONS := 3
const _PEBBLE_SUBDIVISIONS := 2
const _PEBBLE_WAVES := 6
const _POLE_EPSILON := 0.0001
const _MIN_RADIUS := 0.001
const _NORMAL_MIN_SQ := 1e-24
const _NORMAL_REL_EPS := 1e-10

# Faces de um cubo com u × v = normal, garantindo orientação horária para fora no Godot.
const _BOX_FACES := [
	{"n": Vector3.RIGHT, "u": Vector3.FORWARD, "v": Vector3.UP},
	{"n": Vector3.LEFT, "u": Vector3.BACK, "v": Vector3.UP},
	{"n": Vector3.UP, "u": Vector3.RIGHT, "v": Vector3.FORWARD},
	{"n": Vector3.DOWN, "u": Vector3.RIGHT, "v": Vector3.BACK},
	{"n": Vector3.BACK, "u": Vector3.RIGHT, "v": Vector3.UP},
	{"n": Vector3.FORWARD, "u": Vector3.LEFT, "v": Vector3.UP},
]


# Gira em torno de Y um perfil (raio, altura) de baixo para cima, suavizado.
static func lathe(
	profile: PackedVector2Array, segments: int = 32, subdivisions: int = _LATHE_SUBDIVISIONS
) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if profile.size() < 2:
		return mesh
	var ring_segments := maxi(segments, 3)
	var points := _smooth_profile(profile, subdivisions)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var ring_starts: Array[int] = []
	var ring_is_pole: Array[bool] = []
	var ring_count := points.size()

	var max_radius := 0.0
	for point in points:
		max_radius = maxf(max_radius, point.x)
	var pole_eps := minf(_POLE_EPSILON, maxf(max_radius * 0.001, 1e-7))

	for j in ring_count:
		var point := points[j]
		var radius := maxf(point.x, 0.0)
		var y := point.y
		var v_coord := float(j) / float(ring_count - 1)
		ring_starts.append(vertices.size())
		if radius <= pole_eps:
			ring_is_pole.append(true)
			vertices.append(Vector3(0.0, y, 0.0))
			uvs.append(Vector2(0.5, v_coord))
		else:
			ring_is_pole.append(false)
			for s in ring_segments + 1:
				var u_coord := float(s) / float(ring_segments)
				var angle := u_coord * TAU if s < ring_segments else 0.0
				vertices.append(Vector3(cos(angle) * radius, y, sin(angle) * radius))
				uvs.append(Vector2(u_coord, v_coord))

	for j in ring_count - 1:
		var pole_a := ring_is_pole[j]
		var pole_b := ring_is_pole[j + 1]
		var start_a := ring_starts[j]
		var start_b := ring_starts[j + 1]
		if pole_a and pole_b:
			continue
		if pole_a:
			for s in ring_segments:
				indices.append(start_a)
				indices.append(start_b + s + 1)
				indices.append(start_b + s)
		elif pole_b:
			for s in ring_segments:
				indices.append(start_a + s)
				indices.append(start_a + s + 1)
				indices.append(start_b)
		else:
			for s in ring_segments:
				var a0 := start_a + s
				var a1 := start_a + s + 1
				var b0 := start_b + s
				var b1 := start_b + s + 1
				indices.append(a0)
				indices.append(a1)
				indices.append(b0)
				indices.append(a1)
				indices.append(b1)
				indices.append(b0)

	var normals := _compute_smooth_normals(vertices, indices)
	# Solda as normais na costura u = 0 / u = 1 para não existir quebra de iluminação.
	for j in ring_count:
		if ring_is_pole[j]:
			var pole_idx := ring_starts[j]
			if normals[pole_idx].length_squared() < _NORMAL_MIN_SQ:
				normals[pole_idx] = Vector3.DOWN if j == 0 else Vector3.UP
			continue
		var first_idx := ring_starts[j]
		var last_idx := first_idx + ring_segments
		var sum := normals[first_idx] + normals[last_idx]
		if sum.length_squared() > _NORMAL_MIN_SQ:
			var blended := sum.normalized()
			normals[first_idx] = blended
			normals[last_idx] = blended

	return _build_mesh(vertices, normals, uvs, indices)


# Caixa centrada na origem com todas as quinas e arestas arredondadas.
static func rounded_box(size: Vector3, radius: float, steps: int = 6) -> ArrayMesh:
	var bevel_steps := maxi(steps, 1)
	var half := size * 0.5
	var clamped_radius := clampf(radius, _MIN_RADIUS, minf(half.x, minf(half.y, half.z)))
	var inner := half - Vector3(clamped_radius, clamped_radius, clamped_radius)
	var divisions := bevel_steps * 2 + 1
	var stride := divisions + 1

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	for face in _BOX_FACES:
		var n_axis: Vector3 = face["n"]
		var u_axis: Vector3 = face["u"]
		var v_axis: Vector3 = face["v"]
		var inner_n := absf(inner.dot(n_axis))
		var inner_u := absf(inner.dot(u_axis))
		var inner_v := absf(inner.dot(v_axis))
		var size_u := maxf(absf(size.dot(u_axis)), 0.0001)
		var size_v := maxf(absf(size.dot(v_axis)), 0.0001)
		var base_index := vertices.size()

		for iv in stride:
			var av := _box_axis(iv, bevel_steps, inner_v)
			for iu in stride:
				var au := _box_axis(iu, bevel_steps, inner_u)
				var core := n_axis * inner_n + u_axis * au.x + v_axis * av.x
				var normal := (n_axis + u_axis * au.y + v_axis * av.y).normalized()
				var pos := core + normal * clamped_radius
				vertices.append(pos)
				normals.append(normal)
				uvs.append(Vector2(pos.dot(u_axis) / size_u + 0.5, pos.dot(v_axis) / size_v + 0.5))

		for iv in divisions:
			for iu in divisions:
				var i00 := base_index + iv * stride + iu
				var i10 := i00 + 1
				var i01 := i00 + stride
				var i11 := i01 + 1
				indices.append(i00)
				indices.append(i01)
				indices.append(i10)
				indices.append(i10)
				indices.append(i01)
				indices.append(i11)

	return _build_mesh(vertices, normals, uvs, indices)


# Elipsoide levemente irregular e determinístico para a mesma semente.
static func pebble(size: Vector3, seed_value: int) -> ArrayMesh:
	var ico := _icosphere(_PEBBLE_SUBDIVISIONS)
	var base_verts: PackedVector3Array = ico["vertices"]
	var indices: PackedInt32Array = ico["indices"]

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var wave_dirs: Array[Vector3] = []
	var wave_freqs: PackedFloat32Array = PackedFloat32Array()
	var wave_phases: PackedFloat32Array = PackedFloat32Array()
	var wave_amps: PackedFloat32Array = PackedFloat32Array()
	for _i in _PEBBLE_WAVES:
		var dir := Vector3(
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0),
		)
		if dir.length_squared() < 0.0001:
			dir = Vector3.UP
		wave_dirs.append(dir.normalized())
		wave_freqs.append(rng.randf_range(1.6, 3.2))
		wave_phases.append(rng.randf_range(0.0, TAU))
		wave_amps.append(rng.randf_range(0.04, 0.085))

	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	vertices.resize(base_verts.size())
	uvs.resize(base_verts.size())
	var min_pt := Vector3(INF, INF, INF)
	var max_pt := Vector3(-INF, -INF, -INF)

	for i in base_verts.size():
		var p := base_verts[i]
		var disp := 1.0
		for w in _PEBBLE_WAVES:
			disp += wave_amps[w] * sin(p.dot(wave_dirs[w]) * wave_freqs[w] + wave_phases[w])
		var deformed := p * disp
		# Achata suavemente a parte inferior para a pedra assentar firme no gramado.
		if deformed.y < 0.0:
			var flat := lerpf(1.0, 0.72, clampf(-p.y, 0.0, 1.0))
			deformed.y *= flat
		vertices[i] = deformed
		uvs[i] = Vector2(
			atan2(p.z, p.x) / TAU + 0.5,
			asin(clampf(p.y, -1.0, 1.0)) / PI + 0.5,
		)
		min_pt = min_pt.min(deformed)
		max_pt = max_pt.max(deformed)

	var extent := max_pt - min_pt
	var center := (min_pt + max_pt) * 0.5
	var scale_vec := Vector3(
		size.x / maxf(extent.x, 0.0001),
		size.y / maxf(extent.y, 0.0001),
		size.z / maxf(extent.z, 0.0001),
	)
	for i in vertices.size():
		vertices[i] = (vertices[i] - center) * scale_vec

	var normals := _compute_smooth_normals(vertices, indices)
	return _build_mesh(vertices, normals, uvs, indices)


# Aplica uma deformação suave a uma malha, recalculando e soldando as normais nas costuras.
static func deform(source: ArrayMesh, transform_fn: Callable) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if source == null or source.get_surface_count() == 0:
		return mesh
	var arrays := source.surface_get_arrays(0)
	var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var src_uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var src_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if src_verts.is_empty() or src_indices.is_empty():
		return mesh

	var vertices := PackedVector3Array()
	vertices.resize(src_verts.size())
	for i in src_verts.size():
		vertices[i] = transform_fn.call(src_verts[i])

	var normals := _compute_smooth_normals(vertices, src_indices)
	normals = _weld_normals(vertices, normals)
	return _build_mesh(vertices, normals, src_uvs, src_indices)


# Pinta cada vértice de uma malha com uma função color_fn(pos, normal) -> Color.
static func colorize(source: ArrayMesh, color_fn: Callable) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if source == null or source.get_surface_count() == 0:
		return mesh
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if vertices.is_empty():
		return mesh
	var colors := PackedColorArray()
	colors.resize(vertices.size())
	for i in vertices.size():
		var normal := normals[i] if normals != null and i < normals.size() else Vector3.UP
		colors[i] = color_fn.call(vertices[i], normal)
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# Arco tubular arredondado no plano YZ (curvado em torno do centro local) com pontas semiesféricas.
static func tube_arc(
	arc_radius: float,
	tube_radius: float,
	angle_span: float,
	arc_steps: int = 10,
	tube_segments: int = 10
) -> ArrayMesh:
	var steps := maxi(arc_steps, 2)
	var segs := maxi(tube_segments, 6)
	var cap_rings := 3
	var half_span := angle_span * 0.5

	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var ring_starts: Array[int] = []
	var ring_is_pole: Array[bool] = []

	var samples: Array[Dictionary] = []
	# Calota inicial arredondada para não deixar corte vivo na ponta do arco.
	var start_angle := -half_span
	var start_radial := Vector3(0.0, -cos(start_angle), sin(start_angle)).normalized()
	var start_tangent := Vector3(0.0, sin(start_angle), cos(start_angle)).normalized()
	var start_center := start_radial * arc_radius
	for c in range(cap_rings, 0, -1):
		var phi := float(c) / float(cap_rings) * (PI * 0.5)
		(
			samples
			. append(
				{
					"center": start_center - start_tangent * (sin(phi) * tube_radius),
					"radial": start_radial,
					"radius": cos(phi) * tube_radius,
				}
			)
		)

	for i in steps + 1:
		var t := float(i) / float(steps)
		var angle := lerpf(-half_span, half_span, t)
		var radial := Vector3(0.0, -cos(angle), sin(angle)).normalized()
		(
			samples
			. append(
				{
					"center": radial * arc_radius,
					"radial": radial,
					"radius": tube_radius,
				}
			)
		)

	var end_angle := half_span
	var end_radial := Vector3(0.0, -cos(end_angle), sin(end_angle)).normalized()
	var end_tangent := Vector3(0.0, sin(end_angle), cos(end_angle)).normalized()
	var end_center := end_radial * arc_radius
	for c in range(1, cap_rings + 1):
		var phi := float(c) / float(cap_rings) * (PI * 0.5)
		(
			samples
			. append(
				{
					"center": end_center + end_tangent * (sin(phi) * tube_radius),
					"radial": end_radial,
					"radius": cos(phi) * tube_radius,
				}
			)
		)

	var ring_count := samples.size()
	for j in ring_count:
		var sample := samples[j]
		var center: Vector3 = sample["center"]
		var radial: Vector3 = sample["radial"]
		var radius: float = sample["radius"]
		var v_coord := float(j) / float(ring_count - 1)
		ring_starts.append(vertices.size())
		if radius <= _POLE_EPSILON:
			ring_is_pole.append(true)
			vertices.append(center)
			uvs.append(Vector2(0.5, v_coord))
		else:
			ring_is_pole.append(false)
			for s in segs + 1:
				var u_coord := float(s) / float(segs)
				var theta := u_coord * TAU if s < segs else 0.0
				var offset := (Vector3.RIGHT * cos(theta) + radial * sin(theta)) * radius
				vertices.append(center + offset)
				uvs.append(Vector2(u_coord, v_coord))

	for j in ring_count - 1:
		var pole_a := ring_is_pole[j]
		var pole_b := ring_is_pole[j + 1]
		var start_a := ring_starts[j]
		var start_b := ring_starts[j + 1]
		if pole_a and pole_b:
			continue
		if pole_a:
			for s in segs:
				indices.append(start_a)
				indices.append(start_b + s + 1)
				indices.append(start_b + s)
		elif pole_b:
			for s in segs:
				indices.append(start_a + s)
				indices.append(start_a + s + 1)
				indices.append(start_b)
		else:
			for s in segs:
				var a0 := start_a + s
				var a1 := start_a + s + 1
				var b0 := start_b + s
				var b1 := start_b + s + 1
				indices.append(a0)
				indices.append(a1)
				indices.append(b0)
				indices.append(a1)
				indices.append(b1)
				indices.append(b0)

	var normals := _compute_smooth_normals(vertices, indices)
	normals = _weld_normals(vertices, normals)
	return _build_mesh(vertices, normals, uvs, indices)


# Junta partes {mesh, transform, color} numa única superfície com cor por vértice.
static func merge(parts: Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	for part_variant in parts:
		var part: Dictionary = part_variant
		var source_mesh: Mesh = part["mesh"]
		var xform: Transform3D = part.get("transform", Transform3D.IDENTITY)
		var color: Color = part.get("color", Color.WHITE)
		var flipped := xform.basis.determinant() < 0.0
		var normal_basis := xform.basis.inverse().transposed()

		for surface in source_mesh.get_surface_count():
			var arrays := source_mesh.surface_get_arrays(surface)
			var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if src_verts.is_empty():
				continue
			var src_normals = arrays[Mesh.ARRAY_NORMAL]
			var src_uvs = arrays[Mesh.ARRAY_TEX_UV]
			var src_colors = arrays[Mesh.ARRAY_COLOR]
			var src_indices = arrays[Mesh.ARRAY_INDEX]
			var base_offset := vertices.size()

			for i in src_verts.size():
				vertices.append(xform * src_verts[i])
				if src_normals != null and i < src_normals.size():
					normals.append((normal_basis * src_normals[i]).normalized())
				else:
					normals.append(Vector3.UP)
				if src_uvs != null and i < src_uvs.size():
					uvs.append(src_uvs[i])
				else:
					uvs.append(Vector2.ZERO)
				if src_colors != null and i < src_colors.size():
					colors.append(src_colors[i] * color)
				else:
					colors.append(color)

			if src_indices != null and not src_indices.is_empty():
				for i in range(0, src_indices.size(), 3):
					var i0 := base_offset + int(src_indices[i])
					var i1 := base_offset + int(src_indices[i + 1])
					var i2 := base_offset + int(src_indices[i + 2])
					indices.append(i0)
					if flipped:
						indices.append(i2)
						indices.append(i1)
					else:
						indices.append(i1)
						indices.append(i2)
			else:
				for i in range(0, src_verts.size(), 3):
					var i0 := base_offset + i
					var i1 := base_offset + i + 1
					var i2 := base_offset + i + 2
					indices.append(i0)
					if flipped:
						indices.append(i2)
						indices.append(i1)
					else:
						indices.append(i1)
						indices.append(i2)

	var mesh := ArrayMesh.new()
	if vertices.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _build_mesh(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if vertices.is_empty() or indices.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _box_axis(index: int, steps: int, inner_half: float) -> Vector2:
	# tan(t * PI/4) distribui os ângulos do chanfro uniformemente ao longo do arco.
	if index <= steps:
		var t := float(steps - index) / float(steps)
		return Vector2(-inner_half, -tan(t * PI * 0.25))
	var t := float(index - steps - 1) / float(steps)
	return Vector2(inner_half, tan(t * PI * 0.25))


static func _smooth_profile(profile: PackedVector2Array, subdivisions: int) -> PackedVector2Array:
	if profile.size() < 3 or subdivisions <= 1:
		return profile
	var result := PackedVector2Array()
	var count := profile.size()
	for i in count - 1:
		var p1 := profile[i]
		var p2 := profile[i + 1]
		var p0: Vector2
		if i > 0:
			p0 = profile[i - 1]
		elif p1.x <= _POLE_EPSILON:
			# Espelha pelo eixo Y para o polo começar horizontal, sem ponta viva.
			p0 = Vector2(-p2.x, p2.y)
		else:
			p0 = p1 + (p1 - p2)
		var p3: Vector2
		if i + 2 < count:
			p3 = profile[i + 2]
		elif p2.x <= _POLE_EPSILON:
			p3 = Vector2(-p1.x, p1.y)
		else:
			p3 = p2 + (p2 - p1)
		for step in subdivisions:
			var t := float(step) / float(subdivisions)
			var pt := _catmull_rom_centripetal(p0, p1, p2, p3, t)
			pt.x = maxf(pt.x, 0.0)
			result.append(pt)
	result.append(Vector2(maxf(profile[count - 1].x, 0.0), profile[count - 1].y))
	return result


static func _catmull_rom_centripetal(
	p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float
) -> Vector2:
	var t0 := 0.0
	var t1 := t0 + sqrt(maxf(p0.distance_to(p1), 0.0001))
	var t2 := t1 + sqrt(maxf(p1.distance_to(p2), 0.0001))
	var t3 := t2 + sqrt(maxf(p2.distance_to(p3), 0.0001))
	var u := lerpf(t1, t2, t)
	var a1 := p0.lerp(p1, (u - t0) / maxf(t1 - t0, 0.0001))
	var a2 := p1.lerp(p2, (u - t1) / maxf(t2 - t1, 0.0001))
	var a3 := p2.lerp(p3, (u - t2) / maxf(t3 - t2, 0.0001))
	var b1 := a1.lerp(a2, (u - t0) / maxf(t2 - t0, 0.0001))
	var b2 := a2.lerp(a3, (u - t1) / maxf(t3 - t1, 0.0001))
	return b1.lerp(b2, (u - t1) / maxf(t2 - t1, 0.0001))


static func _compute_smooth_normals(
	vertices: PackedVector3Array, indices: PackedInt32Array
) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.ZERO)
	for i in range(0, indices.size(), 3):
		var ia := indices[i]
		var ib := indices[i + 1]
		var ic := indices[i + 2]
		var a := vertices[ia]
		var b := vertices[ib]
		var c := vertices[ic]
		# Face horária no Godot: a normal geométrica é (c - a) × (b - a).
		var face_normal := (c - a).cross(b - a)
		normals[ia] += face_normal
		normals[ib] += face_normal
		normals[ic] += face_normal
	var max_len_sq := 0.0
	for normal in normals:
		max_len_sq = maxf(max_len_sq, normal.length_squared())
	# Corte relativo à escala da malha para preservar normais de peças minúsculas (ex.: 0,05 cm).
	var min_len_sq := maxf(max_len_sq * _NORMAL_REL_EPS, _NORMAL_MIN_SQ)
	for i in normals.size():
		var len_sq := normals[i].length_squared()
		if len_sq > min_len_sq:
			normals[i] = normals[i] / sqrt(len_sq)
		else:
			normals[i] = Vector3.UP
	return normals


static func _weld_normals(
	vertices: PackedVector3Array, normals: PackedVector3Array
) -> PackedVector3Array:
	var sums := {}
	var keys: Array[Vector3i] = []
	keys.resize(vertices.size())
	for i in vertices.size():
		var v := vertices[i]
		var key := Vector3i(roundi(v.x * 10000.0), roundi(v.y * 10000.0), roundi(v.z * 10000.0))
		keys[i] = key
		if sums.has(key):
			sums[key] = sums[key] + normals[i]
		else:
			sums[key] = normals[i]
	var welded := PackedVector3Array()
	welded.resize(normals.size())
	for i in normals.size():
		var total: Vector3 = sums[keys[i]]
		if total.length_squared() > _NORMAL_MIN_SQ:
			welded[i] = total.normalized()
		else:
			welded[i] = normals[i]
	return welded


static func _icosphere(subdivisions: int) -> Dictionary:
	var phi := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = [
		Vector3(-1.0, phi, 0.0).normalized(),
		Vector3(1.0, phi, 0.0).normalized(),
		Vector3(-1.0, -phi, 0.0).normalized(),
		Vector3(1.0, -phi, 0.0).normalized(),
		Vector3(0.0, -1.0, phi).normalized(),
		Vector3(0.0, 1.0, phi).normalized(),
		Vector3(0.0, -1.0, -phi).normalized(),
		Vector3(0.0, 1.0, -phi).normalized(),
		Vector3(phi, 0.0, -1.0).normalized(),
		Vector3(phi, 0.0, 1.0).normalized(),
		Vector3(-phi, 0.0, -1.0).normalized(),
		Vector3(-phi, 0.0, 1.0).normalized(),
	]
	var tris: Array[Vector3i] = [
		Vector3i(0, 11, 5),
		Vector3i(0, 5, 1),
		Vector3i(0, 1, 7),
		Vector3i(0, 7, 10),
		Vector3i(0, 10, 11),
		Vector3i(1, 5, 9),
		Vector3i(5, 11, 4),
		Vector3i(11, 10, 2),
		Vector3i(10, 7, 6),
		Vector3i(7, 1, 8),
		Vector3i(3, 9, 4),
		Vector3i(3, 4, 2),
		Vector3i(3, 2, 6),
		Vector3i(3, 6, 8),
		Vector3i(3, 8, 9),
		Vector3i(4, 9, 5),
		Vector3i(2, 4, 11),
		Vector3i(6, 2, 10),
		Vector3i(8, 6, 7),
		Vector3i(9, 8, 1),
	]
	# Garante orientação para fora antes de subdividir.
	for i in tris.size():
		var tri := tris[i]
		var a := verts[tri.x]
		var b := verts[tri.y]
		var c := verts[tri.z]
		if (c - a).cross(b - a).dot(a + b + c) < 0.0:
			tris[i] = Vector3i(tri.x, tri.z, tri.y)

	for _step in subdivisions:
		var midpoint_cache := {}
		var next_tris: Array[Vector3i] = []
		for tri in tris:
			var ab := _icosphere_midpoint(verts, midpoint_cache, tri.x, tri.y)
			var bc := _icosphere_midpoint(verts, midpoint_cache, tri.y, tri.z)
			var ca := _icosphere_midpoint(verts, midpoint_cache, tri.z, tri.x)
			next_tris.append(Vector3i(tri.x, ab, ca))
			next_tris.append(Vector3i(tri.y, bc, ab))
			next_tris.append(Vector3i(tri.z, ca, bc))
			next_tris.append(Vector3i(ab, bc, ca))
		tris = next_tris

	var out_verts := PackedVector3Array()
	out_verts.resize(verts.size())
	for i in verts.size():
		out_verts[i] = verts[i]
	var out_indices := PackedInt32Array()
	out_indices.resize(tris.size() * 3)
	for i in tris.size():
		var tri := tris[i]
		out_indices[i * 3] = tri.x
		out_indices[i * 3 + 1] = tri.y
		out_indices[i * 3 + 2] = tri.z
	return {"vertices": out_verts, "indices": out_indices}


static func _icosphere_midpoint(verts: Array[Vector3], cache: Dictionary, a: int, b: int) -> int:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if cache.has(key):
		return int(cache[key])
	var index := verts.size()
	verts.append((verts[a] + verts[b]).normalized())
	cache[key] = index
	return index
