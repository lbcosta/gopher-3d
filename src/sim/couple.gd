class_name Couple
extends RefCounted
# REP-01, REP-04: o Casal guarda IDs e distingue o primeiro Filhote dos seguintes.

var a_id: int
var b_id: int
var last_birth_tick: int = -1


func _init(first_id: int, second_id: int) -> void:
	a_id = first_id
	b_id = second_id
