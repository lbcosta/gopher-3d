extends GdUnitTestSuite


func _rng(rng_seed: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


# GOP-05
func test_book_has_the_thousand_names_of_the_legacy_game() -> void:
	assert_int(NameBook.new().size()).is_equal(1000)


# GOP-05
func test_living_gophers_never_share_a_name() -> void:
	var book := NameBook.new()
	var rng := _rng()
	var seen := {}
	for i in 1000:
		var drawn := book.draw(rng)
		assert_str(drawn).is_not_empty()
		assert_str(drawn).not_contains("#")
		assert_bool(seen.has(drawn)).is_false()
		seen[drawn] = true


# GOP-05
func test_a_reused_name_gets_a_roman_numeral() -> void:
	var book := NameBook.new()
	var rng := _rng(2)
	var names: Array[String] = []
	for i in 1000:
		names.append(book.draw(rng))
	# Só o nome solto volta a ser sorteado, então a ordem é certa.
	var first := names[500]
	book.release(first)
	assert_str(book.draw(rng)).is_equal(first + " II")
	book.release(first + " II")
	assert_str(book.draw(rng)).is_equal(first + " III")
	book.release(first + " III")
	assert_str(book.draw(rng)).is_equal(first + " IV")


func test_roman_numerals(
	number: int,
	expected: String,
	_test_parameters := [
		[1, "I"],
		[2, "II"],
		[4, "IV"],
		[9, "IX"],
		[14, "XIV"],
		[40, "XL"],
		[49, "XLIX"],
		[90, "XC"],
		[400, "CD"]
	]
) -> void:
	assert_str(NameBook.roman(number)).is_equal(expected)


# SIM-02
func test_same_seed_draws_the_same_names() -> void:
	var first := NameBook.new()
	var second := NameBook.new()
	var rng_a := _rng(7)
	var rng_b := _rng(7)
	for i in 50:
		assert_str(first.draw(rng_a)).is_equal(second.draw(rng_b))
