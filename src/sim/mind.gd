class_name Mind
extends RefCounted
# CMP-01..CMP-06, CMP-09, GOP-16: percepção, Intenção com histerese, orientação ao alvo e Humor.

enum Intent { EAT, TALK, WANDER }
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
var _colony_ref: WeakRef
# Listas reaproveitadas nas consultas às grades para não alocar durante o Tick (DES-05).
var _plant_buffer: Array = []
var _gopher_buffer: Array = []


func _init(world: World, colony: Colony = null) -> void:
	_world = world
	if colony != null:
		_colony_ref = weakref(colony)


static func need_to_eat(gopher: Gopher) -> float:
	# CMP-03: 0 se Cheio; sobe linearmente com a falta de Saciedade e dobra com Fome, até 1.
	if gopher.is_full():
		return 0.0
	var need := (Gopher.MAX_SATIETY - gopher.satiety) / Gopher.MAX_SATIETY
	if gopher.is_hungry():
		need *= HUNGER_URGENCY
	return minf(1.0, need)


static func need_to_talk(gopher: Gopher) -> float:
	# CMP-03: Solidão / 10 para quem fala; bebês e crianças não conversam.
	if not gopher.can_speak():
		return 0.0
	return clampf(gopher.loneliness / Gopher.MAX_LONELINESS, 0.0, 1.0)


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


func rethink(gopher: Gopher) -> void:
	# CMP-02: reavalia na hora sem histerese quando a Intenção atual terminou ou foi recusada.
	gopher.think_in = THINK_EVERY_TICKS - 1
	_rethink(gopher, true)
	_orient_to_target(gopher)


func update(gopher: Gopher) -> void:
	# SOC-05: quem está em Conversa mantém TALK e não reavalia até o fim.
	if gopher.talking_to != 0:
		return
	# CMP-02: mantém o ciclo individual escalonado; reavalia na vez ou se o alvo ficou impossível.
	if gopher.intent == Intent.WANDER:
		if gopher.think_in > 0:
			gopher.think_in -= 1
			return
		gopher.think_in = THINK_EVERY_TICKS - 1
		_rethink(gopher, false)
		_orient_to_target(gopher)
		return
	var due := gopher.think_in <= 0
	if due:
		gopher.think_in = THINK_EVERY_TICKS - 1
	else:
		gopher.think_in -= 1
	var impossible := _is_target_impossible(gopher)
	if impossible or due:
		_rethink(gopher, impossible)
	_orient_to_target(gopher)


func _is_target_impossible(gopher: Gopher) -> bool:
	if gopher.intent == Intent.EAT:
		var plant := gopher.target_plant
		return (
			plant == null
			or plant.gone
			or gopher.satiety >= Gopher.MAX_SATIETY
			or plant.age < plant.ready_at
			or gopher.position.distance_squared_to(plant.position) > _SIGHT_RADIUS_SQ
		)
	if gopher.intent == Intent.TALK:
		var colony := _colony()
		if colony == null or gopher.target_gopher == 0:
			return true
		var target := colony.by_id(gopher.target_gopher)
		return (
			target == null
			or not colony.social.can_talk(gopher, target)
			or gopher.hates(target.id)
			or gopher.position.distance_squared_to(target.position) > _SIGHT_RADIUS_SQ
		)
	return false


func _orient_to_target(gopher: Gopher) -> void:
	if gopher.intent == Intent.EAT and gopher.target_plant != null:
		gopher.set_heading_vector(gopher.target_plant.position - gopher.position)
	elif gopher.intent == Intent.TALK and gopher.talking_to == 0 and gopher.target_gopher != 0:
		var colony := _colony()
		if colony == null:
			return
		var target := colony.by_id(gopher.target_gopher)
		if target != null:
			gopher.set_heading_vector(target.position - gopher.position)


func _rethink(gopher: Gopher, impossible: bool) -> void:
	# CMP-03..CMP-05: só consulta as grades espaciais quando a Intenção tem chance de vencer.
	var eat_need := need_to_eat(gopher)
	var talk_need := need_to_talk(gopher)
	var current := gopher.intent
	var threshold := -1.0
	if not impossible:
		var current_need := WANDER_URGENCY
		if current == Intent.EAT:
			current_need = eat_need
		elif current == Intent.TALK:
			current_need = talk_need
		threshold = current_need + HYSTERESIS

	var eat_ok := eat_need > 0.0 and _can_beat(Intent.EAT, eat_need, current, impossible, threshold)
	var talk_ok := (
		talk_need > 0.0 and _can_beat(Intent.TALK, talk_need, current, impossible, threshold)
	)

	# Empate de Necessidade favorece quem vem antes na tabela: Comer antes de Conversar.
	if eat_ok and (not talk_ok or eat_need >= talk_need):
		if _try_pick_eat(gopher):
			return
		if talk_ok and _try_pick_talk(gopher):
			return
	elif talk_ok:
		if _try_pick_talk(gopher):
			return
		if eat_ok and _try_pick_eat(gopher):
			return

	gopher.intent = Intent.WANDER
	gopher.target_plant = null
	gopher.target_gopher = 0


func _can_beat(
	candidate: int, need: float, current: int, impossible: bool, threshold: float
) -> bool:
	if impossible:
		# CMP-04, CMP-05: sem Intenção válida não há histerese; empate vence Vagar.
		return need >= WANDER_URGENCY
	if candidate == current:
		# CMP-05: mantém a Intenção atual enquanto Vagar não superar por mais de HYSTERESIS.
		return WANDER_URGENCY <= threshold
	# CMP-05: só troca se superar a atual por mais de HYSTERESIS e não perder para Vagar.
	return need > threshold and need >= WANDER_URGENCY


func _try_pick_eat(gopher: Gopher) -> bool:
	var plant := _nearest_ready_plant(gopher.position)
	if plant == null:
		return false
	gopher.intent = Intent.EAT
	gopher.target_plant = plant
	gopher.target_gopher = 0
	return true


func _try_pick_talk(gopher: Gopher) -> bool:
	var target := _best_talk_target(gopher)
	if target == null:
		return false
	gopher.intent = Intent.TALK
	gopher.target_gopher = target.id
	gopher.target_plant = null
	return true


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


func _best_talk_target(gopher: Gopher) -> Gopher:
	# CMP-01, CMP-03, CMP-06, DES-04: maior Afinidade na Visão; empate no mais próximo.
	var colony := _colony()
	if colony == null or not gopher.can_speak():
		return null
	var social := colony.social
	var center := gopher.position
	colony.gophers_near(center, SIGHT_RADIUS, _gopher_buffer)
	var best: Gopher = null
	var best_affinity := -INF
	var best_dist_sq := INF
	for candidate: Gopher in _gopher_buffer:
		if candidate == gopher or not social.can_talk(gopher, candidate):
			continue
		var aff := gopher.affinity_for(candidate.id)
		if aff <= Social.HATE_AT:
			continue
		var dist_sq := center.distance_squared_to(candidate.position)
		if aff > best_affinity or (aff == best_affinity and dist_sq < best_dist_sq):
			best_affinity = aff
			best_dist_sq = dist_sq
			best = candidate
	return best


func _colony() -> Colony:
	return _colony_ref.get_ref() as Colony if _colony_ref != null else null
