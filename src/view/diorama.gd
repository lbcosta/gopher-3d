class_name Diorama
extends Node3D
# SIM-01, SIM-06: desenha a Colônia e as Plantas da Simulação na Maquete, uma vez por Frame,
# mantendo dicionários por entidade para sincronizar sem varrer a árvore de nós.

const FIGURINE_SCENE := preload("res://scenes/gopher_figurine.tscn")
const PLANT_SCENE := preload("res://scenes/plant_model.tscn")

var _figurines: Dictionary = {}
var _plants: Dictionary = {}

# Estruturas reaproveitadas entre Frames para reduzir alocações durante a sincronização.
var _seen_gophers: Dictionary = {}
var _seen_plants: Dictionary = {}
var _stale_gophers: Array[int] = []
var _stale_plants: Array[Plant] = []


func sync(simulation: Simulation) -> void:
	if simulation == null:
		return
	_sync_gophers(simulation.colony.members)
	_sync_plants(simulation.world.plants)


func figurine_of(gopher_id: int) -> GopherFigurine:
	return _figurines.get(gopher_id)


func figurine_count() -> int:
	return _figurines.size()


func plant_count() -> int:
	return _plants.size()


func _sync_gophers(members: Array[Gopher]) -> void:
	_seen_gophers.clear()
	for gopher in members:
		if not gopher.alive:
			continue
		_seen_gophers[gopher.id] = true
		var figurine: GopherFigurine = _figurines.get(gopher.id)
		if figurine == null:
			figurine = FIGURINE_SCENE.instantiate()
			add_child(figurine)
			_figurines[gopher.id] = figurine
			figurine.show_gopher(gopher, true)
		else:
			figurine.show_gopher(gopher, false)

	_stale_gophers.clear()
	for gopher_id: int in _figurines:
		if not _seen_gophers.has(gopher_id):
			_stale_gophers.append(gopher_id)
	for gopher_id in _stale_gophers:
		var gone: GopherFigurine = _figurines[gopher_id]
		_figurines.erase(gopher_id)
		remove_child(gone)
		gone.queue_free()
	_seen_gophers.clear()
	_stale_gophers.clear()


func _sync_plants(plants: Array[Plant]) -> void:
	_seen_plants.clear()
	for plant in plants:
		_seen_plants[plant] = true
		var model: PlantModel = _plants.get(plant)
		if model == null:
			model = PLANT_SCENE.instantiate()
			add_child(model)
			_plants[plant] = model
		model.show_plant(plant)

	_stale_plants.clear()
	for plant: Plant in _plants:
		if not _seen_plants.has(plant):
			_stale_plants.append(plant)
	for plant in _stale_plants:
		var gone: PlantModel = _plants[plant]
		_plants.erase(plant)
		remove_child(gone)
		gone.queue_free()
	_seen_plants.clear()
	_stale_plants.clear()
