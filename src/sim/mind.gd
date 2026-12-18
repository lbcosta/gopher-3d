class_name Mind
extends RefCounted
# CMP-01..CMP-06, CMP-08, CMP-09, GOP-16, SOC-07, SOC-12, SOC-14:
# percepção, Intenção com histerese, saída de Expulsão, Dica, Rivalidade, orientação e Humor.

enum Intent { LEAVE, EAT, TALK, SEEK_MATE, WANDER }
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
const _ANGER_RADIUS_SQ := ANGER_RADIUS * ANGER_RADIUS
const _EMPTY_DICT := {}

var _world: World
var _colony_ref: WeakRef
# Listas reaproveitadas nas consultas às grades para não alocar durante o Tick (DES-05).
var _plant_buffer: Array = []
var _gopher_buffer: Array = []
# Buffer próprio de mood_of para o desenho nunca interferir nas listas da Simulação (CMP-09).
var _mood_buffer: Array = []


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
	if gopher.exiled:
		return Mood.EXILED
	if _sees_hated(gopher):
		return Mood.ANGRY
	if gopher.is_hungry():
		return Mood.HUNGRY
	if gopher.loneliness >= LONELY_AT:
		return Mood.LONELY
	var mood := Mood.SLEEPY if gopher.stage == Gopher.Stage.ELDER else Mood.NEUTRAL
	if _is_in_love(gopher):
		mood = Mood.IN_LOVE
	elif gopher.age - gopher.last_joy_age < HAPPY_TICKS:
		mood = Mood.HAPPY
	return mood


func _is_in_love(gopher: Gopher) -> bool:
	if gopher.talking_to != 0 and gopher.loves(gopher.talking_to):
		return true
	if gopher.mate == 0:
		return false
	var colony := _colony()
	var mate := colony.by_id(gopher.mate) if colony != null else null
	return mate != null and gopher.position.distance_squared_to(mate.position) <= _ANGER_RADIUS_SQ


static func orient_to_edge(gopher: Gopher) -> void:
	# CMP-08, SOC-14: aponta para o ponto mais próximo da borda da Maquete.
	var pos := gopher.position
	var best := pos.x
	var dir := Vector2.LEFT
	var d_right := float(World.WIDTH) - pos.x
	if d_right < best:
		best = d_right
		dir = Vector2.RIGHT
	if pos.y < best:
		best = pos.y
		dir = Vector2.UP
	var d_bottom := float(World.DEPTH) - pos.y
	if d_bottom < best:
		dir = Vector2.DOWN
	gopher.set_heading_vector(dir)


func check_rival(gopher: Gopher, colony_hint: Colony = null) -> void:
	# SOC-12: registra Rivalidade se o alvo de Comer já sumiu antes de trocar de Intenção.
	var plant := gopher.target_plant
	if plant == null or not plant.gone:
		return
	var colony := colony_hint if colony_hint != null else _colony()
	_notice_rival(gopher, plant, colony)


func rethink(gopher: Gopher, colony_hint: Colony = null) -> void:
	# CMP-02: reavalia na hora sem histerese quando a Intenção atual terminou ou foi recusada.
	gopher.think_in = THINK_EVERY_TICKS - 1
	var colony := colony_hint if colony_hint != null else _colony()
	_rethink(gopher, true, colony)
	_orient_to_target(gopher, colony)


