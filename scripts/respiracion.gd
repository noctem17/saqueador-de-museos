class_name Respiracion
extends SkeletonModifier3D
## Le da vida a un personaje encima de la animación que esté haciendo: el pecho sube
## y baja al respirar, los hombros acompañan, y la cabeza se mueve un poco, como
## quien mira alrededor. Es un modificador del esqueleto (nodo nativo de Godot): se
## aplica DESPUÉS de la animación, así que sirve con cualquiera de ellas.
## Sin esto, en las escenas quietas los personajes parecían estatuas.

@export var pecho: String = "Spine2"
@export var cuello: String = "Neck"
@export var cabeza: String = "Head"
@export var hombros: Array[String] = ["LeftShoulder", "RightShoulder"]
@export var ritmo: float = 0.24          ## Respiraciones por segundo.
@export var fuerza_pecho: float = 1.8    ## Grados.
@export var fuerza_cabeza: float = 3.5   ## Grados.

var _semilla: float = 0.0


func _ready() -> void:
	_semilla = randf() * 100.0


func _process_modification() -> void:
	var esq: Skeleton3D = get_skeleton()
	if esq == null:
		return
	var t: float = Time.get_ticks_msec() / 1000.0 + _semilla
	var respiro: float = sin(t * TAU * ritmo)
	_girar(esq, pecho, Vector3.RIGHT, deg_to_rad(fuerza_pecho) * respiro)
	for h: String in hombros:
		_girar(esq, h, Vector3.FORWARD, deg_to_rad(0.8) * respiro * (1.0 if h.begins_with("Left") else -1.0))
	# La cabeza: dos ondas lentas que no coinciden, para que no se note el patrón.
	var mirar: float = sin(t * 0.37) * 0.7 + sin(t * 0.91 + 1.3) * 0.3
	var asentir: float = sin(t * 0.53 + 0.7) * 0.6 + respiro * 0.4
	_girar(esq, cuello, Vector3.UP, deg_to_rad(fuerza_cabeza) * mirar)
	_girar(esq, cabeza, Vector3.RIGHT, deg_to_rad(fuerza_cabeza * 0.5) * asentir)


## Gira un hueso un poco, en su propio espacio, sobre lo que ya puso la animación.
func _girar(esq: Skeleton3D, hueso: String, eje: Vector3, angulo: float) -> void:
	var i: int = esq.find_bone(hueso)
	if i < 0:
		return
	var actual: Quaternion = esq.get_bone_pose_rotation(i)
	esq.set_bone_pose_rotation(i, actual * Quaternion(eje, angulo))
