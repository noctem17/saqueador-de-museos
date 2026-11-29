class_name Jardines
extends RefCounted
## Vegetación de los patios y los prados con el Stylized Nature MegaKit de Quaternius
## (CC0, modelos/naturaleza/): árboles, pinos, arbustos con flores, flores, helechos,
## pasto y rocas. Los patios de atrás eran piso gris y se sentían vacíos.
##
## - Árboles y rocas: una copia de cada modelo, con un colisionador en el tronco.
## - Pasto, flores, arbustos y helechos: miles de matas dibujadas de una vez con
##   MultiMeshInstance3D (nodo nativo), una por tipo y por zona, sin colisión.
## Todo va en lugares fijos (semilla fija), así el museo es igual en cada partida.

const RUTA: String = "res://modelos/naturaleza/%s.glb"
const ARBOLES: Array[String] = ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5"]
const PINOS: Array[String] = ["Pine_1", "Pine_2", "Pine_3"]
const ROCAS: Array[String] = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
## Matas: [modelo, escala, matas por metro cuadrado].
const MATAS: Array = [
	["Grass_Common_Short", 0.55, 0.22],
	["Grass_Wispy_Tall", 0.4, 0.05],
	["Clover_1", 0.5, 0.06],
	["Flower_3_Group", 0.32, 0.025],
	["Flower_4_Group", 0.3, 0.02],
	["Fern_1", 0.45, 0.02],
]
const ARBUSTOS: Array = [["Bush_Common_Flowers", 0.75], ["Bush_Common", 0.8], ["Plant_1", 0.9]]

var mapa: Mapa
var _azar := RandomNumberGenerator.new()
var _escenas: Dictionary = {}
var _cuerpo: StaticBody3D


func _init(m: Mapa) -> void:
	mapa = m
	_azar.seed = 1819


## Crea el cuerpo que lleva los colisionadores de troncos y rocas.
func preparar() -> void:
	if _cuerpo:
		return
	_cuerpo = StaticBody3D.new()
	_cuerpo.collision_layer = Juego.CAPA_MUNDO
	mapa.add_child(_cuerpo)


func sembrar() -> void:
	preparar()
	var verde: Material = mapa.material(Color("3a5a2c"), 0.95)
	# Prado en los patios de atrás (antes era el piso gris del museo).
	for lado: float in [-1.0, 1.0]:
		_prado(_rect(lado, 6.6, 63.5, -63.5, -10.5), verde)
		_prado(_rect(lado, 10.5, 63.5, -10.5, -6.6), verde)

	# Zonas: [x0, z0, x1, z1, y, árboles, arbustos, rocas, huecos]
	# Los huecos ([x0, z0, x1, z1]) quedan libres: caminos, bancas, fuente, puertas.
	var zonas: Array = []
	for lado: float in [-1.0, 1.0]:
		# Patios de atrás: un pequeño bosque con claros.
		zonas.append([_rect(lado, 11.0, 62.0, -62.0, -11.0), 0.0, 22, 26, 7, [
			_rect(lado, 11.0, 62.0, -31.5, -27.0),     # Camino desde la puerta del brazo.
			_rect(lado, 27.0, 31.5, -62.0, -11.0),
			_rect(lado, 13.0, 19.0, -27.0, -21.0),     # Banca.
		]])
	# Patio de la fuente (suroeste).
	zonas.append([[-62.5, 7.0, -10.0, 18.0], 0.0, 4, 14, 2, [
		[-64.0, 12.5, -29.0, 16.0], [-48.0, 6.0, -44.5, 22.0], [-40.0, 10.0, -32.0, 18.0],
		[-30.0, 8.0, -26.0, 12.0], [-54.0, 12.0, -50.0, 16.5], [-58.5, 6.5, -47.5, 8.5], [-40.5, 6.5, -29.5, 8.5],
	]])
	# Patio oriental.
	zonas.append([[9.5, 7.0, 62.5, 21.0], 0.0, 5, 14, 3, [
		[8.0, 12.0, 64.0, 15.5], [28.0, 8.0, 32.0, 12.0], [42.0, 16.5, 46.0, 21.0],
	]])
	# Prados de la entrada (solo matas y arbustos: ahí ya hay árboles y la estatua).
	for lado: float in [-1.0, 1.0]:
		zonas.append([_rect(lado, 14.8, 63.2, 38.8, 45.4), 0.15, 0, 10, 0, [
			_rect(lado, 34.0, 38.0, 40.0, 44.0), _rect(lado, 18.0, 26.0, 38.5, 41.0),
			_rect(lado, 28.5, 31.5, 44.5, 46.0),
		]])
	for z: Array in zonas:
		_poblar(z[0], z[1], z[2], z[3], z[4], z[5])


## Un rectángulo de este lado (lado = -1 oeste, 1 este) con x medida desde el centro.
func _rect(lado: float, xa: float, xb: float, z0: float, z1: float) -> Array:
	return [minf(xa * lado, xb * lado), z0, maxf(xa * lado, xb * lado), z1]


