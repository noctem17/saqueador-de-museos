extends Node3D
## La escena de Elcacas con Mostro: se pone a Mostro frente a la espada (como si
## Polo ya hubiera caído), juega sola (V y clic se simulan) y guarda fotos en
## capturas/emostro_NNN.png. Ejecutar:  Godot_console --path . tests/vistas_elcacas_mostro.tscn -- automatica

var _m: Mision
var _n: int = 0
var _foto: int = 0


func _ready() -> void:
	Mision.saltar_intro = true
	_m = Mision.new()
	add_child(_m)
	await get_tree().process_frame
	var j: Jugador = _m.jugador
	Juego.alarma = true
	j.cambiar_a_mostro(_m.mapa.pos_espada + Vector3(2.0, 0.1, 0.5), _m.mapa.pos_espada)
	j.activar_camara()
	Juego.control_bloqueado = false
	Juego.cine_espada_visto = true
	_m.reloj.probar_hora(3 * 60 + 19)
	await get_tree().create_timer(1.0).timeout
	_m.espada.completar(j)
	var fin: int = Time.get_ticks_msec() + 200000
	while Time.get_ticks_msec() < fin:
		var cada: int = 8 if Engine.time_scale < 0.9 else 30
		if _n % cada == 0:
			get_viewport().get_texture().get_image().save_png("res://capturas/emostro_%03d.png" % _foto)
			_foto += 1
		_n += 1
		await get_tree().process_frame
		if _m.espada.robada and not Juego.control_bloqueado:
			await get_tree().create_timer(1.0).timeout
			get_viewport().get_texture().get_image().save_png("res://capturas/emostro_%03d.png" % _foto)
			print("FIN: espada=", _m.espada.robada, " arma=", j.arma, " balas=", j.balas, " carta=", Juego.carta_en_mano)
			break
	get_tree().quit()
