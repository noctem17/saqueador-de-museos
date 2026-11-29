class_name Elcacas
extends Node3D
## Elcacas en la pelea por la espada de Bolívar: esgrima con algún golpe de boxeo
## o patada de por medio. La pelea va por turnos que se repiten:
##   GUARDIA  — espera en guardia. Si Polo le pega ahora, lo bloquea y contraataca.
##   AVISO    — anuncia el golpe: sale una flecha con el lado al que hay que
##              asomarse (Q izquierda, E derecha; en las estocadas sirve cualquiera).
##   (golpe)  — si Polo no se asomó a tiempo, pierde un corazón.
##   ABIERTO  — después de atacar queda descubierto: ahí los clics de Polo le pegan.
## Con la mitad de la vida se enfurece: avisa más rápido y encadena dos golpes.

signal vida_cambio(vida: float, maxima: float)
signal aviso(lado: int)          ## -1 asomarse a la izquierda, 1 a la derecha, 0 cualquiera.
signal abierto                   ## Momento de pegarle.
signal golpe_a_polo
signal esquivado
signal bloqueo
signal golpeado
signal enfurecido
signal derrotado

const VIDA: float = 80.0            ## Ocho golpes de Polo.
const DANO_DE_POLO: float = 10.0
const DANO_A_POLO: int = 20          ## Cinco golpes y Polo cae.
const AVISO: float = 1.4             ## Segundos entre la flecha y el golpe.
const AVISO_FURIOSO: float = 1.05
## Basta con asomarse al lado correcto en algún momento de este último tramo antes
## del golpe (no hace falta acertar el instante exacto).
const VENTANA_ESQUIVE: float = 0.7
const ESPERA_GOLPE: float = 0.1      ## La estocada completa ya limita el ritmo (jefe_elcacas.gd).
const ANTES_DEL_IMPACTO: float = 0.42   ## La animación arranca este tiempo antes del golpe.

## Golpes posibles. "lado": hacia dónde hay que asomarse (0 = cualquiera; si es
## "azar", se elige izquierda o derecha en el momento).
const ATAQUES: Array[Dictionary] = [
	{"anim": "Sword_Slash", "lado": "azar"},
	{"anim": "Sword_Slash", "lado": "azar"},
	{"anim": "Punch_Right", "lado": 0},     # Estocada.
	{"anim": "Punch_Left", "lado": "azar"}, # Gancho de boxeo.
	{"anim": "Kick_Right", "lado": 0},
]

enum Fase { QUIETO, GUARDIA, AVISO, ABIERTO }

var cuerpo: Cuerpo
var espada_en_mano: Node3D
var vida: float = VIDA
var furioso: bool = false
var fase: Fase = Fase.QUIETO
var jugador: Jugador

var _t: float = 0.0
var _lado: int = 0
var _anim: String = ""
var _animado: bool = false
var _combo: int = 0
var _enfriar: float = 0.0
var _origen: Vector3
var _esquivo: bool = false          ## Ya se asomó bien durante este aviso.


func _ready() -> void:
	cuerpo = Cuerpo.crear("elcacas")
	add_child(cuerpo)


## La espada de Bolívar en su mano (se ve desde que la toma del pedestal).
func tomar_espada() -> void:
	if espada_en_mano:
		espada_en_mano.visible = true
		return
	espada_en_mano = Elcacas.modelo_espada()
	# La hoja sale del puño hacia adelante, como en las animaciones de espada.
	cuerpo.sostener(espada_en_mano, cuerpo.adelante_arriba())


## La espada de Bolívar sin funda: la foto que mandó el equipo, en dos láminas
## cruzadas para que se vea desde cualquier lado. Va a lo largo de +Y, con el
## mango en y = 0.1 (donde Cuerpo.sostener pone la palma).
static func modelo_espada() -> Node3D:
	const LARGO: float = 0.95
	const MANGO: float = 0.07   ## Dónde está el mango en la foto (de 0 a 1, desde el pomo).
	var raiz := Node3D.new()
	var foto: Texture2D = load("res://arte/espada_sin_funda.png")
	var ancho: float = LARGO * foto.get_height() / float(foto.get_width())
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = foto
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.metallic = 0.4
	mat.roughness = 0.35
	for giro: float in [0.0, PI * 0.5]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(LARGO, ancho)
		m.mesh = q
		m.material_override = mat
		m.rotation = Vector3(0.0, giro, PI * 0.5)   # El largo de la foto queda en +Y.
		m.position.y = 0.1 + (0.5 - MANGO) * LARGO
		raiz.add_child(m)
	return raiz


