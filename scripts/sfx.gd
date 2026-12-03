class_name Sfx
extends RefCounted
## Reproducción de sonidos. Cada sonido es audio/<nombre> en WAV, OGG o MP3, así que
## para cambiar uno basta con reemplazar el archivo por otro con el mismo nombre.

const FORMATOS: Array[String] = ["wav", "ogg", "mp3"]

static var _cache: Dictionary[String, AudioStream] = {}


## Música que puede faltar (en la versión web no va la que tiene derechos de autor):
## si no está, suena esta otra.
const RESPALDO: Dictionary = {"musica/jefe_final": "fondo", "musica/mostro": "fondo"}


static func _flujo(nombre: String) -> AudioStream:
	if not _cache.has(nombre):
		_cache[nombre] = null
		# Si hay variantes numeradas (paso_1, paso_2...), cada vez suena una al azar
		# y con el tono un poco distinto, para que no se oiga repetido.
		var variantes := AudioStreamRandomizer.new()
		variantes.random_pitch = 1.06
		for i: int in range(1, 10):
			for ext: String in FORMATOS:
				var ruta_v: String = "res://audio/%s_%d.%s" % [nombre, i, ext]
				if ResourceLoader.exists(ruta_v):
					variantes.add_stream(-1, load(ruta_v) as AudioStream)
		if variantes.streams_count > 0:
			_cache[nombre] = variantes
			return variantes
		for ext: String in FORMATOS:
			var ruta: String = "res://audio/%s.%s" % [nombre, ext]
			if ResourceLoader.exists(ruta):
				_cache[nombre] = load(ruta) as AudioStream
				break
		if _cache[nombre] == null and RESPALDO.has(nombre):
			_cache[nombre] = _flujo(RESPALDO[nombre])
	return _cache[nombre]


## Sonido con posición en el mundo: se oye más o menos según la distancia.
static func en(padre: Node, nombre: String, pos: Vector3, volumen_db: float = 0.0, rango: float = 30.0) -> void:
	var flujo: AudioStream = _flujo(nombre)
	if flujo == null or not padre.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = flujo
	p.volume_db = volumen_db
	p.max_distance = rango
	p.unit_size = 6.0
	p.pitch_scale = randf_range(0.93, 1.07)
	p.finished.connect(p.queue_free)
	padre.add_child(p)
	p.global_position = pos
	p.play()


## Sonido plano, sin posición: interfaz y lo que oye el propio jugador.
static func plano(padre: Node, nombre: String, volumen_db: float = 0.0) -> void:
	var flujo: AudioStream = _flujo(nombre)
	if flujo == null or not padre.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = flujo
	p.volume_db = volumen_db
	p.pitch_scale = randf_range(0.97, 1.03)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.finished.connect(p.queue_free)
	padre.add_child(p)
	p.play()


## Música de una sola vez (sin variar el tono, como sí se hace con los efectos).
## Se pausa con el juego. Devuelve el reproductor.
static func musica(padre: Node, nombre: String, volumen_db: float = 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _flujo(nombre)
	p.volume_db = volumen_db
	p.finished.connect(p.queue_free)
	padre.add_child(p)
	p.play()
	return p


## Sonido en bucle (alarma, ambiente). Devuelve el reproductor para poder detenerlo.
static func bucle(padre: Node, nombre: String, volumen_db: float = 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var original: AudioStream = _flujo(nombre)
	if original != null:
		var flujo := original.duplicate() as AudioStream
		if flujo is AudioStreamWAV:
			var wav := flujo as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
		else:
			flujo.set("loop", true)   # OGG y MP3 usan esta propiedad.
		p.stream = flujo
	p.volume_db = volumen_db
	padre.add_child(p)
	p.play()
	return p
