class_name SpatialGrid
extends RefCounted
# DES-04, DES-05: grade espacial fixa para consultas de vizinhança sem testar todos contra todos.

var _cell_size: float
var _inv_cell_size: float
var _cols: int
var _rows: int
var _cells: Array[Array] = []


func _init(size: Vector2, cell_size: float) -> void:
	_cell_size = cell_size
	_inv_cell_size = 1.0 / cell_size
	_cols = maxi(1, ceili(size.x / cell_size))
	_rows = maxi(1, ceili(size.y / cell_size))
	var total := _cols * _rows
	_cells.resize(total)
	for i in total:
		_cells[i] = []


func insert(item: RefCounted, position: Vector2) -> void:
	_cells[_cell_index(position)].append(item)


func remove(item: RefCounted, position: Vector2) -> void:
	# Preserva a ordem dos itens restantes na célula para determinismo (SIM-02).
	_cells[_cell_index(position)].erase(item)


func move(item: RefCounted, from: Vector2, to: Vector2) -> void:
	var from_index := _cell_index(from)
	var to_index := _cell_index(to)
	if from_index == to_index:
		return
	_cells[from_index].erase(item)
	_cells[to_index].append(item)


func query(center: Vector2, radius: float, out: Array) -> void:
	# Peneira grossa: devolve todos os itens das células tocadas pelo quadrado de lado 2 * radius.
	out.clear()
	if radius < 0.0:
		return
	var min_x := clampi(floori((center.x - radius) * _inv_cell_size), 0, _cols - 1)
	var max_x := clampi(floori((center.x + radius) * _inv_cell_size), 0, _cols - 1)
	var min_y := clampi(floori((center.y - radius) * _inv_cell_size), 0, _rows - 1)
	var max_y := clampi(floori((center.y + radius) * _inv_cell_size), 0, _rows - 1)
	if min_x == max_x and min_y == max_y:
		var single := _cells[min_y * _cols + min_x]
		if not single.is_empty():
			out.append_array(single)
		return
	for y in range(min_y, max_y + 1):
		var row_offset := y * _cols
		for x in range(min_x, max_x + 1):
			var cell := _cells[row_offset + x]
			if not cell.is_empty():
				out.append_array(cell)


func _cell_index(position: Vector2) -> int:
	var cx := clampi(floori(position.x * _inv_cell_size), 0, _cols - 1)
	var cy := clampi(floori(position.y * _inv_cell_size), 0, _rows - 1)
	return cy * _cols + cx
