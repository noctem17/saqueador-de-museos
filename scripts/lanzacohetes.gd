class_name Lanzacohetes
extends Node3D
## El lanzagranadas que Polo saca del baúl de la camioneta, con sus brazos, en
## primera persona (VistaArma "lanzagranadas"). Clic izquierdo dispara; lleva una
## granada a la vez, así que después de cada disparo abre el tambor, mete otra y
## lo cierra. El proyectil sigue siendo el "cohete" de explosivos.gd.

signal cambio(cargado: bool)

const RECARGA: float = 1.8   ## Segundos que tarda en volver a estar listo.

var cargado: bool = true
var raiz: Node                     ## Dónde se agregan los cohetes (la escena).
var _vista: VistaArma


func _ready() -> void:
	_vista = VistaArma.crear("lanzagranadas")
	# La animación de recarga (abrir, meter una granada, cerrar) se acelera para
	# que dure lo mismo que RECARGA.
	var tramos: Array = VistaArma.TIPOS["lanzagranadas"]["tramos"]["recarga"]
	var cuadros: float = 0.0
	for t: Array in tramos:
		cuadros += (t[1] as float) - (t[0] as float)
	_vista.velocidad = cuadros / VistaArma.CPS / RECARGA
	add_child(_vista)


func _process(_delta: float) -> void:
	if Juego.control_bloqueado or get_tree().paused:
		return
	if cargado and Input.is_action_just_pressed("disparar"):
		disparar()


func disparar() -> void:
	cargado = false
	cambio.emit(false)
	Sfx.plano(self, "cohete", -2.0)
	# La granada sale de la boca hacia donde apunta la mira (el centro de la pantalla).
	var cam: Camera3D = get_viewport().get_camera_3d()
	var mira: Vector3 = cam.global_position - cam.global_basis.z * 80.0
	var desde: Vector3 = _vista.punta()
	Explosivos.lanzar_cohete(raiz if raiz else get_tree().current_scene, desde, mira - desde)
	get_tree().call_group("temblor", "temblar", 0.25)
	_vista.hacer("disparo")
	await get_tree().create_timer(0.4).timeout
	Sfx.plano(self, "recarga_cohete", -4.0)
	_vista.hacer("recarga")
	await _vista.termino
	_listo()


func _listo() -> void:
	cargado = true
	cambio.emit(true)


## Lo saca, como si lo acabara de sacar del baúl.
func sacar() -> void:
	_vista.hacer("sacar")