func update(gopher: Gopher, colony_hint: Colony = null) -> void:
	# CMP-08, SOC-12, SOC-14: em Expulsão, Sair vence todas as outras e aponta para a borda.
	if gopher.exiled:
		check_rival(gopher, colony_hint)
		gopher.intent = Intent.LEAVE
		gopher.target_plant = null
		gopher.target_gopher = 0
		orient_to_edge(gopher)
		return
	# SOC-05: quem está em Conversa mantém TALK e não reavalia até o fim.
	if gopher.talking_to != 0:
		return
	# CMP-02: mantém o ciclo individual escalonado; reavalia na vez ou se o alvo ficou impossível.
	if gopher.intent == Intent.WANDER:
		if gopher.think_in > 0:
			gopher.think_in -= 1
			return
		gopher.think_in = THINK_EVERY_TICKS - 1
		var colony := colony_hint if colony_hint != null else _colony()
		_rethink(gopher, false, colony)
		_orient_to_target(gopher, colony)
		return
	var due := gopher.think_in <= 0
	if due:
		gopher.think_in = THINK_EVERY_TICKS - 1
	else:
		gopher.think_in -= 1
	var colony := colony_hint if colony_hint != null else _colony()
	var impossible := false
	var talk_target: Gopher = null
	if gopher.intent == Intent.EAT:
		var plant := gopher.target_plant
		if plant == null:
			impossible = true
		elif plant.gone:
			_notice_rival(gopher, plant, colony)
			impossible = true
		elif gopher.satiety >= Gopher.MAX_SATIETY or plant.age < plant.ready_at:
			impossible = true
		elif gopher.position.distance_squared_to(plant.position) > _SIGHT_RADIUS_SQ:
			impossible = plant != gopher.tip
	elif gopher.intent == Intent.TALK:
		if colony == null or gopher.target_gopher == 0 or gopher.stage < Gopher.Stage.TEEN:
			impossible = true
		else:
			talk_target = colony.by_id(gopher.target_gopher)
			impossible = (
				talk_target == null
				or talk_target.exiled
				or talk_target.talking_to != 0
				or talk_target.stage < Gopher.Stage.TEEN
				or gopher.position.distance_squared_to(talk_target.position) > _SIGHT_RADIUS_SQ
				or (
					not gopher.affinity.is_empty()
					and float(gopher.affinity.get(talk_target.id, 0.0)) <= Social.HATE_AT
				)
				or colony.social.on_cooldown(gopher.id, talk_target.id)
			)
	elif gopher.intent == Intent.SEEK_MATE:
		impossible = (
			gopher.target_gopher == 0
			or gopher.target_gopher != gopher.mate
			or not _can_seek_mate(gopher, colony)
		)
	if impossible or due:
		_rethink(gopher, impossible, colony)
		_orient_to_target(gopher, colony)
	elif gopher.intent == Intent.EAT and gopher.target_plant != null:
		gopher.set_heading_vector(gopher.target_plant.position - gopher.position)
	elif gopher.intent == Intent.TALK and talk_target != null:
		gopher.set_heading_vector(talk_target.position - gopher.position)
	elif gopher.intent == Intent.SEEK_MATE:
		_orient_to_target(gopher, colony)


func nearest_ready_plant(center: Vector2) -> Plant:
	# CMP-01, CMP-06, DES-04: busca pela grade a Planta pronta mais próxima na Visão.
	if _world == null or _world.plants.is_empty():
		return null
	_world.query_plants(center, SIGHT_RADIUS, _plant_buffer)
	var nearest: Plant = null
	var nearest_sq := INF
	for plant: Plant in _plant_buffer:
		if plant.age < plant.ready_at:
			continue
		var dist_sq := center.distance_squared_to(plant.position)
		if dist_sq <= _SIGHT_RADIUS_SQ and dist_sq < nearest_sq:
			nearest_sq = dist_sq
			nearest = plant
	return nearest


func _sees_hated(gopher: Gopher) -> bool:
	# CMP-09: usa a grade espacial só quando o Gopher odeia alguém, sem mudar a Simulação.
	if not gopher.has_hated():
		return false
	var colony := _colony()
	if colony == null:
		return false
	var center := gopher.position
	colony.query_nearby(center, ANGER_RADIUS, _mood_buffer)
	var affinities := gopher.affinity
	for other: Gopher in _mood_buffer:
		if other == gopher or not other.alive or other.left:
			continue
		if (
			center.distance_squared_to(other.position) <= _ANGER_RADIUS_SQ
			and float(affinities.get(other.id, 0.0)) <= Social.HATE_AT
		):
			return true
	return false


func _notice_rival(gopher: Gopher, plant: Plant, colony: Colony) -> void:
	# SOC-12: se outro Gopher, na Visão, comeu o alvo de Comer, subtrai RIVAL_DELTA da Afinidade.
	var eater_id := plant.eaten_by
	if eater_id == 0 or eater_id == gopher.id or colony == null:
		return
	var eater := colony.by_id(eater_id)
	if eater != null and gopher.position.distance_squared_to(eater.position) <= _SIGHT_RADIUS_SQ:
		gopher.change_affinity(eater_id, -Social.RIVAL_DELTA)


func _orient_to_target(gopher: Gopher, colony: Colony = null) -> void:
	if gopher.intent == Intent.LEAVE:
		orient_to_edge(gopher)
	elif gopher.intent == Intent.EAT and gopher.target_plant != null:
		gopher.set_heading_vector(gopher.target_plant.position - gopher.position)
	elif (
		(gopher.intent == Intent.TALK or gopher.intent == Intent.SEEK_MATE)
		and gopher.talking_to == 0
		and gopher.target_gopher != 0
	):
		var target_colony := colony if colony != null else _colony()
		if target_colony == null:
			return
		var target := target_colony.by_id(gopher.target_gopher)
		if target != null:
			gopher.set_heading_vector(target.position - gopher.position)


