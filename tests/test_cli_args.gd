extends GdUnitTestSuite


func test_parse_reads_names_values_and_flags() -> void:
	var args := PackedStringArray(
		["--seed=7", "--no-dof", "--out=C:/a=b.csv", "solto", "-x", "--vazio="]
	)
	assert_dict(CliArgs.parse(args)).is_equal(
		{"seed": "7", "no-dof": "true", "out": "C:/a=b.csv", "vazio": ""}
	)


func test_parse_of_nothing_is_empty() -> void:
	assert_dict(CliArgs.parse(PackedStringArray())).is_empty()
