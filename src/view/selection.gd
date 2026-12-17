class_name Selection
extends RefCounted
# UI-05, UI-06, UI-07: estado de Hover e Seleção e detecção geométrica do Gopher sob o mouse.

signal changed(gopher: Gopher)

# Altura total da cápsula de seleção em múltiplos do Raio de colisão (acompanha a Figurinha).
const CAPSULE_HEIGHT_FACTOR := 2.25

var selected: Gopher = null
var hovered: Gopher = null


func click(gopher: Gopher) -> void:
	if gopher == null or gopher == selected:
		select(null)
	else:
		select(gopher)


func select(gopher: Gopher) -> void:
	if gopher == selected:
		return
	selected = gopher
	changed.emit(selected)


# UI-05: testa o raio da câmera contra a cápsula em pé de cada Gopher vivo e devolve o mais perto.
static func pick(colony: Colony, camera: Camera3D, screen_position: Vector2) -> Gopher:
	if colony == null or camera == null:
		return null
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position).normalized()
	var best_gopher: Gopher = null
	var best_distance := INF
	for gopher in colony.members:
		if not gopher.is_present():
			continue
		var hit_distance := _ray_capsule_distance(origin, direction, gopher)
		if hit_distance >= 0.0 and hit_distance < best_distance:
			best_distance = hit_distance
			best_gopher = gopher
	return best_gopher


static func _ray_capsule_distance(origin: Vector3, direction: Vector3, gopher: Gopher) -> float:
	var radius := gopher.hit_radius
	var bottom_y := radius
	var top_y := CAPSULE_HEIGHT_FACTOR * radius - radius
	var cx := gopher.position.x
	var cz := gopher.position.y
	var best := INF

	# Semiesferas nas pontas cobrem a base (y = 0) e o topo (y = 2.25 * hit_radius).
	var hit_bottom := _ray_sphere_distance(origin, direction, Vector3(cx, bottom_y, cz), radius)
	if hit_bottom >= 0.0 and hit_bottom < best:
		best = hit_bottom
	var hit_top := _ray_sphere_distance(origin, direction, Vector3(cx, top_y, cz), radius)
	if hit_top >= 0.0 and hit_top < best:
		best = hit_top

	# Parede lateral do cilindro vertical entre os centros das duas semiesferas.
	var ox := origin.x - cx
	var oz := origin.z - cz
	var a := direction.x * direction.x + direction.z * direction.z
	if a > 1e-12:
		var b := ox * direction.x + oz * direction.z
		var c := ox * ox + oz * oz - radius * radius
		var disc := b * b - a * c
		if disc >= 0.0:
			var root := sqrt(disc)
			var t0 := (-b - root) / a
			var t1 := (-b + root) / a
			if t1 >= 0.0:
				if t0 <= 0.0 and origin.y >= bottom_y and origin.y <= top_y:
					return 0.0
				if t0 >= 0.0 and t0 < best:
					var hit_y := origin.y + direction.y * t0
					if hit_y >= bottom_y and hit_y <= top_y:
						best = t0
	elif ox * ox + oz * oz <= radius * radius and origin.y >= bottom_y and origin.y <= top_y:
		return 0.0

	return best if best < INF else -1.0


static func _ray_sphere_distance(
	origin: Vector3, direction: Vector3, center: Vector3, radius: float
) -> float:
	var oc := origin - center
	var b := oc.dot(direction)
	var c := oc.length_squared() - radius * radius
	var disc := b * b - c
	if disc < 0.0:
		return -1.0
	var root := sqrt(disc)
	var t1 := -b + root
	if t1 < 0.0:
		return -1.0
	return maxf(0.0, -b - root)
