class_name Colony
extends RefCounted
# SIM-07, SIM-08, GOP-01, GOP-02, GOP-04, GOP-10..GOP-12:
# Colônia de Gophers vivos, geração inicial espalhada na Maquete e consulta espacial.

const MAX_GOPHERS := 200

var members: Array[Gopher] = []
var world: World

var _rng: RandomNumberGenerator
var _names: NameBook
var _grid: SpatialGrid
var _next_id: int = 1
# Listas reaproveitadas para não alocar durante consultas espaciais (DES-05).
var _query_buffer: Array = []
var _plant_buffer: Array = []


func _init(rng: RandomNumberGenerator, colony_world: World) -> void:
	_rng = rng
	world = colony_world
	_names = NameBook.new()
	_grid = SpatialGrid.new(Vector2(World.WIDTH, World.DEPTH), World.GRID_CELL)


func populate(count: int) -> void:
	# SIM-07, SIM-08, GOP-04, GOP-12: cria Gophers da Geração 0 sem passar do teto.
	var target := maxi(0, mini(count, MAX_GOPHERS - members.size()))
	if target == 0:
		return
	var palette: Array[int] = []
	for coat: int in Gopher.Coat.values():
		palette.append(coat)
	# Longevidade individual só entra na E3; até lá usa metade da média para todos (SIM-07).
	var max_initial_age := int(Gopher.LIFESPAN[Gopher.Lifespan.MEDIUM] / 2)
	for i in target:
		var palette_index := i % palette.size()
		if palette_index == 0:
			_shuffle_ints(palette)
		var gopher := new_gopher()
		gopher.coat = palette[palette_index]
		gopher.generation = 0
		gopher.set_age(_rng.randi_range(0, max_initial_age))
		gopher.satiety = _rng.randf_range(float(Simulation.INITIAL_SATIETY_MIN), Gopher.MAX_SATIETY)
		gopher.position = _find_spawn_position(gopher.hit_radius)
		add(gopher)


func add(gopher: Gopher) -> void:
	if members.size() >= MAX_GOPHERS:
		return
	gopher.id = _next_id
	_next_id += 1
	if gopher.gopher_name.is_empty():
		gopher.gopher_name = _names.draw(_rng)
	members.append(gopher)
	_grid.insert(gopher, gopher.position)


func new_gopher() -> Gopher:
	# GOP-01, GOP-02, GOP-10, GOP-11: nasce bebê, satisfeito, com Traços e direção sorteados.
	var gopher := Gopher.new()
	gopher.coat = _rng.randi_range(0, Gopher.Coat.size() - 1)
	gopher.speed = _rng.randi_range(0, Gopher.Speed.size() - 1)
	gopher.maturity = PackedInt32Array(
		[
			_draw_maturity(Gopher.Stage.CHILD),
			_draw_maturity(Gopher.Stage.TEEN),
			_draw_maturity(Gopher.Stage.ADULT),
		]
	)
	gopher.direction = float(_rng.randi_range(0, 359))
	gopher.satiety = Gopher.MAX_SATIETY
	gopher.generation = 0
	gopher.alive = true
	gopher.set_age(0)
	return gopher


func gophers_near(center: Vector2, radius: float, out: Array) -> void:
	out.clear()
	if radius < 0.0:
		return
	_grid.query(center, radius, _query_buffer)
	for gopher: Gopher in _query_buffer:
		if gopher.position.distance_to(center) <= radius:
			out.append(gopher)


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


func _is_spawn_free(candidate: Vector2, radius: float) -> bool:
	if candidate.x < radius or candidate.x > World.WIDTH - radius:
		return false
	if candidate.y < radius or candidate.y > World.DEPTH - radius:
		return false
	_grid.query(candidate, radius + Gopher.HIT_RADIUS, _query_buffer)
	for other: Gopher in _query_buffer:
		if candidate.distance_to(other.position) < radius + other.hit_radius:
			return false
	if world != null:
		world.plants_near(candidate, radius + World.PLANT_RADIUS, _plant_buffer)
		for plant: Plant in _plant_buffer:
			if candidate.distance_to(plant.position) < radius + World.PLANT_RADIUS:
				return false
	return true


func _shuffle_ints(values: Array[int]) -> void:
	# Fisher-Yates com o _rng injetado para manter o determinismo (SIM-02).
	for i in range(values.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap := values[i]
		values[i] = values[j]
		values[j] = swap
