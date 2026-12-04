class_name Jugador
extends CharacterBody3D
## Primera persona. El mismo nodo sirve a los dos personajes:
## Polo solo roba y se esconde; Mostro entra disparando cuando suena la alarma.

signal disparo_realizado
signal vida_cambio
signal impacto_enemigo(mortal: bool)
signal herido

enum Personaje { POLO, MOSTRO }

const VEL_CAMINAR: float = 3.4
const VEL_CORRER: float = 5.8
const VEL_AGACHADO: float = 1.8
const SALTO: float = 4.2
const ALTURA_PIE: float = 1.75
const ALTURA_AGACHADO: float = 1.0
const ASOMAR_DIST: float = 0.55
const ASOMAR_GIRO: float = 0.2
const ALCANCE_USO: float = 2.4
const BALAS: int = 12
const VEL_RECARGA: float = 1.3   ## La animación de recarga, un poco más rápida.
const DANO_DISPARO: int = 1
const SENSIBILIDAD: float = 0.0025

var personaje: Personaje = Personaje.POLO
var polo_rescatado: bool = false
## En el duelo con Elcacas: no camina ni salta ni usa cosas; solo se asoma con Q/E.
var en_duelo: bool = false
var cargar_peso: bool = true   ## Las obras del bolso lo hacen más lento (en la pelea final, no).
var agachado: bool = false
## Afuera de la muralla Polo es un peatón más: ni lo ven ni lo oyen. La misión lo actualiza.
var dentro: bool = true
## Ningún foco lo alumbra: los guardias lo ven a menos distancia. La misión lo actualiza.
var en_sombra: bool = false
var corriendo: bool = false
var vida: int = 100
var balas: int = BALAS
## Qué arma lleva Mostro: "pistola" o, después de Elcacas, "escopeta".
var arma: String = "pistola"
## Por arma: [balas, daño de cada impacto, enfriamiento entre tiros, volumen del
## disparo, perdigones por tiro, abertura del cono en grados].
## La escopeta pega como la pistola pero suelta 8 perdigones abiertos: de cerca
## varios dan en el blanco; de lejos se reparten. Es más lenta y lleva 4 cartuchos.
const ARMAS: Dictionary = {
	"pistola": [12, 1, 0.22, -3.0, 1, 0.0],
	"escopeta": [4, 1, 0.9, 4.0, 8, 6.5],
}

var objetivo_uso: Interactuable = null
var progreso_uso: float = 0.0
var texto_uso: String = ""

var _capsula: CapsuleShape3D
var _colision: CollisionShape3D
var _pivote: Node3D
var _camara: Camera3D
var _arma: VistaArma
var _manos: VistaArma          ## Las manos de Polo en primera persona.
var con_manos: bool = true     ## En la carretera no: allá Polo lleva el lanzagranadas con sus brazos.
var _destello: OmniLight3D
var _modelo: Cuerpo
var _pasos: float = 0.0
var _alto_actual: float = ALTURA_PIE
var _asomar: float = 0.0
var _enfriar_disparo: float = 0.0
var _recargando: float = 0.0
var _ruido_pasos: float = 0.0
var _balanceo: float = 0.0


func _ready() -> void:
	add_to_group("jugador")
	collision_layer = Juego.CAPA_JUGADOR
	collision_mask = Juego.CAPA_MUNDO | Juego.CAPA_ENEMIGO
	floor_snap_length = 0.2

	_capsula = CapsuleShape3D.new()
	_capsula.radius = 0.32
	_capsula.height = ALTURA_PIE
	_colision = CollisionShape3D.new()
	_colision.shape = _capsula
	_colision.position.y = ALTURA_PIE * 0.5
	add_child(_colision)

	_pivote = Node3D.new()
	_pivote.position.y = ALTURA_PIE - 0.15
	add_child(_pivote)
	_camara = Camera3D.new()
	_camara.fov = 75.0
	_camara.current = true
	_pivote.add_child(_camara)
	_armar_pistola()
	_arma.visible = false
	if con_manos:
		_manos = VistaArma.crear(Juego.estilo_manos())
		_camara.add_child(_manos)
	_modelo = Cuerpo.crear("polo")
	_modelo.visible = false
	add_child(_modelo)


