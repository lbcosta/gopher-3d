class_name Simulation
extends RefCounted

# SIM-01, SIM-02, SIM-07, SIM-09, SIM-10: laço determinístico da Simulação em Ticks fixos.
const TICKS_PER_SECOND := 60
const INITIAL_GOPHERS := 40
const INITIAL_SATIETY_MIN := 6
const LOG_LIMIT := 200

var tick: int = 0
var rng: RandomNumberGenerator
var world: World
var colony: Colony
var log_events: Array[Event] = []


func _init(rng_seed: int, gophers: int = INITIAL_GOPHERS) -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = rng_seed
	world = World.new(rng)
	colony = Colony.new(rng, world)
	colony.populate(gophers)


func advance(ticks: int = 1) -> void:
	# Todo estado da Simulação muda dentro de um Tick na ordem de SIM-09 (SIM-01, SIM-09).
	for _i in ticks:
		tick += 1
		world.advance()
		colony.begin_tick()
		for gopher in colony.members:
			colony.act(gopher)
		colony.social.finish_conversations()
		colony.social.judge(colony)
		colony.remove_dead()
		_record_tick_events()


func population() -> int:
	var alive := 0
	for gopher in colony.members:
		if gopher.alive and not gopher.left:
			alive += 1
	return alive


func _record_tick_events() -> void:
	var tick_events := colony.events
	if tick_events.is_empty():
		return
	for event in tick_events:
		log_events.append(event)
	var overflow := log_events.size() - LOG_LIMIT
	if overflow > 0:
		for i in LOG_LIMIT:
			log_events[i] = log_events[i + overflow]
		log_events.resize(LOG_LIMIT)
	colony.deliver_events()
