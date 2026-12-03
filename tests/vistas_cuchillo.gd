extends Node3D
## Fotos del cuchillo mariposa en primera persona: quieto, la inspección que hace
## solo a los 8 segundos y el agarre con la mano izquierda
## y los trucos de la T (CUCHILLO_MODO=agarrar o trucos). Quedan en capturas/cuchillo_NN.png.
## Ejecutar con ventana:  Godot_console --path . tests/vistas_cuchillo.tscn

var _n: int = 0
var _j: Jugador


func _ready() -> void:
	Mision.saltar_intro = true
	var m := Mision.new()
	add_child(m)
	await get_tree().process_frame
	for g: Node in get_tree().get_nodes_in_group("guardias"):
		if OS.get_environment("CON_GUARDIAS") == "": g.process_mode = Node.PROCESS_MODE_DISABLED
	_j = m.jugador
	_j.activar_camara()
	Juego.control_bloqueado = false
	while _j._manos.tipo != "mariposa":
		_j.cambiar_manos()
	DirAccess.make_dir_recursive_absolute("res://capturas")
	var modo: String = OS.get_environment("CUCHILLO_MODO")
	if modo == "agarrar":
		await _foto(3.0)
		for i: int in 8:
			_j._manos.hacer("agarrar" if i % 2 == 0 else "agarrar2")
			for k: int in 4:
				await _foto(0.15)
	elif modo == "trucos":
		await _foto(2.0)
		# Como si se machacara la T: unos seguidos rápido y otros dejándolos terminar.
		for i: int in 6:
			_j._manos.truco()
			await _foto(0.2)
			await _foto(0.2)
		for i: int in 3:
			_j._manos.truco()
			for k: int in 6:
				await _foto(0.3)
	else:
		for i: int in 60:
			await _foto(0.5)
	get_tree().quit()


func _foto(espera: float) -> void:
	await get_tree().create_timer(espera).timeout
	var v: VistaArma = _j._manos
	print("t=%d accion=%s pos=%.2f fin=%.2f cola=%d ocioso=%.1f rap=%.2f" % [_n, v.accion, v._anim.current_animation_position * 24.0, v._fin_tramo * 24.0, v._cola.size(), v._ocioso, v._rapidez])
	get_viewport().get_texture().get_image().save_png("res://capturas/cuchillo_%02d.png" % _n)
	_n += 1
