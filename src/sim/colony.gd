class_name Colony
extends RefCounted
# SIM-07..SIM-10, GOP-01, GOP-02, GOP-04, GOP-06..GOP-15, GOP-17..GOP-21,
# GOP-25, GOP-29..GOP-32, PLA-07, PLA-08:
# Colônia de Gophers vivos, geração inicial, movimento, alimentação, Eventos e consulta espacial.

const MAX_GOPHERS := 200
# Célula fina para Colisões reduzir os candidatos e o número de células por consulta (DES-02).
const _COLLISION_CELL := 5.0
const _INV_COLLISION_CELL := 1.0 / _COLLISION_CELL
const _INV_SIGHT_CELL := 1.0 / Mind.SIGHT_RADIUS
# Margem em cm além do alcance de toque usada para calcular quantos Passos livres faltam (DES-02).
const _LOOKAHEAD := 1.8
const _PLANT_LOOKAHEAD := 1.5
const _CLEAR_EPS := 0.001

var members: Array[Gopher] = []
var world: World
var mind: Mind
var social: Social
var family: Family
var events: Array[Event] = []

var _rng: RandomNumberGenerator
var _names: NameBook
var _grid: SpatialGrid
var _sight_grid: SpatialGrid
var _next_id: int = 1
var _by_id: Dictionary = {}
# Guarda o nome da admissão mesmo quando o Gopher sai e o nome volta ao sorteio.
var _name_history: Dictionary[int, String] = {}
var _event_recipients: Array[Array] = []
var _max_step: float = 0.0
var _growth_rate: float = 0.0
var _max_other_rate: float = 0.0
var _seed_safe_ticks: int = 0
var _kind_satiety: PackedFloat64Array = PackedFloat64Array()
# Listas reaproveitadas para não alocar durante o Tick (DES-05).
var _query_buffer: Array = []
var _plant_buffer: Array = []
var _dead_ids: Array[int] = []


func _init(rng: RandomNumberGenerator, colony_world: World) -> void:
	_rng = rng
	world = colony_world
	social = Social.new(rng, self)
	family = Family.new(rng, self)
	mind = Mind.new(world, self)
	_names = NameBook.new()
	_grid = SpatialGrid.new(Vector2(World.WIDTH, World.DEPTH), _COLLISION_CELL)
	_sight_grid = SpatialGrid.new(Vector2(World.WIDTH, World.DEPTH), Mind.SIGHT_RADIUS)
	for speed_level: int in Gopher.Speed.values():
		var step_value := float(Gopher.SPEED_STEP[speed_level])
		if step_value > _max_step:
			_max_step = step_value
	# Maior aumento possível do Raio + empurrão na quina (GOP-25) por Tick enquanto cresce.
	var child_bounds: Dictionary = Gopher.MATURITY[Gopher.Stage.CHILD]
	var teen_bounds: Dictionary = Gopher.MATURITY[Gopher.Stage.TEEN]
	var adult_bounds: Dictionary = Gopher.MATURITY[Gopher.Stage.ADULT]
	var max_scale_rate := maxf(
		(Gopher.SCALE_CHILD - Gopher.SCALE_BABY) / float(child_bounds["min"]),
		maxf(
			(
				(Gopher.SCALE_TEEN - Gopher.SCALE_CHILD)
				/ float(int(teen_bounds["min"]) - int(child_bounds["max"]))
			),
			(1.0 - Gopher.SCALE_TEEN) / float(int(adult_bounds["min"]) - int(teen_bounds["max"]))
		)
	)
	_growth_rate = Gopher.HIT_RADIUS * max_scale_rate * (1.0 + sqrt(2.0))
	_max_other_rate = _max_step + _growth_rate
	_seed_safe_ticks = int(World.PLANT_MATURITY[World.PlantStage.GROWING]["min"]) - 1
	_kind_satiety.resize(World.Kind.size())
	for kind: int in World.Kind.values():
		_kind_satiety[kind] = float(World.KIND_SATIETY[kind])


