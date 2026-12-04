extends Node
## Autoload "Juego": estado de la misión y controles. Lo que deba sobrevivir entre
## escenas o enterarse todo el mundo pasa por aquí.

signal alarma_disparada(motivo: String)
signal agenda_cambio
signal bolso_cambio
signal llaves_cambio
signal aviso(texto: String)
signal obra_robada(obra: Dictionary)
signal polo_atrapado
signal ruido(posicion: Vector3, radio: float)
signal salida_pedida   ## Quisieron cerrar la ventana con un robo a medias (el HUD pregunta).

const CAPA_MUNDO: int = 1
const CAPA_JUGADOR: int = 2
const CAPA_ENEMIGO: int = 4
const CAPA_INTERACTUABLE: int = 8
const CAPA_IMPACTO: int = 16

const OBRAS_POR_MISION: int = 7
const MINIMO_POR_MUSEO: int = 2
const COLECCIONABLES_POR_MISION: int = 6

const ESCENA_MENU: String = "res://escenas/menu.tscn"
const ESCENA_MISION: String = "res://escenas/mision.tscn"
const ESCENA_FINAL: String = "res://escenas/final.tscn"
const ARCHIVO_PROGRESO: String = "user://progreso.cfg"
const ESCENA_CARRETERA: String = "res://escenas/carretera.tscn"   ## Jefe final: solo si se llevan todas.

var lista: Array[Dictionary] = []   ## Obras encargadas en esta partida.
var anotadas: int = 0               ## Cuántas alcanzó a anotar Polo durante la llamada.
var robadas: Array[String] = []     ## ids de obras robadas.
var bolso: Array[Dictionary] = []   ## Todo lo que lleva encima (obras y coleccionables).
var alarma: bool = false
var control_bloqueado: bool = true
var sospecha: float = 0.0           ## Máxima detección actual, de 0 a 1, para la interfaz.
var resultado: String = ""          ## "completo", "parcial" o "fallo".
## Modo exploración: el museo sin guardias, cámaras ni llamada, para recorrerlo.
## Lo prende el menú y dura hasta que se vuelva a elegir "Jugar".
var modo_exploracion: bool = false
var llaves: Array[String] = []      ## Llaves del candado de la Sala 1 que ya tiene Polo.
var mostro_presentado: bool = false ## Ya se vio la entrada completa de Mostro (las siguientes son cortas).
var cine_cuadro_visto: bool = false
var cine_espada_visto: bool = false ## Ya vio la escena de la espada (y sabe del reloj). ## Ya vio la escena del cuadro del MAMBO (y sabe de las llaves).
var tiempo_mision: float = 0.0
var carta_en_mano: bool = false     ## Polo recogió la carta que se le cayó a Elcacas.
var ubicaciones: Dictionary[String, String] = {}   ## id de obra -> "Piso 2 · Sala 8 ..."


func _ready() -> void:
	_registrar_controles()
	_leer_sensibilidad()
	# La X de la ventana (y Alt+F4) no cierran de una: ver _notification.
	get_tree().auto_accept_quit = false
	# Las pruebas automáticas (tests/) abren misiones y se cierran a la mitad: ahí
	# no hay castigo, o el siguiente que juegue saldría regañado sin razón.
	castigo_activo = not Array(OS.get_cmdline_args()).any(func(a: String) -> bool: return a.contains("tests/"))
	# Si la última vez el juego se cerró con un robo a medias (por ejemplo, desde el
	# Administrador de tareas), ese robo cuenta como abandonado.
	if robo_en_curso():
		abandonar_robo()


# --- El ratón ---------------------------------------------------------------
# En el navegador (versión web) el juego no puede atrapar el ratón cuando quiere:
# solo justo después de un clic. Por eso todos piden el modo del ratón aquí: si
# querían atraparlo y no se pudo, el siguiente clic lo atrapa (ver _input).

var _quiere_raton: bool = false


func modo_raton(modo: Input.MouseMode) -> void:
	_quiere_raton = modo == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = modo


## El juego quiere el ratón atrapado pero el navegador lo soltó (o no lo dejó atrapar).
func raton_suelto() -> bool:
	return _quiere_raton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if raton_suelto() and event is InputEventMouseButton and event.is_pressed() and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _registrar_controles() -> void:
	var teclas: Dictionary[String, Array] = {
		"adelante": [KEY_W], "atras": [KEY_S], "izquierda": [KEY_A], "derecha": [KEY_D],
		"correr": [KEY_SHIFT], "agacharse": [KEY_CTRL, KEY_C], "saltar": [KEY_SPACE],
		"asomar_izq": [KEY_Q], "asomar_der": [KEY_E], "interactuar": [KEY_F],
		"agenda": [KEY_TAB], "recargar": [KEY_R], "pausa": [KEY_ESCAPE],
		"sacar_arma": [KEY_V], "estilo_manos": [KEY_G], "truco": [KEY_T],
	}
	for accion: String in teclas:
		if InputMap.has_action(accion):
			continue
		InputMap.add_action(accion)
		for tecla: int in teclas[accion]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla as Key
			InputMap.action_add_event(accion, ev)
	if not InputMap.has_action("disparar"):
		InputMap.add_action("disparar")
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("disparar", clic)


