extends Control
## Pantalla de título.


func _ready() -> void:
	Juego.modo_raton(Input.MOUSE_MODE_VISIBLE)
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
	var opciones := Button.new()
	opciones.text = "  Opciones  "
	opciones.add_theme_font_size_override("font_size", 20)
	opciones.pressed.connect(_abrir_opciones)
	col.add_child(opciones)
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
	var abandonos: int = Juego.tomar_regano()
	if abandonos > 0:
		_reganar(abandonos)


## Polo dejó el último robo a medias: Mostro llama furioso (y queda fichado).
func _reganar(abandonos: int) -> void:
	var lineas: Array[String] = []
	if abandonos == 1:
		lineas.append("Polo. Me dejó el encargo tirado a la mitad.")
	elif abandonos == 2:
		lineas.append("Otra vez, Polo. Ya van dos encargos que me deja a medias.")
	else:
		lineas.append("Van %d encargos abandonados. A este paso lo contrato de guardia del museo, que al menos esos no se van." % abandonos)
	lineas.append("Lo que alcanzó a mover quedó escondido en una bodega, sin nadie que lo cuide. Ni yo sé en qué estado va a estar.")
	lineas.append("Y ahora los guardias tienen su foto. Hasta que no escape con algo, usted está fichado: lo van a reconocer más rápido.")
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.72)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var caja := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.12, 0.03, 0.03, 0.97)
	estilo.set_corner_radius_all(8)
	estilo.set_content_margin_all(28)
	caja.add_theme_stylebox_override("panel", estilo)
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH
	fondo.add_child(caja)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	caja.add_child(col)
	var quien := Label.new()
	quien.text = "LLAMADA PERDIDA DE MOSTRO (%d)" % abandonos
	quien.add_theme_font_size_override("font_size", 24)
	quien.add_theme_color_override("font_color", Color("ff8a7a"))
	col.add_child(quien)
	for l: String in lineas:
		var t := Label.new()
		t.text = "«%s»" % l
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 560
		t.add_theme_font_size_override("font_size", 19)
		col.add_child(t)
	# La parte reflexiva, fuera de la voz de Mostro.
	var nota := Label.new()
	nota.text = "Una pieza robada y abandonada a medio camino no vuelve sola a su museo."
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size.x = 560
	nota.add_theme_font_size_override("font_size", 16)
	nota.add_theme_color_override("font_color", Color("c9c2b0"))
	col.add_child(nota)
	var ok := Button.new()
	ok.text = "  Entendido, jefe  "
	ok.add_theme_font_size_override("font_size", 20)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(fondo.queue_free)
	col.add_child(ok)
	ok.grab_focus()
	Sfx.plano(self, "telefono", -10.0)


## La carta que Polo le quitó a Elcacas: un clic la abre y desde ahí se sigue al
## juego del Museo del Oro.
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
var _opciones: PanelContainer


## Opciones: por ahora, la sensibilidad del ratón (también está en la pausa).
func _abrir_opciones() -> void:
	if _opciones:
		_opciones.visible = true
		return
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.03, 0.03, 0.06, 0.92)
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(22)
	_opciones = PanelContainer.new()
	_opciones.add_theme_stylebox_override("panel", estilo)
	_opciones.set_anchors_preset(Control.PRESET_CENTER)
	_opciones.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_opciones.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_opciones)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	_opciones.add_child(col)
	var titulo := Label.new()
	titulo.text = "OPCIONES"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	col.add_child(titulo)
	col.add_child(AjusteSensibilidad.new())
	var volver := Button.new()
	volver.text = "  Volver  "
	volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	volver.pressed.connect(func() -> void: _opciones.visible = false)
	col.add_child(volver)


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


## Muestra la carta interceptada. Si se sigue el enlace al juego del Museo del Oro,
## este queda en silencio para que no se mezcle con el sonido de esa página
## (vuelve a sonar al empezar a jugar).
func _abrir_carta() -> void:
	var c := CartaPantalla.abrir(self, Cartas.INTERCEPTADA)
	c.enlace_abierto.connect(func() -> void: AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true))


var _empezando: bool = false


## Jugar o Explorar: primero el reporte del Museo Nacional (la carta que trae la historia
## desde el juego anterior) y luego "Aquella noche...": el robo se juega como un
## flashback. Igual en Jugar y en Explorar.
func _empezar(explorar: bool) -> void:
	if _empezando:
		return
	_empezando = true
	Juego.modo_exploracion = explorar
	var c := CartaPantalla.abrir(self, Cartas.NACIONAL)
	await c.cerrada
	await _flashback()
	Carga.ir_a(Juego.ESCENA_MISION)


## Pantalla negra con "Aquella noche..." antes de entrar al museo.
func _flashback() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 61
	add_child(capa)
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	negro.modulate.a = 0.0
	capa.add_child(negro)
	var letrero := Label.new()
	letrero.text = "Aquella noche, en el Museo Nacional..."
	letrero.set_anchors_preset(Control.PRESET_FULL_RECT)
	letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letrero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letrero.add_theme_font_size_override("font_size", 34)
	letrero.add_theme_color_override("font_color", Color("eadfc4"))
	letrero.modulate.a = 0.0
	negro.add_child(letrero)
	var t := create_tween()
	t.tween_property(negro, "modulate:a", 1.0, 0.6)
	t.tween_property(letrero, "modulate:a", 1.0, 0.8)
	t.tween_interval(1.8)
	await t.finished
