class_name VistaArma
extends Node3D
## Brazos en primera persona (lo que se ve frente a la cámara): la pistola de
## Mostro, el lanzagranadas de Polo contra Franchesca y los brazos de Polo.
##
## La pistola y el lanzagranadas (de Sketchfab, de DJMaesen) traen TODAS sus
## animaciones pegadas en una sola ("allanims"). Aquí se dice en qué cuadros
## empieza y termina cada una (a 24 cuadros por segundo) y se reproducen por tramos.
## Los brazos de Polo (PSX First Person Arms) sí traen cada animación aparte.
##
## Polo también puede llevar un cuchillo mariposa (tecla G, ver Juego.estilo_manos),
## de Sketchfab, todo pegado como la pistola. Con la T hace un truco rápido (se
## puede repetir sin esperar, como en Apex) y quieto un rato hace varios seguidos.

signal termino(accion: String)

const CPS: float = 24.0   ## Cuadros por segundo de las animaciones pegadas.
const ESPERA_INSPECCION: float = 6.0   ## Segundos quieto antes de inspeccionar el cuchillo.

const TIPOS: Dictionary = {
	"pistola": {
		"modelo": "res://modelos/vista_pistola.glb",
		"escala": 0.01, "giro": Vector3(9, 180, 0), "posicion": Vector3(0.11, -0.16, -0.4),
		"tramos": {
			"disparo": [0, 10], "recarga": [11, 68],
			"revisar": [121, 148], "sacar": [177, 198],
		},
		"boca": "slide",
		# Quieta: se queda en este cuadro (el final del disparo) y el balanceo lo pone
		# el código. El tramo "quieto" que traía el modelo no era un bucle limpio.
		"pose": 10,
	},
	"lanzagranadas": {
		"modelo": "res://modelos/vista_lanzagranadas.glb",
		"escala": 0.01, "giro": Vector3(14, 180, 0), "posicion": Vector3(0.15, -0.2, -0.33),
		"tramos": {
			"disparo": [0, 10], "sacar": [229, 241],
			# Abre el tambor, mete una granada y lo cierra.
			"recarga": [[11, 47], [48, 68], [172, 196]],
		},
		"boca": "front",
		"pose": 10,
	},
	# La escopeta de Mostro ("el diálogo de paz"), después de Elcacas. Su animación
	# viene en metros y a 24 cuadros por segundo, como las otras.
	"escopeta": {
		"modelo": "res://modelos/vista_escopeta.glb",
		"escala": 1.0, "giro": Vector3(0, 0, 0), "posicion": Vector3(0.1, -0.13, -0.05),
		"tramos": {
			"disparo": [0, 13], "recarga": [14, 53], "sacar": [101, 114],
		},
		"boca": "remington870_lid",
		"pose": 90,
	},
	# Polo con cuchillo mariposa (de Sketchfab, de BURNER). Todo en una tira de 804
	# cuadros a 24 por segundo: lo lanza y lo atrapa, lo abre y lo gira, y al final
	# una guardia con las dos manos de la que salen las puñaladas.
	"mariposa": {
		"modelo": "res://modelos/vista_mariposa.glb",
		"escala": 1.0, "giro": Vector3.ZERO, "posicion": Vector3.ZERO,
		"tramos": {
			"quieto": [652, 728], "sacar": [628, 652], "romper": [729, 756],
			# Agarrar una obra: la derecha sigue en guardia y la izquierda la hace
			# ManoAgarra (ver "izquierda").
			"agarrar": [652, 680], "agarrar2": [680, 708],
		},
		# Trucos cortos (tecla T): cada vez sale uno al azar, distinto del anterior.
		"trucos": [
			[526, 562],   # Lo lanza al aire y lo atrapa.
			[192, 246],   # Lo abre de un golpe y lo voltea.
			[240, 298],   # Giros con la hoja abierta.
			[384, 436],   # Lo gira y deja la hoja hacia arriba.
			[432, 482],   # Molino: vueltas seguidas.
			[480, 530],   # Más vueltas hasta cerrarlo.
		],
		# Al cambiar de tramo se mezcla con el anterior en vez de saltar de golpe.
		"mezcla": 0.12,
		"izquierda": ["agarrar", "agarrar2"],
		"sonidos": {"sacar": "cuchillo/giro", "romper": "cuchillo/corte", "truco": "cuchillo/giro"},
	},
	"brazos": {
		"modelo": "res://modelos/vista_brazos.glb",
		# Trae un hueso "camera": la vista lo sigue en cada cuadro (ver _seguir_camara).
		"escala": 1.0, "giro": Vector3.ZERO, "posicion": Vector3(0.0, 0.09, 0.0),
		"camara": "camera",
		"textura": "res://modelos/vista_brazos_manga.png",   # Con la manga negra de su chaqueta.
		"animaciones": {
			"quieto": "relax", "agarrar": "grab_R", "agarrar2": "grab_L", "romper": "jab_R",
			"empujar": "push_R", "sacar": "knife_draw",
			"guardia": "knife_idle", "estocada": "knife_hit_01", "estocada2": "knife_hit_02",
		},
	},
}