## Prepara una partida nueva. Las piezas "fija" (el cuadro del MAMBO y la del Museo
## del Oro) siempre están; el resto sale al azar, con al menos MINIMO_POR_MUSEO del
## Urrutia y del Nacional. La agenda queda ordenada por museo, como sus secciones.
func nueva_mision() -> void:
	carta_en_mano = false
	es_fichado = fichado()
	lista = Catalogo.OBRAS.filter(func(o: Dictionary) -> bool: return o.get("fija", false))
	var resto: Array[Dictionary] = Catalogo.OBRAS.filter(func(o: Dictionary) -> bool: return not o.get("fija", false) and not o.get("opcional", false))
	resto.shuffle()
	for museo: String in ["urrutia", "nacional"]:
		var del_museo: Array[Dictionary] = resto.filter(func(o: Dictionary) -> bool: return o["museo"] == museo)
		for o: Dictionary in del_museo.slice(0, MINIMO_POR_MUSEO):
			lista.append(o)
			resto.erase(o)
	lista.append_array(resto.slice(0, OBRAS_POR_MISION - lista.size()))
	var orden: Array = Catalogo.MUSEOS.map(func(m: Dictionary) -> String: return m["id"])
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return orden.find(a["museo"]) < orden.find(b["museo"]))
	anotadas = 0
	llaves = []
	cine_cuadro_visto = false
	cine_espada_visto = false
	robadas = []
	bolso = []
	alarma = false
	control_bloqueado = true
	sospecha = 0.0
	resultado = ""
	tiempo_mision = 0.0
	ubicaciones = {}


func tomar_carta() -> void:
	carta_en_mano = true
	bolso.append({
		"nombre": "Carta interceptada",
		"detalle": "Se le cayó a Elcacas",
		"texto": Cartas.en_bbcode(Cartas.INTERCEPTADA),
		"clase": "carta",
		"imagen": "res://arte/carta.png",
	})
	bolso_cambio.emit()
	aviso.emit("Al bolso: Carta interceptada (TAB para leerla)")


## La carta llegó a manos de Mostro (Polo escapó con ella): queda en el menú.
func entregar_carta() -> void:
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_PROGRESO)
	cfg.set_value("progreso", "carta", true)
	cfg.save(ARCHIVO_PROGRESO)


## Skins de Mostro: tipo de Cuerpo -> nombre que se ve en el menú.
const SKINS_MOSTRO: Dictionary = {
	"mostro": "Estándar",
	"mostro_premium": "El héroe de una historia mal contada",
}


## El tipo de Cuerpo de Mostro según la skin elegida en el menú (se guarda).
func tipo_mostro() -> String:
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_PROGRESO)
	var t: String = cfg.get_value("ajustes", "skin_mostro", "mostro")
	return t if SKINS_MOSTRO.has(t) else "mostro"


func elegir_skin_mostro(tipo: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_PROGRESO)
	cfg.set_value("ajustes", "skin_mostro", tipo)
	cfg.save(ARCHIVO_PROGRESO)


## Sensibilidad del ratón: multiplica el giro de la cámara (1 = la de siempre).
## Se cambia en el menú o en la pausa y queda guardada.
const SENSIBILIDAD_MIN: float = 0.2
const SENSIBILIDAD_MAX: float = 3.0
var sensibilidad: float = 1.0


func _leer_sensibilidad() -> void:
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_PROGRESO)
	sensibilidad = clampf(float(cfg.get_value("ajustes", "sensibilidad", 1.0)), SENSIBILIDAD_MIN, SENSIBILIDAD_MAX)


func elegir_sensibilidad(valor: float) -> void:
	sensibilidad = clampf(valor, SENSIBILIDAD_MIN, SENSIBILIDAD_MAX)
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_PROGRESO)
	cfg.set_value("ajustes", "sensibilidad", sensibilidad)
	cfg.save(ARCHIVO_PROGRESO)


## Lo que lleva Polo en las manos (tecla G): tipo de VistaArma -> nombre que se ve.
const ESTILOS_MANOS: Dictionary = {
	"brazos": "Normal",
	"mariposa": "Cuchillo mariposa",
}


## Los estilos que se pueden usar (los que tienen su modelo en el proyecto).
func estilos_manos() -> Array:
	return ESTILOS_MANOS.keys().filter(func(t: String) -> bool:
		return ResourceLoader.exists(VistaArma.TIPOS[t]["modelo"]))


## El juego siempre arranca con las manos normales; lo que se elija con la G se
## mantiene mientras el juego siga abierto (no se guarda en el disco).
var _estilo_manos: String = "brazos"


func estilo_manos() -> String:
	return _estilo_manos if _estilo_manos in estilos_manos() else "brazos"


## Pasa al siguiente estilo y lo devuelve.
func siguiente_estilo_manos() -> String:
	var lista: Array = estilos_manos()
	_estilo_manos = lista[(lista.find(estilo_manos()) + 1) % lista.size()]
	return _estilo_manos


