extends GdUnitTestSuite

const FIGURINE := preload("res://scenes/gopher_figurine.tscn")
const PLANT := preload("res://scenes/plant_model.tscn")


func _diorama() -> Diorama:
	var diorama: Diorama = auto_free(Diorama.new())
	add_child(diorama)
	return diorama


func _adult(direction: float = 0.0) -> Gopher:
	var gopher := Gopher.new()
	gopher.maturity = PackedInt32Array([1, 2, 3])
	gopher.set_age(10)
	gopher.position = Vector2(20, 40)
	gopher.direction = direction
	return gopher


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child in node.find_children("*", "MeshInstance3D", true, false):
		if (child as MeshInstance3D).is_visible_in_tree():
			found.append(child)
	return found


# A caixa que envolve o que se vê, nas coordenadas do mundo.
func _bounds(node: Node) -> AABB:
	var bounds := AABB()
	var first := true
	for mesh in _meshes(node):
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


# SIM-06
func test_every_gopher_and_plant_is_drawn_where_it_is() -> void:
	var simulation := Simulation.new(1, 40)
	var diorama := _diorama()
	diorama.sync(simulation)
	assert_int(diorama.figurine_count()).is_equal(40)
	assert_int(diorama.plant_count()).is_equal(simulation.world.plants.size())
	for gopher in simulation.colony.members:
		var figurine := diorama.figurine_of(gopher.id)
		assert_vector(figurine.position).is_equal_approx(
			Vector3(gopher.position.x, 0, gopher.position.y), Vector3.ONE * 0.001
		)


func test_who_leaves_the_simulation_leaves_the_diorama() -> void:
	var simulation := Simulation.new(1, 40)
	var diorama := _diorama()
	diorama.sync(simulation)
	var gone := simulation.colony.members[3]
	gone.satiety = 0.0001
	simulation.advance()
	diorama.sync(simulation)
	assert_object(diorama.figurine_of(gone.id)).is_null()
	assert_int(diorama.figurine_count()).is_equal(simulation.population())
	simulation.advance(3000)
	diorama.sync(simulation)
	assert_int(diorama.figurine_count()).is_equal(simulation.population())
	assert_int(diorama.plant_count()).is_equal(simulation.world.plants.size())


# SIM-01, SIM-02: desenhar não muda a história.
func test_drawing_never_changes_the_simulation() -> void:
	var drawn := Simulation.new(5, 30)
	var blind := Simulation.new(5, 30)
	var diorama := _diorama()
	for i in 300:
		drawn.advance()
		diorama.sync(drawn)
		blind.advance()
	for i in drawn.colony.members.size():
		assert_vector(drawn.colony.members[i].position).is_equal(blind.colony.members[i].position)


# GOP-24
func test_adult_figurine_fits_the_hit_radius_and_stands_on_the_ground() -> void:
	var figurine: GopherFigurine = auto_free(FIGURINE.instantiate())
	add_child(figurine)
	figurine.show_gopher(_adult(), true)
	var box := _bounds(figurine)
	assert_float(box.position.y).is_between(-0.05, 0.05)
	assert_float(box.size.y).is_between(3.0, 4.2)
	# A caixa inteira num quadrado de lado 2 × raio, com folga para o AABB ser largo demais.
	assert_float(box.size.x).is_less_equal(Gopher.HIT_RADIUS * 2.1)
	assert_float(box.size.z).is_less_equal(Gopher.HIT_RADIUS * 2.1)


# GOP-14
func test_figurine_turns_gradually_by_the_shortest_way() -> void:
	var figurine: GopherFigurine = auto_free(FIGURINE.instantiate())
	add_child(figurine)
	var gopher := _adult(350.0)
	figurine.show_gopher(gopher, true)
	assert_vector(figurine.global_basis.x.normalized()).is_equal_approx(
		Vector3(cos(deg_to_rad(350)), 0, sin(deg_to_rad(350))), Vector3.ONE * 0.001
	)
	gopher.direction = 20.0
	figurine.show_gopher(gopher)
	assert_vector(figurine.global_basis.x.normalized()).is_equal_approx(
		Vector3(cos(deg_to_rad(356)), 0, sin(deg_to_rad(356))), Vector3.ONE * 0.001
	)
	for i in 10:
		figurine.show_gopher(gopher)
	assert_vector(figurine.global_basis.x.normalized()).is_equal_approx(
		Vector3(cos(deg_to_rad(20)), 0, sin(deg_to_rad(20))), Vector3.ONE * 0.001
	)


# DES-06
func test_figurines_share_meshes_and_materials() -> void:
	var first: GopherFigurine = auto_free(FIGURINE.instantiate())
	var second: GopherFigurine = auto_free(FIGURINE.instantiate())
	add_child(first)
	add_child(second)
	first.show_gopher(_adult(), true)
	second.show_gopher(_adult(), true)
	var a := _meshes(first)
	var b := _meshes(second)
	assert_int(a.size()).is_greater(0)
	for i in a.size():
		assert_object(a[i].mesh).is_same(b[i].mesh)
		for surface in a[i].mesh.get_surface_count():
			assert_object(a[i].get_active_material(surface)).is_same(
				b[i].get_active_material(surface)
			)


# PLA-02, DES-06
func test_plants_of_the_same_kind_and_stage_share_meshes() -> void:
	for kind: int in World.Kind.values():
		for age in [0, 150, 500]:
			var plant := Plant.new(kind, Vector2.ZERO, 100, 200, age)
			var first: PlantModel = auto_free(PLANT.instantiate())
			var second: PlantModel = auto_free(PLANT.instantiate())
			add_child(first)
			add_child(second)
			first.show_plant(plant)
			second.show_plant(plant)
			var a := _meshes(first)
			var b := _meshes(second)
			assert_int(a.size()).is_greater(0)
			for i in a.size():
				assert_object(a[i].mesh).is_same(b[i].mesh)
			var box := _bounds(first)
			assert_float(maxf(box.size.x, box.size.z)).is_less_equal(World.PLANT_RADIUS * 2.0 * 1.2)
