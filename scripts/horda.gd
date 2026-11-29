class_name Horda
extends Node
## Modo horda: mientras se juega con Mostro llegan oleadas de zombies, cada una más
## grande, más rápida y que pega más duro. En cada oleada aparece también el
## Curandero, un señor de sombrero y tabaco que huye de Mostro: si lo tumba, suelta
## un botiquín que le devuelve vida. Se sigue jugando hasta escapar o caer.
## Los zombies y el Curandero son guardias con otro cuerpo y otro comportamiento
## (Guardia hace el resto: vida, zonas de impacto, sangre, caminar por la malla).

signal oleada_empezo(numero: int)

const PRIMERA_ESPERA: float = 12.0   ## Segundos de calma antes de la primera oleada.
const DESCANSO: float = 7.0          ## Entre oleadas.
const VIDA_BOTIQUIN: int = 45

var mision: Mision
var oleada: int = 0
var activa: bool = false
var _vivos: Array[Node] = []


## Empieza el modo horda (cuando Mostro toma el control).
func empezar(m: Mision) -> void:
	mision = m
	activa = true
	_ciclo()


func _ciclo() -> void:
	await _esperar(PRIMERA_ESPERA)
	while activa and is_inside_tree():
		oleada += 1
		oleada_empezo.emit(oleada)
		mision.hud.grito("OLEADA %d" % oleada, 1.4)
		Sfx.plano(mision, "alerta", 0.0)
		var cuantos: int = 3 + oleada * 2
		_soltar(Curandero.new(), true)
		for i: int in cuantos:
			if not activa:
				return
			var z := Zombie.new()
			z.nivel = oleada
			_soltar(z)
			await _esperar(maxf(0.35, 1.2 - oleada * 0.1))
		# La oleada termina cuando caen todos los zombies (o al minuto y medio).
		var limite: float = 90.0
		var para_curandero: float = 0.0
		while activa and limite > 0.0 and _quedan_zombies() > 0:
			await _esperar(0.5)
			limite -= 0.5
			# Si no hay curandero vivo, a los 15 s llega otro.
			para_curandero = 0.0 if _hay_curandero() else para_curandero + 0.5
			if para_curandero >= 15.0:
				para_curandero = 0.0
				_soltar(Curandero.new(), true)
		if not activa:
			return
		mision.hud.mostrar_aviso("Oleada %d superada. Respire..." % oleada)
		await _esperar(DESCANSO)


## Espera que no corre mientras hay una escena (control bloqueado) ni en pausa.
func _esperar(segundos: float) -> void:
	var falta: float = segundos
	while falta > 0.0:
		await get_tree().process_frame
		if not Juego.control_bloqueado and not get_tree().paused:
			falta -= get_process_delta_time()


func _hay_curandero() -> bool:
	for c: Node in _vivos:
		if is_instance_valid(c) and c is Curandero and (c as Guardia).estado != Guardia.Estado.MUERTO:
			return true
	return false


func _quedan_zombies() -> int:
	var n: int = 0
	for z: Node in _vivos:
		if is_instance_valid(z) and z is Zombie and (z as Guardia).estado != Guardia.Estado.MUERTO:
			n += 1
	return n


## Aparece a 15-25 m de Mostro, en su mismo piso, en un punto por donde se pueda
## caminar (la malla de navegación). Si no encuentra, en un punto de llegada.
func _soltar(g: Guardia, cerca: bool = false) -> void:
	if g is Zombie:
		(g as Zombie).horda = self
	mision.add_child(g)
	g.global_position = punto_de_llegada(8.0 if cerca else 15.0, 14.0 if cerca else 25.0)
	if g is Curandero:
		mision.hud.mostrar_aviso("¡Llegó el Curandero Zurdo! Túmbelo y suelta vida.")
	g.murio.connect(mision._contar_baja)
	_vivos.append(g)


