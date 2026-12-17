extends GdUnitTestSuite


class Item:
	extends RefCounted
	var position: Vector2

	func _init(at: Vector2) -> void:
		position = at


func _grid_with(points: Array[Vector2]) -> Array:
	var grid := SpatialGrid.new(Vector2(100, 60), 15.0)
	var items: Array[Item] = []
	for point in points:
		var item := Item.new(point)
		items.append(item)
		grid.insert(item, point)
	return [grid, items]


# DES-04: a peneira pode trazer gente a mais, nunca a menos.
func test_query_never_misses_an_item_within_the_radius() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var points: Array[Vector2] = []
	for i in 300:
		points.append(Vector2(rng.randf_range(0, 100), rng.randf_range(0, 60)))
	var built := _grid_with(points)
	var grid: SpatialGrid = built[0]
	var out: Array = []
	for i in 100:
		var center := Vector2(rng.randf_range(0, 100), rng.randf_range(0, 60))
		var radius := rng.randf_range(0.5, 20.0)
		grid.query(center, radius, out)
		for item: Item in built[1]:
			if item.position.distance_to(center) <= radius:
				assert_bool(out.has(item)).is_true()


# DES-04: a peneira não é a lista inteira.
func test_query_skips_distant_cells() -> void:
	var built := _grid_with([Vector2(1, 1), Vector2(99, 59)])
	var out: Array = []
	(built[0] as SpatialGrid).query(Vector2(2, 2), 3.0, out)
	assert_array(out).has_size(1)
	assert_object(out[0]).is_same(built[1][0])


func test_query_clears_the_previous_result() -> void:
	var grid := SpatialGrid.new(Vector2(100, 60), 15.0)
	var out: Array = [Item.new(Vector2.ZERO)]
	grid.query(Vector2(5, 5), 5.0, out)
	assert_array(out).is_empty()


func test_move_and_remove_keep_the_grid_in_step() -> void:
	var built := _grid_with([Vector2(5, 5)])
	var grid: SpatialGrid = built[0]
	var item: Item = built[1][0]
	var out: Array = []
	grid.move(item, Vector2(5, 5), Vector2(80, 50))
	grid.query(Vector2(5, 5), 2.0, out)
	assert_array(out).is_empty()
	grid.query(Vector2(80, 50), 2.0, out)
	assert_array(out).has_size(1)
	# Dentro da mesma célula, nada muda nem se repete.
	grid.move(item, Vector2(80, 50), Vector2(81, 51))
	grid.query(Vector2(80, 50), 2.0, out)
	assert_array(out).has_size(1)
	grid.remove(item, Vector2(81, 51))
	grid.query(Vector2(80, 50), 2.0, out)
	assert_array(out).is_empty()


func test_positions_on_or_past_the_edge_fall_in_the_edge_cell() -> void:
	var built := _grid_with([Vector2(100, 60), Vector2(0, 0)])
	var out: Array = []
	(built[0] as SpatialGrid).query(Vector2(100, 60), 1.0, out)
	assert_array(out).has_size(1)
	(built[0] as SpatialGrid).query(Vector2(-3, -3), 4.0, out)
	assert_array(out).has_size(1)