const DEDOS: float = 0.1    ## Del hueso de la mano al centro del puño, hacia los dedos.
const PALMA: float = 0.03   ## Hacia la palma.

var tipo: String = "pistola"
var velocidad: float = 1.0      ## Para acelerar la recarga si hace falta.
var accion: String = ""
var _modelo: Node3D
var _anim: AnimationPlayer
var _cola: Array = []           ## Tramos que faltan de la acción actual: [[ini, fin], ...]
var _fin_tramo: float = -1.0
var _bucle: bool = false
var _boca: Node3D
var _base: Vector3              ## Posición de reposo frente a la cámara.
var _t: float = 0.0
var _paso: float = 0.0
var _ultima: Vector3 = Vector3.INF
var _rapidez: float = 0.0       ## Qué tan rápido se mueve el que la lleva (suavizado).
var _esqueleto: Skeleton3D
var _hueso_camara: int = -1
var _ocioso: float = 0.0        ## Segundos quieto (para inspeccionar el cuchillo solo).
var _ultimo_truco: int = -1
var _mezclar_con_b: bool = false  ## Se turnan dos copias de la animación para poder mezclarlas.
var _agarre: ManoAgarra         ## Mueve la mano izquierda para agarrar (solo el mariposa).
var _tween_agarre: Tween


static func crear(nombre: String) -> VistaArma:
	var v := VistaArma.new()
	v.tipo = nombre
	return v


func _ready() -> void:
	var datos: Dictionary = TIPOS[tipo]
	_modelo = (load(datos["modelo"]) as PackedScene).instantiate()
	add_child(_modelo)
	_modelo.scale = Vector3.ONE * (datos["escala"] as float)
	_modelo.rotation_degrees = datos["giro"]
	position = datos["posicion"]
	if OS.has_environment("VM_AJUSTE") and tipo == OS.get_environment("VM_AJUSTE"):
		# Solo para probar posiciones desde las pruebas: VM_ESCALA, VM_GIRO y VM_POS.
		_modelo.scale = Vector3.ONE * float(OS.get_environment("VM_ESCALA"))
		_modelo.rotation_degrees = str_to_var("Vector3(%s)" % OS.get_environment("VM_GIRO"))
		position = str_to_var("Vector3(%s)" % OS.get_environment("VM_POS"))
	_base = position
	# La esfera suelta que dejan los modelos de Sketchfab/Blender.
	for n: Node in _modelo.find_children("Icosphere*", "", true, false):
		(n as Node3D).visible = false
	# Que no proyecten sombra sobre el mundo (son solo para la cámara).
	for m: Node in _modelo.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if datos.has("textura"):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(datos["textura"])
		mat.roughness = 0.85
		for m: Node in _modelo.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = mat
	_anim = _modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if datos.has("boca"):
		_boca = _modelo.find_child(datos["boca"], true, false) as Node3D
	_esqueleto = _modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if datos.has("camara") and _esqueleto:
		_hueso_camara = _esqueleto.find_bone(datos["camara"])
	if datos.has("mezcla"):
		var lib: AnimationLibrary = _anim.get_animation_library(&"")
		lib.add_animation(&"copia_b", _anim.get_animation(_anim.get_animation_list()[0]).duplicate())
	if datos.has("izquierda"):
		for n: Node in _modelo.find_children("*", "Skeleton3D", true, false):
			if (n as Skeleton3D).find_bone("IK_Hand_l_025") >= 0:
				_agarre = ManoAgarra.new()
				_agarre.camara = self
				n.add_child(_agarre)
	hacer("sacar")


