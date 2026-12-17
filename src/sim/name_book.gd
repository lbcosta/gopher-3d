class_name NameBook
extends RefCounted
# GOP-05: sorteia nomes únicos para Gophers vivos e numera repetições em algarismos romanos.

const NAMES_PATH := "res://data/names.txt"

const _ROMAN_VALUES := [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
const _ROMAN_SYMBOLS := ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]

var _available: Array[String] = []
var _in_use: Dictionary = {}
var _uses: Dictionary = {}
var _total: int = 0


func _init(path: String = NAMES_PATH) -> void:
	var text := FileAccess.get_file_as_string(path)
	var lines := text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
	for line in lines:
		var trimmed := line.strip_edges()
		if trimmed.is_empty() or trimmed.begins_with("#"):
			continue
		_available.append(trimmed)
	_total = _available.size()


func draw(rng: RandomNumberGenerator) -> String:
	if _available.is_empty():
		return ""
	var index := rng.randi_range(0, _available.size() - 1)
	var base := _available[index]
	# Troca com o último para remover em O(1), preservando determinismo com o rng injetado.
	var last_index := _available.size() - 1
	_available[index] = _available[last_index]
	_available.pop_back()
	_in_use[base] = true
	var count: int = _uses.get(base, 0) + 1
	_uses[base] = count
	if count == 1:
		return base
	return "%s %s" % [base, roman(count)]


func release(full_name: String) -> void:
	var base := full_name.get_slice(" ", 0)
	if not _in_use.has(base):
		return
	_in_use.erase(base)
	_available.append(base)


func size() -> int:
	return _total


static func roman(number: int) -> String:
	if number <= 0:
		return ""
	var remaining := number
	var result := ""
	for i in _ROMAN_VALUES.size():
		var value: int = _ROMAN_VALUES[i]
		while remaining >= value:
			result += _ROMAN_SYMBOLS[i]
			remaining -= value
	return result
