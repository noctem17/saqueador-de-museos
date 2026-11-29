@tool
extends Node3D
## Escena para acomodar a mano la antimamertos en el puño de Polo (el duelo con
## Elcacas, en primera persona).
##
## Cómo usarla en el editor de Godot:
##   1. Abre escenas/ajustar_antimamertos.tscn.
##   2. En el árbol de nodos selecciona "Antimamertos" (dentro de "ManoDerecha").
##      No metas nada dentro de "Brazos": eso es el modelo importado y Godot borra
##      al guardar lo que se le agregue ahí.
##   3. Muévela (W) y gírala (E) con las flechas de colores hasta que quede bien
##      agarrada. Para ver lo mismo que el jugador, selecciona "VistaDelJugador" y
##      marca "Preview" arriba del visor 3D.
##   4. Guarda (Ctrl+S). El juego usa esa posición tal cual (VistaArma.sostener_guardado).
##
## Esta escena no se usa en el juego: solo guarda dónde va el palo.

## Pose de los brazos que se muestra (la de guardia del duelo).
@export var animacion: String = "knife_idle":
	set(v):
		animacion = v
		_posar()
@export_range(0.0, 2.0, 0.05) var momento: float = 0.3:
	set(v):
		momento = v
		_posar()


func _ready() -> void:
	_posar()


func _posar() -> void:
	if not is_inside_tree():
		return
	# La manga negra de la chaqueta de Polo (la misma textura que en el juego).
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://modelos/vista_brazos_manga.png")
	mat.roughness = 0.85
	for m: Node in find_children("ArmsMesh", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = mat
	var ap := find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null or not ap.has_animation(animacion):
		return
	ap.play(animacion)
	ap.seek(momento, true)
	ap.pause()
