class_name LongRun
extends SceneTree

# Executa a Simulação sem tela por N minutos de jogo e emite a população por minuto.
const SECONDS_PER_MINUTE := 60
const TICKS_PER_MINUTE := Simulation.TICKS_PER_SECOND * SECONDS_PER_MINUTE
const DEFAULT_SEED := 1
const DEFAULT_MINUTES := 10


static func run(
	rng_seed: int, minutes: int, gophers: int = Simulation.INITIAL_GOPHERS
) -> PackedStringArray:
	var simulation := Simulation.new(rng_seed, gophers)
	var lines := PackedStringArray(["minute,population", "0,%d" % simulation.population()])
	for minute in range(1, minutes + 1):
		simulation.advance(TICKS_PER_MINUTE)
		lines.append("%d,%d" % [minute, simulation.population()])
	return lines


func _initialize() -> void:
	var options := CliArgs.parse(OS.get_cmdline_user_args())
	var rng_seed := int(options.get("seed", str(DEFAULT_SEED)))
	var minutes := int(options.get("minutes", str(DEFAULT_MINUTES)))
	var gophers := int(options.get("gophers", str(Simulation.INITIAL_GOPHERS)))
	var out_path := str(options.get("out", ""))

	var start_usec := Time.get_ticks_usec()
	var lines := run(rng_seed, minutes, gophers)
	var elapsed_usec := Time.get_ticks_usec() - start_usec

	if not out_path.is_empty():
		var file := FileAccess.open(out_path, FileAccess.WRITE)
		if file == null:
			printerr(
				(
					"Erro ao escrever CSV em '%s': %s"
					% [out_path, error_string(FileAccess.get_open_error())]
				)
			)
			quit(1)
			return
		file.store_string("\n".join(lines) + "\n")
		file.close()

	for line in lines:
		print(line)

	var elapsed_s := float(elapsed_usec) / 1_000_000.0
	var total_ticks := maxi(minutes, 0) * TICKS_PER_MINUTE
	var avg_tick_ms := 0.0
	if total_ticks > 0:
		avg_tick_ms = (float(elapsed_usec) / 1000.0) / float(total_ticks)
	print("tempo_real_s=%.2f tick_medio_ms=%.4f" % [elapsed_s, avg_tick_ms])
	quit(0)
