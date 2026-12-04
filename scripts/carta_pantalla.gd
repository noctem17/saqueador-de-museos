class_name CartaPantalla
extends CanvasLayer
## Muestra una carta (ver Cartas) en una hoja de papel sobre la pantalla, con el
## botón para seguir la historia en el juego del otro grupo si la carta trae enlace.
## Uso: CartaPantalla.abrir(self, Cartas.NACIONAL) y esperar la señal `cerrada`.

signal cerrada
signal enlace_abierto

const PAPEL := Color("eadfc4")
const TINTA := Color("1f2a44")

var _carta: Dictionary
var _hoja: PanelContainer


static func abrir(padre: Node, carta: Dictionary) -> CartaPantalla:
	var c := CartaPantalla.new()
	c._carta = carta
	padre.add_child(c)
	return c


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS   # También con el juego en pausa (bolso).
	var fondo := ColorRect.new()
	fondo.color = Color(0.0, 0.0, 0.0, 0.72)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var caja := StyleBoxFlat.new()
	caja.bg_color = PAPEL
	caja.border_color = Color("8a6a3a")
	caja.set_border_width_all(3)
	caja.set_corner_radius_all(4)
	caja.set_content_margin_all(26)
	caja.shadow_color = Color(0, 0, 0, 0.5)
	caja.shadow_size = 18
	_hoja = PanelContainer.new()
	_hoja.add_theme_stylebox_override("panel", caja)
	_hoja.custom_minimum_size = Vector2(minf(780.0, get_viewport().get_visible_rect().size.x - 40.0), 0)
	centro.add_child(_hoja)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_hoja.add_child(col)
	var titulo := Label.new()
	titulo.text = (_carta["titulo"] as String).to_upper()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.add_theme_color_override("font_color", Color("6a1e1e"))
	col.add_child(titulo)

	# El texto puede ser largo: va en un recuadro con barra si no cabe.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, minf(500.0, get_viewport().get_visible_rect().size.y - 200.0))
	col.add_child(scroll)
	var texto := RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.fit_content = true
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.add_theme_color_override("default_color", TINTA)
	texto.add_theme_font_size_override("normal_font_size", 17)
	texto.add_theme_font_size_override("italics_font_size", 16)
	var cuerpo: String = "[center][i]%s[/i][/center]\n\n[right]%s[/right]\n\n%s" % [_carta["subtitulo"], _carta["fecha"], _carta["cuerpo"]]
	if _carta["nota"] != "":
		cuerpo += "\n\n[color=#6a4a2a][i]%s[/i][/color]" % _carta["nota"]
	texto.text = cuerpo
	scroll.add_child(texto)

	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 16)
	col.add_child(botones)
	if _carta["enlace"] != "":
		var seguir := Button.new()
		seguir.text = "  Continúa la historia aquí: Museo del Oro  "
		seguir.add_theme_font_size_override("font_size", 19)
		seguir.tooltip_text = _carta["enlace"]
		seguir.pressed.connect(_abrir_enlace)
		botones.add_child(seguir)
	var cerrar := Button.new()
	cerrar.text = "  %s  " % _carta["boton"]
	cerrar.add_theme_font_size_override("font_size", 19)
	cerrar.pressed.connect(_cerrar)
	botones.add_child(cerrar)
	cerrar.grab_focus()

	# Entra como una hoja que se despliega.
	Sfx.plano(self, "papel", -4.0)
	_hoja.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_hoja, "modulate:a", 1.0, 0.45)


func _abrir_enlace() -> void:
	enlace_abierto.emit()
	OS.shell_open(_carta["enlace"])


func _cerrar() -> void:
	if not is_processing_input():
		return
	set_process_input(false)
	var t := create_tween()
	t.tween_property(_hoja, "modulate:a", 0.0, 0.3)
	await t.finished
	cerrada.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cerrar()