func populate(count: int) -> void:
	# SIM-07, SIM-08, GOP-04, GOP-12: cria Gophers da Geração 0 sem passar do teto.
	var target := maxi(0, mini(count, MAX_GOPHERS - living_count()))
	if target == 0:
		return
	var palette: Array[int] = []
	for coat: int in Gopher.Coat.values():
		palette.append(coat)
	for i in target:
		var palette_index := i % palette.size()
		if palette_index == 0:
			_shuffle_ints(palette)
		var gopher := new_gopher()
		gopher.coat = palette[palette_index]
		gopher.generation = 0
		gopher.set_age(_rng.randi_range(0, floori(gopher.lifespan * 0.5)))
		gopher.satiety = _rng.randf_range(float(Simulation.INITIAL_SATIETY_MIN), Gopher.MAX_SATIETY)
		gopher.position = _find_spawn_position(gopher.hit_radius)
		add(gopher)


func add(gopher: Gopher) -> void:
	if not has_room():
		return
	gopher.id = _next_id
	_next_id += 1
	if gopher.gopher_name.is_empty():
		gopher.gopher_name = _names.draw(_rng)
	members.append(gopher)
	_by_id[gopher.id] = gopher
	_name_history[gopher.id] = gopher.gopher_name
	_grid.insert(gopher, gopher.position)
	_sight_grid.insert(gopher, gopher.position)
	_invalidate_clear_steps()
	gopher.plant_clear_steps = 0


func living_count() -> int:
	var count := 0
	for gopher in members:
		if gopher.is_present():
			count += 1
	return count


func has_room() -> bool:
	return members.size() < MAX_GOPHERS or living_count() < MAX_GOPHERS


func new_gopher(gopher: Gopher = null) -> Gopher:
	# GOP-01, GOP-02, GOP-06..GOP-11: aplica os Traços antes de calcular o estado do bebê.
	var founder := gopher == null
	if founder:
		gopher = Gopher.new()
		gopher.coat = _rng.randi_range(0, Gopher.Coat.size() - 1)
		gopher.speed = _rng.randi_range(0, Gopher.Speed.size() - 1)
		gopher.metabolism = _rng.randi_range(0, Gopher.Metabolism.size() - 1)
		gopher.lifespan_level = _rng.randi_range(0, Gopher.Lifespan.size() - 1)
	var lifespan_factor := _rng.randf_range(Gopher.LIFESPAN_JITTER_MIN, Gopher.LIFESPAN_JITTER_MAX)
	gopher.lifespan = roundi(float(Gopher.LIFESPAN[gopher.lifespan_level]) * lifespan_factor)
	if founder:
		gopher.generosity = _rng.randi_range(0, Gopher.Generosity.size() - 1)
		gopher.neediness = _rng.randi_range(0, Gopher.Neediness.size() - 1)
	gopher.maturity = PackedInt32Array(
		[
			_draw_maturity(Gopher.Stage.CHILD),
			_draw_maturity(Gopher.Stage.TEEN),
			_draw_maturity(Gopher.Stage.ADULT),
		]
	)
	gopher.direction = float(_rng.randi_range(0, 359))
	gopher.think_in = _rng.randi_range(0, Mind.THINK_EVERY_TICKS - 1)
	gopher.satiety = Gopher.MAX_SATIETY
	gopher.generation = 0
	gopher.alive = true
	gopher.set_age(0)
	return gopher


func by_id(id: int) -> Gopher:
	var gopher: Gopher = _by_id.get(id, null)
	if gopher != null and gopher.alive and not gopher.left:
		return gopher
	return null


func name_of(id: int) -> String:
	return _name_history.get(id, "")


func put(gopher: Gopher, position: Vector2) -> void:
	_move_to(gopher, position)
	_invalidate_clear_steps()
	gopher.plant_clear_steps = 0


func begin_tick() -> void:
	events.clear()
	_event_recipients.clear()


