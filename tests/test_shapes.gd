extends GdUnitTestSuite


func _arrays(mesh: Mesh) -> Array:
	return mesh.surface_get_arrays(0)


# ART-01: nada facetado. Vértices no mesmo ponto têm quase a mesma normal.
func _assert_is_smooth(mesh: Mesh) -> void:
	var arrays := _arrays(mesh)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	assert_int(normals.size()).is_equal(vertices.size())
	var by_point := {}
	for i in vertices.size():
		assert_float(normals[i].length()).is_equal_approx(1.0, 0.01)
		var key := (vertices[i] * 1000.0).round()
		if by_point.has(key):
			assert_float(normals[i].dot(by_point[key])).is_greater(0.9)
		else:
			by_point[key] = normals[i]


func test_rounded_box_has_the_asked_size_and_soft_edges() -> void:
	var mesh := Shapes.rounded_box(Vector3(10, 4, 6), 1.0)
	var box := mesh.get_aabb()
	assert_vector(box.size).is_equal_approx(Vector3(10, 4, 6), Vector3.ONE * 0.01)
	assert_vector(box.get_center()).is_equal_approx(Vector3.ZERO, Vector3.ONE * 0.01)
	_assert_is_smooth(mesh)
	# A quina viva não existe: o vértice mais longe do centro fica aquém dela.
	var farthest := 0.0
	for vertex: Vector3 in _arrays(mesh)[Mesh.ARRAY_VERTEX]:
		farthest = maxf(farthest, vertex.length())
	assert_float(farthest).is_less(Vector3(5, 2, 3).length() - 0.5)


func test_lathe_spins_the_profile_around_the_vertical_axis() -> void:
	var profile := PackedVector2Array(
		[Vector2(0, 0), Vector2(1, 0.2), Vector2(1.5, 1), Vector2(1, 2), Vector2(0, 2.3)]
	)
	var mesh := Shapes.lathe(profile)
	var box := mesh.get_aabb()
	assert_float(box.size.y).is_equal_approx(2.3, 0.05)
	assert_float(box.size.x).is_between(2.7, 3.2)
	assert_float(box.size.z).is_between(2.7, 3.2)
	_assert_is_smooth(mesh)


func test_pebble_is_the_same_for_the_same_seed() -> void:
	var first := Shapes.pebble(Vector3(2, 1, 1.5), 7)
	var again := Shapes.pebble(Vector3(2, 1, 1.5), 7)
	var other := Shapes.pebble(Vector3(2, 1, 1.5), 8)
	assert_array(_arrays(first)[Mesh.ARRAY_VERTEX]).is_equal(_arrays(again)[Mesh.ARRAY_VERTEX])
	assert_array(_arrays(first)[Mesh.ARRAY_VERTEX]).is_not_equal(_arrays(other)[Mesh.ARRAY_VERTEX])
	_assert_is_smooth(first)


func test_merge_makes_one_surface_with_a_color_per_part() -> void:
	var ball := SphereMesh.new()
	var merged := (
		Shapes
		. merge(
			[
				{"mesh": ball, "transform": Transform3D.IDENTITY, "color": Color.RED},
				{
					"mesh": ball,
					"transform": Transform3D(Basis.IDENTITY, Vector3(5, 0, 0)),
					"color": Color.BLUE
				},
			]
		)
	)
	assert_int(merged.get_surface_count()).is_equal(1)
	assert_float(merged.get_aabb().size.x).is_equal_approx(6.0, 0.05)
	var vertices: PackedVector3Array = _arrays(merged)[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = _arrays(merged)[Mesh.ARRAY_COLOR]
	assert_int(colors.size()).is_equal(vertices.size())
	for i in vertices.size():
		var expected := Color.RED if vertices[i].x < 2.5 else Color.BLUE
		assert_bool(colors[i].is_equal_approx(expected)).is_true()


# Espelhar uma parte vira os triângulos do avesso se ninguém cuidar.
func test_merge_keeps_mirrored_parts_facing_out() -> void:
	var mirrored := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	var merged := Shapes.merge(
		[{"mesh": SphereMesh.new(), "transform": mirrored, "color": Color.WHITE}]
	)
	var arrays := _arrays(merged)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var outward := 0
	var total := 0
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		# No Godot a face da frente é a horária: a normal geométrica é (c - a) × (b - a).
		var face := (c - a).cross(b - a)
		if face.length() > 0.000001:
			total += 1
			if face.dot(a + b + c) > 0.0:
				outward += 1
	assert_int(outward).is_equal(total)
