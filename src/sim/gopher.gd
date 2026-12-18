class_name Gopher
extends RefCounted
# GOP-01..GOP-04, GOP-06..GOP-11, GOP-18, GOP-22, GOP-24, GOP-26..GOP-30:
# estado de um Gopher individual, seus Traços, Fases da vida, escala e Saciedade.

enum Stage { BABY, CHILD, TEEN, ADULT, ELDER }
enum Speed { SLOW, NORMAL, FAST }
enum Metabolism { SLOW, NORMAL, FAST }
enum Lifespan { SHORT, MEDIUM, LONG }
enum Generosity { LOW, MEDIUM, HIGH }
enum Neediness { LOW, MEDIUM, HIGH }
enum Coat { CLASSIC, CHERRY, TANGERINE, GOLD, BUBBLEGUM, GRAPE, COCOA }

const MAX_SATIETY := 10.0
const HUNGRY_AT := 3.0
const SATIETY_LOSS := 0.001
const MAX_LONELINESS := 10.0
const MIN_AFFINITY := -100.0
const MAX_AFFINITY := 100.0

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
	Lifespan.SHORT: 32400,
	Lifespan.MEDIUM: 43200,
	Lifespan.LONG: 54000,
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

const TURN_CHANCE := 0.03
const MAX_TURN := 90
const SPAWN_ATTEMPTS := 100
const HIT_RADIUS := 1.6
const SCALE_BABY := 0.35
const SCALE_CHILD := 0.55
const SCALE_TEEN := 0.8
const _NO_JOY_AGE := -1000000

# Tabelas densas derivadas das constantes para evitar busca em dicionário no Tick.
static var _metabolism_count: int = 0
static var _satiety_loss: PackedFloat64Array = PackedFloat64Array()
static var _speed_steps: PackedFloat64Array = PackedFloat64Array()
static var _loneliness_gain: PackedFloat64Array = PackedFloat64Array()

var id: int = 0
var gopher_name: String = ""
var generation: int = 0
var mate: int = 0
var parent_ids: PackedInt32Array = PackedInt32Array()
var child_ids: PackedInt32Array = PackedInt32Array()
var coat: int = Coat.CLASSIC
var speed: int = Speed.NORMAL:
	set(value):
		speed = value
		_update_step_size()
		_update_satiety_step()
var metabolism: int = Metabolism.NORMAL:
	set(value):
		metabolism = value
		_update_satiety_step()
var lifespan_level: int = Lifespan.MEDIUM
# Longevidade individual em Ticks (GOP-06). Zero significa sem velhice marcada (usado em testes).
var lifespan: int = 0
var generosity: int = Generosity.MEDIUM
var neediness: int = Neediness.MEDIUM:
	set(value):
		neediness = value
		_update_loneliness_step()
var age: int = 0
var satiety: float = MAX_SATIETY
var loneliness: float = 0.0
var position: Vector2 = Vector2.ZERO
var direction: float = 0.0
var alive: bool = true
var exiled: bool = false
var left: bool = false
var intent: int = Mind.Intent.WANDER
var target_plant: Plant = null
# Dica de Planta pronta recebida numa Conversa; vale null se a Planta sumiu (SOC-07).
var tip: Plant = null:
	get:
		if tip != null and tip.gone:
			tip = null
		return tip
var target_gopher: int = 0
var talking_to: int = 0
# Mapa id do Conhecido -> Afinidade [-100, 100], criado no primeiro contato (SOC-01).
var affinity: Dictionary = {}
# Resultado da última Conversa para o Balão na camada de desenho (SOC-06).
var last_chat_liked: bool = false
var last_chat_age: int = _NO_JOY_AGE
# Ticks até a próxima reavaliação da Intenção, sorteado ao nascer para distribuir o custo (CMP-02).
var think_in: int = 0
var timeline: Array[Event] = []
var hunger_reported: bool = false
# Idade em que comeu (ou gostou de uma Conversa na E4) pela última vez (CMP-09).
var last_joy_age: int = _NO_JOY_AGE
# Contadores mínimos de Passos livres até outro Gopher ou uma Planta poder encostar (DES-02).
var clear_steps: int = 0
var plant_clear_steps: int = 0

# Idades em que o Gopher vira criança, adolescente e adulto, nessa ordem (GOP-10).
var maturity: PackedInt32Array = PackedInt32Array()

# Derivados da Idade guardados prontos porque são lidos muitas vezes por Tick.
var stage: int = Stage.BABY
var scale: float = SCALE_BABY
var hit_radius: float = HIT_RADIUS * SCALE_BABY
var step_size: float = SPEED_STEP[Speed.NORMAL]
var _satiety_step: float = SATIETY_LOSS
var _loneliness_step: float = 0.0
# Quantidade de Conhecidos odiados, mantida em O(1) para o Humor bravo evitar buscas (CMP-09).
var _hated_count: int = 0

# Vetor unitário em cache para evitar trigonometria quando a direção não muda (DES-02).
var _heading: Vector2 = Vector2.RIGHT
var _heading_direction: float = 0.0


static func _static_init() -> void:
	_metabolism_count = Metabolism.size()
	_satiety_loss.resize(Speed.size() * _metabolism_count)
	for speed_level: int in Speed.values():
		for metabolism_level: int in Metabolism.values():
			_satiety_loss[speed_level * _metabolism_count + metabolism_level] = (
				SATIETY_LOSS
				* float(SPEED_COST[speed_level])
				* float(METABOLISM_FACTOR[metabolism_level])
			)
	_speed_steps.resize(Speed.size())
	for speed_level: int in Speed.values():
		_speed_steps[speed_level] = float(SPEED_STEP[speed_level])
	_loneliness_gain.resize(Neediness.size())
	for neediness_level: int in Neediness.values():
		_loneliness_gain[neediness_level] = 1.0 / float(Social.LONELINESS_TICKS[neediness_level])


