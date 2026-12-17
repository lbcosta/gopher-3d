class_name NameTag
extends Node3D
# UI-05: Etiqueta com o nome do Gopher sob o mouse, sempre legível e de tamanho constante na tela.

const HEIGHT_FACTOR := 2.5
const CLEARANCE := 0.35
const _FONT_SIZE := 24
const _OUTLINE_SIZE := 6
const _PIXEL_SIZE := 0.002

var _label: Label3D = null


func _ready() -> void:
	_ensure_label()
	visible = false


func show_for(gopher: Gopher) -> void:
	_ensure_label()
	if gopher == null or not gopher.alive:
		visible = false
		return
	visible = true
	position = Vector3(
		gopher.position.x, gopher.hit_radius * HEIGHT_FACTOR + CLEARANCE, gopher.position.y
	)
	_label.text = gopher.gopher_name


func _ensure_label() -> void:
	if _label != null:
		return
	_label = Label3D.new()
	_label.name = "Label"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.fixed_size = true
	_label.no_depth_test = true
	_label.shaded = false
	_label.render_priority = 10
	_label.pixel_size = _PIXEL_SIZE
	_label.font_size = _FONT_SIZE
	_label.outline_size = _OUTLINE_SIZE
	_label.modulate = Color(0.99, 0.97, 0.92, 1.0)
	_label.outline_modulate = Color(0.18, 0.14, 0.10, 0.92)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_label)
