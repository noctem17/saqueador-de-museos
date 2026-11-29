extends Control
## Pantalla de título.


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.bucle(self, "fondo", -8.0)   # La misma música que suena mientras se juega con Polo.
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var negro := ColorRect.new()
	negro.color = Color("0b0e16")
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(negro)
	# La ilustración del equipo de fondo (el logo va abajo a la izquierda).
	var fondo := TextureRect.new()
	fondo.texture = load("res://arte/fondo_menu.png")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	# Los botones en una fila pequeña abajo a la izquierda, debajo del logo de la
	# ilustración, para no tapar la imagen. El título ya lo pone el logo.
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.03, 0.03, 0.06, 0.78)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 16
	estilo.content_margin_right = 16
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", estilo)
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 30
	panel.offset_top = -64
	panel.offset_bottom = -14
	add_child(panel)
	var col := HBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var jugar := Button.new()
	jugar.text = "  Jugar  "
	jugar.add_theme_font_size_override("font_size", 20)
	jugar.pressed.connect(_empezar.bind(false))
	col.add_child(jugar)
	var explorar := Button.new()
	explorar.text = "  Explorar (sin guardias)  "
	explorar.add_theme_font_size_override("font_size", 20)
	explorar.pressed.connect(_empezar.bind(true))
	col.add_child(explorar)
	# La skin de Mostro: cada clic pasa a la siguiente (queda guardada).
	_skin = Button.new()
	_skin.add_theme_font_size_override("font_size", 20)
	_skin.pressed.connect(_cambiar_skin)
	col.add_child(_skin)
	_mostrar_skin()
	# Para mostrar el jefe final sin jugar todo el robo (por ejemplo, en clase).
	var jefe := Button.new()
	jefe.text = "  Jefe final: Franchesca  "
	jefe.add_theme_font_size_override("font_size", 20)
	jefe.pressed.connect(_ir_al_jefe)
	col.add_child(jefe)
	var salir := Button.new()
	salir.text = "  Salir  "
	salir.add_theme_font_size_override("font_size", 20)
	salir.pressed.connect(func() -> void: get_tree().quit())
	col.add_child(salir)
	jugar.grab_focus()
	if Juego.carta_entregada():
		_poner_carta()


## La carta que Polo le quitó a Elcacas: un clic abre el juego del otro museo.
func _poner_carta() -> void:
	var caja := VBoxContainer.new()
	caja.anchor_left = 1.0
	caja.anchor_right = 1.0
	caja.anchor_top = 0.0
	caja.anchor_bottom = 0.0
	caja.offset_left = -250
	caja.offset_right = -40
	caja.offset_top = 16
	caja.offset_bottom = 200
	caja.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(caja)
	var carta := TextureButton.new()
	carta.texture_normal = load("res://arte/carta.png")
	carta.ignore_texture_size = true
	carta.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	carta.custom_minimum_size = Vector2(160, 130)
	carta.tooltip_text = "Abrir la carta"
	carta.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	carta.pressed.connect(_abrir_carta)
	caja.add_child(carta)
	var texto := Label.new()
	texto.text = "Una carta para otro museo\n(clic para abrirla)"
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.add_theme_color_override("font_color", Color("ffd36a"))
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 8)
	caja.add_child(texto)
	# Se mece un poco para llamar la atención.
	carta.pivot_offset = carta.custom_minimum_size * 0.5
	var t := create_tween().set_loops()
	t.tween_property(carta, "rotation", 0.06, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(carta, "rotation", -0.06, 1.2).set_trans(Tween.TRANS_SINE)
	carta.mouse_entered.connect(func() -> void: carta.scale = Vector2.ONE * 1.08)
	carta.mouse_exited.connect(func() -> void: carta.scale = Vector2.ONE)


var _skin: Button


func _cambiar_skin() -> void:
	var tipos: Array = Juego.SKINS_MOSTRO.keys()
	var i: int = tipos.find(Juego.tipo_mostro())
	Juego.elegir_skin_mostro(tipos[(i + 1) % tipos.size()])
	Sfx.plano(self, "papel", -4.0)
	_mostrar_skin()


func _mostrar_skin() -> void:
	_skin.text = "  Skin de Mostro: %s  " % Juego.SKINS_MOSTRO[Juego.tipo_mostro()]


## Directo a la carretera, como si Polo hubiera escapado con todas las piezas:
## se ven todas las escenas de Franchesca, la pelea y el final.
func _ir_al_jefe() -> void:
	Juego.modo_exploracion = false
	Juego.nueva_mision()
	for obra: Dictionary in Juego.lista:
		Juego.registrar_robo(obra)
	Juego.resultado = "completo"
	Carga.ir_a(Juego.ESCENA_CARRETERA)


## Abre el juego del otro museo y deja este en silencio, para que no se mezcle con
## el sonido de esa página. Vuelve a sonar al empezar a jugar.
func _abrir_carta() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	OS.shell_open(Juego.ENLACE_CARTA)


func _empezar(explorar: bool) -> void:
	Juego.modo_exploracion = explorar
	Carga.ir_a(Juego.ESCENA_MISION)
