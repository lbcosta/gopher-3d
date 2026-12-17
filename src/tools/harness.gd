class_name Harness
extends Node

# DES-01: executa o jogo com cenário fixo para tirar screenshot e medir Frame e Tick.
const MAIN_SCENE := preload("res://scenes/main.tscn")
const DEFAULT_SEED := 1
const DEFAULT_SIZE := Vector2i(1600, 900)
const SHOT_SETTLE_FRAMES := 30
const WINDOW_RESIZE_MAX_FRAMES := 10
const MEASURE_WARMUP_SECONDS := 1.0


static func parse_options(args: PackedStringArray) -> Dictionary:
	var raw := CliArgs.parse(args)
	var dof := not raw.has("no-dof")
	if raw.has("dof"):
		dof = str(raw["dof"]).to_lower() != "false"
	return {
		"seed": int(raw.get("seed", str(DEFAULT_SEED))),
		"gophers": int(raw.get("gophers", str(Simulation.INITIAL_GOPHERS))),
		"advance": int(raw.get("advance", "0")),
		"select": int(raw.get("select", "-1")),
		"camera": _parse_camera(str(raw.get("camera", ""))),
		"shot": str(raw.get("shot", "")),
		"measure": float(raw.get("measure", "0.0")),
		"dof": dof,
		"size": _parse_size(str(raw.get("size", ""))),
	}


func _ready() -> void:
	_run()


func _run() -> void:
	var options := parse_options(OS.get_cmdline_user_args())
	await _configure_window(options["size"])

	var game: Game = MAIN_SCENE.instantiate()
	game.rng_seed = options["seed"]
	game.initial_gophers = options["gophers"]
	add_child(game)

	if options["advance"] > 0:
		game.simulation.advance(options["advance"])
	var camera: CameraRig = game.get_node("Camera")
	if options["camera"] != null:
		var cam: Vector3 = options["camera"]
		game.look_at_ground(Vector2(cam.x, cam.y), cam.z)
	else:
		camera.frame_diorama()
	if options["select"] >= 0:
		game.select_by_index(options["select"])
		if game.selection.selected != null:
			camera.focus = game.selection.selected.position
	game.lens.enabled = options["dof"]
	game.lens.update(camera, game.get_node("Sun"))

	var shot_path: String = options["shot"]
	if not shot_path.is_empty():
		var saved_scale := game.time_scale
		game.time_scale = 0
		for _i in SHOT_SETTLE_FRAMES:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not _save_screenshot(shot_path):
			get_tree().quit(1)
			return
		game.time_scale = saved_scale

	var frame_samples := PackedFloat64Array()
	var measure_seconds: float = options["measure"]
	if measure_seconds > 0.0:
		frame_samples = await _measure(game, measure_seconds)

	var summary := {
		"gpu": RenderingServer.get_video_adapter_name(),
		"method": RenderingServer.get_current_rendering_method(),
		"population": game.simulation.population(),
		"tick": game.simulation.tick,
		"shot": shot_path,
		"frames": frame_samples.size(),
		"frame_p50_ms": Perf.percentile(frame_samples, 0.50),
		"frame_p99_ms": Perf.percentile(frame_samples, 0.99),
		"tick_avg_ms": _average(game.tick_samples),
	}
	print("HARNESS %s" % JSON.stringify(summary))
	get_tree().quit(0)


func _configure_window(size: Vector2i) -> void:
	# Desliga vsync e sai do modo maximizado para medir e fotografar no tamanho pedido.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	get_window().size = size
	# Espera o tamanho da janela chegar ao viewport antes de enquadrar a câmera.
	for _i in WINDOW_RESIZE_MAX_FRAMES:
		if Vector2i(get_viewport().get_visible_rect().size) == size:
			break
		await get_tree().process_frame


func _save_screenshot(shot_path: String) -> bool:
	var dir_path := shot_path.get_base_dir()
	if not dir_path.is_empty():
		var abs_dir := (
			ProjectSettings.globalize_path(dir_path)
			if dir_path.begins_with("res://") or dir_path.begins_with("user://")
			else dir_path
		)
		var dir_err := DirAccess.make_dir_recursive_absolute(abs_dir)
		if dir_err != OK:
			printerr("Erro ao criar pasta '%s': %s" % [abs_dir, error_string(dir_err)])
			return false
	var image := get_viewport().get_texture().get_image()
	if image == null:
		printerr("Erro ao capturar imagem da tela para '%s'" % shot_path)
		return false
	var save_err := image.save_png(shot_path)
	if save_err != OK:
		printerr("Erro ao salvar PNG em '%s': %s" % [shot_path, error_string(save_err)])
		return false
	return true


func _measure(game: Game, measure_seconds: float) -> PackedFloat64Array:
	var warmup_end_usec := Time.get_ticks_usec() + int(MEASURE_WARMUP_SECONDS * 1_000_000.0)
	while Time.get_ticks_usec() < warmup_end_usec:
		await get_tree().process_frame

	var frame_samples := PackedFloat64Array()
	game.tick_samples.clear()
	game.measuring = true
	var measure_start_usec := Time.get_ticks_usec()
	var measure_end_usec := measure_start_usec + int(measure_seconds * 1_000_000.0)
	var last_frame_usec := measure_start_usec
	while true:
		await get_tree().process_frame
		var now_usec := Time.get_ticks_usec()
		frame_samples.append(float(now_usec - last_frame_usec) / 1000.0)
		last_frame_usec = now_usec
		if now_usec >= measure_end_usec:
			break
	game.measuring = false
	return frame_samples


static func _parse_camera(text: String) -> Variant:
	if text.is_empty():
		return null
	var parts := text.split(",")
	if parts.size() != 3:
		return null
	return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))


static func _parse_size(text: String) -> Vector2i:
	if text.is_empty():
		return DEFAULT_SIZE
	var parts := text.to_lower().split("x")
	if parts.size() != 2:
		return DEFAULT_SIZE
	return Vector2i(int(parts[0]), int(parts[1]))


static func _average(samples: PackedFloat64Array) -> float:
	if samples.is_empty():
		return 0.0
	var total := 0.0
	for value in samples:
		total += value
	return total / float(samples.size())
