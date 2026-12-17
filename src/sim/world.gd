class_name World
extends RefCounted
# SIM-05, SIM-06, PLA-01..PLA-06: lógica pura da Maquete e do ciclo de vida das Plantas.

enum Kind { POTATO, CARROT, RADISH, GRASS, CLOVER, ALFALFA }
enum PlantStage { SEED, GROWING, READY }

const WIDTH := 100.0
const DEPTH := 60.0
const GRID_CELL := 15.0

const KIND_SATIETY := {
	Kind.POTATO: 2,
	Kind.CARROT: 2,
	Kind.RADISH: 2,
	Kind.GRASS: 1,
	Kind.CLOVER: 1,
	Kind.ALFALFA: 1,
}

const PLANT_MATURITY := {
	PlantStage.GROWING: {"min": 1800, "max": 2280},
	PlantStage.READY: {"min": 2400, "max": 3000},
}

const PLANT_RADIUS := 0.9
const PLANT_SPACING := 1.8
const INITIAL_PLANTS := 100
const INITIAL_AGE_FACTOR := 1.5
const PLANT_CAPACITY := 150
const SPREAD_EVERY_TICKS := 15
const SPREAD_RADIUS := 25.0
const SAME_KIND_CHANCE := 0.8
const SPAWN_ATTEMPTS := 20

const _NO_POSITION := Vector2(-1.0, -1.0)
# Limites em Vector2 (float32) para comparar posições na mesma precisão das coordenadas.
const _MIN_POS := Vector2(PLANT_RADIUS, PLANT_RADIUS)
const _MAX_POS := Vector2(WIDTH - PLANT_RADIUS, DEPTH - PLANT_RADIUS)

var plants: Array[Plant] = []
var tick: int = 0

var _rng: RandomNumberGenerator
var _grid: SpatialGrid
# Listas de trabalho reaproveitadas para não alocar durante o Tick (DES-05).
var _query_buffer: Array = []
var _ready_scratch: Array[Plant] = []


func _init(rng: RandomNumberGenerator, populate: bool = true) -> void:
	_rng = rng
	_grid = SpatialGrid.new(Vector2(WIDTH, DEPTH), GRID_CELL)
	if populate:
		_populate_initial_plants()


func advance() -> void:
	tick += 1
	for plant in plants:
		plant.age += 1
	if tick % SPREAD_EVERY_TICKS == 0:
		_try_spread()


func add_plant(kind: int, position: Vector2, age: int = 0) -> Plant:
	var growing_range: Dictionary = PLANT_MATURITY[PlantStage.GROWING]
	var ready_range: Dictionary = PLANT_MATURITY[PlantStage.READY]
	var growing_at := _rng.randi_range(growing_range["min"], growing_range["max"])
	var ready_at := _rng.randi_range(ready_range["min"], ready_range["max"])
	var plant := Plant.new(kind, position, growing_at, ready_at, age)
	plants.append(plant)
	_grid.insert(plant, position)
	return plant


func remove_plant(plant: Plant) -> void:
	var index := plants.find(plant)
	if index == -1:
		return
	plant.gone = true
	plants.remove_at(index)
	_grid.remove(plant, plant.position)


func query_plants(center: Vector2, radius: float, out: Array) -> void:
	# Peneira grossa da grade para quem já vai medir distância no laço (DES-02, DES-04).
	if radius < 0.0 or plants.is_empty():
		out.clear()
		return
	_grid.query(center, radius, out)


func plants_near(center: Vector2, radius: float, out: Array) -> void:
	out.clear()
	if radius < 0.0 or plants.is_empty():
		return
	var radius_sq := radius * radius
	_grid.query(center, radius, _query_buffer)
	for plant: Plant in _query_buffer:
		if plant.position.distance_squared_to(center) <= radius_sq:
			out.append(plant)


func is_free_for_plant(position: Vector2) -> bool:
	# PLA-03: círculo inteiro dentro do Chão e afastado de outras Plantas.
	if position.x < _MIN_POS.x or position.x > _MAX_POS.x:
		return false
	if position.y < _MIN_POS.y or position.y > _MAX_POS.y:
		return false
	var spacing_sq := PLANT_SPACING * PLANT_SPACING
	_grid.query(position, PLANT_SPACING, _query_buffer)
	for other: Plant in _query_buffer:
		if other.position.distance_squared_to(position) < spacing_sq:
			return false
	return true


func _populate_initial_plants() -> void:
	# PLA-04: povoa a Maquete com tipos uniformes e Idades variadas para já haver Plantas prontas.
	for _i in INITIAL_PLANTS:
		var position := _find_free_board_position()
		if position.x < 0.0:
			break
		var plant := add_plant(_random_kind(), position)
		var max_age := roundi(plant.ready_at * INITIAL_AGE_FACTOR)
		plant.age = _rng.randi_range(0, max_age)


func _try_spread() -> void:
	# PLA-05 e PLA-06: propaga perto de uma Planta pronta ou em qualquer lugar se não houver prontas.
	if plants.size() >= PLANT_CAPACITY:
		return
	_ready_scratch.clear()
	for plant in plants:
		if plant.stage() == PlantStage.READY:
			_ready_scratch.append(plant)
	if _ready_scratch.is_empty():
		var free_pos := _find_free_board_position()
		if free_pos.x >= 0.0:
			add_plant(_random_kind(), free_pos)
		return
	var origin: Plant = _ready_scratch[_rng.randi_range(0, _ready_scratch.size() - 1)]
	var position := _find_free_position_near(origin.position)
	if position.x < 0.0:
		return
	var kind := origin.kind if _rng.randf() < SAME_KIND_CHANCE else _random_kind()
	add_plant(kind, position)


func _find_free_board_position() -> Vector2:
	for _i in SPAWN_ATTEMPTS:
		var candidate := Vector2(
			_rng.randf_range(PLANT_RADIUS, WIDTH - PLANT_RADIUS),
			_rng.randf_range(PLANT_RADIUS, DEPTH - PLANT_RADIUS)
		)
		if is_free_for_plant(candidate):
			return candidate
	return _NO_POSITION


func _find_free_position_near(origin: Vector2) -> Vector2:
	for _i in SPAWN_ATTEMPTS:
		var angle := _rng.randf_range(0.0, TAU)
		# Raiz quadrada distribui a área uniformemente no disco até SPREAD_RADIUS.
		var distance := sqrt(_rng.randf()) * SPREAD_RADIUS
		var candidate := origin + Vector2.from_angle(angle) * distance
		if candidate.distance_to(origin) <= SPREAD_RADIUS and is_free_for_plant(candidate):
			return candidate
	return _NO_POSITION


func _random_kind() -> int:
	return _rng.randi_range(0, Kind.size() - 1)
