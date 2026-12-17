class_name StatusBar
extends PanelContainer
# UI-11, UI-12: exibe tempo de jogo, Velocidade de jogo e população viva no canto superior esquerdo.

var _last_second: int = -1
var _last_time_scale: int = -1
var _last_population: int = -1

@onready var _clock: Label = $Content/Clock
@onready var _population: Label = $Content/Population


func sync(ticks: int, time_scale: int, population: int) -> void:
	@warning_ignore("integer_division")
	var current_second := maxi(0, ticks) / Simulation.TICKS_PER_SECOND
	if current_second != _last_second or time_scale != _last_time_scale:
		_last_second = current_second
		_last_time_scale = time_scale
		_clock.text = "%s · %s" % [Texts.clock(ticks), Texts.speed_label(time_scale)]
	if population != _last_population:
		_last_population = population
		_population.text = Texts.population_label(population)