## Un punto a 15-25 m de Mostro, en su piso y con camino de verdad hasta él (hay
## rincones de la malla sin salida, detrás de rejas).
func punto_de_llegada(desde: float = 15.0, hasta: float = 25.0) -> Vector3:
	var j: Jugador = mision.jugador
	var mapa_nav: RID = mision.get_world_3d().navigation_map
	var meta: Vector3 = NavigationServer3D.map_get_closest_point(mapa_nav, j.global_position)
	for intento: int in 20:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var punto: Vector3 = NavigationServer3D.map_get_closest_point(mapa_nav, j.global_position + dir * randf_range(desde, hasta))
		if absf(punto.y - j.global_position.y) > 0.5 or punto.distance_to(j.global_position) < desde * 0.7:
			continue
		var camino: PackedVector3Array = NavigationServer3D.map_get_path(mapa_nav, punto, meta, true)
		if camino.size() > 1 and camino[camino.size() - 1].distance_to(meta) < 1.5:
			return punto + Vector3.UP * 0.1
	return (mision.mapa.spawn_policia as Array).pick_random()


func detener() -> void:
	activa = false


# ------------------------------------------------------------------ zombie

## Corre hacia Mostro y le pega puños. Con cada oleada aguanta más, corre más y
## pega más duro. Al aparecer grita.
class Zombie:
	extends Guardia

	var nivel: int = 1
	var horda: Horda
	var _enfriar_golpe: float = 0.0
	var _mejor: float = 1e9        ## La distancia más corta a Mostro hasta ahora.
	var _sin_avance: float = 0.0   ## Segundos sin acercarse: se trabó.
	var _gritando: float = 0.0

	func _ready() -> void:
		tipo_cuerpo = "zombie"
		super._ready()
		vida = 2 + nivel / 2
		_cuerpo.una_vez("m_scream")
		_gritando = 1.6
		Sfx.en(self, "alerta", global_position, -6.0, 25.0)

	func _velocidad() -> float:
		return minf(2.6 + nivel * 0.3, 5.2)

	func _dano() -> int:
		return mini(8 + nivel * 2, 25)

	func _physics_process(delta: float) -> void:
		if estado == Estado.MUERTO:
			return
		if Juego.control_bloqueado or _jugador == null:
			_cuerpo.reproducir("Idle")
			return
		_enfriar_golpe = maxf(_enfriar_golpe - delta, 0.0)
		if _gritando > 0.0:
			_gritando -= delta
			return
		var a_mostro: Vector3 = _jugador.global_position - global_position
		a_mostro.y = 0.0
		if a_mostro.length() < 1.4:
			_mirar(a_mostro, delta)
			if _enfriar_golpe <= 0.0:
				_golpear()
			return
		# Si lleva 10 s sin acercarse, se trabó: reaparece en otro lado.
		var d: float = a_mostro.length()
		if d < _mejor - 0.5:
			_mejor = d
			_sin_avance = 0.0
		else:
			_sin_avance += delta
		if _sin_avance > 10.0 and horda:
			global_position = horda.punto_de_llegada()
			_mejor = 1e9
			_sin_avance = 0.0
		_ir_a(_jugador.global_position)
		_avanzar(_velocidad(), delta, "Run")

	func _golpear() -> void:
		_enfriar_golpe = 1.3
		_cuerpo.una_vez("m_punch", 0.05)
		await get_tree().create_timer(0.45).timeout
		if estado == Estado.MUERTO or _jugador == null:
			return
		if _jugador.global_position.distance_to(global_position) < 1.7:
			_jugador.recibir_dano(_dano())
			Sfx.plano(self, "impacto", -4.0)


# ------------------------------------------------------------------ curandero

