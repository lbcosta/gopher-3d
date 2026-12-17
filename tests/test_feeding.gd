extends GdUnitTestSuite

const CENTER := Vector2(50, 30)

var _colony: Colony
var _gopher: Gopher


func before_test() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	_colony = Colony.new(rng, World.new(rng, false))
	_gopher = _colony.new_gopher()
	_gopher.set_age(5000)
	_gopher.satiety = 5.0
	_gopher.position = CENTER
	_colony.add(_gopher)


func _plant(kind: int, offset: float, age: int) -> Plant:
	return _colony.world.add_plant(kind, CENTER + Vector2(offset, 0), age)


# PLA-01, PLA-07
func test_gopher_eats_the_ready_plant_under_it() -> void:
	_plant(World.Kind.CARROT, 1.0, 9999)
	_colony.feed(_gopher)
	assert_float(_gopher.satiety).is_equal_approx(7.0, 0.0001)
	assert_array(_colony.world.plants).is_empty()


# PLA-07: raio do adulto (1.6) mais o da Planta (0.9) dá 2.5.
func test_reach_is_the_sum_of_the_two_radii() -> void:
	_plant(World.Kind.GRASS, 2.55, 9999)
	_colony.feed(_gopher)
	assert_int(_colony.world.plants.size()).is_equal(1)
	_plant(World.Kind.GRASS, -2.45, 9999)
	_colony.feed(_gopher)
	assert_int(_colony.world.plants.size()).is_equal(1)
	assert_float(_gopher.satiety).is_equal_approx(6.0, 0.0001)


# PLA-07
func test_seeds_are_ignored_and_growing_plants_are_trampled() -> void:
	var seedling := _plant(World.Kind.GRASS, 0.0, 0)
	_plant(World.Kind.GRASS, 2.0, 2000)
	_colony.feed(_gopher)
	assert_array(_colony.world.plants).has_size(1)
	assert_object(_colony.world.plants[0]).is_same(seedling)
	assert_float(_gopher.satiety).is_equal(5.0)


# PLA-07, GOP-28
func test_a_full_gopher_leaves_ready_plants_but_still_tramples() -> void:
	_gopher.satiety = 10.0
	var ready := _plant(World.Kind.POTATO, 0.0, 9999)
	_plant(World.Kind.POTATO, 2.0, 2000)
	_colony.feed(_gopher)
	assert_array(_colony.world.plants).has_size(1)
	assert_object(_colony.world.plants[0]).is_same(ready)


# PLA-08
func test_gopher_stops_eating_when_full() -> void:
	_gopher.satiety = 7.0
	for offset in [-2.0, 0.0, 2.0]:
		_plant(World.Kind.RADISH, offset, 9999)
	_colony.feed(_gopher)
	assert_float(_gopher.satiety).is_equal(10.0)
	assert_int(_colony.world.plants.size()).is_equal(1)