func deliver_events() -> void:
	# Entrega cada Evento na Linha do tempo do seu Gopher e solta as referências temporárias.
	for i in _event_recipients.size():
		for recipient: Gopher in _event_recipients[i]:
			recipient.timeline.append(events[i])
	_event_recipients.clear()


func act(gopher: Gopher) -> void:
	# SIM-09 (item 2): crescer, atualizar Saciedade e Solidão, checar mortes/Eventos,
	# esquecer Afinidades, empurrar da borda, atualizar a Mente, conversar/andar e comer.
	if not gopher.alive or gopher.left:
		return
	var stage_changed := gopher.grow()
	if (
		gopher.satiety <= 0.0
		or (gopher.lifespan > 0 and gopher.age >= gopher.lifespan)
		or gopher.loneliness >= Gopher.MAX_LONELINESS
	):
		_check_death(gopher)
		return
	if stage_changed:
		record_event(Event.Type.STAGE_CHANGED, gopher, gopher.stage)
	if gopher.satiety <= Gopher.HUNGRY_AT:
		if not gopher.hunger_reported:
			gopher.hunger_reported = true
			record_event(Event.Type.HUNGRY, gopher)
	else:
		gopher.hunger_reported = false
	# SOC-03: esquecimento espalhado pelos Ticks pela Idade individual.
	if gopher.age % Social.DRIFT_EVERY_TICKS == 0 and not gopher.affinity.is_empty():
		gopher.drift_affinity()
	# GOP-25: se cresceu encostado na borda, é empurrado para longe dela sem invalidar a Colônia.
	var radius := gopher.hit_radius
	var pos := gopher.position
	if (
		pos.x < radius
		or pos.x > World.WIDTH - radius
		or pos.y < radius
		or pos.y > World.DEPTH - radius
	):
		_move_to(
			gopher,
			Vector2(
				clampf(pos.x, radius, World.WIDTH - radius),
				clampf(pos.y, radius, World.DEPTH - radius)
			)
		)
	# SOC-05, SOC-10, GOP-13: em Conversa fica parado, mas pode receber Doação se tiver Fome.
	if gopher.talking_to != 0:
		if gopher.exiled:
			social.cancel_conversation(gopher)
		else:
			if gopher.satiety <= Gopher.HUNGRY_AT:
				var partner := by_id(gopher.talking_to)
				if partner != null and partner.satiety >= Social.GIFT_MIN_SATIETY:
					social.try_gift(partner, gopher)
			return
	mind.update(gopher, self)
	# SOC-14, CMP-08, PLA-07: em Expulsão anda até a borda sem comer/conversar/doar, mas pisoteia.
	if gopher.exiled:
		if _act_exiled(gopher):
			return
	else:
		# SOC-04: verifica chegada ao alvo de Conversar antes do Passo, porque o Passo quicaria.
		if (
			(gopher.intent == Mind.Intent.TALK and _try_start_targeted_chat(gopher))
			or (gopher.intent == Mind.Intent.SEEK_MATE and _reached_mate(gopher))
		):
			return
		# GOP-15: só na Intenção Vagar o Gopher sorteia giro antes do Passo.
		if gopher.intent == Mind.Intent.WANDER and _rng.randf() < Gopher.TURN_CHANCE:
			var turn := _rng.randi_range(-Gopher.MAX_TURN, Gopher.MAX_TURN)
			if turn != 0:
				var next_dir := gopher.direction + float(turn)
				if next_dir < 0.0:
					next_dir += 360.0
				elif next_dir >= 360.0:
					next_dir -= 360.0
				gopher.direction = next_dir
		try_step(gopher)
		if gopher.talking_to != 0:
			return
	if gopher.plant_clear_steps > 0:
		gopher.plant_clear_steps -= 1
	else:
		feed(gopher)