## La pistola de Mostro con sus brazos, en primera persona (vista_arma.gd).
func _armar_pistola() -> void:
	_camara.near = 0.02   # Para que los brazos, tan cerca de la cámara, no se corten.
	_arma = VistaArma.crear("pistola")
	_arma.velocidad = VEL_RECARGA
	_camara.add_child(_arma)
	_destello = OmniLight3D.new()
	_destello.light_color = Color("ffcf7a")
	_destello.light_energy = 0.0
	_destello.omni_range = 6.0
	_camara.add_child(_destello)
	_destello.position = Vector3(0.1, -0.1, -0.7)


func cambiar_a_mostro(pos: Vector3, mirar_a: Vector3) -> void:
	personaje = Personaje.MOSTRO
	global_position = pos
	velocity = Vector3.ZERO
	_arma.visible = true
	_arma.hacer("sacar")
	if _manos:
		_manos.queue_free()   # Mostro lleva sus propios brazos, con la pistola.
		_manos = null
	agachado = false
	corriendo = false
	vida = 100
	balas = ARMAS[arma][0]
	vida_cambio.emit()
	_modelo.queue_free()
	_modelo = Cuerpo.crear(Juego.tipo_mostro())
	_modelo.visible = false
	add_child(_modelo)
	look_at(Vector3(mirar_a.x, global_position.y, mirar_a.z), Vector3.UP)
	_pivote.rotation.x = 0.0
	_cancelar_uso()


## Cambia el arma de Mostro (los brazos y la pistola por los de la escopeta).
func cambiar_arma(nueva: String) -> void:
	arma = nueva
	if _arma:
		_arma.queue_free()
	_arma = VistaArma.crear(nueva)
	_arma.velocidad = VEL_RECARGA
	_camara.add_child(_arma)
	balas = ARMAS[nueva][0]
	vida_cambio.emit()


## Esconde (o muestra) el arma de primera persona (en las escenas de cine).
func mostrar_arma(si: bool) -> void:
	if _arma:
		_arma.visible = si


func recibir_dano(cantidad: int) -> void:
	vida = maxi(vida - cantidad, 0)
	vida_cambio.emit()
	herido.emit()
	Sfx.plano(self, "carne", -2.0)


## En las escenas de cine se ve el cuerpo; jugando, se oculta para no tapar la cámara.
func mostrar_modelo(visible_ahora: bool, animacion: String = "Idle") -> void:
	_modelo.visible = visible_ahora
	# Si se ve el cuerpo, las manos de primera persona sobran (quedarían flotando).
	mostrar_manos(not visible_ahora)
	_modelo.reproducir(animacion)
	if personaje == Personaje.MOSTRO:
		_arma.visible = not visible_ahora


func activar_camara() -> void:
	_camara.make_current()


func mirar_hacia(punto: Vector3) -> void:
	look_at(Vector3(punto.x, global_position.y, punto.z), Vector3.UP)
	_pivote.rotation.x = 0.0


func punto_cabeza() -> Vector3:
	return _pivote.global_position


func punto_pecho() -> Vector3:
	return global_position + Vector3.UP * (_alto_actual * 0.55)


func recargando() -> bool:
	return _recargando > 0.0


func _unhandled_input(event: InputEvent) -> void:
	if Juego.control_bloqueado or en_duelo or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("estilo_manos") and _manos and objetivo_uso == null:
		cambiar_manos()
	if event.is_action_pressed("truco") and _manos and _manos.visible:
		_manos.truco()
	if event is InputEventMouseMotion:
		var movimiento := event as InputEventMouseMotion
		var giro: float = SENSIBILIDAD * Juego.sensibilidad   # Ajuste del menú / pausa.
		rotate_y(-movimiento.relative.x * giro)
		_pivote.rotation.x = clampf(_pivote.rotation.x - movimiento.relative.y * giro, -1.45, 1.45)


