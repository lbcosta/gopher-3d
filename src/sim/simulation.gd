class_name Simulation
extends RefCounted

# SIM-01, SIM-02, SIM-07: esqueleto determinístico da Simulação em Ticks fixos.
const TICKS_PER_SECOND := 60
const INITIAL_GOPHERS := 40
const INITIAL_SATIETY_MIN := 6

var tick: int = 0
var rng: RandomNumberGenerator

var _population: int = 0


func _init(rng_seed: int, gophers: int = INITIAL_GOPHERS) -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = rng_seed
	_population = gophers


func advance(ticks: int = 1) -> void:
	# Todo estado da Simulação muda dentro de um Tick (SIM-01).
	for _i in ticks:
		tick += 1


func population() -> int:
	return _population
