class_name Social
extends RefCounted
# SOC-01..SOC-10, SOC-12..SOC-15, SIM-09, SIM-10:
# parâmetros sociais, Conversas, Dicas, Doações, Expulsões, intervalos e limpeza de Afinidades.

# Espelhos dos enums de Gopher para as chaves das tabelas de parâmetros da spec.
enum Neediness {
	LOW = Gopher.Neediness.LOW,
	MEDIUM = Gopher.Neediness.MEDIUM,
	HIGH = Gopher.Neediness.HIGH,
}
enum Generosity {
	LOW = Gopher.Generosity.LOW,
	MEDIUM = Gopher.Generosity.MEDIUM,
	HIGH = Gopher.Generosity.HIGH,
}

const LOVE_AT := 50.0
const HATE_AT := -30.0
const DRIFT_EVERY_TICKS := 3600
const CASUAL_CHAT_CHANCE := 0.15
const CONVERSATION_TICKS := 180
const LIKE_BASE := 0.6
const LIKE_DIVISOR := 500.0
const LIKE_MIN := 0.1
const LIKE_MAX := 0.9
const LIKE_DELTA := 30.0
const DISLIKE_DELTA := 30.0
const CONVERSATION_RELIEF := 4.0
const PAIR_COOLDOWN_TICKS := 1200

const LONELINESS_TICKS := {
	Gopher.Neediness.LOW: 2400,
	Gopher.Neediness.MEDIUM: 1500,
	Gopher.Neediness.HIGH: 900,
}

const GENEROSITY := {
	Gopher.Generosity.LOW: 0.05,
	Gopher.Generosity.MEDIUM: 0.2,
	Gopher.Generosity.HIGH: 0.5,
}

const GIFT_MIN_SATIETY := 7.0
const GIFT_AMOUNT := 2.0
const GIFT_GRATITUDE := 20.0
const GIFT_WARMTH := 5.0
const RIVAL_DELTA := 5.0
const EXILE_CHECK_TICKS := 600
const EXILE_MIN_JUDGES := 4

# Tabela densa derivada de GENEROSITY para evitar busca em dicionário no Tick (DES-02).
static var _generosity_chance: PackedFloat64Array = PackedFloat64Array()


# Guarda só os ids e o Tick de término, nunca referências a Gophers, para não criar ciclos.
class Conversation:
	extends RefCounted
	var a_id: int
	var b_id: int
	var end_tick: int

	func _init(first_id: int, second_id: int, ends_at: int) -> void:
		a_id = first_id
		b_id = second_id
		end_tick = ends_at


var conversations: Array[Conversation] = []

var _rng: RandomNumberGenerator
var _world: World
var _colony_ref: WeakRef
# Mapa simétrico id -> { outro_id: tick_em_que_libera } para consulta O(1) e remoção em SOC-15.
var _cooldowns: Dictionary = {}
# Mapa direcionado doador -> { recebedor: tick_em_que_libera } separado das Conversas (SOC-10).
var _gift_cooldowns: Dictionary = {}
# Listas reaproveitadas para evitar alocações no Tick (DES-05).
var _finished_buffer: Array[Conversation] = []
var _rethink_buffer: Array[Gopher] = []
var _cleanup_ids: Array[int] = []
var _judge_counts: Dictionary = {}
var _hate_counts: Dictionary = {}


static func _static_init() -> void:
	_generosity_chance.resize(Gopher.Generosity.size())
	for level: int in Gopher.Generosity.values():
		_generosity_chance[level] = float(GENEROSITY[level])


func _init(rng: RandomNumberGenerator, colony: Colony = null) -> void:
	_rng = rng
	if colony != null:
		_colony_ref = weakref(colony)
		_world = colony.world


static func like_chance(affinity: float) -> float:
	# SOC-06: chance base ajustada pela Afinidade atual e limitada ao intervalo permitido.
	return clampf(LIKE_BASE + affinity / LIKE_DIVISOR, LIKE_MIN, LIKE_MAX)


static func gift_chance(giver: Gopher, receiver: Gopher) -> float:
	# SOC-10, SOC-11: a Generosidade conta em dobro ao doar a um Filhote.
	if giver == null:
		return 0.0
	var chance := _generosity_chance[giver.generosity]
	if receiver != null and giver.child_ids.has(receiver.id):
		chance *= 2.0
	return chance


