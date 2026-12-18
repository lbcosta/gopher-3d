class_name Family
extends RefCounted

const BREED_MIN_SATIETY := 7
const BREED_INTERVAL_TICKS := 3600
const BREED_COST := 3
const MUTATION_CHANCE := 0.1
const PARENT_AFFINITY := 50
const POP_MIN := 20
const POP_MAX := 120

var couples: Array[Couple] = []

var _rng: RandomNumberGenerator
var _colony_ref: WeakRef
var _completed_ids := PackedInt32Array()
var _completion_tick := -1


func _init(rng: RandomNumberGenerator, colony: Colony) -> void:
	_rng = rng
	_colony_ref = weakref(colony)


func can_pair(a: Gopher, b: Gopher) -> bool:
	var colony := _colony()
	if a == null or b == null or a == b or colony == null:
		return false
	if not _is_active_adult(colony, a) or not _is_active_adult(colony, b):
		return false
	if a.mate != 0 or b.mate != 0 or not a.loves(b.id) or not b.loves(a.id):
		return false
	# REP-02: ancestralidade vazia não implica parentesco.
	if (
		a.parent_ids.has(b.id)
		or b.parent_ids.has(a.id)
		or a.child_ids.has(b.id)
		or b.child_ids.has(a.id)
	):
		return false
	for parent_id in a.parent_ids:
		if b.parent_ids.has(parent_id):
			return false
	return true


func pair(a: Gopher, b: Gopher) -> void:
	if not can_pair(a, b):
		return
	couples.append(Couple.new(a.id, b.id))
	a.mate = b.id
	b.mate = a.id
	_colony().record_event(Event.Type.COUPLE, a, 0, [b])


func couple_of(gopher: Gopher) -> Couple:
	if gopher == null or gopher.mate == 0:
		return null
	for couple in couples:
		if (
			(couple.a_id == gopher.id and couple.b_id == gopher.mate)
			or (couple.b_id == gopher.id and couple.a_id == gopher.mate)
		):
			return couple
	return null


func dissolve(gopher: Gopher) -> void:
	# REP-03: preserva os IDs históricos e limpa o vínculo antes da remoção.
	var couple := couple_of(gopher)
	if couple != null:
		couples.erase(couple)
		var partner := _colony().by_id(gopher.mate)
		if partner != null:
			partner.mate = 0
	gopher.mate = 0


func can_breed(couple: Couple) -> bool:
	if couple == null or not couples.has(couple):
		return false
	var colony := _colony()
	if colony == null:
		return false
	var a := colony.by_id(couple.a_id)
	var b := colony.by_id(couple.b_id)
	return (
		_is_active_adult(colony, a)
		and _is_active_adult(colony, b)
		and a.satiety >= BREED_MIN_SATIETY
		and b.satiety >= BREED_MIN_SATIETY
		and (
			couple.last_birth_tick < 0
			or colony.world.tick - couple.last_birth_tick >= BREED_INTERVAL_TICKS
		)
		and colony.has_room()
	)


func make_child(a: Gopher, b: Gopher) -> Gopher:
	# REP-06..REP-08: cada Traço tem seu próprio sorteio de Herança e Mutação.
	var child := Gopher.new()
	child.coat = _inherit(a.coat, b.coat, Gopher.Coat.size())
	child.speed = _inherit(a.speed, b.speed, Gopher.Speed.size())
	child.lifespan_level = _inherit(a.lifespan_level, b.lifespan_level, Gopher.Lifespan.size())
	child.generosity = _inherit(a.generosity, b.generosity, Gopher.Generosity.size())
	child.neediness = _inherit(a.neediness, b.neediness, Gopher.Neediness.size())
	child.metabolism = _inherit(a.metabolism, b.metabolism, Gopher.Metabolism.size())
	_colony().new_gopher(child)
	child.generation = maxi(a.generation, b.generation) + 1
	child.parent_ids = PackedInt32Array([a.id, b.id])
	return child


func note_conversation(a_id: int, b_id: int, tick: int) -> void:
	if tick != _completion_tick:
		_completed_ids.clear()
		_completion_tick = tick
	_completed_ids.append(a_id)
	_completed_ids.append(b_id)


func update() -> void:
	# SIM-09: consome somente as Conversas que concluíram no item 3, antes dos nascimentos.
	var colony := _colony()
	if colony == null:
		_completed_ids.clear()
		return
	if _completion_tick == colony.world.tick:
		for i in range(0, _completed_ids.size(), 2):
			pair(colony.by_id(_completed_ids[i]), colony.by_id(_completed_ids[i + 1]))
	_completed_ids.clear()
	for couple in couples:
		if not can_breed(couple):
			continue
		var a := colony.by_id(couple.a_id)
		var b := colony.by_id(couple.b_id)
		if Colony.within_touch(a, b, maxf(a.step_size, b.step_size)):
			_try_birth(colony, couple, a, b)


func _try_birth(colony: Colony, couple: Couple, a: Gopher, b: Gopher) -> void:
	var position := colony.find_birth_position(a.position.lerp(b.position, 0.5))
	if position == Vector2.INF:
		return
	var child := make_child(a, b)
	child.position = position
	colony.add(child)
	for parent: Gopher in [a, b]:
		parent.satiety -= BREED_COST
		parent.child_ids.append(child.id)
		parent.change_affinity(child.id, PARENT_AFFINITY)
		child.change_affinity(parent.id, PARENT_AFFINITY)
	couple.last_birth_tick = colony.world.tick
	colony.record_event(Event.Type.BIRTH, a, 0, [b, child])


func _inherit(a_level: int, b_level: int, level_count: int) -> int:
	var inherited := a_level if _rng.randf() < 0.5 else b_level
	if _rng.randf() < MUTATION_CHANCE:
		return _rng.randi_range(0, level_count - 1)
	return inherited


func _is_active_adult(colony: Colony, gopher: Gopher) -> bool:
	return (
		gopher != null
		and gopher.stage == Gopher.Stage.ADULT
		and not gopher.exiled
		and colony.by_id(gopher.id) == gopher
	)


func _colony() -> Colony:
	return _colony_ref.get_ref() as Colony