func try_step(gopher: Gopher) -> void:
	# GOP-13, GOP-14, GOP-17, GOP-19..GOP-21, SOC-04:
	# calcula o Passo, resolve Colisões na ordem da grade, depois borda, depois anda.
	var step_len := gopher.step_size
	var step := gopher.heading() * step_len
	var original := step
	if gopher.clear_steps > 0:
		gopher.clear_steps -= 1
	else:
		step = _bounce_off_neighbors(gopher, step, step_len)
		if gopher.talking_to != 0:
			return

	var pos := gopher.position
	var radius := gopher.hit_radius
	var max_x := World.WIDTH - radius
	var max_y := World.DEPTH - radius
	var next := pos + step
	var bounced := step != original
	if next.x >= radius and next.x <= max_x and next.y >= radius and next.y <= max_y:
		if bounced:
			gopher.set_heading_vector(step)
		if (
			floori(pos.x * _INV_COLLISION_CELL) != floori(next.x * _INV_COLLISION_CELL)
			or floori(pos.y * _INV_COLLISION_CELL) != floori(next.y * _INV_COLLISION_CELL)
		):
			_grid.move(gopher, pos, next)
		if (
			floori(pos.x * _INV_SIGHT_CELL) != floori(next.x * _INV_SIGHT_CELL)
			or floori(pos.y * _INV_SIGHT_CELL) != floori(next.y * _INV_SIGHT_CELL)
		):
			_sight_grid.move(gopher, pos, next)
		gopher.position = next
		return
	if (next.x < radius and step.x < 0.0) or (next.x > max_x and step.x > 0.0):
		step.x = -step.x
		bounced = true
	if (next.y < radius and step.y < 0.0) or (next.y > max_y and step.y > 0.0):
		step.y = -step.y
		bounced = true
	if bounced:
		gopher.set_heading_vector(step)
	var target := Vector2(
		clampf(pos.x + step.x, radius, max_x), clampf(pos.y + step.y, radius, max_y)
	)
	if target != pos:
		_move_to(gopher, target)


func feed(gopher: Gopher) -> void:
	# PLA-07, PLA-08: ignora semente, pisoteia crescendo e come prontas uma a uma até ficar Cheio.
	if world == null or world.plants.is_empty():
		return
	var pos := gopher.position
	var reach := gopher.hit_radius + World.PLANT_RADIUS
	var reach_sq := reach * reach
	var my_rate := gopher.step_size + (_growth_rate if gopher.stage < Gopher.Stage.ADULT else 0.0)
	# A Planta não anda; só o Gopher fecha a folga (e sementes novas levam >= _seed_safe_ticks).
	var max_steps := mini(
		_seed_safe_ticks, maxi(0, floori((_PLANT_LOOKAHEAD - _CLEAR_EPS) / my_rate) - 1)
	)
	world.plants_near(pos, reach + _PLANT_LOOKAHEAD, _plant_buffer)
	for plant: Plant in _plant_buffer:
		var dist_sq := pos.distance_squared_to(plant.position)
		if dist_sq <= reach_sq:
			var plant_stage := plant.stage()
			if plant_stage == World.PlantStage.GROWING:
				world.remove_plant(plant)
			elif (
				plant_stage == World.PlantStage.READY and not gopher.is_full() and not gopher.exiled
			):
				gopher.eat(_kind_satiety[plant.kind])
				plant.eaten_by = gopher.id
				world.remove_plant(plant)
			elif plant_stage == World.PlantStage.SEED:
				var wait_ticks := maxi(0, plant.growing_at - plant.age - 1)
				if wait_ticks < max_steps:
					max_steps = wait_ticks
			else:
				max_steps = 0
			continue
		if max_steps <= 0:
			continue
		if plant.age < plant.growing_at:
			var wait_ticks := plant.growing_at - plant.age - 1
			if wait_ticks >= max_steps:
				continue
		var safe_dist := reach + _CLEAR_EPS + float(max_steps + 1) * my_rate
		if dist_sq < safe_dist * safe_dist:
			var steps := floori((sqrt(dist_sq) - reach - _CLEAR_EPS) / my_rate) - 1
			if steps < max_steps:
				max_steps = maxi(0, steps)
	gopher.plant_clear_steps = max_steps