static func gift_succeeds(chance: float, draw: float) -> bool:
	# O sorteio pode chegar a 1,0, que também deve passar quando a Doação é certa.
	return chance >= 1.0 or draw < chance


func try_gift(giver: Gopher, receiver: Gopher) -> bool:
	# SOC-10, SOC-14, SOC-01: confere condições, toque, intervalo direcionado e sorteia.
	if giver == null or receiver == null or giver == receiver:
		return false
	if (
		not giver.alive
		or giver.left
		or giver.exiled
		or not receiver.alive
		or receiver.left
		or receiver.exiled
		or not giver.can_gift()
		or giver.satiety < GIFT_MIN_SATIETY
		or not receiver.is_hungry()
	):
		return false
	# Usa o maior dos dois Passos para cobrir um faminto rápido encostando num doador lento.
	var reach := giver.hit_radius + receiver.hit_radius + maxf(giver.step_size, receiver.step_size)
	if (
		giver.position.distance_squared_to(receiver.position) > reach * reach
		or _on_gift_cooldown(giver.id, receiver.id)
	):
		return false
	_set_gift_cooldown(giver.id, receiver.id)
	var draw := _rng.randf()
	if not gift_succeeds(gift_chance(giver, receiver), draw):
		return false
	giver.satiety = maxf(0.0, giver.satiety - GIFT_AMOUNT)
	receiver.eat(GIFT_AMOUNT)
	receiver.change_affinity(giver.id, GIFT_GRATITUDE)
	giver.change_affinity(receiver.id, GIFT_WARMTH)
	return true


func cooldown_table(gopher_id: int) -> Variant:
	return _cooldowns.get(gopher_id, null)


func on_cooldown(a_id: int, b_id: int) -> bool:
	if _cooldowns.is_empty():
		return false
	var table: Variant = _cooldowns.get(a_id, null)
	if table == null:
		return false
	var until: int = table.get(b_id, -1)
	return until > (_world.tick if _world != null else 0)


func can_talk(a: Gopher, b: Gopher) -> bool:
	# SOC-04, SOC-08, SOC-14, CMP-03: vivos, falam, sem Expulsão, livres e fora do intervalo.
	if a == null or b == null or a == b:
		return false
	if not a.alive or a.left or a.exiled or not b.alive or b.left or b.exiled:
		return false
	if not a.can_speak() or not b.can_speak():
		return false
	if a.talking_to != 0 or b.talking_to != 0:
		return false
	return not _on_cooldown(a.id, b.id)


func start_conversation(a: Gopher, b: Gopher) -> void:
	# SOC-05, SOC-12: avisa a Mente antes de apagar target_plant e trava os dois em TALK.
	if a == null or b == null or a == b:
		return
	var colony := _colony()
	if colony != null:
		colony.mind.check_rival(a, colony)
		colony.mind.check_rival(b, colony)
	a.talking_to = b.id
	b.talking_to = a.id
	a.intent = Mind.Intent.TALK
	b.intent = Mind.Intent.TALK
	a.target_gopher = 0
	b.target_gopher = 0
	a.target_plant = null
	b.target_plant = null
	a.set_heading_vector(b.position - a.position)
	b.set_heading_vector(a.position - b.position)
	conversations.append(Conversation.new(a.id, b.id, _current_tick() + CONVERSATION_TICKS))


func refuse(visitor: Gopher, target: Gopher) -> void:
	# SOC-04, ADR-0008: recusa por ódio aplica o mesmo intervalo de uma Conversa.
	if visitor == null or target == null:
		return
	_set_cooldown(visitor.id, target.id)


func cancel_conversation(gopher: Gopher) -> void:
	# SIM-10: quem morre no meio do Tick deixa de ser parceiro, sem resultado, e o outro reavalia.
	if gopher == null or gopher.talking_to == 0:
		return
	var partner_id := gopher.talking_to
	var dead_id := gopher.id
	gopher.talking_to = 0
	gopher.target_gopher = 0
	_remove_conversations_of(dead_id)
	var colony := _colony()
	if colony == null:
		return
	var partner := colony.by_id(partner_id)
	if partner != null and partner.talking_to == dead_id:
		_release_talker(partner, colony)