func _physics_process(delta: float) -> void:
	var bloqueado: bool = Juego.control_bloqueado
	_mover(delta, bloqueado or en_duelo)
	_agacharse(delta, bloqueado or en_duelo)
	_asomarse(delta, bloqueado)
	_interactuar(delta, bloqueado or en_duelo)
	if personaje == Personaje.MOSTRO and not bloqueado:
		_arma_logica(delta)
	_destello.light_energy = move_toward(_destello.light_energy, 0.0, delta * 40.0)


func _mover(delta: float, bloqueado: bool) -> void:
	var entrada := Vector2.ZERO if bloqueado else Input.get_vector("izquierda", "derecha", "adelante", "atras")
	# Mantener F para robar deja al ladrón quieto: no se puede descolgar corriendo.
	if objetivo_uso != null and progreso_uso > 0.0:
		entrada = Vector2.ZERO
	corriendo = not bloqueado and Input.is_action_pressed("correr") and entrada.length() > 0.1 and not agachado
	var vel: float = VEL_AGACHADO if agachado else (VEL_CORRER if corriendo else VEL_CAMINAR)
	if personaje == Personaje.POLO and cargar_peso:
		vel *= 1.0 - 0.06 * Juego.robadas.size()   # Cada obra pesa en el bolso.
	var dir: Vector3 = global_basis * Vector3(entrada.x, 0.0, entrada.y)
	velocity.x = dir.x * vel
	velocity.z = dir.z * vel
	if is_on_floor():
		if not bloqueado and Input.is_action_just_pressed("saltar") and not agachado:
			velocity.y = SALTO
			_hacer_ruido(6.0)
	else:
		velocity += get_gravity() * delta
	move_and_slide()

	# Correr se oye. Caminar no; agachado, menos.
	if corriendo and is_on_floor():
		_ruido_pasos -= delta
		if _ruido_pasos <= 0.0:
			_ruido_pasos = 0.4
			_hacer_ruido(9.0)
	if is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.5:
		_pasos -= delta
		if _pasos <= 0.0:
			_pasos = 0.32 if corriendo else (0.7 if agachado else 0.48)
			Sfx.plano(self, "paso", -11.0 if corriendo else (-26.0 if agachado else -18.0))
	# Balanceo leve de cámara al andar.
	var horizontal: float = Vector2(velocity.x, velocity.z).length()
	_balanceo += delta * horizontal * 2.4
	_camara.position.y = sin(_balanceo) * 0.018 * clampf(horizontal, 0.0, 1.0)


func _hacer_ruido(radio: float) -> void:
	if dentro or personaje != Personaje.POLO:
		Juego.ruido.emit(global_position, radio)


func _agacharse(delta: float, bloqueado: bool) -> void:
	var quiere: bool = not bloqueado and Input.is_action_pressed("agacharse")
	if not quiere and agachado:
		# No se puede poner de pie debajo de algo.
		quiere = test_move(global_transform, Vector3.UP * (ALTURA_PIE - ALTURA_AGACHADO))
	agachado = quiere
	var objetivo: float = ALTURA_AGACHADO if agachado else ALTURA_PIE
	_alto_actual = move_toward(_alto_actual, objetivo, delta * 5.0)
	_capsula.height = maxf(_alto_actual, _capsula.radius * 2.0)
	_colision.position.y = _capsula.height * 0.5
	_pivote.position.y = _alto_actual - 0.15


