extends GdUnitTestSuite


# DES-02, DES-04: os contadores de Passos livres só poupam trabalho. Conferir a vizinhança
# em todo Tick tem de dar exatamente a mesma história.
func test_clear_steps_never_change_the_story() -> void:
	var fast := Simulation.new(3, 150)
	var careful := Simulation.new(3, 150)
	for tick in 1500:
		fast.advance()
		for gopher in careful.colony.members:
			gopher.clear_steps = 0
			gopher.plant_clear_steps = 0
		careful.advance()
	assert_int(fast.population()).is_equal(careful.population())
	assert_int(fast.world.plants.size()).is_equal(careful.world.plants.size())
	for i in careful.colony.members.size():
		assert_vector(fast.colony.members[i].position).is_equal(careful.colony.members[i].position)
