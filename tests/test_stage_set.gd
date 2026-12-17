extends GdUnitTestSuite

const MAIN := preload("res://scenes/main.tscn")

var _game: Game
var _set: StageSet


func before_test() -> void:
	_game = auto_free(MAIN.instantiate())
	_game.rng_seed = 1
	_game.initial_gophers = 2
	add_child(_game)
	_game.set_physics_process(false)
	_set = _game.get_node("StageSet")


func _bounds(node: Node) -> AABB:
	var bounds := AABB()
	var first := true
	var found := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		found.append(node)
	for mesh: MeshInstance3D in found:
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


# ART-05, SIM-06
func test_ground_top_is_at_zero_and_covers_the_whole_ground() -> void:
	var box := _bounds(_set.get_node("Ground"))
	assert_float(box.end.y).is_between(-0.02, 0.02)
	assert_float(box.position.x).is_less_equal(0.0)
	assert_float(box.position.z).is_less_equal(0.0)
	assert_float(box.end.x).is_greater_equal(World.WIDTH)
	assert_float(box.end.z).is_greater_equal(World.DEPTH)


# ART-05
func test_base_rests_on_the_table_with_a_margin() -> void:
	var base := _bounds(_set.get_node("Base"))
	var table := _bounds(_set.get_node("Table"))
	assert_float(base.position.y).is_equal_approx(StageSet.TABLE_Y, 0.1)
	assert_float(table.end.y).is_equal_approx(StageSet.TABLE_Y, 0.05)
	assert_float(base.position.x).is_equal_approx(-StageSet.MARGIN, 0.2)
	assert_float(base.end.z).is_equal_approx(World.DEPTH + StageSet.MARGIN, 0.2)
	assert_float(table.size.x).is_greater(base.size.x * 2.0)


# ART-05: as decorações não fazem parte da Simulação, então não podem parecer obstáculos dela.
func test_decorations_stay_on_the_margin() -> void:
	var decorations := _set.get_node("Decorations")
	assert_int(decorations.get_child_count()).is_greater_equal(12)
	var ground := Rect2(0, 0, World.WIDTH, World.DEPTH)
	var base := ground.grow(StageSet.MARGIN)
	for child in decorations.get_children():
		var box := _bounds(child)
		var footprint := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		(
			assert_bool(ground.intersects(footprint))
			. override_failure_message("%s invade o Chão: %s" % [child.name, footprint])
			. is_false()
		)
		(
			assert_bool(base.encloses(footprint))
			. override_failure_message("%s passa da base: %s" % [child.name, footprint])
			. is_true()
		)


# ART-04
func test_environment_has_no_forbidden_effects() -> void:
	var environment: Environment = (
		(_game.get_node("WorldEnvironment") as WorldEnvironment).environment
	)
	assert_bool(environment.fog_enabled).is_false()
	assert_bool(environment.volumetric_fog_enabled).is_false()
	assert_bool(environment.ssao_enabled).is_true()


# ART-04: a faixa nítida fica no foco, e o desfoque fica dos dois lados dele.
func test_lens_keeps_the_focus_sharp() -> void:
	var camera: CameraRig = _game.get_node("Camera")
	var lens := Lens.new()
	lens.enabled = true
	for distance in [30.0, 140.0]:
		camera.distance = distance
		lens.update(camera)
		var attributes := camera.attributes as CameraAttributesPractical
		assert_bool(attributes.dof_blur_far_enabled).is_true()
		assert_bool(attributes.dof_blur_near_enabled).is_true()
		assert_float(attributes.dof_blur_near_distance).is_less(distance)
		assert_float(attributes.dof_blur_far_distance).is_greater(distance)
	lens.enabled = false
	lens.update(camera)
	var off := camera.attributes as CameraAttributesPractical
	assert_bool(off != null and (off.dof_blur_far_enabled or off.dof_blur_near_enabled)).is_false()
