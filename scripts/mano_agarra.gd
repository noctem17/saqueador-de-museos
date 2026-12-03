class_name ManoAgarra
extends SkeletonModifier3D
## Mueve la mano izquierda de los brazos del cuchillo mariposa para agarrar algo:
## la estira hacia el frente, cierra los dedos y la recoge hacia el cuerpo. El
## modelo no trae esa animación, así que se hace encima de la que esté sonando
## (este nodo va dentro del Skeleton3D y se aplica después de la animación).
##
## `avance` va de 0 (mano donde la deja la animación) a 1 (mano estirada) y
## `cierre` de 0 (abierta) a 1 (puño). VistaArma los anima con un Tween.

@export var alcance: Vector3 = Vector3(0.11, 0.06, -0.14)   ## Hacia dónde estira, visto desde la cámara.
@export var giro_dedos: float = 85.0                        ## Grados que se doblan los dedos al cerrar.
@export var eje_dedos: Vector3 = Vector3.RIGHT              ## Eje (del hueso) en el que se doblan.

var avance: float = 0.0
var cierre: float = 0.0
var camara: Node3D            ## Para saber qué es "al frente".

var _hombro: int = -1
var _mano: int = -1
var _dedos: Array[int] = []


func _ready() -> void:
	var s: Skeleton3D = get_skeleton()
	for i: int in s.get_bone_count():
		var n: String = s.get_bone_name(i)
		if n.begins_with("mixamorig_LeftShoulder"):
			_hombro = i
		elif n.begins_with("IK_Hand_l"):
			_mano = i
		elif n.begins_with("mixamorig_LeftHand") and not n.contains("end") and not n.begins_with("mixamorig_LeftHand_"):
			_dedos.append(i)


func _process_modification() -> void:
	var s: Skeleton3D = get_skeleton()
	if s == null or _hombro < 0 or _mano < 0 or (avance == 0.0 and cierre == 0.0):
		return
	# El brazo entero (del hombro a la mano) se corre igual, así no se separa.
	var frente: Basis = camara.global_basis if camara else s.global_basis
	var mover: Vector3 = s.global_basis.inverse() * (frente * (alcance * avance))
	for i: int in [_hombro, _mano]:
		var g: Transform3D = s.get_bone_global_pose(i)
		g.origin += mover
		s.set_bone_global_pose(i, g)
	for i: int in _dedos:
		# El pulgar se dobla menos que los otros dedos.
		var grados: float = giro_dedos * (0.5 if s.get_bone_name(i).contains("Thumb") else 1.0)
		var r: Quaternion = s.get_bone_pose_rotation(i)
		s.set_bone_pose_rotation(i, r * Quaternion(eje_dedos, deg_to_rad(grados) * cierre))
