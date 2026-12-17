class_name Social
extends RefCounted
# SOC-01..SOC-06, SOC-08, SOC-09, SOC-15, SIM-09, SIM-10:
# parâmetros sociais, Conversas ativas, intervalos por par e limpeza de Afinidades.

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

const LOVE_AT := 60.0
const HATE_AT := -60.0
const DRIFT_EVERY_TICKS := 600
const CASUAL_CHAT_CHANCE := 0.5
const CONVERSATION_TICKS := 180
const LIKE_BASE := 0.6
const LIKE_DIVISOR := 500.0
const LIKE_MIN := 0.1
const LIKE_MAX := 0.9
const LIKE_DELTA := 12.0
const DISLIKE_DELTA := 10.0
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
# Lista reaproveitada em finish_conversations para evitar alocações no Tick (DES-05).
var _finished_buffer: Array[Conversation] = []


func _init(rng: RandomNumberGenerator, colony: Colony = null) -> void:
	_rng = rng
	if colony != null:
		_colony_ref = weakref(colony)
		_world = colony.world


static func like_chance(affinity: float) -> float:
	# SOC-06: chance base ajustada pela Afinidade atual e limitada ao intervalo permitido.
	return clampf(LIKE_BASE + affinity / LIKE_DIVISOR, LIKE_MIN, LIKE_MAX)


func can_talk(a: Gopher, b: Gopher) -> bool:
	# SOC-04, SOC-08: ambos vivos, falam, estão fora de Conversa e fora do intervalo do par.
	if a == null or b == null or a == b:
		return false
	if not a.alive or not b.alive:
		return false
	if not a.can_speak() or not b.can_speak():
		return false
	if a.talking_to != 0 or b.talking_to != 0:
		return false
	return not _on_cooldown(a.id, b.id)


func start_conversation(a: Gopher, b: Gopher) -> void:
	# SOC-05: trava os dois em TALK, virados um para o outro, pelo tempo da Conversa.
	if a == null or b == null or a == b:
		return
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
	for conv in _finished_buffer:
		var a := colony.by_id(conv.a_id)
		var b := colony.by_id(conv.b_id)
		if a == null or b == null:
			if a != null and a.talking_to == conv.b_id:
				_release_talker(a, colony)
			if b != null and b.talking_to == conv.a_id:
				_release_talker(b, colony)
			continue
		a.talking_to = 0
		b.talking_to = 0
		a.target_gopher = 0
		b.target_gopher = 0
		a.clear_steps = 0
		b.clear_steps = 0
		a.plant_clear_steps = 0
		b.plant_clear_steps = 0
		_apply_chat_result(a, b)
		_apply_chat_result(b, a)
		_set_cooldown(a.id, b.id)
		colony.mind.rethink(a)
		colony.mind.rethink(b)
	_finished_buffer.clear()


func forget(gopher_id: int) -> void:
	# SOC-15, GOP-31: apaga as Afinidades dos outros e as duas pontas dos intervalos do par.
	if _cooldowns.has(gopher_id):
		var partners: Dictionary = _cooldowns[gopher_id]
		for partner_id: int in partners:
			if _cooldowns.has(partner_id):
				var other_table: Dictionary = _cooldowns[partner_id]
				other_table.erase(gopher_id)
				if other_table.is_empty():
					_cooldowns.erase(partner_id)
		_cooldowns.erase(gopher_id)
	var colony := _colony()
	if colony == null:
		return
	for member in colony.members:
		if member.alive:
			member.affinity.erase(gopher_id)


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


func _release_talker(gopher: Gopher, colony: Colony) -> void:
	gopher.talking_to = 0
	gopher.target_gopher = 0
	gopher.clear_steps = 0
	gopher.plant_clear_steps = 0
	colony.mind.rethink(gopher)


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


func _current_tick() -> int:
	return _world.tick if _world != null else 0


func _colony() -> Colony:
	return _colony_ref.get_ref() as Colony if _colony_ref != null else null
