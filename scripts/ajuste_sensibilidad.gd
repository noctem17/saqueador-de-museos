class_name AjusteSensibilidad
extends HBoxContainer
## Fila "Sensibilidad del ratón" con una barra deslizable y el valor (x1.0).
## Cambia Juego.sensibilidad, que se guarda en user://progreso.cfg. Va en el menú
## principal y en la pausa.

var _valor: Label


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	alignment = BoxContainer.ALIGNMENT_CENTER
	var nombre := Label.new()
	nombre.text = "Sensibilidad del ratón"
	add_child(nombre)
	var barra := HSlider.new()
	barra.min_value = Juego.SENSIBILIDAD_MIN
	barra.max_value = Juego.SENSIBILIDAD_MAX
	barra.step = 0.05
	barra.value = Juego.sensibilidad
	barra.custom_minimum_size = Vector2(170, 0)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.focus_mode = Control.FOCUS_ALL
	add_child(barra)
	_valor = Label.new()
	_valor.custom_minimum_size = Vector2(46, 0)
	add_child(_valor)
	_cambiar(barra.value)
	barra.value_changed.connect(_cambiar)


func _cambiar(v: float) -> void:
	_valor.text = "x%.2f" % v
	if not is_equal_approx(v, Juego.sensibilidad):
		Juego.elegir_sensibilidad(v)