## Los brazos de Polo se animaron con una cámara que se mueve con ellos (el hueso
## "camera"): se acomoda el modelo para que ese hueso quede siempre en el ojo.
func _seguir_camara() -> void:
	var hasta_esqueleto: Transform3D = (_esqueleto.get_parent() as Node3D).transform * _esqueleto.transform
	var reposo: Transform3D = hasta_esqueleto * _esqueleto.get_bone_global_rest(_hueso_camara)
	var ahora: Transform3D = hasta_esqueleto * _esqueleto.get_bone_global_pose(_hueso_camara)
	# El hueso mira hacia +Z del modelo; la cámara de Godot, hacia -Z: media vuelta.
	var media_vuelta := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_modelo.transform = media_vuelta * Transform3D(reposo.basis.orthonormalized(), Vector3.ZERO) * ahora.affine_inverse()


## Hace una acción ("quieto", "disparo", "recarga", "sacar"...). Las que no son
## "quieto" vuelven solas a "quieto" al terminar.
func hacer(nombre: String) -> void:
	var datos: Dictionary = TIPOS[tipo]
	accion = nombre
	_ocioso = 0.0
	var sonido: String = (datos.get("sonidos", {}) as Dictionary).get(nombre, "")
	if sonido != "":
		Sfx.plano(self, sonido, -6.0)
	_bucle = nombre in ["quieto", "guardia"]
	if _agarre:
		_mover_izquierda(nombre in (datos["izquierda"] as Array))
	if datos.has("animaciones"):
		var anim: String = (datos["animaciones"] as Dictionary).get(nombre, "")
		if anim == "":
			return
		_anim.get_animation(anim).loop_mode = Animation.LOOP_LINEAR if _bucle else Animation.LOOP_NONE
		_anim.play(anim, 0.1, velocidad)
		if not _bucle and not _anim.animation_finished.is_connected(_al_terminar_suelta):
			_anim.animation_finished.connect(_al_terminar_suelta)
		return
	if nombre == "quieto" and datos.has("pose"):
		_cola.clear()
		_fin_tramo = -1.0
		_anim.play(_anim.get_animation_list()[0], 0.0)
		_anim.seek((datos["pose"] as float) / CPS, true)
		_anim.pause()
		return
	var tramo: Variant = (datos["tramos"] as Dictionary).get(nombre)
	if nombre == "truco" or nombre == "inspeccionar":
		# Uno o tres trucos al azar, sin repetir el último.
		tramo = []
		for i: int in (1 if nombre == "truco" else 3):
			(tramo as Array).append(_truco_al_azar())
	if tramo == null:
		return
	_cola = (tramo as Array).duplicate() if (tramo as Array)[0] is Array else [tramo]
	_siguiente_tramo()


func _truco_al_azar() -> Array:
	var lista: Array = TIPOS[tipo]["trucos"]
	var i: int = randi() % lista.size()
	if i == _ultimo_truco:
		i = (i + 1) % lista.size()
	_ultimo_truco = i
	return lista[i]


func _siguiente_tramo() -> void:
	var t: Array = _cola.pop_front()
	var mezcla: float = TIPOS[tipo].get("mezcla", 0.0)
	var anim: String = _anim.get_animation_list()[0]
	if mezcla > 0.0:
		# Para mezclar hay que pasar a otra animación: se alterna con la copia.
		_mezclar_con_b = not _mezclar_con_b
		anim = "copia_b" if _mezclar_con_b else String(_anim.get_animation_list()[0])
	_anim.play(anim, mezcla, velocidad)
	_anim.seek((t[0] as float) / CPS, true)
	_fin_tramo = (t[1] as float) / CPS
	_inicio_tramo = (t[0] as float) / CPS