func _rethink(gopher: Gopher, impossible: bool, colony: Colony = null) -> void:
	# CMP-08, SOC-12: em Expulsão, nenhuma outra Intenção pode competir com Sair.
	if gopher.exiled:
		check_rival(gopher, colony)
		gopher.intent = Intent.LEAVE
		gopher.target_plant = null
		gopher.target_gopher = 0
		return
	# CMP-03..CMP-05: só consulta as grades espaciais quando a Intenção tem chance de vencer.
	var eat_need := need_to_eat(gopher)
	var talk_need := need_to_talk(gopher)
	var mate_need := MATE_URGENCY if _can_seek_mate(gopher, colony) else 0.0
	var current := gopher.intent
	var threshold := -1.0
	if not impossible:
		var current_need := WANDER_URGENCY
		if current == Intent.EAT:
			current_need = eat_need
		elif current == Intent.TALK:
			current_need = talk_need
		elif current == Intent.SEEK_MATE:
			current_need = mate_need
		threshold = current_need + HYSTERESIS

	var eat_ok := eat_need > 0.0 and _can_beat(Intent.EAT, eat_need, current, impossible, threshold)
	var talk_ok := (
		talk_need > 0.0 and _can_beat(Intent.TALK, talk_need, current, impossible, threshold)
	)

	var mate_ok := (
		mate_need > 0.0 and _can_beat(Intent.SEEK_MATE, mate_need, current, impossible, threshold)
	)
	# Encontrar o par já tem alvo viável. Só procura outros alvos se puderem vencê-lo.
	if mate_ok:
		eat_ok = eat_ok and eat_need >= mate_need
		talk_ok = talk_ok and talk_need >= mate_need

	# Empate de Necessidade segue a ordem da tabela.
	if eat_ok and (not talk_ok or eat_need >= talk_need):
		if _try_pick_eat(gopher):
			return
		if talk_ok and _try_pick_talk(gopher, colony):
			return
	elif talk_ok:
		if _try_pick_talk(gopher, colony):
			return
		if eat_ok and _try_pick_eat(gopher):
			return

	gopher.intent = Intent.SEEK_MATE if mate_ok else Intent.WANDER
	gopher.target_plant = null
	gopher.target_gopher = gopher.mate if mate_ok else 0


func _can_seek_mate(gopher: Gopher, colony: Colony) -> bool:
	return (
		gopher.mate != 0
		and colony != null
		and colony.family.can_breed(colony.family.couple_of(gopher))
	)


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
	# CMP-03, CMP-06, SOC-07: prefere Planta pronta na Visão; usa a Dica só se não houver outra.
	var plant := nearest_ready_plant(gopher.position)
	if plant == null:
		var tip := gopher.tip
		if tip != null and tip.age >= tip.ready_at:
			plant = tip
	if plant == null:
		return false
	gopher.intent = Intent.EAT
	gopher.target_plant = plant
	gopher.target_gopher = 0
	return true


func _try_pick_talk(gopher: Gopher, colony: Colony = null) -> bool:
	var target := _best_talk_target(gopher, colony)
	if target == null:
		return false
	gopher.intent = Intent.TALK
	gopher.target_gopher = target.id
	gopher.target_plant = null
	return true


func _best_talk_target(gopher: Gopher, colony_hint: Colony = null) -> Gopher:
	# CMP-01, CMP-03, CMP-06, DES-02, DES-04: maior Afinidade na Visão; empate no mais próximo.
	# Confere quem procura uma vez só e descarta candidatos pelos testes mais baratos primeiro.
	var colony := colony_hint if colony_hint != null else _colony()
	if (
		colony == null
		or not gopher.alive
		or gopher.left
		or gopher.exiled
		or gopher.stage < Gopher.Stage.TEEN
		or gopher.talking_to != 0
	):
		return null
	var center := gopher.position
	colony.query_sight(center, _gopher_buffer)
	var affinities := gopher.affinity
	var has_affinities := not affinities.is_empty()
	var cooldown_raw: Variant = colony.social.cooldown_table(gopher.id)
	var has_cooldowns := cooldown_raw != null
	var cooldown_dict: Dictionary = cooldown_raw if has_cooldowns else _EMPTY_DICT
	var now := _world.tick if _world != null else 0
	var best: Gopher = null
	var best_affinity := -INF
	var best_dist_sq := INF
	for candidate: Gopher in _gopher_buffer:
		if (
			candidate.talking_to != 0
			or candidate.exiled
			or candidate.left
			or candidate.stage < Gopher.Stage.TEEN
			or not candidate.alive
			or candidate == gopher
		):
			continue
		var dist_sq := center.distance_squared_to(candidate.position)
		if dist_sq > _SIGHT_RADIUS_SQ:
			continue
		var cid := candidate.id
		var aff := 0.0
		if has_affinities:
			aff = float(affinities.get(cid, 0.0))
			if aff <= Social.HATE_AT:
				continue
		if has_cooldowns and int(cooldown_dict.get(cid, -1)) > now:
			continue
		if cid == gopher.mate:
			return candidate
		if aff < best_affinity or (aff == best_affinity and dist_sq >= best_dist_sq):
			continue
		best_affinity = aff
		best_dist_sq = dist_sq
		best = candidate
	return best


func _colony() -> Colony:
	return _colony_ref.get_ref() as Colony if _colony_ref != null else null
