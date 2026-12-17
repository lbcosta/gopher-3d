extends GdUnitTestSuite

var _viewport: SubViewport
var _camera: CameraRig
var _colony: Colony


func before_test() -> void:
	_viewport = auto_free(SubViewport.new())
	_viewport.size = Vector2i(1600, 900)
	add_child(_viewport)
	_camera = CameraRig.new()
	_viewport.add_child(_camera)
	_camera.make_current()
	_camera.focus = Vector2(50, 30)
	_camera.distance = 80.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	_colony = Colony.new(rng, World.new(rng, false))


func _add(at: Vector2, age: int = 5000) -> Gopher:
	var gopher := _colony.new_gopher()
	gopher.set_age(age)
	gopher.position = at
	_colony.add(gopher)
	return gopher


func _pixel(at: Vector2, height: float) -> Vector2:
	return _camera.unproject_position(Vector3(at.x, height, at.y))


# UI-05
func test_pick_finds_the_gopher_under_the_mouse() -> void:
	var gopher := _add(Vector2(40, 25))
	assert_object(Selection.pick(_colony, _camera, _pixel(Vector2(40, 25), 1.8))).is_same(gopher)
	assert_object(Selection.pick(_colony, _camera, _pixel(Vector2(40, 25), 3.2))).is_same(gopher)
	assert_object(Selection.pick(_colony, _camera, _pixel(Vector2(45, 25), 0.0))).is_null()


# UI-05: a cabeça do de trás aparece acima do da frente; onde os dois se cobrem, vence o da frente.
func test_pick_prefers_the_nearest_to_the_camera() -> void:
	var back := _add(Vector2(50, 28))
	var front := _add(Vector2(50, 30))
	assert_object(Selection.pick(_colony, _camera, _pixel(Vector2(50, 30), 1.8))).is_same(front)
	assert_object(Selection.pick(_colony, _camera, _pixel(Vector2(50, 28), 3.3))).is_same(back)


# UI-05: o alvo é do tamanho do Gopher.
func test_a_baby_is_a_small_target() -> void:
	var baby := _add(Vector2(50, 30), 0)
	assert_object(Selection.pick(_colony, _camera, _pixel(Vector2(50, 30), 0.6))).is_same(baby)
	assert_object(Selection.pick(_colony, _camera, _pixel(Vector2(51.3, 30), 0.6))).is_null()


# UI-06
func test_clicking_selects_and_unselects() -> void:
	var selection := Selection.new()
	var first := _add(Vector2(10, 10))
	var second := _add(Vector2(20, 10))
	var seen: Array = []
	selection.changed.connect(func(gopher: Gopher) -> void: seen.append(gopher))
	selection.click(first)
	assert_object(selection.selected).is_same(first)
	selection.click(second)
	assert_object(selection.selected).is_same(second)
	selection.click(second)
	assert_object(selection.selected).is_null()
	selection.click(first)
	selection.click(null)
	assert_object(selection.selected).is_null()
	assert_array(seen).is_equal([first, second, null, first, null])


# UI-06: clicar num nome sempre seleciona, mesmo o já selecionado.
func test_select_does_not_toggle() -> void:
	var selection := Selection.new()
	var gopher := _add(Vector2(10, 10))
	selection.select(gopher)
	selection.select(gopher)
	assert_object(selection.selected).is_same(gopher)
