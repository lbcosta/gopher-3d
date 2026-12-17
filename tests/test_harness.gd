extends GdUnitTestSuite


func test_options_have_defaults() -> void:
	(
		assert_dict(Harness.parse_options(PackedStringArray()))
		. is_equal(
			{
				"seed": 1,
				"gophers": 40,
				"advance": 0,
				"select": -1,
				"camera": null,
				"shot": "",
				"measure": 0.0,
				"dof": true,
				"size": Vector2i(1600, 900),
			}
		)
	)


func test_options_are_converted_from_text() -> void:
	var args := PackedStringArray(
		[
			"--seed=7",
			"--gophers=200",
			"--advance=600",
			"--select=3",
			"--camera=50,30.5,140",
			"--shot=C:/tmp/a.png",
			"--measure=2.5",
			"--no-dof",
			"--size=1280x720",
		]
	)
	(
		assert_dict(Harness.parse_options(args))
		. is_equal(
			{
				"seed": 7,
				"gophers": 200,
				"advance": 600,
				"select": 3,
				"camera": Vector3(50, 30.5, 140),
				"shot": "C:/tmp/a.png",
				"measure": 2.5,
				"dof": false,
				"size": Vector2i(1280, 720),
			}
		)
	)