func _prado(r: Array, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(r[2] - r[0], r[3] - r[1])
	m.mesh = p
	m.material_override = mat
	m.position = Vector3((r[0] + r[2]) * 0.5, 0.03, (r[1] + r[3]) * 0.5)
	m.layers = 1 | Mapa.CAPA_EXTERIOR
	mapa.add_child(m)


func _libre(x: float, z: float, huecos: Array, margen: float = 0.0) -> bool:
	for h: Array in huecos:
		if x > h[0] - margen and x < h[2] + margen and z > h[1] - margen and z < h[3] + margen:
			return false
	return true


func _punto(r: Array, huecos: Array, margen: float) -> Vector2:
	for intento: int in 30:
		var x: float = _azar.randf_range(r[0] + margen, r[2] - margen)
		var z: float = _azar.randf_range(r[1] + margen, r[3] - margen)
		if _libre(x, z, huecos, margen):
			return Vector2(x, z)
	return Vector2.INF


func _poblar(r: Array, y: float, n_arboles: int, n_arbustos: int, n_rocas: int, huecos: Array) -> void:
	var ocupados: Array[Vector2] = []
	for i: int in n_arboles:
		var p: Vector2 = _lejos_de(ocupados, r, huecos, 2.5, 7.0)
		if p != Vector2.INF:
			ocupados.append(p)
			var lista: Array[String] = PINOS if _azar.randf() < 0.35 else ARBOLES
			arbol(Vector3(p.x, y, p.y), lista[_azar.randi_range(0, lista.size() - 1)])
	for i: int in n_rocas:
		var p: Vector2 = _lejos_de(ocupados, r, huecos, 1.8, 4.0)
		if p != Vector2.INF:
			ocupados.append(p)
			_roca(Vector3(p.x, y, p.y))
	# Matas (MultiMesh): arbustos y luego el pasto y las flores por área.
	var area: float = (r[2] - r[0]) * (r[3] - r[1])
	for a: Array in ARBUSTOS:
		var puntos: Array[Vector3] = []
		for i: int in n_arbustos / ARBUSTOS.size() + 1:
			var p: Vector2 = _punto(r, huecos, 1.2)
			if p != Vector2.INF:
				puntos.append(Vector3(p.x, y, p.y))
		_matas(a[0], a[1], puntos, 0.25)
	for m: Array in MATAS:
		var puntos: Array[Vector3] = []
		for i: int in int(area * (m[2] as float)):
			var p: Vector2 = _punto(r, huecos, 0.3)
			if p != Vector2.INF:
				puntos.append(Vector3(p.x, y, p.y))
		_matas(m[0], m[1], puntos, 0.3)


func _lejos_de(ocupados: Array[Vector2], r: Array, huecos: Array, margen: float, separacion: float) -> Vector2:
	for intento: int in 40:
		var p: Vector2 = _punto(r, huecos, margen)
		if p == Vector2.INF:
			continue
		var bien: bool = true
		for o: Vector2 in ocupados:
			if o.distance_to(p) < separacion:
				bien = false
				break
		if bien:
			return p
	return Vector2.INF


func _escena(nombre: String) -> PackedScene:
	if not _escenas.has(nombre):
		_escenas[nombre] = load(RUTA % nombre)
	return _escenas[nombre]


## Un árbol de verdad (también lo usa el mapa para las filas de la entrada).
func arbol(pos: Vector3, nombre: String = "") -> void:
	if nombre == "":
		nombre = ARBOLES[_azar.randi_range(0, ARBOLES.size() - 1)]
	var n: Node3D = _escena(nombre).instantiate()
	n.position = pos
	n.rotation.y = _azar.randf() * TAU
	n.scale = Vector3.ONE * _azar.randf_range(0.75, 0.95)
	mapa.add_child(n)
	_ajustar(n, true, 110.0)
	_tronco(pos, 0.35, 3.2)


func _roca(pos: Vector3) -> void:
	var n: Node3D = _escena(ROCAS[_azar.randi_range(0, ROCAS.size() - 1)]).instantiate()
	var escala: float = _azar.randf_range(0.35, 0.55)
	n.position = pos + Vector3.DOWN * 0.1
	n.rotation.y = _azar.randf() * TAU
	n.scale = Vector3.ONE * escala
	mapa.add_child(n)
	_ajustar(n, true, 80.0)
	_tronco(pos, 1.4 * escala * 1.4, 1.2)


## Capas de luz del exterior (faroles), sombras y distancia a la que se deja de ver.
func _ajustar(n: Node, sombra: bool, hasta: float) -> void:
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		mi.layers = 1 | Mapa.CAPA_EXTERIOR
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = hasta


func _tronco(pos: Vector3, radio: float, alto: float) -> void:
	var c := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = radio
	forma.height = alto
	c.shape = forma
	c.position = pos + Vector3.UP * alto * 0.5
	_cuerpo.add_child(c)


## Muchas copias de una mata en una sola llamada de dibujo.
func _matas(nombre: String, escala: float, puntos: Array[Vector3], variacion: float) -> void:
	if puntos.is_empty():
		return
	var modelo: Node3D = _escena(nombre).instantiate()
	var fuente: MeshInstance3D = modelo.find_children("*", "MeshInstance3D", true, false)[0]
	# Transformación de la malla dentro del modelo (el glTF puede traerla girada).
	var interna: Transform3D = Transform3D.IDENTITY
	var nodo: Node = fuente
	while nodo != null and nodo != modelo:
		interna = (nodo as Node3D).transform * interna
		nodo = nodo.get_parent()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = fuente.mesh
	mm.instance_count = puntos.size()
	for i: int in puntos.size():
		var s: float = escala * _azar.randf_range(1.0 - variacion, 1.0 + variacion)
		var b := Basis(Vector3.UP, _azar.randf() * TAU).scaled(Vector3.ONE * s)
		mm.set_instance_transform(i, Transform3D(b, puntos[i]) * interna)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.layers = 1 | Mapa.CAPA_EXTERIOR
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mapa.add_child(mmi)
	modelo.free()