## Huye de Mostro: busca siempre un punto lejos de él. Si le disparan y sigue vivo,
## hace una voltereta. Al caer suelta un botiquín.
class Curandero:
	extends Guardia

	var _destino: Vector3 = Vector3.INF
	var _cambiar: float = 0.0
	var _rodando: float = 0.0

	func _ready() -> void:
		tipo_cuerpo = "curandero"
		super._ready()
		vida = 3
		murio.connect(_soltar_botiquin)
		var marca := Label3D.new()
		marca.text = "+"
		marca.font_size = 120
		marca.outline_size = 24
		marca.modulate = Color("2fd15a")
		marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marca.no_depth_test = true
		marca.fixed_size = true
		marca.pixel_size = 0.0012
		marca.position.y = 2.2
		add_child(marca)
		murio.connect(marca.queue_free)

	func _physics_process(delta: float) -> void:
		if estado == Estado.MUERTO:
			return
		if Juego.control_bloqueado or _jugador == null:
			_cuerpo.reproducir("Idle")
			return
		if _rodando > 0.0:
			# Voltereta: sigue de largo hacia donde iba.
			_rodando -= delta
			velocity = -global_basis.z * 4.0
			velocity.y = -2.0
			move_and_slide()
			return
		_cambiar -= delta
		var huir: Vector3 = global_position - _jugador.global_position
		huir.y = 0.0
		if _destino == Vector3.INF or _cambiar <= 0.0 or global_position.distance_to(_destino) < 1.5:
			_cambiar = 3.0
			var lejos: Vector3 = global_position + huir.normalized() * 8.0
			lejos += Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
			var mapa_nav: RID = get_world_3d().navigation_map
			_destino = NavigationServer3D.map_get_closest_point(mapa_nav, lejos)
			_ir_a(_destino)
		_avanzar(3.4, delta, "Run")

	func recibir_dano(cantidad: int, punto: Vector3, direccion: Vector3) -> void:
		super.recibir_dano(cantidad, punto, direccion)
		if estado != Estado.MUERTO and _rodando <= 0.0:
			_rodando = 0.9
			_cuerpo.una_vez("m_voltereta", 0.05)

	func _soltar_botiquin() -> void:
		var b := Botiquin.new()
		get_parent().add_child(b)
		b.global_position = global_position + Vector3.UP * 0.5


# ------------------------------------------------------------------ botiquín

## Cruz verde que flota y gira. Mostro la toca y recupera vida.
class Botiquin:
	extends Area3D

	var _t: float = 0.0
	var _base_y: float = 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = Juego.CAPA_JUGADOR
		var forma := SphereShape3D.new()
		forma.radius = 1.0
		var col := CollisionShape3D.new()
		col.shape = forma
		add_child(col)
		var verde := StandardMaterial3D.new()
		verde.albedo_color = Color("2fd15a")
		verde.emission_enabled = true
		verde.emission = Color("2fd15a")
		verde.emission_energy_multiplier = 1.5
		for tam: Vector3 in [Vector3(0.5, 0.16, 0.16), Vector3(0.16, 0.5, 0.16)]:
			var m := MeshInstance3D.new()
			var caja := BoxMesh.new()
			caja.size = tam
			m.mesh = caja
			m.material_override = verde
			add_child(m)
		var luz := OmniLight3D.new()
		luz.light_color = Color("2fd15a")
		luz.light_energy = 1.5
		luz.omni_range = 3.0
		add_child(luz)
		body_entered.connect(_tocado)
		_base_y = position.y

	func _process(delta: float) -> void:
		_t += delta
		rotation.y += delta * 2.0
		position.y = _base_y + sin(_t * 3.0) * 0.12

	func _tocado(cuerpo: Node3D) -> void:
		var j := cuerpo as Jugador
		if j == null or j.vida >= 100:
			return
		j.vida = mini(j.vida + VIDA_BOTIQUIN, 100)
		j.vida_cambio.emit()
		Sfx.plano(j, "moneda", 0.0)
		Juego.aviso.emit("+%d de vida" % VIDA_BOTIQUIN)
		queue_free()
