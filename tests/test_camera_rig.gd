extends GdUnitTestSuite

var _viewport: SubViewport
var _camera: CameraRig


func before_test() -> void:
	_viewport = auto_free(SubViewport.new())
	_viewport.size = Vector2i(1600, 900)
	add_child(_viewport)
	_camera = CameraRig.new()
	_viewport.add_child(_camera)
	_camera.make_current()


# UI-02
func test_camera_looks_down_at_the_fixed_angle() -> void:
	_camera.focus = Vector2(30, 20)
	_camera.distance = 80.0
	assert_float(_camera.fov).is_equal_approx(30.0, 0.001)
	assert_int(_camera.projection).is_equal(Camera3D.PROJECTION_PERSPECTIVE)
	var forward := -_camera.global_basis.z
	assert_float(rad_to_deg(asin(-forward.y))).is_equal_approx(55.0, 0.01)
	assert_float(_camera.global_position.distance_to(Vector3(30, 0, 20))).is_equal_approx(
		80.0, 0.01
	)
	assert_float(_camera.global_position.x).is_equal_approx(30.0, 0.001)
	assert_float(_camera.global_position.z).is_greater(20.0)


# UI-02, ART-05: a Maquete é a base inteira, não só o Chão.
func test_opening_view_frames_the_whole_base() -> void:
	var size := Vector2i(1600, 900)
	_viewport.size = size
	_camera.frame_diorama()
	var base := Rect2(0, 0, World.WIDTH, World.DEPTH).grow(StageSet.MARGIN)
	var screen := Rect2(Vector2.ZERO, size).grow(-size.x * 0.01)
	for corner in [base.position, base.end, Vector2(base.position.x, base.end.y)]:
		var at := _camera.unproject_position(Vector3(corner.x, 0, corner.y))
		assert_bool(screen.has_point(at)).is_true()


# UI-02
func test_opening_view_frames_the_whole_ground(
	size: Vector2i, _test_parameters := [[Vector2i(1600, 900)], [Vector2i(900, 900)]]
) -> void:
	_viewport.size = size
	_camera.frame_diorama()
	var tightest := INF
	for corner in [Vector2(0, 0), Vector2(100, 0), Vector2(0, 60), Vector2(100, 60)]:
		var at := _camera.unproject_position(Vector3(corner.x, 0, corner.y))
		var margin := minf(minf(at.x, size.x - at.x) / size.x, minf(at.y, size.y - at.y) / size.y)
		assert_float(margin).is_greater(0.02)
		tightest = minf(tightest, margin)
	# Enquadrada, não perdida no meio da mesa.
	assert_float(tightest).is_less(0.14)
	assert_vector(_camera.focus).is_equal_approx(Vector2(50, 30), Vector2(0.01, 12.0))


# UI-03
func test_zoom_stays_between_the_limits() -> void:
	_camera.distance = 100.0
	_camera.zoom(1)
	assert_float(_camera.distance).is_equal_approx(90.0, 0.001)
	_camera.zoom(-1)
	assert_float(_camera.distance).is_equal_approx(100.0, 0.001)
	_camera.zoom(100)
	assert_float(_camera.distance).is_equal(25.0)
	_camera.zoom(-100)
	assert_float(_camera.distance).is_equal(220.0)


# UI-03
func test_view_center_never_leaves_the_ground() -> void:
	_camera.focus = Vector2(-5, 90)
	assert_vector(_camera.focus).is_equal(Vector2(0, 60))
	_camera.distance = 60.0
	for i in 50:
		_camera.pan_pixels(Vector2(-400, 400))
	assert_vector(_camera.focus).is_equal(Vector2(100, 0))


# UI-03: o Chão acompanha o mouse.
func test_dragging_moves_the_ground_with_the_mouse() -> void:
	_camera.focus = Vector2(50, 30)
	_camera.distance = 80.0
	var center := Vector2(800, 450)
	_camera.pan_pixels(Vector2(10, 0))
	assert_float(_camera.focus.x).is_less(50.0)
	var at := _camera.unproject_position(Vector3(50, 0, 30))
	assert_vector(at).is_equal_approx(center + Vector2(10, 0), Vector2(0.5, 0.5))
	_camera.focus = Vector2(50, 30)
	_camera.pan_pixels(Vector2(0, 10))
	assert_float(_camera.focus.y).is_less(30.0)
	at = _camera.unproject_position(Vector3(50, 0, 30))
	assert_vector(at).is_equal_approx(center + Vector2(0, 10), Vector2(0.5, 0.5))


func test_ground_point_is_the_inverse_of_the_projection() -> void:
	_camera.focus = Vector2(40, 25)
	_camera.distance = 90.0
	for point in [Vector2(40, 25), Vector2(55, 12), Vector2(28, 33)]:
		var pixel := _camera.unproject_position(Vector3(point.x, 0, point.y))
		assert_vector(_camera.ground_point(pixel)).is_equal_approx(point, Vector2(0.02, 0.02))
