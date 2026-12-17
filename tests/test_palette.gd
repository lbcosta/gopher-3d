extends GdUnitTestSuite


# GOP-04
func test_palette_has_a_color_and_a_name_for_each_coat() -> void:
	assert_int(Palette.COATS.size()).is_equal(Gopher.Coat.size())
	assert_array(Palette.COAT_NAMES).is_equal(
		["Clássico", "Cereja", "Tangerina", "Ouro", "Chiclete", "Uva", "Cacau"]
	)


# GOP-04: verde some no gramado.
func test_no_coat_is_green() -> void:
	for color in Palette.COATS:
		var hue := color.h * 360.0
		assert_bool(hue > 75.0 and hue < 165.0).is_false()