func remove_dead() -> void:
	# GOP-31, SIM-09, SOC-14, SOC-15: tira mortos e expulsos que saíram e apaga Afinidades.
	_dead_ids.clear()
	var write := 0
	var count := members.size()
	for read in count:
		var gopher := members[read]
		if gopher.alive and not gopher.left:
			if write != read:
				members[write] = gopher
			write += 1
		else:
			family.dissolve(gopher)
			if gopher.talking_to != 0:
				social.cancel_conversation(gopher)
			_grid.remove(gopher, gopher.position)
			_sight_grid.remove(gopher, gopher.position)
			_by_id.erase(gopher.id)
			_names.release(gopher.gopher_name)
			_dead_ids.append(gopher.id)
	if write < count:
		members.resize(write)
	if not _dead_ids.is_empty():
		for dead_id in _dead_ids:
			social.forget(dead_id)
		_dead_ids.clear()


func query_sight(center: Vector2, out: Array) -> void:
	# Peneira grossa da grade de Visão para quem já vai medir distância no laço (DES-02, DES-04).
	_sight_grid.query(center, Mind.SIGHT_RADIUS, out)


func query_nearby(center: Vector2, radius: float, out: Array) -> void:
	# Peneira grossa sem tocar nos buffers da Simulação; segura para o desenho (CMP-09).
	var grid := _sight_grid if radius > _COLLISION_CELL else _grid
	grid.query(center, radius, out)


func gophers_near(center: Vector2, radius: float, out: Array) -> void:
	out.clear()
	if radius < 0.0:
		return
	var radius_sq := radius * radius
	var grid := _sight_grid if radius > _COLLISION_CELL else _grid
	grid.query(center, radius, _query_buffer)
	for gopher: Gopher in _query_buffer:
		if gopher.position.distance_squared_to(center) <= radius_sq:
			out.append(gopher)


func _bounce_off_neighbors(gopher: Gopher, step: Vector2, my_step: float = -1.0) -> Vector2:
	if my_step < 0.0:
		my_step = gopher.step_size
	var pos := gopher.position
	var my_radius := gopher.hit_radius
	var my_rate := my_step + (_growth_rate if gopher.stage < Gopher.Stage.ADULT else 0.0)
	var worst_rate := my_rate + _max_other_rate
	var max_touch := my_radius + Gopher.HIT_RADIUS
	# Limite para qualquer Gopher desconhecido fora da busca (adulto e na velocidade máxima).
	var max_steps := maxi(0, floori((_LOOKAHEAD - _CLEAR_EPS) / worst_rate) - 1)
	var collide_bound := max_touch + my_step + _CLEAR_EPS
	var collide_bound_sq := collide_bound * collide_bound
	var check_r := (
		max_touch + _CLEAR_EPS + float(max_steps + 1) * worst_rate
		if max_steps > 0
		else collide_bound
	)
	var check_sq := check_r * check_r
	_grid.query(pos, max_touch + _LOOKAHEAD, _query_buffer)
	for other: Gopher in _query_buffer:
		if other == gopher or not other.alive or other.left:
			continue
		var apart := other.position - pos
		var dist_sq := apart.length_squared()
		if dist_sq > check_sq:
			continue
		var min_dist := my_radius + other.hit_radius
		if dist_sq > 0.0 and dist_sq <= collide_bound_sq:
			var collide_r := min_dist + my_step + _CLEAR_EPS
			if dist_sq <= collide_r * collide_r:
				var next_sq := (apart - step).length_squared()
				if next_sq < min_dist * min_dist and next_sq < dist_sq:
					# SOC-10: quem toca um Gopher com Fome na Colisão tenta uma Doação.
					_try_gift_pair(gopher, other)
					# SOC-04: dois que Vagam e colidem podem começar uma Conversa casual.
					if (
						gopher.intent == Mind.Intent.WANDER
						and other.intent == Mind.Intent.WANDER
						and social.can_talk(gopher, other)
						and _rng.randf() < Social.CASUAL_CHAT_CHANCE
					):
						social.start_conversation(gopher, other)
						gopher.clear_steps = 0
						return Vector2.ZERO
					step = step.bounce(apart / sqrt(dist_sq))
		if max_steps > 0:
			var other_rate := (
				other.step_size + (_growth_rate if other.stage < Gopher.Stage.ADULT else 0.0)
			)
			var combined_rate := my_rate + other_rate
			var safe_dist := min_dist + _CLEAR_EPS + float(max_steps + 1) * combined_rate
			if dist_sq < safe_dist * safe_dist:
				var gap := sqrt(dist_sq) - min_dist - _CLEAR_EPS
				if gap <= 0.0:
					max_steps = 0
					check_sq = collide_bound_sq
				else:
					var steps := floori(gap / combined_rate) - 1
					if steps < max_steps:
						max_steps = maxi(0, steps)
						if max_steps == 0:
							check_sq = collide_bound_sq
						else:
							var new_r := max_touch + _CLEAR_EPS + float(max_steps + 1) * worst_rate
							check_sq = new_r * new_r
	gopher.clear_steps = max_steps
	return step


