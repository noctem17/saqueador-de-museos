class_name JefeElcacas
extends Node
## La pelea por la espada de Bolívar contra ELCACAS, "el devorador de travestis".
## Sátira política: un supuesto general del ejército de Bolívar que se cree amado
## por todo el pueblo y perseguido por los gringos, y al que nadie toma en serio.
##
## 1. Polo va a tomar la espada: se oyen vidrios rotos, se asusta y voltea.
## 2. Todo se apaga. Elcacas camina despacio desde el fondo, en silueta, mientras
##    suena su voz (la grabó el equipo).
## 3. Se le ve la cara, con su título en grande. Discuten.
## 4. Corre al pedestal y agarra la espada: suena la música de jefe. Polo, sin
##    armas, se saca de atrás "la antimamertos" (un palo rosado). A Elcacas le
##    gusta demasiado... digo, no. ¡En guardia!
## 5. El duelo (elcacas.gd): asomarse con Q/E para esquivar, clic para pegar.
## 6. Vencido, Elcacas llora y le ofrece a Polo un contrato en el Senado (o en la
##    Cámara) a cambio de una noche. Polo le da la vuelta mientras habla, dice que
##    ya se terminó y grita "¡MEGA PUÑALADA DE CARNE!": se la clava por detrás, en
##    las nalgas, la escena se repite desde tres ángulos en cámara lenta y él cae.
## Después la misión toma la espada y suena la alarma (mision.gd).

const LADO_POLO := Vector3(2.1, 0.0, 0.0)   ## Dónde queda Polo, respecto a la espada.
const LADO_JEFE := Vector3(3.9, 0.0, 0.0)   ## Dónde pelea Elcacas.
const NOMBRE := "ELCACAS, el devorador de travestis"

var automatica: bool = false   ## Diálogos solos (para las pruebas).
## Si la espada se la va a llevar Mostro (Polo ya cayó): otra escena, más cómica,
## sin duelo: Elcacas da su monólogo y Mostro saca "el diálogo de paz".
var con_mostro: bool = false
var _escopeta: VistaArma
var _musica_aura: float = 0.0
var _hablando: bool = false   ## El monólogo de Elcacas sigue mientras esto sea verdad.
var mision: Mision
var elcacas: Elcacas

var _hud: Hud
var _jugador: Jugador
var _s: Vector3                 ## Dónde está la espada.
var _polo: Cuerpo               ## Polo visible en las escenas de cine.
var _cam: Camera3D
var _seguir_a: Node3D
var _alto_mirada: float = 1.2
var _arrastre: Vector3 = Vector3.INF
var _temblor: float = 0.0
var _capa: CanvasLayer
var _destello: ColorRect
var _pantallazo: ColorRect
var _indicador: Label
var _barra: BarraJefe
var _palo_vista: VistaArma   ## Los brazos de Polo con la antimamertos, en primera persona.
var _estocadas: int = 0
var _golpeando: bool = false
const VEL_ESTOCADA: float = 0.85     ## Las estocadas un poco más lentas, con peso.
const DURA_ESTOCADA: float = 0.82    ## Lo que dura cada una a esa velocidad.
const IMPACTO_ESTOCADA: float = 0.3  ## Cuándo llega el palo adelante.
var _palo_mano: Node3D           ## La antimamertos en la mano de Polo (escenas de cine).
var _musica: AudioStreamPlayer
var _luces: Array[Node] = []
var _apagadas: Dictionary = {}   ## Luz -> energía original.
var _entorno: Environment
var _ambiente_original: float = 0.0
var _peleando: bool = false
var _vencido: bool = false
var _reiniciando: bool = false
var _golpes: int = 0
var _derrotas: int = 0


func reproducir(m: Mision) -> void:
	mision = m
	_hud = m.hud
	_jugador = m.jugador
	_s = m.mapa.pos_espada
	automatica = automatica or "automatica" in OS.get_cmdline_user_args()
	Juego.control_bloqueado = true
	_armar_capas()
	m._apagar_musica(m._musica_polo, 0.3)
	m._apagar_musica(m._musica_conexion, 0.3)
	var entornos: Array = m.mapa.find_children("*", "WorldEnvironment", true, false)
	if not entornos.is_empty():
		_entorno = (entornos[0] as WorldEnvironment).environment
		_ambiente_original = _entorno.ambient_light_energy

	con_mostro = _jugador.personaje == Jugador.Personaje.MOSTRO
	_polo = Cuerpo.crear(Juego.tipo_mostro() if con_mostro else "polo")   # Quien está frente a la espada.
	m.add_child(_polo)
	_polo.global_position = _s + LADO_POLO
	_mirar(_polo, _s)
	elcacas = Elcacas.new()
	m.add_child(elcacas)
	elcacas.global_position = _s + Vector3(11.5, 0, 0)
	_mirar(elcacas, _s)
	elcacas.cuerpo.silueta(true)
	elcacas.visible = false
	_hud.franjas(true, false)

	if con_mostro:
		await _con_mostro()
		_limpiar()
		return
	await _vidrios()
	await _caminata()
	await _revelacion()
	await _discusion()
	await _en_guardia()
	await _pelea()
	await _final()
	_limpiar()


# ------------------------------------------------------------------ 1. vidrios

func _vidrios() -> void:
	var cara: Vector3 = _polo.global_position + Vector3.UP * _cara("polo")
	# De frente a Polo (él mira hacia la espada).
	_nueva_camara(cara + Vector3(-0.95, 0.02, 0.25), cara + Vector3.DOWN * 0.05)
	_polo.reproducir("Idle")
	Sfx.plano(mision, "cristal", 4.0)
	await _esperar(0.25)
	Sfx.plano(mision, "cristal", 0.0)
	_polo.una_vez("HitRecieve", 0.05)   # Un brinco del susto.
	_temblor = 0.6
	_oscurecer(0.03, 1.2)
	await _esperar(1.0)
	await _hablar([{"quien": "POLO", "texto": "¿Q-quién anda ahí?"}])
	# Voltea hacia el pasillo oscuro.
	var t := create_tween()
	t.tween_property(_polo, "rotation:y", _angulo_hacia(_polo, _s + Vector3(10, 0, 0)), 0.5).set_trans(Tween.TRANS_SINE)
	_polo.reproducir("Idle")
	await _esperar(0.6)


# ------------------------------------------------------------------ 2. caminata