func empezar(j: Jugador) -> void:
	jugador = j
	_origen = global_position
	vida = VIDA
	furioso = false
	vida_cambio.emit(vida, VIDA)
	_a_guardia(1.4)


func parar() -> void:
	fase = Fase.QUIETO
	cuerpo.reproducir("Idle_Sword")


func _a_guardia(espera: float) -> void:
	fase = Fase.GUARDIA
	_t = espera
	_combo = 2 if furioso else 1
	cuerpo.reproducir("Idle_Sword")
	_volver()


func _a_aviso(rapido: bool = false) -> void:
	fase = Fase.AVISO
	var ataque: Dictionary = ATAQUES.pick_random()
	_anim = ataque["anim"]
	var lado: Variant = ataque["lado"]
	_lado = (-1 if randf() < 0.5 else 1) if lado is String else int(lado)
	_animado = false
	_esquivo = false
	var tiempo: float = AVISO_FURIOSO if furioso else AVISO
	_t = tiempo * (0.9 if rapido else 1.0)
	aviso.emit(_lado)


func _process(delta: float) -> void:
	_enfriar = maxf(_enfriar - delta, 0.0)
	if fase == Fase.QUIETO or jugador == null:
		return
	# Siempre de frente a Polo.
	var a_polo: Vector3 = jugador.global_position - global_position
	a_polo.y = 0.0
	if a_polo.length() > 0.1:
		rotation.y = atan2(-a_polo.x, -a_polo.z)   # Los cuerpos miran hacia -Z.
	_t -= delta
	match fase:
		Fase.GUARDIA:
			if _t <= 0.0:
				_a_aviso()
		Fase.AVISO:
			if _t <= VENTANA_ESQUIVE and _asomado_bien():
				_esquivo = true
			if not _animado and _t <= ANTES_DEL_IMPACTO:
				_animado = true
				cuerpo.una_vez(_anim, 0.05)
				_embestir()
			if _t <= 0.0:
				_resolver()
		Fase.ABIERTO:
			if _t <= 0.0:
				_a_guardia(randf_range(0.5, 0.9) if furioso else randf_range(0.8, 1.4))


## El golpe llega: ¿Polo se asomó al lado correcto?
func _resolver() -> void:
	if _esquivo or _asomado_bien():
		esquivado.emit()
		Sfx.plano(self, "pose", -10.0)
	else:
		golpe_a_polo.emit()
		jugador.recibir_dano(DANO_A_POLO)
	_combo -= 1
	if _combo > 0 and jugador.vida > 0:
		_a_aviso(true)
		return
	fase = Fase.ABIERTO
	_t = 1.7 if furioso else 2.1   # Tiempo para dos estocadas completas.
	abierto.emit()


func _asomado_bien() -> bool:
	var asomado: float = jugador.asomado()
	return absf(asomado) > 0.35 and (_lado == 0 or signf(asomado) == _lado)


## Polo le pega (clic). Devuelve "golpe", "bloqueo" o "" si no pasó nada.
func recibir_golpe() -> String:
	if _enfriar > 0.0 or fase == Fase.QUIETO:
		return ""
	_enfriar = ESPERA_GOLPE
	match fase:
		Fase.ABIERTO:
			vida = maxf(vida - DANO_DE_POLO, 0.0)
			vida_cambio.emit(vida, VIDA)
			golpeado.emit()
			Sfx.plano(self, "impacto", -2.0)
			cuerpo.una_vez("HitRecieve", 0.05)
			if vida <= 0.0:
				fase = Fase.QUIETO
				derrotado.emit()
			elif not furioso and vida <= VIDA * 0.5:
				furioso = true
				enfurecido.emit()
			return "golpe"
		Fase.GUARDIA:
			# En guardia lo para con la espada (no le hace daño, pero tampoco castiga).
			bloqueo.emit()
			Sfx.plano(self, "impacto", -6.0)
			return "bloqueo"
	return ""


## Se tira hacia Polo para pegar y vuelve a su sitio.
func _embestir() -> void:
	var hacia: Vector3 = (jugador.global_position - _origen)
	hacia.y = 0.0
	var t := create_tween()
	t.tween_property(self, "global_position", _origen + hacia.normalized() * 0.45, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.35)
	t.tween_property(self, "global_position", _origen, 0.35)


func _volver() -> void:
	create_tween().tween_property(self, "global_position", _origen, 0.25)


## Vuelve a empezar (si Polo cae).
func reiniciar() -> void:
	global_position = _origen
	empezar(jugador)
