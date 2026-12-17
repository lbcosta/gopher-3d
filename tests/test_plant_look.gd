extends GdUnitTestSuite

const PLANT := preload("res://scenes/plant_model.tscn")


func _model() -> PlantModel:
	var model: PlantModel = auto_free(PLANT.instantiate())
	add_child(model)
	return model


func _mesh_of(model: PlantModel) -> MeshInstance3D:
	var found: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	assert_int(found.size()).is_equal(1)
	return found[0]


# DES-06
func test_each_shape_is_built_once_with_a_single_surface() -> void:
	for kind: int in World.Kind.values():
		for stage: int in World.PlantStage.values():
			var mesh := PlantShapes.mesh(kind, stage)
			assert_object(mesh).is_same(PlantShapes.mesh(kind, stage))
			assert_int(mesh.get_surface_count()).is_equal(1)
	assert_object(PlantShapes.material()).is_same(PlantShapes.material())


# ART-09: prontas e brotos são próprios de cada tipo; a semente é igual para todos.
func test_each_kind_has_its_own_sculpture() -> void:
	var ready_shapes := {}
	var sprouts := {}
	var seeds := {}
	for kind: int in World.Kind.values():
		ready_shapes[PlantShapes.mesh(kind, World.PlantStage.READY)] = true
		sprouts[PlantShapes.mesh(kind, World.PlantStage.GROWING)] = true
		seeds[PlantShapes.mesh(kind, World.PlantStage.SEED)] = true
	assert_int(ready_shapes.size()).is_equal(World.Kind.size())
	assert_int(sprouts.size()).is_equal(World.Kind.size())
	assert_int(seeds.size()).is_equal(1)


# ART-09: nada flutua, o que cresce fica mais alto, e tudo cabe no raio da Planta.
func test_shapes_rise_from_the_ground_and_grow() -> void:
	for kind: int in World.Kind.values():
		var last_top := 0.0
		for stage: int in [World.PlantStage.SEED, World.PlantStage.GROWING, World.PlantStage.READY]:
			var box := PlantShapes.mesh(kind, stage).get_aabb()
			assert_float(box.position.y).is_less_equal(0.0)
			assert_float(box.end.y).is_greater(last_top)
			assert_float(maxf(box.size.x, box.size.z)).is_less_equal(World.PLANT_RADIUS * 2.4)
			last_top = box.end.y
		assert_float(last_top).is_between(0.9, 3.0)


# Duas vizinhas iguais não parecem cópias, e a mesma posição dá sempre o mesmo desenho.
func test_variation_comes_from_the_position() -> void:
	var here := Plant.new(World.Kind.GRASS, Vector2(20, 20), 100, 200, 500)
	var there := Plant.new(World.Kind.GRASS, Vector2(26, 21), 100, 200, 500)
	var first := _model()
	var again := _model()
	var other := _model()
	first.show_plant(here)
	again.show_plant(here)
	other.show_plant(there)
	var basis := _mesh_of(first).global_basis
	assert_bool(basis.is_equal_approx(_mesh_of(again).global_basis)).is_true()
	assert_bool(basis.is_equal_approx(_mesh_of(other).global_basis)).is_false()
	assert_float(basis.get_scale().y).is_between(0.91, 1.09)


func test_a_new_stage_grows_into_place() -> void:
	var plant := Plant.new(World.Kind.CARROT, Vector2(20, 20), 100, 200, 199)
	var model := _model()
	model.show_plant(plant)
	var full := _mesh_of(model).global_basis.get_scale().y
	plant.age = 200
	model.show_plant(plant)
	assert_float(_mesh_of(model).global_basis.get_scale().y).is_between(full * 0.55, full * 0.75)
	for i in PlantModel.GROW_FRAMES:
		model.show_plant(plant)
	assert_float(_mesh_of(model).global_basis.get_scale().y).is_equal_approx(full, 0.01)