func _move_to(gopher: Gopher, position: Vector2) -> void:
	var from := gopher.position
	# Evita entrar na grade quando o Passo permanece na mesma célula (DES-02).
	if (
		floori(from.x * _INV_COLLISION_CELL) != floori(position.x * _INV_COLLISION_CELL)
		or floori(from.y * _INV_COLLISION_CELL) != floori(position.y * _INV_COLLISION_CELL)
	):
		_grid.move(gopher, from, position)
	if (
		floori(from.x * _INV_SIGHT_CELL) != floori(position.x * _INV_SIGHT_CELL)
		or floori(from.y * _INV_SIGHT_CELL) != floori(position.y * _INV_SIGHT_CELL)
	):
		_sight_grid.move(gopher, from, position)
	gopher.position = position


func _check_death(gopher: Gopher) -> bool:
	# GOP-29..GOP-31, SOC-09, SIM-10: ordem fixa de morte num Tick: fome, velhice, solidão.
	if gopher.satiety <= 0.0:
		_die(gopher, Event.Type.STARVED)
		return true
	if gopher.lifespan > 0 and gopher.age >= gopher.lifespan:
		_die(gopher, Event.Type.OLD_AGE)
		return true
	if gopher.loneliness >= Gopher.MAX_LONELINESS:
		_die(gopher, Event.Type.LONELINESS)
		return true
	return false


func _die(gopher: Gopher, event_type: int) -> void:
	family.dissolve(gopher)
	gopher.alive = false
	social.cancel_conversation(gopher)
	record_event(event_type, gopher)


func _act_exiled(gopher: Gopher) -> bool:
	if gopher.mate != 0:
		family.dissolve(gopher)
	if not _touches_edge(gopher):
		try_step(gopher)
		if not _touches_edge(gopher):
			return false
	gopher.left = true
	return true


func _touches_edge(gopher: Gopher) -> bool:
	# SOC-14: toca a borda quando o Raio de colisão a alcança, com folga de um Passo.
	var reach := gopher.hit_radius + gopher.step_size
	var pos := gopher.position
	return (
		pos.x <= reach
		or pos.x >= World.WIDTH - reach
		or pos.y <= reach
		or pos.y >= World.DEPTH - reach
	)


func _try_gift_pair(a: Gopher, b: Gopher) -> void:
	if b.satiety <= Gopher.HUNGRY_AT and a.satiety >= Social.GIFT_MIN_SATIETY:
		social.try_gift(a, b)
	elif a.satiety <= Gopher.HUNGRY_AT and b.satiety >= Social.GIFT_MIN_SATIETY:
		social.try_gift(b, a)