func finish_conversations() -> void:
	# SIM-09 (item 3), SOC-06, SOC-08: conclui Conversas do Tick, aplica resultado e reavalia.
	if conversations.is_empty():
		return
	var colony := _colony()
	if colony == null:
		return
	var now := _current_tick()
	_finished_buffer.clear()
	var write := 0
	var count := conversations.size()
	for read in count:
		var conv := conversations[read]
		var a := colony.by_id(conv.a_id)
		var b := colony.by_id(conv.b_id)
		if a == null or b == null or conv.end_tick <= now:
			_finished_buffer.append(conv)
		else:
			if write != read:
				conversations[write] = conv
			write += 1
	if write < count:
		conversations.resize(write)
	# Solta todos os pares do Tick antes de qualquer um reavaliar, para se verem livres.
	_rethink_buffer.clear()
	for conv in _finished_buffer:
		var a := colony.by_id(conv.a_id)
		var b := colony.by_id(conv.b_id)
		if a == null or b == null:
			if a != null and a.talking_to == conv.b_id:
				_free_talker(a)
				_rethink_buffer.append(a)
			if b != null and b.talking_to == conv.a_id:
				_free_talker(b)
				_rethink_buffer.append(b)
			continue
		_free_talker(a)
		_free_talker(b)
		_apply_chat_result(a, b)
		_apply_chat_result(b, a)
		colony.family.note_conversation(a.id, b.id, now)
		_share_tip(a, b, colony.mind)
		_share_tip(b, a, colony.mind)
		_set_cooldown(a.id, b.id)
		_rethink_buffer.append(a)
		_rethink_buffer.append(b)
	for gopher in _rethink_buffer:
		colony.mind.rethink(gopher, colony)
	_rethink_buffer.clear()
	_finished_buffer.clear()


func judge(colony: Colony = null) -> void:
	# SOC-13, SIM-09 (item 5): a cada EXILE_CHECK_TICKS, avalia adolescentes, adultos e idosos.
	var now := _current_tick()
	if now <= 0 or now % EXILE_CHECK_TICKS != 0:
		return
	var target_colony := colony if colony != null else _colony()
	if target_colony == null:
		return
	_judge_counts.clear()
	_hate_counts.clear()
	for member in target_colony.members:
		if not member.alive or member.left or member.stage < Gopher.Stage.ADULT:
			continue
		if member.affinity.is_empty():
			continue
		var member_id := member.id
		for target_id: int in member.affinity:
			if target_id == member_id:
				continue
			_judge_counts[target_id] = int(_judge_counts.get(target_id, 0)) + 1
			if float(member.affinity[target_id]) <= HATE_AT:
				_hate_counts[target_id] = int(_hate_counts.get(target_id, 0)) + 1
	if _hate_counts.is_empty():
		return
	for gopher in target_colony.members:
		if not gopher.alive or gopher.left or gopher.exiled or gopher.stage < Gopher.Stage.TEEN:
			continue
		var haters: int = _hate_counts.get(gopher.id, 0)
		if haters == 0:
			continue
		var judges: int = _judge_counts.get(gopher.id, 0)
		if judges >= EXILE_MIN_JUDGES and haters * 2 > judges:
			_begin_exile(gopher, target_colony)


func forget(gopher_id: int) -> void:
	# SOC-15, GOP-31: apaga as Afinidades dos outros e os intervalos do par (Conversa e Doação).
	if _cooldowns.has(gopher_id):
		var partners: Dictionary = _cooldowns[gopher_id]
		for partner_id: int in partners:
			if _cooldowns.has(partner_id):
				var other_table: Dictionary = _cooldowns[partner_id]
				other_table.erase(gopher_id)
				if other_table.is_empty():
					_cooldowns.erase(partner_id)
		_cooldowns.erase(gopher_id)
	_gift_cooldowns.erase(gopher_id)
	_cleanup_ids.clear()
	for giver_id: int in _gift_cooldowns:
		var receivers: Dictionary = _gift_cooldowns[giver_id]
		if receivers.erase(gopher_id) and receivers.is_empty():
			_cleanup_ids.append(giver_id)
	for empty_id in _cleanup_ids:
		_gift_cooldowns.erase(empty_id)
	_cleanup_ids.clear()
	var colony := _colony()
	if colony == null:
		return
	for member in colony.members:
		if member.alive and not member.left:
			member.forget_affinity(gopher_id)


