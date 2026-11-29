extends Node3D
## Fotos de las armas en primera persona dentro del museo: quieta, disparando y
## recargando. Quedan en capturas/armas_NN.png.
## Ejecutar con ventana:  Godot_console --path . tests/vistas_armas.tscn

var _n: int = 0


func _ready() -> void:
	Mision.saltar_intro = true
	var m := Mision.new()
	add_child(m)
	await get_tree().process_frame
	for g: Node in get_tree().get_nodes_in_group("guardias"):
		g.process_mode = Node.PROCESS_MODE_DISABLED
	var j: Jugador = m.jugador
	j.cambiar_a_mostro(m.mapa.pos_espada + Vector3(4, 0.1, 6), m.mapa.pos_espada)
	j.activar_camara()
	Juego.control_bloqueado = false
	DirAccess.make_dir_recursive_absolute("res://capturas")
	await _foto(1.2)   # Sacando el arma y quieta.
	await _foto(0.6)
	j.disparar()
	await _foto(0.05)
	await _foto(0.15)
	j.disparar()
	await _foto(0.1)
	j._iniciar_recarga()
	for i: int in 6:
		await _foto(0.3)
	await _foto(0.5)
	get_tree().quit()


func _foto(espera: float) -> void:
	await get_tree().create_timer(espera).timeout
	get_viewport().get_texture().get_image().save_png("res://capturas/armas_%02d.png" % _n)
	_n += 1