var _inicio_tramo: float = 0.0


func _process(delta: float) -> void:
	if _hueso_camara >= 0:
		_seguir_camara()
	_balancear(delta)
	_inspeccionar_si_quieto(delta)
	# Solo se ven desde la cámara a la que van pegados: en las escenas de cine,
	# vistos desde otra cámara, quedarían flotando frente a la cara del personaje.
	var cam := get_parent() as Camera3D
	if cam and _modelo:
		_modelo.visible = cam.current
	if _fin_tramo < 0.0 or not _anim.is_playing():
		return
	if _anim.current_animation_position >= _fin_tramo:
		if _bucle:
			_anim.seek(_inicio_tramo, true)
		elif not _cola.is_empty():
			_siguiente_tramo()
		else:
			_fin_tramo = -1.0
			var hecha: String = accion
			hacer("quieto")
			termino.emit(hecha)


func _al_terminar_suelta(_nombre: StringName) -> void:
	if not _bucle:
		var hecha: String = accion
		hacer("guardia" if accion in ["estocada", "estocada2", "sacar"] and tipo == "brazos" and _guardia else "quieto")
		termino.emit(hecha)


var _guardia: bool = false   ## Brazos de Polo: después de una estocada vuelve a la guardia.


func en_guardia(si: bool) -> void:
	_guardia = si
	hacer("guardia" if si else "quieto")


## Con cuchillo: si se queda quieto un rato, lo inspecciona (lo gira, lo lanza...).
func _inspeccionar_si_quieto(delta: float) -> void:
	if accion != "quieto" or not tiene("inspeccionar") or not is_visible_in_tree():
		return
	_ocioso = _ocioso + delta if _rapidez < 0.5 else 0.0
	if _ocioso >= ESPERA_INSPECCION:
		inspeccionar()


## Varios trucos seguidos (al sacar el cuchillo o tras un rato quieto).
func inspeccionar() -> void:
	hacer("inspeccionar")


## Un truco rápido (tecla T). Se puede repetir sin esperar a que termine el otro.
func truco() -> void:
	if tiene("truco") and (libre() or accion == "truco" or accion == "sacar"):
		hacer("truco")


## Si está inspeccionando (o quieto) y se le puede pedir otra cosa.
func libre() -> bool:
	return accion == "quieto" or accion == "inspeccionar" or accion == "truco"


