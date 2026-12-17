extends GdUnitTestSuite

const FIGURINE := preload("res://scenes/gopher_figurine.tscn")
const STAGES: Array[int] = [
	Gopher.Stage.BABY, Gopher.Stage.CHILD, Gopher.Stage.TEEN, Gopher.Stage.ADULT
]


func _gopher() -> Gopher:
	var gopher := Gopher.new()
	gopher.id = 1
	gopher.maturity = PackedInt32Array([1, 2, 3])
	gopher.set_age(10)
	gopher.position = Vector2(50, 30)
	return gopher


func _figurine(gopher: Gopher) -> GopherFigurine:
	var figurine: GopherFigurine = auto_free(FIGURINE.instantiate())
	add_child(figurine)
	figurine.show_gopher(gopher, true)
	return figurine


# ART-07: cada Fase tem a sua forma.
func test_each_stage_has_its_own_shape() -> void:
	var seen := {}
	for stage in STAGES:
		var body := GopherShapes.body(stage, Gopher.Coat.CLASSIC)
		var count: int = body.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
		assert_bool(seen.has(count)).is_false()
		seen[count] = true
	assert_object(GopherShapes.face(Gopher.Stage.BABY)).is_not_same(
		GopherShapes.face(Gopher.Stage.CHILD)
	)


# ART-06: a Cor do Gopher domina o corpo.
func test_the_coat_is_the_main_color_of_the_body() -> void:
	for coat: int in Gopher.Coat.values():
		var arrays := GopherShapes.body(Gopher.Stage.ADULT, coat).surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var matching := 0
		for color in colors:
			var hue_gap := absf(color.h - Palette.COATS[coat].h)
			if minf(hue_gap, 1.0 - hue_gap) < 0.04 and color.s > 0.25:
				matching += 1
		assert_float(float(matching) / colors.size()).is_greater(0.3)


# DES-06
func test_shapes_are_built_once_with_a_single_surface() -> void:
	for stage in STAGES:
		var body := GopherShapes.body(stage, Gopher.Coat.GRAPE)
		assert_object(body).is_same(GopherShapes.body(stage, Gopher.Coat.GRAPE))
		assert_int(body.get_surface_count()).is_equal(1)
		assert_int(GopherShapes.face(stage).get_surface_count()).is_equal(1)
	assert_object(GopherShapes.material()).is_same(GopherShapes.material())


# ART-08: pausado, o Tick não avança e nada se mexe.
func test_the_pose_is_still_while_the_tick_is_still() -> void:
	var figurine := _figurine(_gopher())
	figurine.animate(100)
	var model: Node3D = figurine.get_node("Model")
	var pose := model.transform
	for i in 10:
		figurine.animate(100)
	assert_bool(model.transform.is_equal_approx(pose)).is_true()


# ART-08: o balanço existe, é curto, e nunca enterra a Figurinha.
func test_walking_bobs_within_a_short_range() -> void:
	var gopher := _gopher()
	var figurine := _figurine(gopher)
	var model: Node3D = figurine.get_node("Model")
	var highest := 0.0
	for tick in 240:
		gopher.position.x += 0.05
		figurine.show_gopher(gopher)
		figurine.animate(tick)
		highest = maxf(highest, model.position.y)
		assert_float(model.position.y).is_between(-0.001, 0.251)
		var size := model.transform.basis.get_scale()
		assert_float(size.y).is_between(0.93, 1.07)
		assert_float(size.x * size.y * size.z).is_equal_approx(1.0, 0.02)
	assert_float(highest).is_greater(0.03)


# ART-08
func test_standing_still_only_breathes() -> void:
	var figurine := _figurine(_gopher())
	var model: Node3D = figurine.get_node("Model")
	var smallest := 2.0
	var largest := 0.0
	for tick in 400:
		figurine.animate(tick)
		smallest = minf(smallest, model.transform.basis.get_scale().y)
		largest = maxf(largest, model.transform.basis.get_scale().y)
	assert_float(largest - smallest).is_between(0.005, 0.08)


# ART-08
func test_dying_tips_over_and_sinks() -> void:
	var figurine := _figurine(_gopher())
	var model: Node3D = figurine.get_node("Model")
	figurine.animate(1000)
	figurine.die(1000)
	figurine.animate(1000 + GopherFigurine.DEATH_TICKS / 2)
	assert_float(model.global_basis.y.normalized().y).is_less(0.3)
	assert_bool(figurine.is_gone(1000 + GopherFigurine.DEATH_TICKS - 1)).is_false()
	figurine.animate(1000 + GopherFigurine.DEATH_TICKS)
	assert_bool(figurine.is_gone(1000 + GopherFigurine.DEATH_TICKS)).is_true()
	var body: MeshInstance3D = model.get_node("Body")
	var box := body.global_transform * body.get_aabb()
	assert_float(box.end.y).is_less(0.1)


# ART-08, SIM-06
func test_the_dead_stay_in_sight_until_they_sink() -> void:
	var simulation := Simulation.new(1, 10)
	var diorama: Diorama = auto_free(Diorama.new())
	add_child(diorama)
	diorama.sync(simulation)
	simulation.colony.members[0].satiety = 0.0001
	simulation.advance()
	diorama.sync(simulation)
	assert_int(diorama.figurine_count()).is_equal(9)
	assert_int(diorama.dying_count()).is_equal(1)
	simulation.advance(GopherFigurine.DEATH_TICKS + 1)
	diorama.sync(simulation)
	assert_int(diorama.dying_count()).is_equal(10 - 1 - simulation.population())


func test_a_new_simulation_starts_with_a_clean_diorama() -> void:
	var diorama: Diorama = auto_free(Diorama.new())
	add_child(diorama)
	var first := Simulation.new(1, 10)
	diorama.sync(first)
	first.colony.members[0].satiety = 0.0001
	first.advance()
	diorama.sync(first)
	diorama.sync(Simulation.new(2, 5))
	assert_int(diorama.figurine_count()).is_equal(5)
	assert_int(diorama.dying_count()).is_equal(0)
