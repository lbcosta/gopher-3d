class_name Plant
extends RefCounted
# PLA-02: estado de uma Planta individual, que nasce semente e amadurece até ficar pronta.

var kind: int
var position: Vector2
var age: int
var growing_at: int
var ready_at: int
# Marcada ao sair do Mundo para Gophers com alvo saberem na hora, sem procurar (CMP-02).
var gone: bool = false
# Id do Gopher que comeu a Planta; 0 se sumiu de outro jeito (SOC-12).
var eaten_by: int = 0


func _init(
	plant_kind: int, at: Vector2, growing_tick: int, ready_tick: int, initial_age: int = 0
) -> void:
	kind = plant_kind
	position = at
	growing_at = growing_tick
	ready_at = ready_tick
	age = initial_age


func stage() -> int:
	if age >= ready_at:
		return World.PlantStage.READY
	if age >= growing_at:
		return World.PlantStage.GROWING
	return World.PlantStage.SEED