## La mano izquierda: estirarla, cerrarla y recogerla (agarrar), o soltarla.
func _mover_izquierda(agarrar: bool) -> void:
	if _tween_agarre:
		_tween_agarre.kill()
	_tween_agarre = create_tween()
	if not agarrar:
		_tween_agarre.tween_property(_agarre, "avance", 0.0, 0.15)
		_tween_agarre.parallel().tween_property(_agarre, "cierre", 0.0, 0.15)
		return
	_agarre.avance = 0.0
	_agarre.cierre = 0.0
	# Estira la mano abierta, la cierra al llegar y la trae hacia el cuerpo.
	_tween_agarre.tween_property(_agarre, "avance", 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_agarre.parallel().tween_property(_agarre, "cierre", 1.0, 0.12).set_delay(0.25)
	_tween_agarre.tween_property(_agarre, "avance", -0.25, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_agarre.tween_property(_agarre, "avance", 0.0, 0.2)
	_tween_agarre.parallel().tween_property(_agarre, "cierre", 0.0, 0.2)


## Si este tipo de brazos sabe hacer esa acción.
func tiene(nombre: String) -> bool:
	var datos: Dictionary = TIPOS[tipo]
	if nombre in ["truco", "inspeccionar"]:
		return datos.has("trucos")
	return (datos.get("animaciones", {}) as Dictionary).has(nombre) or (datos.get("tramos", {}) as Dictionary).has(nombre)


## Movimiento natural: respira un poco estando quieto y se mece al caminar, más
## al correr (se calcula con lo rápido que se mueve la cámara).
func _balancear(delta: float) -> void:
	if delta <= 0.0:
		return
	var aqui: Vector3 = get_parent().global_position if get_parent() is Node3D else global_position
	if _ultima != Vector3.INF:
		var v: Vector3 = (aqui - _ultima) / delta
		v.y = 0.0
		_rapidez = lerpf(_rapidez, minf(v.length(), 7.0), clampf(delta * 8.0, 0.0, 1.0))
	_ultima = aqui
	_t += delta
	_paso += delta * (1.6 + _rapidez * 1.5)
	var mecer: float = clampf(_rapidez / 6.0, 0.0, 1.0)
	var respiro: float = sin(_t * 1.7) * 0.0025
	var lado: float = sin(_paso) * 0.012 * mecer
	var arriba: float = -absf(sin(_paso)) * 0.012 * mecer
	position = _base + Vector3(lado, respiro + arriba, 0.0)


## Dónde sale el fogonazo (la punta del cañón).
func punta() -> Vector3:
	if _boca:
		return _boca.global_position - global_basis.z * 0.12
	return global_position - global_basis.z * 0.4


## Pone un objeto largo (la antimamertos) en la mano derecha, entrando por el puño
## y apuntando en `direccion` (en el mundo) según la pose de este momento. El objeto
## debe ir a lo largo de su +Y. Después sigue a la mano.
func sostener(objeto: Node3D, direccion: Vector3, hueso: String = "hand.R") -> void:
	_esqueleto.force_update_all_bone_transforms()
	var i: int = _esqueleto.find_bone(hueso)
	var a := BoneAttachment3D.new()
	a.bone_name = hueso
	_esqueleto.add_child(a)
	a.add_child(objeto)
	var mano: Transform3D = _esqueleto.global_transform * _esqueleto.get_bone_global_pose(i)
	var b: Basis = mano.basis.orthonormalized()
	# Un puño cerrado se atraviesa de lado a lado (del índice al meñique): el palo va
	# por ese eje de la mano, hacia el lado que más se acerque a `direccion`.
	var y: Vector3 = b.x if b.x.dot(direccion) >= 0.0 else -b.x
	var x: Vector3 = y.cross(b.y).normalized()
	# El centro del puño: un poco hacia los dedos y hacia la palma.
	var centro: Vector3 = mano.origin + b.y * DEDOS + b.z * PALMA
	var deseado := Transform3D(Basis(x, y, x.cross(y)), centro - y * 0.06)
	objeto.transform = Transform3D(b, mano.origin).affine_inverse() * deseado


## Pone el objeto en la mano tal como quedó acomodado a mano en el editor, en la
## escena escenas/ajustar_antimamertos.tscn (nodo "Antimamertos").
func sostener_guardado(objeto: Node3D, escena: String = "res://escenas/ajustar_antimamertos.tscn", hueso: String = "hand.R") -> void:
	var a := BoneAttachment3D.new()
	a.bone_name = hueso
	_esqueleto.add_child(a)
	a.add_child(objeto)
	var guardada: Node = (load(escena) as PackedScene).instantiate()
	var nodo := guardada.find_child("Antimamertos", true, false) as Node3D
	if nodo:
		objeto.transform = nodo.transform
	else:
		# Si la escena quedó sin el palo, al menos que no se rompa el duelo.
		push_warning("ajustar_antimamertos.tscn no tiene el nodo Antimamertos")
		objeto.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(-0.06, 0.1, 0.03))
	guardada.free()


## Un nodo pegado a un hueso de los brazos (para ponerle algo en la mano).
func mano(hueso: String = "") -> Node3D:
	var esqueleto := _modelo.find_child("*", true, false) as Skeleton3D
	for n: Node in _modelo.find_children("*", "Skeleton3D", true, false):
		esqueleto = n as Skeleton3D
	if esqueleto == null:
		return self
	var nombre: String = hueso
	if nombre == "":
		for i: int in esqueleto.get_bone_count():
			var b: String = esqueleto.get_bone_name(i).to_lower()
			if ("hand" in b or "wrist" in b) and ("r" == b.right(1) or ".r" in b or "_r" in b or "right" in b):
				nombre = esqueleto.get_bone_name(i)
				break
	var a := BoneAttachment3D.new()
	a.bone_name = nombre
	esqueleto.add_child(a)
	return a