func _begin_exile(gopher: Gopher, colony: Colony) -> void:
	# SOC-12..SOC-14, CMP-08, GOP-32: avisa Rivalidade, inicia Expulsão e registra Evento.
	colony.mind.check_rival(gopher, colony)
	colony.family.dissolve(gopher)
	gopher.exiled = true
	if gopher.talking_to != 0:
		cancel_conversation(gopher)
	gopher.intent = Mind.Intent.LEAVE
	gopher.target_plant = null
	gopher.target_gopher = 0
	gopher.clear_steps = 0
	gopher.plant_clear_steps = 0
	Mind.orient_to_edge(gopher)
	colony.record_event(Event.Type.EXILED, gopher)


func _share_tip(listener: Gopher, speaker: Gopher, mind: Mind) -> void:
	# SOC-07: quem tem Fome recebe a Planta pronta mais próxima na Visão do outro.
	if not listener.is_hungry():
		return
	var plant := mind.nearest_ready_plant(speaker.position)
	if plant != null:
		listener.tip = plant


func _apply_chat_result(gopher: Gopher, other: Gopher) -> void:
	# SOC-06, CMP-09: cada lado sorteia sozinho se gostou, ajusta Afinidade e alivia Solidão.
	var chance := like_chance(gopher.affinity_for(other.id))
	var liked := _rng.randf() < chance
	gopher.change_affinity(other.id, LIKE_DELTA if liked else -DISLIKE_DELTA)
	gopher.loneliness = maxf(0.0, gopher.loneliness - CONVERSATION_RELIEF)
	gopher.last_chat_liked = liked
	gopher.last_chat_age = gopher.age
	if liked:
		gopher.last_joy_age = gopher.age


func _free_talker(gopher: Gopher) -> void:
	gopher.talking_to = 0
	gopher.target_gopher = 0
	gopher.clear_steps = 0
	gopher.plant_clear_steps = 0


func _release_talker(gopher: Gopher, colony: Colony) -> void:
	_free_talker(gopher)
	colony.mind.rethink(gopher, colony)


func _remove_conversations_of(gopher_id: int) -> void:
	var write := 0
	var count := conversations.size()
	for read in count:
		var conv := conversations[read]
		if conv.a_id == gopher_id or conv.b_id == gopher_id:
			continue
		if write != read:
			conversations[write] = conv
		write += 1
	if write < count:
		conversations.resize(write)


func _on_cooldown(a_id: int, b_id: int) -> bool:
	var table: Variant = _cooldowns.get(a_id, null)
	if table == null:
		return false
	var until: int = (table as Dictionary).get(b_id, -1)
	return until > _current_tick()


func _set_cooldown(a_id: int, b_id: int) -> void:
	var until := _current_tick() + PAIR_COOLDOWN_TICKS
	_set_half_cooldown(a_id, b_id, until)
	_set_half_cooldown(b_id, a_id, until)


func _set_half_cooldown(from_id: int, to_id: int, until: int) -> void:
	if not _cooldowns.has(from_id):
		_cooldowns[from_id] = {}
	(_cooldowns[from_id] as Dictionary)[to_id] = until


func _on_gift_cooldown(giver_id: int, receiver_id: int) -> bool:
	var table: Variant = _gift_cooldowns.get(giver_id, null)
	if table == null:
		return false
	var until: int = (table as Dictionary).get(receiver_id, -1)
	return until > _current_tick()


func _set_gift_cooldown(giver_id: int, receiver_id: int) -> void:
	var until := _current_tick() + PAIR_COOLDOWN_TICKS
	if not _gift_cooldowns.has(giver_id):
		_gift_cooldowns[giver_id] = {}
	(_gift_cooldowns[giver_id] as Dictionary)[receiver_id] = until


func _current_tick() -> int:
	return _world.tick if _world != null else 0


func _colony() -> Colony:
	return _colony_ref.get_ref() as Colony if _colony_ref != null else null
