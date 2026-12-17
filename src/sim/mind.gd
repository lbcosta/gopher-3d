class_name Mind
extends RefCounted
# CMP-01..CMP-06, CMP-09, GOP-16: percepção, Intenção com histerese, orientação ao alvo e Humor.

enum Intent { EAT, WANDER }
enum Mood { EXILED, ANGRY, HUNGRY, LONELY, IN_LOVE, HAPPY, SLEEPY, NEUTRAL }

const SIGHT_RADIUS := 15.0
const THINK_EVERY_TICKS := 30
const HUNGER_URGENCY := 2.0
const MATE_URGENCY := 0.5
const BUILD_URGENCY := 0.4
const WANDER_URGENCY := 0.15
const HYSTERESIS := 0.1
const ANGER_RADIUS := 5.0
const LONELY_AT := 7.0
const HAPPY_TICKS := 600

const _SIGHT_RADIUS_SQ := SIGHT_RADIUS * SIGHT_RADIUS

var _world: World
# Lista reaproveitada nas consultas à grade para não alocar durante o Tick (DES-05).
var _plant_buffer: Array = []


func _init(world: World) -> void:
	_world = world


static func need_to_eat(gopher: Gopher) -> float:
	# CMP-03: 0 se Cheio; sobe linearmente com a falta de Saciedade e dobra com Fome, até 1.
	if gopher.is_full():
		return 0.0
	var need := (Gopher.MAX_SATIETY - gopher.satiety) / Gopher.MAX_SATIETY
	if gopher.is_hungry():
		need *= HUNGER_URGENCY
	return minf(1.0, need)


func mood_of(gopher: Gopher) -> int:
	# CMP-09: Humor calculado do estado do Gopher pela primeira linha verdadeira da tabela.
	# Exilado, bravo, solitário e apaixonado entram na E4/E5; aqui valem as linhas da E3.
	if gopher.is_hungry():
		return Mood.HUNGRY
	if gopher.age - gopher.last_joy_age < HAPPY_TICKS:
		return Mood.HAPPY
	if gopher.stage == Gopher.Stage.ELDER:
		return Mood.SLEEPY
	return Mood.NEUTRAL


func update(gopher: Gopher) -> void:
	# CMP-02: mantém o ciclo individual escalonado; reavalia na vez ou se o alvo ficou impossível.
	if gopher.intent == Intent.WANDER:
		if gopher.think_in > 0:
			gopher.think_in -= 1
			return
		gopher.think_in = THINK_EVERY_TICKS - 1
		_rethink(gopher, false)
		if gopher.intent == Intent.EAT:
			gopher.set_heading_vector(gopher.target_plant.position - gopher.position)
		return
	var due := gopher.think_in <= 0
	if due:
		gopher.think_in = THINK_EVERY_TICKS - 1
	else:
		gopher.think_in -= 1
	var plant := gopher.target_plant
	var impossible := (
		plant == null
		or plant.gone
		or gopher.satiety >= Gopher.MAX_SATIETY
		or plant.age < plant.ready_at
		or gopher.position.distance_squared_to(plant.position) > _SIGHT_RADIUS_SQ
	)
	if impossible or due:
		_rethink(gopher, impossible)
	if gopher.intent == Intent.EAT:
		gopher.set_heading_vector(gopher.target_plant.position - gopher.position)


func _rethink(gopher: Gopher, impossible: bool) -> void:
	# Só consulta a grade por Plantas quando Comer tem Necessidade suficiente para vencer.
	var eat_need := need_to_eat(gopher)
	if _can_eat_win(gopher, eat_need, impossible):
		var plant := _nearest_ready_plant(gopher.position)
		if plant != null:
			gopher.intent = Intent.EAT
			gopher.target_plant = plant
			return
	gopher.intent = Intent.WANDER
	gopher.target_plant = null


func _can_eat_win(gopher: Gopher, eat_need: float, impossible: bool) -> bool:
	if eat_need <= 0.0:
		return false
	if impossible:
		# CMP-04, CMP-05: sem Intenção válida não há histerese; empate fica com Comer.
		return eat_need >= WANDER_URGENCY
	if gopher.intent == Intent.EAT:
		# CMP-05: mantém Comer enquanto Vagar não superar por mais de HYSTERESIS.
		return WANDER_URGENCY <= eat_need + HYSTERESIS
	# CMP-05: só troca de Vagar para Comer se superar por mais de HYSTERESIS.
	return eat_need > WANDER_URGENCY + HYSTERESIS


func _nearest_ready_plant(center: Vector2) -> Plant:
	# CMP-01, CMP-06, DES-04: busca pela grade a Planta pronta mais próxima na Visão.
	if _world == null or _world.plants.is_empty():
		return null
	_world.plants_near(center, SIGHT_RADIUS, _plant_buffer)
	var nearest: Plant = null
	var nearest_sq := INF
	for plant: Plant in _plant_buffer:
		if plant.stage() != World.PlantStage.READY:
			continue
		var dist_sq := center.distance_squared_to(plant.position)
		if dist_sq < nearest_sq:
			nearest_sq = dist_sq
			nearest = plant
	return nearest
