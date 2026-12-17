extends GdUnitTestSuite


# DES-01
func test_percentile_uses_the_nearest_rank(
	fraction: float,
	expected: float,
	_test_parameters := [[0.0, 1.0], [0.25, 1.0], [0.5, 2.0], [0.51, 3.0], [0.99, 4.0], [1.0, 4.0]]
) -> void:
	var samples := PackedFloat64Array([3.0, 1.0, 4.0, 2.0])
	assert_float(Perf.percentile(samples, fraction)).is_equal(expected)


func test_percentile_keeps_the_samples_in_order() -> void:
	var samples := PackedFloat64Array([3.0, 1.0, 2.0])
	Perf.percentile(samples, 0.5)
	assert_array(samples).is_equal(PackedFloat64Array([3.0, 1.0, 2.0]))


func test_percentile_of_nothing_is_zero() -> void:
	assert_float(Perf.percentile(PackedFloat64Array(), 0.99)).is_equal(0.0)


func test_percentile_of_many_samples() -> void:
	var samples := PackedFloat64Array()
	for i in 1000:
		samples.append(float(1000 - i))
	assert_float(Perf.percentile(samples, 0.99)).is_equal(990.0)
	assert_float(Perf.percentile(samples, 0.5)).is_equal(500.0)