func _asomarse(delta: float, bloqueado: bool) -> void:
	var lado: float = 0.0
	if not bloqueado:
		lado = Input.get_axis("asomar_izq", "asomar_der")
	var meta: float = lado * ASOMAR_DIST
	if not is_zero_approx(lado):
		meta = lado * _distancia_libre(lado)
	_asomar = move_toward(_asomar, meta, delta * 3.2)
	_pivote.position.x = _asomar
	_pivote.rotation.z = -_asomar / ASOMAR_DIST * ASOMAR_GIRO


## Cuánto está asomado: -1 todo a la izquierda (Q), 1 todo a la derecha (E).
func asomado() -> float:
	return _asomar / ASOMAR_DIST


## La cabeza no atraviesa muros al asomarse: se detiene antes.
func _distancia_libre(lado: float) -> float:
	var origen: Vector3 = global_position + Vector3.UP * _pivote.position.y
	var destino: Vector3 = origen + global_basis.x * lado * (ASOMAR_DIST + 0.2)
	var q := PhysicsRayQueryParameters3D.create(origen, destino, Juego.CAPA_MUNDO)
	var r: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return ASOMAR_DIST
	var libre: float = origen.distance_to(r["position"] as Vector3) - 0.2
	return clampf(libre, 0.0, ASOMAR_DIST)


func _interactuar(delta: float, bloqueado: bool) -> void:
	var visto: Interactuable = null if bloqueado else _buscar_interactuable()
	if visto != objetivo_uso:
		_cancelar_uso()
		objetivo_uso = visto
	texto_uso = "" if objetivo_uso == null else objetivo_uso.prompt(self)
	if objetivo_uso == null or not objetivo_uso.disponible(self):
		progreso_uso = 0.0
		return
	if Input.is_action_pressed("interactuar"):
		_manos_trabajando(objetivo_uso, progreso_uso == 0.0)
		progreso_uso += delta / maxf(objetivo_uso.duracion, 0.05)
		if progreso_uso >= 1.0:
			var usado: Interactuable = objetivo_uso
			_cancelar_uso()
			usado.completar(self)
	else:
		progreso_uso = 0.0


## Las manos de Polo mientras se mantiene F: con una vitrina, primero un golpe al
## vidrio; después, agarra con una mano y con la otra hasta que termina.
func _manos_trabajando(objeto: Interactuable, empezando: bool) -> void:
	if _manos == null or not _manos.visible:
		return
	if empezando and objeto is Obra and objeto.get("_con_vitrina"):
		_manos.hacer("romper")
		return
	if _manos.libre():
		_agarres += 1
		_manos.hacer("agarrar" if _agarres % 2 == 1 else "agarrar2")


var _agarres: int = 0


## Tecla G: las manos de siempre o el cuchillo mariposa (se recuerda mientras el juego siga abierto).
## Con cuchillo, al sacarlo lo inspecciona de una vez.
func cambiar_manos() -> void:
	var nuevo: String = Juego.siguiente_estilo_manos()
	var se_veian: bool = _manos.visible
	_manos.queue_free()
	_manos = VistaArma.crear(nuevo)
	_manos.visible = se_veian
	_camara.add_child(_manos)
	if _manos.tiene("inspeccionar"):
		_manos.termino.connect(func(hecha: String) -> void:
			if hecha == "sacar" and _manos:
				_manos.inspeccionar(), CONNECT_ONE_SHOT)
	Juego.aviso.emit("Manos: %s (G para cambiar)" % Juego.ESTILOS_MANOS[nuevo])


## Esconde o muestra las manos (en el duelo con Elcacas van otras, con el palo).
func mostrar_manos(si: bool) -> void:
	if _manos:
		_manos.visible = si


func _cancelar_uso() -> void:
	objetivo_uso = null
	progreso_uso = 0.0
	texto_uso = ""


