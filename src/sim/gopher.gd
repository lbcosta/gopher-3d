class_name Gopher
extends RefCounted
# GOP-01..GOP-04, GOP-10, GOP-11, GOP-22, GOP-24, GOP-26..GOP-28:
# estado de um Gopher individual, suas Fases da vida, escala e Saciedade.

enum Stage { BABY, CHILD, TEEN, ADULT, ELDER }
enum Speed { SLOW, NORMAL, FAST }
enum Metabolism { SLOW, NORMAL, FAST }
enum Lifespan { SHORT, MEDIUM, LONG }
enum Coat { CLASSIC, CHERRY, TANGERINE, GOLD, BUBBLEGUM, GRAPE, COCOA }

const MAX_SATIETY := 10.0
const HUNGRY_AT := 3.0
const SATIETY_LOSS := 0.001

const SPEED_STEP := {
	Speed.SLOW: 0.0125,
	Speed.NORMAL: 0.025,
	Speed.FAST: 0.05,
}
const SPEED_COST := {
	Speed.SLOW: 0.8,
	Speed.NORMAL: 1.0,
	Speed.FAST: 1.3,
}
const METABOLISM_FACTOR := {
	Metabolism.SLOW: 0.8,
	Metabolism.NORMAL: 1.0,
	Metabolism.FAST: 1.25,
}
const LIFESPAN := {
	Lifespan.SHORT: 21600,
	Lifespan.MEDIUM: 28800,
	Lifespan.LONG: 36000,
}

const LIFESPAN_JITTER_MIN := 0.9
const LIFESPAN_JITTER_MAX := 1.1
const ELDER_AT := 0.8
const ELDER_SPEED_FACTOR := 0.6

const MATURITY := {
	Stage.CHILD: {"min": 600, "max": 1200},
	Stage.TEEN: {"min": 1500, "max": 2400},
	Stage.ADULT: {"min": 2700, "max": 3600},
}

const TURN_CHANCE := 0.15
const MAX_TURN := 90
const SPAWN_ATTEMPTS := 100
const HIT_RADIUS := 1.6
const SCALE_BABY := 0.35
const SCALE_CHILD := 0.55
const SCALE_TEEN := 0.8

# Tabela densa derivada de SATIETY_LOSS e SPEED_COST para evitar busca em dicionário no Tick.
static var _satiety_loss_by_speed: PackedFloat64Array = PackedFloat64Array()

var id: int = 0
var gopher_name: String = ""
var generation: int = 0
var coat: int = Coat.CLASSIC
var speed: int = Speed.NORMAL
var age: int = 0
var satiety: float = MAX_SATIETY
var position: Vector2 = Vector2.ZERO
var direction: float = 0.0
var alive: bool = true
var timeline: Array[Event] = []
var hunger_reported: bool = false
# Contadores mínimos de Passos livres até outro Gopher ou uma Planta poder encostar (DES-02).
var clear_steps: int = 0
var plant_clear_steps: int = 0

# Idades em que o Gopher vira criança, adolescente e adulto, nessa ordem (GOP-10).
var maturity: PackedInt32Array = PackedInt32Array()

# Derivados da Idade guardados prontos porque são lidos muitas vezes por Tick.
var stage: int = Stage.BABY
var scale: float = SCALE_BABY
var hit_radius: float = HIT_RADIUS * SCALE_BABY


static func _static_init() -> void:
	_satiety_loss_by_speed.resize(Speed.size())
	for level: int in Speed.values():
		_satiety_loss_by_speed[level] = SATIETY_LOSS * float(SPEED_COST[level])


func set_age(value: int) -> void:
	age = value
	_update_derived()


func grow() -> bool:
	age += 1
	var next_satiety := satiety - _satiety_loss_by_speed[speed]
	satiety = next_satiety if next_satiety > 0.0 else 0.0
	# Adulto já atingiu escala 1 e não muda mais de Fase (o idoso só entra na E3).
	if stage == Stage.ADULT:
		return false
	var previous_stage := stage
	_update_derived()
	return stage != previous_stage


func eat(value: float) -> void:
	satiety = minf(MAX_SATIETY, satiety + value)
	if not is_hungry():
		hunger_reported = false


func is_hungry() -> bool:
	return satiety <= HUNGRY_AT


func is_full() -> bool:
	return satiety >= MAX_SATIETY


func _update_derived() -> void:
	if maturity.size() < 3:
		stage = Stage.BABY
		scale = SCALE_BABY
		hit_radius = HIT_RADIUS * scale
		return
	var child_at := maturity[0]
	var teen_at := maturity[1]
	var adult_at := maturity[2]
	if age >= adult_at:
		stage = Stage.ADULT
		scale = 1.0
	elif age >= teen_at:
		stage = Stage.TEEN
		scale = lerpf(SCALE_TEEN, 1.0, float(age - teen_at) / float(adult_at - teen_at))
	elif age >= child_at:
		stage = Stage.CHILD
		scale = lerpf(SCALE_CHILD, SCALE_TEEN, float(age - child_at) / float(teen_at - child_at))
	else:
		stage = Stage.BABY
		scale = lerpf(SCALE_BABY, SCALE_CHILD, float(age) / float(child_at))
	hit_radius = HIT_RADIUS * scale
