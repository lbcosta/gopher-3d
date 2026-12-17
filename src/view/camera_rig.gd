class_name CameraRig
extends Camera3D
# UI-02, UI-03, UI-04: câmera de perspectiva com ângulo fixo, zoom limitado, arrasto e seguir.

const FRAME_MARGIN := 0.04
const ZOOM_STEP_FACTOR := 0.9
const FOLLOW_RATE := 8.0
const _DRAG_BUTTON_MASK := MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE

var following: Gopher = null

var focus: Vector2 = Vector2(World.WIDTH * 0.5, World.DEPTH * 0.5):
	set(value):
		focus = Vector2(clampf(value.x, 0.0, World.WIDTH), clampf(value.y, 0.0, World.DEPTH))
		_apply_transform()

var distance: float = View.ZOOM_MAX:
	set(value):
		distance = clampf(value, View.ZOOM_MIN, View.ZOOM_MAX)
		_apply_transform()


func _ready() -> void:
	projection = PROJECTION_PERSPECTIVE
	keep_aspect = KEEP_HEIGHT
	fov = View.FOV
	frame_diorama()


# UI-04: suavização exponencial garante o mesmo ritmo de aproximação em qualquer FPS.
func _process(delta: float) -> void:
	if following == null or not following.is_present() or delta <= 0.0:
		return
	var weight := 1.0 - exp(-FOLLOW_RATE * delta)
	focus = focus.lerp(following.position, weight)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button_event := event as InputEventMouseButton
		if not button_event.pressed:
			return
		var steps := button_event.factor if button_event.factor > 0.0 else 1.0
		if button_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(steps)
			_mark_input_handled()
		elif button_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(-steps)
			_mark_input_handled()
	elif event is InputEventMouseMotion:
		var motion_event := event as InputEventMouseMotion
		if (motion_event.button_mask & _DRAG_BUTTON_MASK) != 0:
			pan_pixels(motion_event.relative)
			_mark_input_handled()


# UI-02, ART-05: enquadra a base inteira da Maquete com folga e centralização em perspectiva.
func frame_diorama() -> void:
	var view_size := _viewport_size()
	var aspect := view_size.x / view_size.y
	var pitch := deg_to_rad(View.PITCH)
	var sin_pitch := sin(pitch)
	var cos_pitch := cos(pitch)
	var tan_half_y := tan(deg_to_rad(View.FOV) * 0.5)
	var tan_half_x := tan_half_y * aspect
	var usable_fraction := 1.0 - 2.0 * FRAME_MARGIN
	var half_width := World.WIDTH * 0.5 + StageSet.MARGIN
	var half_depth := World.DEPTH * 0.5 + StageSet.MARGIN
	var vertical_slope := usable_fraction * tan_half_y
	var needed_y := (
		half_depth
		* (sin_pitch * sin_pitch - vertical_slope * vertical_slope * cos_pitch * cos_pitch)
		/ (vertical_slope * sin_pitch)
	)
	var needed_x := half_depth * cos_pitch + half_width / (usable_fraction * tan_half_x)
	var target_distance := clampf(maxf(needed_x, needed_y), View.ZOOM_MIN, View.ZOOM_MAX)
	# Deslocamento em Z que iguala as margens projetadas superior e inferior da base.
	var depth_shift := (
		(
			-target_distance
			+ sqrt(
				(
					target_distance * target_distance
					+ 4.0 * half_depth * half_depth * cos_pitch * cos_pitch
				)
			)
		)
		/ (2.0 * cos_pitch)
	)
	# Recalcula a distância horizontal considerando a borda frontal mais próxima do foco deslocado.
	var front_depth := half_depth - depth_shift
	needed_x = front_depth * cos_pitch + half_width / (usable_fraction * tan_half_x)
	focus = Vector2(World.WIDTH * 0.5, World.DEPTH * 0.5 + depth_shift)
	distance = maxf(needed_x, needed_y)


# UI-03: cada passo positivo aproxima 10%.
func zoom(steps: float) -> void:
	distance = distance * pow(ZOOM_STEP_FACTOR, steps)


# UI-03, UI-04: arrastar delta pixels move o foco com o mouse e interrompe o seguir.
func pan_pixels(delta: Vector2) -> void:
	if delta.is_zero_approx():
		return
	following = null
	var view_size := _viewport_size()
	if get_viewport() != null:
		var center := view_size * 0.5
		var origin := project_ray_origin(center + delta)
		var direction := project_ray_normal(center + delta)
		if direction.y < -0.001:
			var hit := origin + direction * (-origin.y / direction.y)
			focus -= Vector2(hit.x, hit.z) - focus
			return
	var cm_per_px := (2.0 * distance * tan(deg_to_rad(View.FOV) * 0.5)) / view_size.y
	focus -= Vector2(delta.x * cm_per_px, delta.y * cm_per_px / sin(deg_to_rad(View.PITCH)))


func ground_point(screen_position: Vector2) -> Vector2:
	var origin := project_ray_origin(screen_position)
	var direction := project_ray_normal(screen_position)
	if direction.y >= -0.0001:
		return focus
	var hit := origin + direction * (-origin.y / direction.y)
	return Vector2(hit.x, hit.z)


func _apply_transform() -> void:
	projection = PROJECTION_PERSPECTIVE
	keep_aspect = KEEP_HEIGHT
	fov = View.FOV
	var pitch := deg_to_rad(View.PITCH)
	var target := Vector3(focus.x, 0.0, focus.y)
	var offset := Vector3(0.0, sin(pitch), cos(pitch)) * distance
	var cam_transform := Transform3D(Basis(Vector3.RIGHT, -pitch), target + offset)
	if is_inside_tree():
		global_transform = cam_transform
	else:
		transform = cam_transform


func _viewport_size() -> Vector2:
	var viewport := get_viewport()
	if viewport != null:
		var size := viewport.get_visible_rect().size
		if size.x > 0.0 and size.y > 0.0:
			return size
	return Vector2(
		float(ProjectSettings.get_setting("display/window/size/viewport_width", 1600)),
		float(ProjectSettings.get_setting("display/window/size/viewport_height", 900)),
	)


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