static func within_touch(a: Gopher, b: Gopher, step: float) -> bool:
	var reach := a.hit_radius + b.hit_radius + step
	return a.position.distance_squared_to(b.position) <= reach * reach


func _reached_mate(gopher: Gopher) -> bool:
	var mate := by_id(gopher.target_gopher)
	return mate != null and within_touch(gopher, mate, gopher.step_size)


func _try_start_targeted_chat(gopher: Gopher) -> bool:
	var target := by_id(gopher.target_gopher)
	if target == null or not within_touch(gopher, target, gopher.step_size):
		return false
	# SOC-10: ao chegar para uma Conversa, quem toca um Gopher com Fome tenta uma Doação.
	_try_gift_pair(gopher, target)
	if not social.can_talk(gopher, target):
		return false
	if target.hates(gopher.id):
		# SOC-04, ADR-0008: alvo que odeia quem chegou recusa e entra no intervalo do par.
		social.refuse(gopher, target)
		mind.rethink(gopher)
		return false
	social.start_conversation(gopher, target)
	return true


func _invalidate_clear_steps() -> void:
	for member in members:
		member.clear_steps = 0


func record_event(
	event_type: int, gopher: Gopher, detail: int = 0, others: Array[Gopher] = []
) -> void:
	var event_tick := world.tick if world != null else 0
	var event := Event.new(event_type, event_tick, gopher.id, gopher.gopher_name, detail)
	var recipients: Array[Gopher] = [gopher]
	for other in others:
		event.others.append({"id": other.id, "name": other.gopher_name})
		recipients.append(other)
	events.append(event)
	_event_recipients.append(recipients)


func _draw_maturity(stage: int) -> int:
	var bounds: Dictionary = Gopher.MATURITY[stage]
	return _rng.randi_range(bounds["min"], bounds["max"])


func _find_spawn_position(radius: float) -> Vector2:
	# GOP-12: tenta posições sem sobrepor Gophers nem Plantas; sem sucesso, usa a última.
	var last := Vector2(radius, radius)
	for _i in Gopher.SPAWN_ATTEMPTS:
		last = Vector2(
			_rng.randf_range(radius, World.WIDTH - radius),
			_rng.randf_range(radius, World.DEPTH - radius)
		)
		if _is_spawn_free(last, radius):
			return last
	return last


func find_birth_position(midpoint: Vector2) -> Vector2:
	# REP-05: reserva o Raio adulto e só admite o Filhote se houver espaço livre.
	for _i in Gopher.SPAWN_ATTEMPTS:
		var angle := _rng.randf_range(0.0, TAU)
		var distance := 4.0 * sqrt(_rng.randf())
		var candidate := midpoint + Vector2.from_angle(angle) * distance
		if _is_spawn_free(candidate, Gopher.HIT_RADIUS):
			return candidate
	return Vector2.INF


func _is_spawn_free(candidate: Vector2, radius: float) -> bool:
	if candidate.x < radius or candidate.x > World.WIDTH - radius:
		return false
	if candidate.y < radius or candidate.y > World.DEPTH - radius:
		return false
	_grid.query(candidate, radius + Gopher.HIT_RADIUS, _query_buffer)
	for other: Gopher in _query_buffer:
		if not other.is_present():
			continue
		var min_dist := radius + other.hit_radius
		if candidate.distance_squared_to(other.position) < min_dist * min_dist:
			return false
	if world != null:
		var plant_reach := radius + World.PLANT_RADIUS
		var plant_reach_sq := plant_reach * plant_reach
		world.plants_near(candidate, plant_reach, _plant_buffer)
		for plant: Plant in _plant_buffer:
			if candidate.distance_squared_to(plant.position) < plant_reach_sq:
				return false
	return true


func _shuffle_ints(values: Array[int]) -> void:
	# Fisher-Yates com o _rng injetado para manter o determinismo (SIM-02).
	for i in range(values.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap := values[i]
		values[i] = values[j]
		values[j] = swap