func _caminata() -> void:
	elcacas.visible = true
	elcacas.cuerpo.reproducir("Walk", 0.0)
	elcacas.cuerpo.velocidad(0.65)
	# Contraluz al fondo del pasillo: se ve solo la silueta.
	var contraluz := SpotLight3D.new()
	contraluz.light_color = Color("ffe2b8")
	contraluz.light_energy = 9.0
	contraluz.spot_range = 22.0
	contraluz.spot_angle = 28.0
	mision.add_child(contraluz)
	contraluz.global_position = _s + Vector3(17.0, 1.4, 0.0)
	contraluz.look_at(_s + Vector3(4.0, 1.0, 0.0))
	_luces.append(contraluz)
	var voz: AudioStreamPlayer = Sfx.musica(mision, "elcacas_voz", 5.0)
	var largo: float = voz.stream.get_length() if voz.stream else 5.2
	create_tween().tween_property(elcacas, "global_position", _s + Vector3(5.2, 0, 0), largo + 0.6)
	# a) Por encima del hombro de Polo, hacia el fondo.
	_nueva_camara(_polo.global_position + Vector3(-0.7, 1.6, 0.55), Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 1.2
	_cam.fov = 40.0
	await _esperar(largo * 0.4)
	# b) A ras del piso: los zapatos acercándose.
	_nueva_camara(Vector3.ZERO, Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 0.3
	_arrastre = Vector3(-1.7, 0.15, 0.55)
	_cam.global_position = elcacas.global_position + _arrastre
	await _esperar(largo * 0.3)
	# c) La cara de Polo, muerto del miedo.
	_arrastre = Vector3.INF
	var cara: Vector3 = _polo.global_position + Vector3.UP * (_cara("polo") - 0.2)
	_nueva_camara(cara + Vector3(0.9, 0.05, 0.3), cara)
	await _esperar(largo * 0.3 + 0.6)
	elcacas.cuerpo.velocidad(1.0)


# ------------------------------------------------------------------ 3. revelación

func _revelacion() -> void:
	elcacas.cuerpo.silueta(false)
	elcacas.cuerpo.reproducir("Idle")
	_destellar(Color.WHITE)
	_temblor = 0.9
	Sfx.plano(mision, "pose", 0.0)
	var foco := SpotLight3D.new()
	foco.light_color = Color("fff1dc")
	foco.light_energy = 6.0
	foco.spot_range = 9.0
	foco.spot_angle = 35.0
	mision.add_child(foco)
	foco.global_position = elcacas.global_position + Vector3(-1.5, 4.2, 0)
	foco.look_at(elcacas.global_position + Vector3.UP * 1.1)
	_luces.append(foco)
	_oscurecer(0.25, 0.4)
	# Primer plano de la cara y se aleja despacio, desde abajo.
	var cara: Vector3 = elcacas.global_position + Vector3.UP * _cara("elcacas")
	_nueva_camara(cara + Vector3(-1.1, 0.0, 0.3), cara + Vector3.DOWN * 0.15)
	_cam.fov = 40.0
	create_tween().tween_property(_cam, "global_position", elcacas.global_position + Vector3(-3.2, 0.5, 1.1), 4.0).set_trans(Tween.TRANS_SINE)
	_seguir_a = elcacas
	_alto_mirada = 1.35
	_titulo()
	await _esperar(4.2)


# ------------------------------------------------------------------ 4. discusión

func _discusion() -> void:
	await _hablar([
		{"quien": "ELCACAS", "texto": "Suelte eso, mijo. Esa espada es mía."},
		{"quien": "POLO", "texto": "¿Suya? La placa dice que la prestó la Casa Museo Quinta de Bolívar."},
		{"quien": "ELCACAS", "texto": "¡Porque yo se la presté a ellos! Yo soy GENERAL DEL EJÉRCITO DE BOLÍVAR. Me la entregó él mismo... en un sueño."},
		{"quien": "POLO", "texto": "Bolívar murió en 1830."},
		{"quien": "ELCACAS", "texto": "¡Por eso fue en un sueño, ignorante! Y el pueblo me ama. Afuera hay una multitud gritando mi nombre."},
		{"quien": "POLO", "texto": "Afuera hay un señor vendiendo empanadas."},
		{"quien": "ELCACAS", "texto": "¡Ese es de los míos! ...Y si usted es de la DEA, sepa que los gringos llevan veinte años buscándome y no me han podido agarrar."},
		{"quien": "POLO", "texto": "Señor, nadie lo está buscando."},
		{"quien": "ELCACAS", "texto": "¡ESO ES LO QUE ELLOS QUIEREN QUE YO CREA!"},
	])
	await _tomar_espada()


## Corre al pedestal, agarra la espada y se planta frente al protagonista.
func _tomar_espada() -> void:
	var junto: Vector3 = _s + Vector3(1.3, 0, -1.25)
	elcacas.cuerpo.reproducir("Run")
	_nueva_camara(_s + Vector3(4.2, 2.3, -3.6), _s + Vector3(1.5, 1.0, -0.6))
	_seguir_a = null
	_mirar(elcacas, junto)
	var t := create_tween()
	t.tween_property(elcacas, "global_position", junto, 1.0)
	await t.finished
	_mirar(elcacas, _s)
	elcacas.cuerpo.una_vez("Interact")
	await _esperar(0.5)
	mision.espada.ocultar_pieza()
	elcacas.tomar_espada()
	Sfx.plano(mision, "desenfundar", 0.0)
	_destellar(Color("ffe08a"))
	await _hablar([{"quien": "ELCACAS", "texto": "¡La espada del Libertador no se la lleva un ladrón de quinta! ...Bueno, de la Quinta. ¡Usted me entendió!"}])
	# Se planta frente a Polo.
	elcacas.cuerpo.reproducir("Run")
	_mirar(elcacas, _s + LADO_JEFE)
	t = create_tween()
	t.tween_property(elcacas, "global_position", _s + LADO_JEFE + Vector3(0, 0, -1.4), 0.5)
	t.tween_property(elcacas, "global_position", _s + LADO_JEFE, 0.4)
	await t.finished
	_mirar(elcacas, _polo.global_position)
	_mirar(_polo, elcacas.global_position)
	_polo.reproducir("Idle")


# ------------------------------------------------------------------ 5. en guardia

func _en_guardia() -> void:
	elcacas.cuerpo.reproducir("Idle_Sword")
	# Plano heroico desde abajo, y arranca la música de jefe (la de Franchesca).
	_nueva_camara(elcacas.global_position + Vector3(-1.6, 0.35, 1.2), Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 1.3
	_musica = Sfx.bucle(mision, "musica/jefe_final", -5.0)
	_temblor = 0.7
	Sfx.plano(mision, "pose", -2.0)
	await _esperar(1.6)
	# Polo no tiene con qué. O sí.
	var cara: Vector3 = _polo.global_position + Vector3.UP * _cara("polo")
	_nueva_camara(cara + (elcacas.global_position - _polo.global_position).normalized() * 0.95 + Vector3(0, 0.0, 0.3), cara)
	await _hablar([
		{"quien": "POLO", "texto": "Yo no tengo armas, señor. Mostro dijo que esto era un trabajo limpio."},
		{"quien": "POLO", "texto": "...Pero mi abuela decía: nunca salga de la casa sin su plan B."},
	])
	# Se lleva la mano atrás... y saca la antimamertos.
	_nueva_camara(_polo.global_position + Vector3(-0.2, 1.1, 2.3), _polo.global_position + Vector3.UP * 0.95)
	_polo.una_vez("Interact")
	await _esperar(0.45)
	Sfx.plano(mision, "descolgar", 2.0)
	_polo.reproducir("Idle_Sword", 0.0)
	_palo_en(_polo)
	_destellar(Color("ff8ad0"))
	_temblor = 0.5
	await _hud.grito("¡LA ANTIMAMERTOS!", 1.4)
	# Elcacas la ve.
	var cara_e: Vector3 = elcacas.global_position + Vector3.UP * _cara("elcacas")
	var hacia_polo: Vector3 = (_polo.global_position - elcacas.global_position).normalized()
	_nueva_camara(cara_e + hacia_polo * 1.0 + Vector3(0, 0.02, 0.3), cara_e + Vector3.DOWN * 0.05)
	elcacas.cuerpo.reproducir("Idle")
	await _hablar([
		{"quien": "ELCACAS", "texto": "Uy... a mí me gustan mucho de esas."},
		{"quien": "ELCACAS", "texto": "Digo... ¡NO! ¡Aleje eso de mí, degenerado!"},
	])
	elcacas.cuerpo.reproducir("Idle_Sword")
	_nueva_camara(elcacas.global_position + Vector3(-1.6, 0.35, 1.2), Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 1.3
	_temblor = 0.8
	Sfx.plano(mision, "pose", -2.0)
	await _hud.grito("¡EN GUARDIA!", 1.4)


# ------------------------------------------------------------------ 6. el duelo

func _pelea() -> void:
	await _hud.fundir(1.0, 0.3)
	_polo.visible = false
	_borrar_camara()
	_jugador.global_position = _s + LADO_POLO
	_jugador.mirar_hacia(elcacas.global_position)
	_jugador.activar_camara()
	_jugador.en_duelo = true
	_jugador.mostrar_manos(false)
	_jugador.vida = 100
	_jugador.vida_cambio.emit()
	var cam: Camera3D = _jugador.get_viewport().get_camera_3d()
	_palo_vista = VistaArma.crear("brazos")
	_palo_vista.velocidad = VEL_ESTOCADA
	cam.add_child(_palo_vista)
	_palo_vista.en_guardia(true)
	# La posición del palo en el puño se acomoda a mano en escenas/ajustar_antimamertos.tscn.
	_palo_vista.sostener_guardado(PaloRosado.modelo())
	_oscurecer(0.45, 0.5)
	_barra = BarraJefe.new()
	_barra.nombre_jefe = NOMBRE
	_barra.texto_ayuda = "Cuando salga la flecha, mantén Q o E hacia ese lado  ·  Clic cuando diga ¡AHORA!"
	_barra.con_cohete = false
	_barra.corazones = 100 / Elcacas.DANO_A_POLO
	_barra.dano_corazon = Elcacas.DANO_A_POLO
	mision.add_child(_barra)
	elcacas.vida_cambio.connect(_barra.fijar_vida_jefe)
	elcacas.aviso.connect(_mostrar_aviso)
	elcacas.abierto.connect(_mostrar_ahora)
	elcacas.golpe_a_polo.connect(_al_golpe_a_polo)
	elcacas.esquivado.connect(func() -> void: _mostrar("¡Esquivado!", Color("cfe39a")))
	elcacas.bloqueo.connect(func() -> void: _mostrar("¡Bloqueado! Espere a que ataque", Color("ffb24a")))
	elcacas.golpeado.connect(_al_golpear)
	elcacas.enfurecido.connect(func() -> void: _burla("¡Hasta los gringos me tienen miedo! ¡¿Usted por qué no?!"))
	elcacas.derrotado.connect(func() -> void: _vencido = true)
	_jugador.vida_cambio.connect(_vida_polo)
	_hud.franjas(false, false)
	await _hud.fundir(0.0, 0.4)
	_barra.mostrar(true)
	elcacas.empezar(_jugador)
	_peleando = true
	Juego.control_bloqueado = false
	Juego.modo_raton(Input.MOUSE_MODE_CAPTURED)
	_burla("¡Cada golpe que usted me dé es un ataque contra la democracia!")
	while not _vencido:
		await get_tree().process_frame
	_peleando = false
	elcacas.parar()
	_indicador.modulate.a = 0.0
	_barra.mostrar(false)
	_jugador.en_duelo = false
	_jugador.mostrar_manos(true)
	Juego.control_bloqueado = true
	Juego.modo_raton(Input.MOUSE_MODE_HIDDEN)
	_palo_vista.queue_free()


func _process(delta: float) -> void:
	if _peleando and not _reiniciando:
		# La cámara siempre de frente a Elcacas.
		_jugador.mirar_hacia(elcacas.global_position)
		if Input.is_action_just_pressed("disparar"):
			golpear()
	if _cam and is_instance_valid(_cam) and _cam.current:
		if _seguir_a and _arrastre != Vector3.INF:
			_cam.global_position = _seguir_a.global_position + _arrastre
		if _seguir_a:
			_cam.look_at(_seguir_a.global_position + Vector3.UP * _alto_mirada)
		if _temblor > 0.0:
			_temblor = maxf(_temblor - delta * 2.0, 0.0)
			_cam.h_offset = randf_range(-1, 1) * _temblor * 0.08
			_cam.v_offset = randf_range(-1, 1) * _temblor * 0.08
		else:
			_cam.h_offset = 0.0
			_cam.v_offset = 0.0


## Clic de Polo: mueve el palo y le avisa a Elcacas.
## Cada estocada se completa entera antes de poder dar otra; el golpe cuenta en el
## momento en que el palo llega adelante, no en el clic.
func golpear() -> void:
	if _golpeando:
		return
	_golpeando = true
	_estocadas += 1
	if _palo_vista and is_instance_valid(_palo_vista):
		_palo_vista.hacer("estocada" if _estocadas % 2 == 1 else "estocada2")
	Sfx.plano(mision, "pose", -14.0)
	await get_tree().create_timer(IMPACTO_ESTOCADA).timeout
	if is_instance_valid(elcacas) and _peleando:
		elcacas.recibir_golpe()
	await get_tree().create_timer(DURA_ESTOCADA - IMPACTO_ESTOCADA).timeout
	_golpeando = false


func _mostrar_aviso(lado: int) -> void:
	var textos: Dictionary = {-1: "◄  Q", 1: "E  ►", 0: "Q ◄   ► E"}
	_mostrar(textos[lado], Color("ff4a3a"), 90)
	Sfx.plano(mision, "alerta", -12.0)


func _mostrar_ahora() -> void:
	_mostrar("¡AHORA!  (clic)", Color("7dff7a"), 54)


func _mostrar(texto: String, color: Color, tam: int = 34) -> void:
	_indicador.text = texto
	_indicador.add_theme_font_size_override("font_size", tam)
	_indicador.add_theme_color_override("font_color", color)
	_indicador.modulate.a = 1.0
	_indicador.scale = Vector2(1.25, 1.25)
	var t := create_tween()
	t.tween_property(_indicador, "scale", Vector2.ONE, 0.12)


func _al_golpe_a_polo() -> void:
	_pantallazo.color = Color(0.8, 0.0, 0.0, 0.45)
	create_tween().tween_property(_pantallazo, "color:a", 0.0, 0.5)
	_mostrar("¡Le dio!", Color("ff4a3a"))


func _al_golpear() -> void:
	_golpes += 1
	if _golpes % 3 == 1:
		_burla(["¡Persecución política!", "¡Eso fue un montaje!", "¡Me están chuzando!", "¡Lo voy a denunciar en mis redes!", "¡Esto es culpa de los gringos!"].pick_random())


func _burla(texto: String) -> void:
	_hud.reproducir_llamada([{"quien": "ELCACAS", "texto": texto, "dura": 2.6}], true, false)


func _vida_polo() -> void:
	if not _peleando:
		return
	_barra.fijar_vida_polo(_jugador.vida)
	if _jugador.vida <= 0 and not _reiniciando:
		_reiniciar()


## Si Polo cae, solo se repite el duelo.
func _reiniciar() -> void:
	_reiniciando = true
	_derrotas += 1
	Juego.control_bloqueado = true
	elcacas.parar()
	_indicador.modulate.a = 0.0
	await _hud.fundir(1.0, 0.4)
	await _hud.grito("¡ELCACAS TE DIO PLANAZO!\nOtra vez...", 0.9)
	_jugador.vida = 100
	_jugador.vida_cambio.emit()
	_barra.fijar_vida_polo(100)
	_jugador.global_position = _s + LADO_POLO
	elcacas.reiniciar()
	await _hud.fundir(0.0, 0.3)
	Juego.control_bloqueado = false
	_reiniciando = false


# ------------------------------------------------------------------ 7. el final

func _final() -> void:
	if _musica:
		var t := create_tween()
		t.tween_property(_musica, "volume_db", -24.0, 2.0)
	await _hud.fundir(1.0, 0.4)
	_hud.franjas(true, false)
	var jefe_pos: Vector3 = elcacas.global_position
	elcacas.cuerpo.reproducir("m_cry")
	_mirar(elcacas, _s + LADO_POLO)
	# Polo, con el palo en la mano, le da la vuelta mientras él ruega.
	_polo.visible = true
	_polo.global_position = _s + LADO_POLO
	_polo.reproducir("Walk")
	_polo.velocidad(0.8)
	var atras: Vector3 = jefe_pos + (jefe_pos - (_s + LADO_POLO)).normalized() * 1.15
	var camino: Array[Vector3] = [
		_s + LADO_POLO + Vector3(0.6, 0, 1.6),
		jefe_pos + Vector3(0.5, 0, 1.5),
		atras + Vector3(0, 0, 0.6),
		atras,
	]
	var vuelta := create_tween()
	var desde: Vector3 = _polo.global_position
	for punto: Vector3 in camino:
		vuelta.tween_callback(_mirar.bind(_polo, punto))
		vuelta.tween_property(_polo, "global_position", punto, desde.distance_to(punto) / 0.75)
		desde = punto
	vuelta.tween_callback(func() -> void:
		_polo.velocidad(1.0)
		_polo.reproducir("Idle_Sword")
		_mirar(_polo, jefe_pos))
	# Cámara frente a Elcacas: Polo pasa por detrás, al fondo.
	_nueva_camara(jefe_pos + (_s + LADO_POLO - jefe_pos).normalized() * 1.9 + Vector3(0, 1.35, -0.9), jefe_pos + Vector3.UP * 1.15)
	_cam.fov = 45.0
	await _hud.fundir(0.0, 0.5)
	await _hablar_sin_cortes([
		{"quien": "ELCACAS", "texto": "¡Espere, espere! ¡No me pegue más! Hablemos como gente decente...", "dura": 3.2},
		{"quien": "ELCACAS", "texto": "¿Usted sabe quién soy yo? Le consigo un contrato en el Senado. O en la Cámara de Representantes, lo que usted prefiera.", "dura": 4.2},
		{"quien": "ELCACAS", "texto": "Solo tiene que pasar la noche conmigo en la suite del hotel... ¡con todo respeto! Es una propuesta laboral.", "dura": 4.0},
		{"quien": "ELCACAS", "texto": "Nadie se va a enterar. En este país nunca nadie se entera de nada.", "dura": 3.2},
		{"quien": "ELCACAS", "texto": "¡Por favor! ¡Tengo fuero! ¡Tengo seguidores! ...Tengo miedo.", "dura": 3.2},
	])
	while vuelta.is_running():
		await get_tree().process_frame
	# Polo, detrás de él.
	var cara_polo: Vector3 = _polo.global_position + Vector3.UP * _cara("polo")
	_nueva_camara(cara_polo + (jefe_pos - _polo.global_position).normalized() * 0.9 + Vector3(0, 0.05, 0.35), cara_polo + Vector3.DOWN * 0.05)
	await _hablar([{"quien": "POLO", "texto": "Ya se terminó."}])
	await _mega_punalada(jefe_pos)
	await _carta(jefe_pos)
	# Recoge la espada (la antimamertos se queda donde está).
	elcacas.espada_en_mano.visible = false
	_mirar(_polo, jefe_pos)
	_polo.una_vez("Interact")
	Sfx.plano(mision, "desenfundar", 0.0)
	await _esperar(0.4)
	_polo.reproducir("Idle")
	# La lleva apuntando al piso, relajado (y sin taparse la cara en el primer plano).
	_polo.sostener(Elcacas.modelo_espada(), (-_polo.global_basis.z * 0.35 + Vector3.DOWN).normalized())
	var cara: Vector3 = _polo.global_position + Vector3.UP * _cara("polo")
	var frente: Vector3 = -_polo.global_basis.z
	_nueva_camara(cara + frente * 0.95 + _polo.global_basis.x * 0.25, cara + Vector3.DOWN * 0.05)
	await _hablar([{"quien": "POLO", "texto": "La espada vuelve a la lucha. ...Bueno, a la camioneta."}])
	await _hud.fundir(1.0, 0.4)


## Se la clava por detrás, en las nalgas. Primero apunta; después la estocada se
## repite en cámara lenta desde tres ángulos (una palabra del grito en cada una),
## él grita, y cae en cámara lenta con la antimamertos todavía clavada.
func _mega_punalada(jefe_pos: Vector3) -> void:
	_mirar(_polo, jefe_pos)
	var adelante: Vector3 = jefe_pos - _polo.global_position
	adelante.y = 0.0
	adelante = adelante.normalized()               # De Polo hacia Elcacas (y hacia donde mira él).
	var lado: Vector3 = adelante.cross(Vector3.UP).normalized()
	var nalgas: Vector3 = jefe_pos + Vector3.UP * 0.86 - adelante * 0.12
	if _palo_mano:
		_palo_mano.visible = false
	# Polo en estocada baja (pose hecha a mano) con una antimamertos grande en la mano,
	# horizontal, hacia las nalgas.
	_polo.pose_estocada()
	var lanza := Node3D.new()
	var palo: Node3D = PaloRosado.modelo()
	palo.scale = Vector3(1.4, 2.0, 1.4)
	lanza.add_child(palo)
	_polo.sostener(lanza, (adelante + Vector3.DOWN * 0.04).normalized())
	# ¿Dónde tiene que quedar Polo para que la punta salga por delante de Elcacas?
	# La pose no cambia: se mueve el cuerpo entero, y la vara con él.
	await get_tree().process_frame
	var punta: Vector3 = lanza.to_global(Vector3(0, 1.32, 0))
	var meta_punta: Vector3 = nalgas + adelante * 0.5
	var mover: Vector3 = meta_punta - punta
	mover.y = 0.0
	var clavado: Vector3 = _polo.global_position + mover
	var amagando: Vector3 = clavado - adelante * 0.95

	# 1. Apunta. Primer plano bajo de la punta frente a las nalgas.
	_polo.global_position = amagando
	await get_tree().process_frame
	var punta_ahora: Vector3 = lanza.to_global(Vector3(0, 1.32, 0))
	_nueva_camara(punta_ahora + lado * 1.0 - adelante * 0.35 + Vector3.UP * 0.05, punta_ahora.lerp(nalgas, 0.5))
	_cam.fov = 50.0
	create_tween().tween_property(_cam, "fov", 30.0, 2.2).set_trans(Tween.TRANS_SINE)
	Sfx.plano(mision, "desenfundar", 0.0)
	await _hud.grito("¡¡¡MEGA PUÑALADA\nDE CARNE!!!", 1.0)

	# 2. La estocada, tres veces, cada una desde otro ángulo.
	var planos: Array = [
		# [desde, mira a, palabra]
		[jefe_pos + lado * 2.6 + Vector3.UP * 0.9 - adelante * 0.6, nalgas - adelante * 0.3, "¡MEGA!"],
		[jefe_pos - lado * 2.3 - adelante * 0.5 + Vector3.UP * 0.3, nalgas - adelante * 0.35 + Vector3.DOWN * 0.1, "¡PUÑALADA!"],
		[jefe_pos + adelante * 1.7 - lado * 0.6 + Vector3.UP * 1.25, jefe_pos + Vector3.UP * 1.0, "¡DE CARNE!"],
	]
	for i: int in planos.size():
		_polo.global_position = amagando
		elcacas.cuerpo.reproducir("m_cry")
		_nueva_camara(planos[i][0] as Vector3, planos[i][1] as Vector3)
		_cam.fov = 48.0
		_destellar(Color.WHITE)
		Engine.time_scale = 0.28
		await _esperar(0.15)
		# Todo el cuerpo se lanza hacia adelante.
		var t := create_tween()
		t.tween_property(_polo, "global_position", clavado, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		await _esperar(0.12)
		# El impacto: lo levanta un poco, destello rosado y temblor.
		elcacas.cuerpo.posar("HitRecieve", 0.35)
		var brinco := create_tween()
		brinco.tween_property(elcacas, "global_position", jefe_pos + Vector3.UP * 0.18, 0.08)
		brinco.tween_property(elcacas, "global_position", jefe_pos, 0.2)
		_destellar(Color("ff3a9a"))
		_temblor = 1.3
		Sfx.plano(mision, "carne", 5.0)
		Sfx.plano(mision, "impacto", 3.0)
		_hud.grito(planos[i][2] as String, 0.25)
		create_tween().tween_property(_cam, "fov", 36.0, 0.35)
		await _esperar(0.5)
	Engine.time_scale = 1.0

	# 3. Queda clavado. Su cara.
	elcacas.cuerpo.reproducir("Idle", 0.1)
	var cara_e: Vector3 = jefe_pos + Vector3.UP * _cara("elcacas")
	_nueva_camara(cara_e + adelante * 0.95 + lado * 0.25, cara_e + Vector3.DOWN * 0.08)
	_temblor = 0.6
	await _hablar([{"quien": "ELCACAS", "texto": "¡¡AAAYYY!! ¡MI FUERO! ¡ME VIOLARON EL FUERO!"}])

	# 4. Polo la suelta: la antimamertos se queda clavada. Él cae en cámara lenta y
	# la cámara gira alrededor.
	lanza.reparent(elcacas.cuerpo.adjuntar("Hips"), true)
	_polo.global_position = clavado - adelante * 0.5
	_polo.reproducir("Idle", 0.0)
	if _musica:
		mision._apagar_musica(_musica, 3.0)
	_nueva_camara(jefe_pos + lado * 2.6 + Vector3.UP * 1.0, Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 0.7
	_cam.fov = 45.0
	Engine.time_scale = 0.35
	elcacas.cuerpo.morir()
	Sfx.plano(mision, "impacto", 0.0)
	var giro := create_tween()
	giro.tween_property(_cam, "global_position", jefe_pos + adelante * 2.4 + lado * 1.2 + Vector3.UP * 1.6, 1.1).set_trans(Tween.TRANS_SINE)
	await _esperar(1.1)
	Engine.time_scale = 1.0
	_temblor = 0.8
	Sfx.plano(mision, "explosion", -14.0)   # El golpe contra el piso.
	await _esperar(1.4)
	_seguir_a = null


## Al caer se le sale una carta sellada del bolsillo. Polo la recoge: es la que
## conecta este juego con el de otro museo (aparece en el menú si logra escapar).
func _carta(jefe_pos: Vector3) -> void:
	var adelante: Vector3 = jefe_pos - _polo.global_position
	adelante.y = 0.0
	adelante = adelante.normalized()
	var lado: Vector3 = adelante.cross(Vector3.UP).normalized()
	var piso: float = _s.y + 0.06   # Encima de la alfombra del centro.
	var en_piso: Vector3 = Vector3(jefe_pos.x, piso, jefe_pos.z) - adelante * 0.75 + lado * 0.25
	# La carta: una hoja con la imagen, cae dando vueltas.
	var carta := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.22)
	carta.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://arte/carta.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	carta.material_override = mat
	mision.add_child(carta)
	carta.global_position = jefe_pos + Vector3.UP * 1.1
	carta.rotation = Vector3(-0.6, 0.0, 0.4)
	# Cae al piso: se sigue con la cámara.
	_nueva_camara(en_piso + lado * 1.3 - adelante * 0.9 + Vector3.UP * 1.1, Vector3.ZERO)
	_seguir_a = carta
	_alto_mirada = 0.0
	_cam.fov = 45.0
	Sfx.plano(mision, "papel", -2.0)
	var t := create_tween().set_parallel()
	t.tween_property(carta, "global_position", en_piso, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(carta, "rotation", Vector3(-PI * 0.5, 2.6, 0.0), 1.2)
	await t.finished
	_seguir_a = null
	await _esperar(0.5)
	# Polo la mira de cerca.
	_nueva_camara(en_piso + Vector3.UP * 0.6 - adelante * 0.3 + lado * 0.05, en_piso)
	_cam.fov = 40.0
	if con_mostro:
		await _hablar([{"quien": "MOSTRO", "texto": "¿Y esto? ...Una carta con sello de lacre. Qué fino para un tipo como él."}])
	else:
		await _hablar([{"quien": "POLO", "texto": "¿Y esto? Se le cayó una carta... con sello de lacre y todo."}])
	# La recoge.
	_mirar(_polo, en_piso)
	_polo.una_vez("Interact")
	Sfx.plano(mision, "papel", 0.0)
	await _esperar(0.45)
	carta.queue_free()
	# La carta en grande, en pantalla.
	var foto := TextureRect.new()
	foto.texture = load("res://arte/carta.png")
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# A la izquierda, para no taparle la cara a Polo.
	foto.anchor_left = 0.03
	foto.anchor_right = 0.33
	foto.anchor_top = 0.16
	foto.anchor_bottom = 0.6
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foto.modulate.a = 0.0
	_capa.add_child(foto)
	create_tween().tween_property(foto, "modulate:a", 1.0, 0.4)
	var cara: Vector3 = _polo.global_position + Vector3.UP * _cara(_polo.tipo)
	var frente: Vector3 = -_polo.global_basis.z
	# La cara queda a la derecha del cuadro (la carta va a la izquierda).
	_nueva_camara(cara + frente * 0.95 + _polo.global_basis.x * 0.25, cara + Vector3.DOWN * 0.05 - _polo.global_basis.x * 0.2)
	if con_mostro:
		await _hablar([
			{"quien": "MOSTRO", "texto": "¡Qué asco! Esto huele a pura bareta."},
			{"quien": "MOSTRO", "texto": "...Igual me la llevo."},
		])
	else:
		await _hablar([
			{"quien": "POLO", "texto": "\"Fui testigo involuntario de la infamia...\" ¿Este man lo vio todo y lo escribió?"},
			{"quien": "POLO", "texto": "Dice que la espada debería ir a parar al Museo del Oro. Esto se lo llevo a Mostro."},
		])
	var fuera := create_tween()
	fuera.tween_property(foto, "modulate:a", 0.0, 0.4)
	fuera.tween_callback(foto.queue_free)
	Juego.tomar_carta()


# ------------------------------------------------------------------ con Mostro

const MONOLOGO: Array[String] = [
	"Yo soy el único que puede salvar esta patria... de todos los que no votaron por mí.",
	"El pueblo me ama. Y el que no me ama no es pueblo: es oligarquía.",
	"Cuando yo hablo, la historia toma notas. ¡Bolívar me escribía cartas!",
	"Mi espada, mi pueblo, mi constituyente, mi reelección... ¿ya dije mi?",
	"Si pierdo, fue fraude. Si gano, fue el pueblo. Así funciona la democracia.",
	"Tengo seis millones de seguidores. Bueno, de cuentas. Pero cuentan.",
	"Le voy a hacer un trino tan largo que lo van a tener que leer en tres partes.",
]


## La versión con Mostro: llega Elcacas como siempre, se cruzan dos egos, toma la
## espada, suelta su monólogo, y Mostro le responde con "el diálogo de paz".
func _con_mostro() -> void:
	var aura: AudioStreamPlayer = mision.get("_musica_mostro")
	if aura and is_instance_valid(aura):
		_musica_aura = aura.volume_db
		create_tween().tween_property(aura, "volume_db", -40.0, 1.0)
	if mision.polo_seguidor and is_instance_valid(mision.polo_seguidor):
		mision.polo_seguidor.visible = false
	await _vidrios_mostro()
	await _caminata()
	await _revelacion()
	await _hablar_caras([
		{"quien": "ELCACAS", "texto": "Pero miren nada más quién llegó... ¡El ilegítimo! ¡El mata gatos! ¡El dueño del frente más grande de Colombia!"},
		{"quien": "MOSTRO", "texto": "Y usted es el que confundió la Casa de Nariño con su casa."},
		{"quien": "ELCACAS", "texto": "¿Usted cree que se va a llevar MI espada para entregársela a los Estados Unidos y a los genocidas de Israel? ¡Sobre mi cadáver!"},
		{"quien": "MOSTRO", "texto": "Eso se puede arreglar."},
		{"quien": "ELCACAS", "texto": "¡Yo sigo siendo el presidente de la vida y la democracia! Y por eso mismo no voy a dejar que elijan a nadie más que a mí."},
		{"quien": "MOSTRO", "texto": "Tranquilo. Le voy a poner uniforme naranja..."},
		{"quien": "MOSTRO", "texto": "...aunque para donde lo voy a mandar, no lo va a necesitar."},
		{"quien": "ELCACAS", "texto": "¡Amenaza! ¡Persecución! ¡Golpe blando! ¡Que alguien grabe esto para mis redes!"},
	])
	await _tomar_espada()
	await _monologo_y_tiro()
	await _carta(elcacas.global_position)
	# De vuelta al juego: AURA vuelve a sonar.
	if aura and is_instance_valid(aura):
		create_tween().tween_property(aura, "volume_db", _musica_aura, 1.5)
	if _musica:
		mision._apagar_musica(_musica, 1.0)
	if mision.polo_seguidor and is_instance_valid(mision.polo_seguidor):
		mision.polo_seguidor.visible = true
		mision.polo_seguidor.global_position = _s + LADO_POLO + Vector3(-1.2, 0, 1.2)
	await _hud.fundir(1.0, 0.4)


## Diálogo cara a cara: antes de cada línea la cámara corta a la cara del que habla,
## un poco de lado, desde donde está el otro.
func _hablar_caras(lineas: Array[Dictionary]) -> void:
	_seguir_a = null
	for linea: Dictionary in lineas:
		var habla: Cuerpo = elcacas.cuerpo if linea["quien"] == "ELCACAS" else _polo
		var otro: Node3D = _polo if habla == elcacas.cuerpo else elcacas
		var tipo: String = "elcacas" if habla == elcacas.cuerpo else _polo.tipo
		var cara: Vector3 = habla.global_position + Vector3.UP * _cara(tipo)
		var hacia: Vector3 = otro.global_position - habla.global_position
		hacia.y = 0.0
		hacia = hacia.normalized()
		var lado: Vector3 = hacia.cross(Vector3.UP).normalized()
		var dist: float = 1.35 if tipo == "mostro" else 1.0   # Mostro es cabezón.
		_nueva_camara(cara + hacia * dist + lado * 0.3 + Vector3.UP * 0.03, cara + Vector3.DOWN * (0.05 if tipo == "mostro" else 0.12))
		_cam.fov = 42.0
		await _hud.reproducir_llamada([linea], automatica, false)


## Se rompe un vidrio a lo lejos; Mostro ni se inmuta: voltea despacio.
func _vidrios_mostro() -> void:
	var cara: Vector3 = _polo.global_position + Vector3.UP * _cara(_polo.tipo)
	_nueva_camara(cara + Vector3(-1.0, 0.02, 0.3), cara + Vector3.DOWN * 0.1)
	_polo.reproducir("Idle")
	Sfx.plano(mision, "cristal", 4.0)
	await _esperar(0.25)
	Sfx.plano(mision, "cristal", 0.0)
	_temblor = 0.5
	_oscurecer(0.03, 1.2)
	await _esperar(1.0)
	await _hablar([{"quien": "MOSTRO", "texto": "Si es otro guardia, que pida cita."}])
	var t := create_tween()
	t.tween_property(_polo, "rotation:y", _angulo_hacia(_polo, _s + Vector3(10, 0, 0)), 0.9).set_trans(Tween.TRANS_SINE)
	await _esperar(0.9)


## Elcacas en guardia habla sin parar. En primera persona, sin armas: el jugador
## saca la escopeta con V ("el diálogo de paz") y dispara con clic.
func _monologo_y_tiro() -> void:
	elcacas.cuerpo.reproducir("Idle_Sword")
	# Plano heroico de Elcacas y arranca la música de jefe.
	_nueva_camara(elcacas.global_position + Vector3(-1.6, 0.35, 1.2), Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 1.3
	_musica = Sfx.bucle(mision, "musica/jefe_final", -5.0)
	_temblor = 0.6
	Sfx.plano(mision, "pose", -2.0)
	await _hud.grito("¡EN GUARDIA, ILEGÍTIMO!", 1.3)
	# Primera persona: los ojos de Mostro, sin manos ni armas.
	await _hud.fundir(1.0, 0.3)
	_polo.visible = false
	_borrar_camara()
	_jugador.global_position = _s + LADO_POLO
	_jugador.mirar_hacia(elcacas.global_position + Vector3.UP * 1.2)
	_jugador.activar_camara()
	_jugador.mostrar_arma(false)
	_hud.franjas(false, false)
	await _hud.fundir(0.0, 0.3)
	# El monólogo, en bucle mientras el jugador se decide.
	_hablando = true
	var hilo := func() -> void:
		var i: int = 0
		while _hablando:
			await _hud.reproducir_llamada([{"quien": "ELCACAS", "texto": MONOLOGO[i % MONOLOGO.size()], "dura": 3.4}], true, false)
			i += 1
	hilo.call()
	_mostrar("[V]  Sacar «el diálogo de paz»", Color("ffd34a"), 40)
	await _esperar_tecla("sacar_arma", 3.5)
	# Saca la escopeta.
	var cam: Camera3D = _jugador.get_viewport().get_camera_3d()
	_escopeta = VistaArma.crear("escopeta")
	cam.add_child(_escopeta)
	Sfx.plano(mision, "recarga", 2.0)
	_indicador.modulate.a = 0.0
	_hablando = false
	await _hud.reproducir_llamada([
		{"quien": "MOSTRO", "texto": "Como a usted le encanta el diálogo...", "dura": 2.2},
		{"quien": "ELCACAS", "texto": "...¿Y eso qué es?", "dura": 1.6},
		{"quien": "MOSTRO", "texto": "El diálogo de paz.", "dura": 1.6},
	], automatica or true, false)
	_mostrar("[Clic]  Dialogar", Color("ff5a3a"), 46)
	await _esperar_tecla("disparar", 1.5)
	_indicador.modulate.a = 0.0
	await _tiro()


## Espera a que se presione una acción (en las pruebas automáticas, unos segundos).
func _esperar_tecla(accion: String, en_pruebas: float) -> void:
	var desde: int = Time.get_ticks_msec()
	while true:
		await get_tree().process_frame
		_jugador.mirar_hacia(elcacas.global_position + Vector3.UP * 1.2)
		if Input.is_action_just_pressed(accion):
			return
		if automatica and Time.get_ticks_msec() - desde > en_pruebas * 1000.0:
			return


## El disparo: estruendo en primera persona, y la escena del vuelo de Elcacas desde
## tres ángulos en cámara lenta, hasta que cae al fondo del pasillo.
func _tiro() -> void:
	var desde: Vector3 = _jugador.global_position
	var jefe_pos: Vector3 = elcacas.global_position
	var atras: Vector3 = jefe_pos - desde
	atras.y = 0.0
	atras = atras.normalized()
	var lado: Vector3 = atras.cross(Vector3.UP).normalized()
	var cae: Vector3 = jefe_pos + atras * 11.0
	_escopeta.hacer("disparo")
	Sfx.plano(mision, "disparo", 8.0)
	Sfx.plano(mision, "explosion", -2.0)
	_destellar(Color("fff1c8"))
	_temblor = 1.4
	await _esperar(0.12)
	# Tiempo de bala.
	Engine.time_scale = 0.22
	_hud.franjas(true, false)
	_sangre(jefe_pos + Vector3.UP * 1.2, atras)
	# Sale despedido hacia atrás: doblado por el golpe, la espada se le cae.
	elcacas.parar()
	elcacas.cuerpo.posar("HitRecieve", 0.45)
	elcacas.espada_en_mano.visible = false
	var vuelo := create_tween().set_parallel()
	vuelo.tween_method(func(k: float) -> void:
		elcacas.global_position = jefe_pos.lerp(cae, k) + Vector3.UP * sin(k * PI) * 1.6, 0.0, 1.0, 1.2)
	vuelo.tween_property(elcacas, "rotation:x", 0.5, 1.2)   # Se va de espaldas.
	# Toma 1: de lado, siguiéndolo.
	_nueva_camara(jefe_pos + lado * 3.2 + Vector3.UP * 1.3 - atras * 0.5, Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 1.0
	_cam.fov = 50.0
	await get_tree().create_timer(0.3, true, false, true).timeout
	_hud.grito("¡DIÁLOGO DE PAZ!", 0.5)
	await get_tree().create_timer(0.6, true, false, true).timeout
	# Toma 2: desde atrás de Mostro, por encima del hombro.
	_polo.visible = true
	_polo.global_position = desde
	_mirar(_polo, jefe_pos)
	_polo.reproducir("Idle_Gun_Pointing", 0.0)
	_nueva_camara(desde - atras * 1.4 + lado * 0.6 + Vector3.UP * 1.7, Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 1.0
	await get_tree().create_timer(0.7, true, false, true).timeout
	# Toma 3: a ras del piso donde va a caer.
	_nueva_camara(cae + lado * 1.6 + atras * 1.2 + Vector3.UP * 0.3, Vector3.ZERO)
	_seguir_a = elcacas
	_alto_mirada = 0.5
	_cam.fov = 55.0
	await vuelo.finished
	Engine.time_scale = 1.0
	elcacas.global_position = cae
	elcacas.rotation.x = 0.0
	elcacas.cuerpo.morir()   # Cae al piso.
	_sangre(cae + Vector3.UP * 0.3, Vector3.UP)
	Sfx.plano(mision, "impacto", 4.0)
	Sfx.plano(mision, "carne", 4.0)
	_temblor = 1.0
	await _esperar(2.2)
	_seguir_a = null
	if _escopeta and is_instance_valid(_escopeta):
		_escopeta.queue_free()
	# Mostro camina hasta él para la carta.
	_polo.global_position = cae - atras * 1.8 + lado * 0.3
	_mirar(_polo, cae)
	_polo.reproducir("Idle")


## Una explosión de sangre (partículas rojas que salen en `hacia`).
func _sangre(pos: Vector3, hacia: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 90
	p.lifetime = 1.1
	p.direction = hacia
	p.spread = 55.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var gota := SphereMesh.new()
	gota.radius = 0.035
	gota.height = 0.07
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = Color("8a0b0b")
	rojo.roughness = 0.3
	gota.material = rojo
	p.mesh = gota
	mision.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)
	_pantallazo.color = Color(0.6, 0.0, 0.0, 0.35)
	create_tween().tween_property(_pantallazo, "color:a", 0.0, 0.6)


# ------------------------------------------------------------------ ayudas

func _hablar(lineas: Array[Dictionary]) -> void:
	for linea: Dictionary in lineas:
		await _hud.reproducir_llamada([linea], automatica, false)


## Diálogo sin cambiar de cámara (mientras Polo camina por detrás).
func _hablar_sin_cortes(lineas: Array[Dictionary]) -> void:
	await _hud.reproducir_llamada(lineas, automatica, false)


func _esperar(segundos: float) -> bool:
	await get_tree().create_timer(segundos).timeout
	return false


func _cara(tipo: String) -> float:
	return Cuerpo.TIPOS[tipo].get("cara", 1.6)


## Los cuerpos miran hacia -Z.
func _angulo_hacia(nodo: Node3D, punto: Vector3) -> float:
	var d: Vector3 = punto - nodo.global_position
	return atan2(-d.x, -d.z)


func _mirar(nodo: Node3D, punto: Vector3) -> void:
	nodo.rotation.y = _angulo_hacia(nodo, punto)


func _nueva_camara(desde: Vector3, hacia: Vector3) -> void:
	_borrar_camara()
	_seguir_a = null
	_arrastre = Vector3.INF
	_cam = Camera3D.new()
	_cam.fov = 50.0
	mision.add_child(_cam)
	if desde != Vector3.ZERO:
		_cam.global_position = desde
		if hacia != Vector3.ZERO and not desde.is_equal_approx(hacia):
			_cam.look_at(hacia)
	_cam.make_current()
	var relleno := OmniLight3D.new()
	relleno.light_color = Color("c9d6ff")
	relleno.light_energy = 0.6
	relleno.omni_range = 3.5
	_cam.add_child(relleno)


func _borrar_camara() -> void:
	if _cam and is_instance_valid(_cam):
		_cam.queue_free()
	_cam = null


## Apaga (o devuelve) las luces cerca de la espada. `nivel` 0 = negro, 1 = normal.
func _oscurecer(nivel: float, tiempo: float) -> void:
	if _apagadas.is_empty():
		for n: Node in get_tree().get_nodes_in_group("luces_sala"):
			var l := n as Light3D
			if l and absf(l.global_position.y - _s.y) < 4.0 and l.global_position.distance_to(_s) < 30.0:
				_apagadas[l] = l.light_energy
	for l: Light3D in _apagadas:
		if is_instance_valid(l):
			create_tween().tween_property(l, "light_energy", (_apagadas[l] as float) * nivel, tiempo)
	if _entorno:
		create_tween().tween_property(_entorno, "ambient_light_energy", _ambiente_original * maxf(nivel, 0.08), tiempo)


func _armar_capas() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 7
	mision.add_child(_capa)
	_pantallazo = ColorRect.new()
	_pantallazo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pantallazo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pantallazo.color = Color(0, 0, 0, 0)
	_capa.add_child(_pantallazo)
	_destello = ColorRect.new()
	_destello.set_anchors_preset(Control.PRESET_FULL_RECT)
	_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_destello.color = Color(1, 1, 1, 0)
	_capa.add_child(_destello)
	_indicador = Label.new()
	_indicador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_indicador.add_theme_color_override("font_outline_color", Color.BLACK)
	_indicador.add_theme_constant_override("outline_size", 14)
	_indicador.anchor_left = 0.0
	_indicador.anchor_right = 1.0
	_indicador.anchor_top = 0.6
	_indicador.anchor_bottom = 0.6
	_indicador.offset_bottom = 110
	_indicador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_indicador.modulate.a = 0.0
	_capa.add_child(_indicador)
	_indicador.pivot_offset = Vector2(get_viewport().get_visible_rect().size.x * 0.5, 50)


func _destellar(color: Color) -> void:
	_destello.color = Color(color, 0.9)
	create_tween().tween_property(_destello, "color:a", 0.0, 0.5)


## Su nombre en grande, como en las presentaciones de personaje.
func _titulo() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(raiz)
	var franja := ColorRect.new()
	franja.color = Color(0.07, 0.1, 0.28, 0.88)
	franja.anchor_top = 0.62
	franja.anchor_bottom = 0.62
	franja.position = Vector2(-80, franja.position.y)
	franja.size = Vector2(1050, 150)
	franja.rotation = -0.06
	raiz.add_child(franja)
	var nombre := Label.new()
	nombre.text = "ELCACAS"
	nombre.add_theme_font_size_override("font_size", 120)
	nombre.add_theme_color_override("font_color", Color("ffd34a"))
	nombre.add_theme_color_override("font_outline_color", Color.BLACK)
	nombre.add_theme_constant_override("outline_size", 16)
	nombre.anchor_top = 0.605
	nombre.anchor_bottom = 0.605
	nombre.position.x = 60
	nombre.rotation = -0.06
	raiz.add_child(nombre)
	var lema := Label.new()
	lema.text = "El devorador de travestis"
	lema.add_theme_font_size_override("font_size", 30)
	lema.add_theme_color_override("font_color", Color("e9e2d0"))
	lema.add_theme_color_override("font_outline_color", Color.BLACK)
	lema.add_theme_constant_override("outline_size", 8)
	lema.anchor_top = 0.81
	lema.anchor_bottom = 0.81
	lema.position.x = 90
	lema.rotation = -0.06
	lema.modulate.a = 0.0
	raiz.add_child(lema)
	raiz.position.x = -1500
	var t := create_tween()
	t.tween_property(raiz, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(lema, "modulate:a", 1.0, 0.3)
	t.tween_interval(3.0)
	t.tween_property(raiz, "modulate:a", 0.0, 0.5)
	t.tween_callback(raiz.queue_free)


## El palo rosado en la mano de un cuerpo (para las escenas de cine).
func _palo_en(c: Cuerpo) -> void:
	var palo: Node3D = PaloRosado.modelo()
	c.sostener(palo, c.adelante_arriba())
	_palo_mano = palo


func _limpiar() -> void:
	Engine.time_scale = 1.0
	_borrar_camara()
	for l: Node in _luces:
		if is_instance_valid(l):
			l.queue_free()
	_oscurecer(1.0, 0.1)
	if _polo and is_instance_valid(_polo):
		_polo.queue_free()
	if _barra and is_instance_valid(_barra):
		_barra.queue_free()
	if _capa and is_instance_valid(_capa):
		_capa.queue_free()
	_hud.franjas(false)
	_jugador.activar_camara()
	# Al final del duelo el mouse quedó oculto: se vuelve a capturar para mover la cámara.
	Juego.modo_raton(Input.MOUSE_MODE_CAPTURED)


## La antimamertos: el palo rosado de Polo.
class PaloRosado:
	static func modelo() -> Node3D:
		var raiz := Node3D.new()
		var rosa := StandardMaterial3D.new()
		rosa.albedo_color = Color("ff5fb4")
		rosa.roughness = 0.35
		rosa.emission_enabled = true
		rosa.emission = Color("ff3fa0")
		rosa.emission_energy_multiplier = 0.25
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.02
		c.bottom_radius = 0.026
		c.height = 0.72
		m.mesh = c
		m.position.y = 0.3
		m.material_override = rosa
		raiz.add_child(m)
		var punta := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = 0.024
		e.height = 0.048
		punta.mesh = e
		punta.position.y = 0.66
		punta.material_override = rosa
		raiz.add_child(punta)
		return raiz

	## En primera persona: abajo a la derecha, apuntando hacia adelante.
	static func vista() -> Node3D:
		var raiz := Node3D.new()
		var palo: Node3D = modelo()
		raiz.add_child(palo)
		raiz.position = Vector3(0.28, -0.34, -0.5)
		raiz.rotation_degrees = Vector3(-62, 8, 0)
		raiz.set_meta("reposo", raiz.transform)
		return raiz

	## Estocada: se va hacia adelante y vuelve.
	static func estocada(palo: Node3D) -> void:
		var reposo: Transform3D = palo.get_meta("reposo")
		var adelante: Transform3D = reposo.translated_local(Vector3(0, 0.25, 0)).rotated_local(Vector3.RIGHT, -0.25)
		var t := palo.create_tween()
		t.tween_property(palo, "transform", adelante, 0.07)
		t.tween_property(palo, "transform", reposo, 0.2)