func _buscar_interactuable() -> Interactuable:
	var desde: Vector3 = _camara.global_position
	var hasta: Vector3 = desde - _camara.global_basis.z * ALCANCE_USO
	var q := PhysicsRayQueryParameters3D.create(desde, hasta, Juego.CAPA_MUNDO | Juego.CAPA_INTERACTUABLE)
	var r: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return null
	return r["collider"] as Interactuable


func _arma_logica(delta: float) -> void:
	_enfriar_disparo = maxf(_enfriar_disparo - delta, 0.0)
	if _recargando > 0.0:
		_recargando -= delta
		if _recargando <= 0.0:
			balas = ARMAS[arma][0]
			disparo_realizado.emit()
		return
	if Input.is_action_just_pressed("recargar") and balas < ARMAS[arma][0]:
		_iniciar_recarga()
		return
	if Input.is_action_just_pressed("disparar") and _enfriar_disparo <= 0.0:
		if balas <= 0:
			_iniciar_recarga()
			return
		disparar()


func _iniciar_recarga() -> void:
	# Dura lo que dura la animación (sacar el cargador, meter otro, jalar la corredera).
	var tramo: Array = VistaArma.TIPOS[arma]["tramos"]["recarga"]
	_recargando = ((tramo[1] as float) - (tramo[0] as float)) / VistaArma.CPS / VEL_RECARGA
	_arma.hacer("recarga")
	Sfx.plano(self, "recarga", -2.0)
	disparo_realizado.emit()


func disparar() -> void:
	balas -= 1
	_enfriar_disparo = ARMAS[arma][2] as float
	_destello.light_energy = 3.0
	_pivote.rotation.x = minf(_pivote.rotation.x + 0.012, 1.45)
	_hacer_ruido(30.0)
	disparo_realizado.emit()
	Sfx.plano(self, "disparo", ARMAS[arma][3] as float)
	if arma == "escopeta":
		Sfx.plano(self, "explosion", -16.0)   # El retumbe del cartucho.
	_arma.hacer("disparo")
	var desde: Vector3 = _camara.global_position
	var centro: Vector3 = -_camara.global_basis.z
	var perdigones: int = ARMAS[arma][4]
	var abertura: float = deg_to_rad(ARMAS[arma][5] as float)
	for i: int in perdigones:
		var direccion: Vector3 = centro
		if perdigones > 1:
			# Cada perdigón sale un poco desviado, dentro de un cono.
			var giro: float = randf() * TAU
			var desvio: float = sqrt(randf()) * abertura
			var eje: Vector3 = (_camara.global_basis.x * cos(giro) + _camara.global_basis.y * sin(giro)).normalized()
			direccion = centro.rotated(eje, desvio)
		_perdigon(desde, direccion, i == 0 or perdigones == 1)


## Un proyectil: trazado, chispa en la pared o daño al guardia que toque.
func _perdigon(desde: Vector3, direccion: Vector3, con_sonido: bool) -> void:
	var q := PhysicsRayQueryParameters3D.create(desde, desde + direccion * 60.0, Juego.CAPA_MUNDO | Juego.CAPA_IMPACTO)
	q.collide_with_areas = true
	var r: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	var boca: Vector3 = _destello.global_position
	if r.is_empty():
		Efectos.trazadora(get_parent(), boca, desde + direccion * 60.0)
		return
	var punto: Vector3 = r["position"]
	Efectos.trazadora(get_parent(), boca, punto)
	if r["collider"] is Guardia.ZonaImpacto:
		var zona := r["collider"] as Guardia.ZonaImpacto
		var dueno: Guardia = zona.dueno
		if dueno.estado == Guardia.Estado.MUERTO:
			return
		dueno.recibir_dano(zona.dano * (ARMAS[arma][1] as int), punto, direccion)
		impacto_enemigo.emit(dueno.estado == Guardia.Estado.MUERTO)
	else:
		Efectos.chispa(get_parent(), punto, r["normal"] as Vector3)
		if con_sonido:
			Sfx.en(get_parent(), "impacto", punto, -6.0, 15.0)
