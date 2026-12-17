class_name NameTag
extends Node3D
# ART-11, UI-05: plaquinha de madeira pintada com o nome do Gopher em creme,
# desenhada em 2D acima do HUD para ficar sempre nítida, legível e inteira na janela.

const HEIGHT_FACTOR := 2.5
const CLEARANCE := 0.55

const _PLAQUE_SHADER := preload("res://shaders/wood_plaque.gdshader")
const _THEME_PLAQUE := &"NamePlaque"
const _THEME_LABEL := &"NamePlaqueLabel"
const _HUD_OVERLAY_LAYER := 2
const _SCREEN_MARGIN_PX := 8.0

var _layer: CanvasLayer = null
var _plaque: PanelContainer = null
var _plaque_label: Label = null
var _plaque_material: ShaderMaterial = null


func _ready() -> void:
	_ensure_nodes()
	_set_shown(false)


func _process(_delta: float) -> void:
	if not visible:
		return
	_update_screen_position()


func show_for(gopher: Gopher) -> void:
	_ensure_nodes()
	if gopher == null or not gopher.is_present():
		_set_shown(false)
		return
	position = Vector3(
		gopher.position.x, gopher.hit_radius * HEIGHT_FACTOR + CLEARANCE, gopher.position.y
	)
	if _plaque_label.text != gopher.gopher_name:
		_plaque_label.text = gopher.gopher_name
		_plaque.reset_size()
	_set_shown(true)
	_update_screen_position()


# UI-05: texto exibido na plaquinha, vazio quando escondida.
func shown_text() -> String:
	if not visible or _plaque_label == null:
		return ""
	return _plaque_label.text


func _set_shown(shown: bool) -> void:
	visible = shown
	if _layer != null:
		_layer.visible = shown
	if _plaque != null:
		_plaque.visible = shown


func _ensure_nodes() -> void:
	if _plaque != null:
		return
	# Camada 2 fica acima do HUD (camada 1), então a Etiqueta nunca some atrás dos cartões (UI-05).
	_layer = CanvasLayer.new()
	_layer.name = "Layer"
	_layer.layer = _HUD_OVERLAY_LAYER
	add_child(_layer)

	_plaque = PanelContainer.new()
	_plaque.name = "Plaque"
	_plaque.theme_type_variation = _THEME_PLAQUE
	_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plaque.focus_mode = Control.FOCUS_NONE
	_plaque_material = ShaderMaterial.new()
	_plaque_material.shader = _PLAQUE_SHADER
	_plaque.material = _plaque_material
	_layer.add_child(_plaque)

	var style := _plaque.get_theme_stylebox("panel", _THEME_PLAQUE) as StyleBoxFlat
	if style != null:
		_plaque_material.set_shader_parameter("corner_radius", float(style.corner_radius_top_left))

	_plaque_label = Label.new()
	_plaque_label.name = "Name"
	_plaque_label.theme_type_variation = _THEME_LABEL
	_plaque_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plaque_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plaque_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plaque_label.focus_mode = Control.FOCUS_NONE
	_plaque.add_child(_plaque_label)


func _update_screen_position() -> void:
	var viewport := get_viewport()
	if viewport == null or _plaque == null:
		return
	var camera := viewport.get_camera_3d()
	if camera == null or camera.is_position_behind(global_position):
		_plaque.visible = false
		return
	_plaque.visible = true
	var anchor := camera.unproject_position(global_position)
	var view_size := viewport.get_visible_rect().size
	var plaque_size := _plaque.get_combined_minimum_size()
	_plaque.size = plaque_size
	_plaque_material.set_shader_parameter("plaque_size", plaque_size)
	var x := clampf(
		anchor.x - plaque_size.x * 0.5,
		_SCREEN_MARGIN_PX,
		maxf(_SCREEN_MARGIN_PX, view_size.x - _SCREEN_MARGIN_PX - plaque_size.x)
	)
	var y := clampf(
		anchor.y - plaque_size.y,
		_SCREEN_MARGIN_PX,
		maxf(_SCREEN_MARGIN_PX, view_size.y - _SCREEN_MARGIN_PX - plaque_size.y)
	)
	_plaque.position = Vector2(roundf(x), roundf(y))
