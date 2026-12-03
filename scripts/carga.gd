class_name Carga
extends CanvasLayer
## Pantalla de carga entre escenas (menú, museo, carretera, final). Muestra una de
## las ilustraciones del equipo al azar con una barra de progreso, mientras:
##   1. carga la escena en segundo plano (ResourceLoader con hilos: la barra avanza
##      de verdad), y
##   2. la escena nueva se arma (el museo se construye pieza por pieza en su _ready).
## Después se desvanece. Se cuelga de la raíz del árbol para sobrevivir al cambio
## de escena. Uso: Carga.ir_a(Juego.ESCENA_MISION) en vez de change_scene_to_file.

const IMAGENES: Array[String] = [
	"res://arte/carga/carga_1.png", "res://arte/carga/carga_2.jpg",
	"res://arte/carga/carga_3.jpg", "res://arte/carga/carga_4.jpg",
	"res://arte/carga/carga_5.jpg",
]
const INICIO_MUSICA: float = 11.0   ## La canción arranca en el 0:11.
const CONSEJOS: Array[String] = [
	"Agachado y en la penumbra los guardias te ven menos.",
	"TAB abre la agenda y el bolso: ahí están las fichas de cada pieza.",
	"Las cámaras se apagan desde la consola del cuarto de vigilancia.",
	"Mantén F para llevarte una pieza. Si te mueves, empiezas de nuevo.",
	"Q y E para asomarte por las esquinas sin que te vean.",
	"Lo que no se ve, no pasó.",
]
const MINIMO: float = 1.2   ## Segundos mínimos en pantalla (para que alcance a leerse).

var _ruta: String = ""
var _barra: ProgressBar
var _texto: Label
var _raiz: Control
var _desde: int = 0
var _cambiada: bool = false
var _musica: AudioStreamPlayer


## Va a otra escena pasando por la pantalla de carga.
static func ir_a(ruta: String) -> void:
	var arbol := Engine.get_main_loop() as SceneTree
	var c := Carga.new()
	c._ruta = ruta
	arbol.root.add_child(c)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	# Si se silenció al abrir la carta, al entrar a jugar vuelve el sonido.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false)
	_desde = Time.get_ticks_msec()
	_armar()
	# La canción de la pantalla de carga, desde el 0:11. Si la carga dura más de lo
	# que queda, vuelve al 0:11.
	_musica = AudioStreamPlayer.new()
	# (En la versión web no va: tiene derechos de autor. Sin ella, la carga es en silencio.)
	if ResourceLoader.exists("res://audio/carga.mp3"):
		_musica.stream = load("res://audio/carga.mp3")
	_musica.volume_db = -6.0
	_musica.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_musica)
	_musica.play(INICIO_MUSICA)
	_musica.finished.connect(func() -> void: _musica.play(INICIO_MUSICA))
	ResourceLoader.load_threaded_request(_ruta)


func _armar() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_raiz)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(fondo)
	var imagen := TextureRect.new()
	imagen.texture = load(IMAGENES.pick_random())
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	imagen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(imagen)
	# Franja oscura abajo con el consejo y la barra.
	var franja := ColorRect.new()
	franja.color = Color(0, 0, 0, 0.72)
	franja.anchor_top = 1.0
	franja.anchor_right = 1.0
	franja.anchor_bottom = 1.0
	franja.offset_top = -96
	_raiz.add_child(franja)
	_texto = Label.new()
	_texto.text = CONSEJOS.pick_random()
	_texto.add_theme_font_size_override("font_size", 20)
	_texto.add_theme_color_override("font_color", Color("e9e2d0"))
	_texto.anchor_top = 1.0
	_texto.anchor_right = 1.0
	_texto.anchor_bottom = 1.0
	_texto.offset_left = 40
	_texto.offset_top = -84
	_texto.offset_bottom = -54
	_raiz.add_child(_texto)
	var cargando := Label.new()
	cargando.text = "CARGANDO..."
	cargando.add_theme_font_size_override("font_size", 18)
	cargando.add_theme_color_override("font_color", Color("e0b34a"))
	cargando.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cargando.anchor_left = 1.0
	cargando.anchor_top = 1.0
	cargando.anchor_right = 1.0
	cargando.anchor_bottom = 1.0
	cargando.offset_left = -260
	cargando.offset_right = -40
	cargando.offset_top = -84
	cargando.offset_bottom = -54
	_raiz.add_child(cargando)
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.anchor_top = 1.0
	_barra.anchor_right = 1.0
	_barra.anchor_bottom = 1.0
	_barra.offset_left = 40
	_barra.offset_right = -40
	_barra.offset_top = -40
	_barra.offset_bottom = -28
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Color("e0b34a")
	var vacio := StyleBoxFlat.new()
	vacio.bg_color = Color(1, 1, 1, 0.15)
	_barra.add_theme_stylebox_override("fill", lleno)
	_barra.add_theme_stylebox_override("background", vacio)
	_raiz.add_child(_barra)
	# Que se note que no está trabado: los puntos de "CARGANDO..." laten.
	var t := create_tween().set_loops()
	t.tween_property(cargando, "modulate:a", 0.35, 0.6)
	t.tween_property(cargando, "modulate:a", 1.0, 0.6)


func _process(_delta: float) -> void:
	if _cambiada:
		return
	var progreso: Array = []
	var estado: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_ruta, progreso)
	# La carga del archivo es el 70 % de la barra; el resto es armar la escena.
	if not progreso.is_empty():
		_barra.value = maxf(_barra.value, (progreso[0] as float) * 70.0)
	match estado:
		ResourceLoader.THREAD_LOAD_LOADED:
			_cambiar()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("No se pudo cargar " + _ruta)
			_cambiada = true
			get_tree().change_scene_to_file(_ruta)
			queue_free()


func _cambiar() -> void:
	_cambiada = true
	_barra.value = 75.0
	var escena := ResourceLoader.load_threaded_get(_ruta) as PackedScene
	# Un cuadro para que se dibuje la barra antes de que la escena nueva se arme
	# (mientras se arma la pantalla queda quieta, pero con esta imagen encima).
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_packed(escena)
	await get_tree().process_frame
	_barra.value = 90.0
	# Unos cuadros más para que se compilen los materiales del primer plano.
	for i: int in 6:
		await get_tree().process_frame
	_barra.value = 100.0
	var falta: float = MINIMO - (Time.get_ticks_msec() - _desde) / 1000.0
	if falta > 0.0:
		await get_tree().create_timer(falta, true, false, true).timeout
	var t := create_tween()
	t.tween_property(_raiz, "modulate:a", 0.0, 0.45)
	t.parallel().tween_property(_musica, "volume_db", -40.0, 0.6)
	await t.finished
	queue_free()