# --- Castigo por abandonar el robo (pedido del profesor) ---------------------
# Al empezar una misión se anota en progreso.cfg que hay un robo en curso, y se
# borra al terminarla (escapando o atrapado). Si alguien se sale a la mitad, Polo
# queda "fichado": la próxima vez los guardias y las cámaras lo reconocen más
# rápido (ver Vision), y al volver a abrir el juego Mostro lo regaña.

func _leer_progreso() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_PROGRESO)
	return cfg


func _guardar_castigo(clave: String, valor: Variant) -> void:
	var cfg := _leer_progreso()
	cfg.set_value("castigo", clave, valor)
	cfg.save(ARCHIVO_PROGRESO)


var castigo_activo: bool = true


func robo_en_curso() -> bool:
	return castigo_activo and _leer_progreso().get_value("castigo", "en_curso", false)


## Al empezar la misión (en el modo exploración no hay robo que abandonar).
func empezar_robo() -> void:
	if castigo_activo and not modo_exploracion:
		_guardar_castigo("en_curso", true)


## Al terminar la misión. Si escapó con algo, deja de estar fichado.
func terminar_robo(escapo: bool) -> void:
	if not castigo_activo:
		return
	_guardar_castigo("en_curso", false)
	if escapo:
		_guardar_castigo("fichado", false)


## Se salió con el robo a medias: queda fichado y Mostro lo llama al volver.
func abandonar_robo() -> void:
	if not castigo_activo:
		return
	var cfg := _leer_progreso()
	cfg.set_value("castigo", "en_curso", false)
	cfg.set_value("castigo", "fichado", true)
	cfg.set_value("castigo", "abandonos", (cfg.get_value("castigo", "abandonos", 0) as int) + 1)
	cfg.set_value("castigo", "regano_pendiente", true)
	cfg.save(ARCHIVO_PROGRESO)


func fichado() -> bool:
	return castigo_activo and _leer_progreso().get_value("castigo", "fichado", false)


## Copia de fichado() para la visión (se consulta cada cuadro: mejor no leer el
## archivo cada vez). Se actualiza al empezar cada misión.
var es_fichado: bool = false


## Si Mostro tiene que regañarlo, devuelve cuántos abandonos lleva (y ya no
## vuelve a regañar por el mismo). Si no, 0.
func tomar_regano() -> int:
	var cfg := _leer_progreso()
	if not castigo_activo or not cfg.get_value("castigo", "regano_pendiente", false):
		return 0
	cfg.set_value("castigo", "regano_pendiente", false)
	cfg.save(ARCHIVO_PROGRESO)
	return cfg.get_value("castigo", "abandonos", 1)


## Cerrar la ventana: si hay un robo a medias, primero se pregunta (en el HUD).
func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST:
		if robo_en_curso() and salida_pedida.get_connections().size() > 0:
			salida_pedida.emit()
		else:
			get_tree().quit()


func salir_abandonando() -> void:
	abandonar_robo()
	get_tree().quit()


func carta_entregada() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(ARCHIVO_PROGRESO) != OK:
		return false
	return cfg.get_value("progreso", "carta", false)


func esta_en_lista(id: String) -> bool:
	return lista.any(func(o: Dictionary) -> bool: return o["id"] == id)


## Piezas de la agenda que faltan (los extras, como el cuadro del MAMBO, no cuentan).
func faltantes() -> int:
	return lista.filter(func(o: Dictionary) -> bool: return not o["id"] in robadas).size()


func registrar_robo(obra: Dictionary) -> void:
	robadas.append(obra["id"])
	bolso.append({
		"nombre": obra["titulo"],
		"detalle": _credito(obra),
		"texto": obra["texto"],
		"clase": "obra",
		"imagen": Catalogo.imagen(obra["id"]),
	})
	agenda_cambio.emit()
	bolso_cambio.emit()
	aviso.emit("Tachado de la agenda: %s" % obra["titulo"])
	obra_robada.emit(obra)


func registrar_coleccionable(c: Dictionary) -> void:
	bolso.append({
		"nombre": c["nombre"],
		"detalle": c["epoca"],
		"texto": c["texto"],
		"clase": "coleccionable",
		"imagen": Catalogo.imagen(c["id"]),
	})
	bolso_cambio.emit()
	aviso.emit("Al bolso: %s (TAB para leer)" % c["nombre"])


func tomar_llave(id: String) -> void:
	if id in llaves:
		return
	llaves.append(id)
	llaves_cambio.emit()
	agenda_cambio.emit()
	var faltan: int = 3 - llaves.size()
	var cola: String = "Ya están las tres: a la Sala 1." if faltan == 0 else "Faltan %d." % faltan
	aviso.emit("Llave %s. %s" % [Llaves.DATOS[id]["nombre"], cola])


func disparar_alarma(motivo: String) -> void:
	if alarma:
		return
	alarma = true
	sospecha = 0.0
	alarma_disparada.emit(motivo)


func _credito(obra: Dictionary) -> String:
	var anio: String = obra["anio"]
	return obra["autor"] if anio.is_empty() else "%s, %s" % [obra["autor"], anio]


func credito(obra: Dictionary) -> String:
	return _credito(obra)