func _init() -> void:
	_update_satiety_step()
	_update_loneliness_step()


func set_age(value: int) -> void:
	age = value
	_update_derived()


func step_length() -> float:
	# GOP-03, GOP-18: tamanho do Passo atual, reduzido na Fase de idoso.
	return step_size


func heading() -> Vector2:
	if direction != _heading_direction:
		_heading_direction = direction
		_heading = Vector2.from_angle(deg_to_rad(direction))
	return _heading


func set_heading_vector(vector: Vector2) -> void:
	# GOP-14: atualiza direção em graus [0, 360) e o cache do vetor numa só passagem.
	var length_sq := vector.length_squared()
	if length_sq == 0.0:
		return
	var unit := vector / sqrt(length_sq)
	var deg := rad_to_deg(unit.angle())
	direction = deg + 360.0 if deg < 0.0 else deg
	_heading_direction = direction
	_heading = unit


func grow() -> bool:
	age += 1
	var next_satiety := satiety - _satiety_step
	satiety = next_satiety if next_satiety > 0.0 else 0.0
	var stage_changed := false
	# Adulto e idoso já atingiram escala 1; checar os casos estáveis primeiro poupa _update_derived.
	if stage == Stage.ADULT:
		if lifespan > 0 and float(age) >= ELDER_AT * float(lifespan):
			stage = Stage.ELDER
			_update_step_size()
			stage_changed = true
	elif stage == Stage.ELDER:
		pass
	else:
		var previous_stage := stage
		_update_derived()
		stage_changed = stage != previous_stage
	# SOC-09: a Solidão só cresce a partir da adolescência, até o teto 10.
	if stage >= Stage.TEEN:
		var next_loneliness := loneliness + _loneliness_step
		loneliness = next_loneliness if next_loneliness < MAX_LONELINESS else MAX_LONELINESS
	return stage_changed


func can_speak() -> bool:
	# GOP-23: adolescente, adulto e idoso falam e escutam.
	return stage >= Stage.TEEN


func can_gift() -> bool:
	# GOP-23, SOC-10: adolescente, adulto e idoso podem doar.
	return stage >= Stage.TEEN


func affinity_for(other_id: int) -> float:
	# SOC-01: retorna 0 sem cadastrar Conhecido antes do primeiro contato social.
	return float(affinity.get(other_id, 0.0))


func change_affinity(other_id: int, delta: float) -> void:
	# SOC-01: cria a entrada no primeiro contato e mantém a Afinidade em [-100, 100].
	var previous := float(affinity.get(other_id, 0.0))
	var was_hated := previous <= Social.HATE_AT
	var next_value := clampf(previous + delta, MIN_AFFINITY, MAX_AFFINITY)
	affinity[other_id] = next_value
	var is_hated := next_value <= Social.HATE_AT
	if is_hated and not was_hated:
		_hated_count += 1
	elif was_hated and not is_hated:
		_hated_count -= 1


func forget_affinity(other_id: int) -> void:
	# SOC-15: apaga a Afinidade por quem saiu mantendo o contador de odiados coerente.
	if not affinity.has(other_id):
		return
	if float(affinity[other_id]) <= Social.HATE_AT:
		_hated_count -= 1
	affinity.erase(other_id)


func has_hated() -> bool:
	return _hated_count > 0


func loves(other_id: int) -> bool:
	# SOC-02: ama com Afinidade a partir de Social.LOVE_AT.
	return float(affinity.get(other_id, 0.0)) >= Social.LOVE_AT


func hates(other_id: int) -> bool:
	# SOC-02: odeia com Afinidade até Social.HATE_AT.
	return float(affinity.get(other_id, 0.0)) <= Social.HATE_AT


func drift_affinity() -> void:
	# SOC-03: aproxima cada Afinidade de zero em 1 ponto; zero continua sendo Conhecido.
	for known_id: int in affinity:
		var current: float = affinity[known_id]
		if current != 0.0:
			var next_value := move_toward(current, 0.0, 1.0)
			affinity[known_id] = next_value
			if current <= Social.HATE_AT and next_value > Social.HATE_AT:
				_hated_count -= 1


func eat(value: float) -> void:
	satiety = minf(MAX_SATIETY, satiety + value)
	last_joy_age = age
	if not is_hungry():
		hunger_reported = false


func is_present() -> bool:
	return alive and not left


func is_hungry() -> bool:
	return satiety <= HUNGRY_AT


func is_full() -> bool:
	return satiety >= MAX_SATIETY


func _update_derived() -> void:
	if maturity.size() < 3:
		stage = Stage.BABY
		scale = SCALE_BABY
		hit_radius = HIT_RADIUS * scale
		_update_step_size()
		return
	var child_at := maturity[0]
	var teen_at := maturity[1]
	var adult_at := maturity[2]
	if age >= adult_at:
		stage = Stage.ELDER if _is_elder_age() else Stage.ADULT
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
	_update_step_size()


func _update_step_size() -> void:
	var step := _speed_steps[speed]
	step_size = step * ELDER_SPEED_FACTOR if stage == Stage.ELDER else step


func _update_satiety_step() -> void:
	_satiety_step = _satiety_loss[speed * _metabolism_count + metabolism]


func _update_loneliness_step() -> void:
	_loneliness_step = _loneliness_gain[neediness]


func _is_elder_age() -> bool:
	return lifespan > 0 and float(age) >= ELDER_AT * float(lifespan)
