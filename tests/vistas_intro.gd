extends Node3D
## La llamada del inicio, con los diálogos avanzando solos cada 2.5 s. Una foto por
## segundo en capturas/intro_NN.png.
## Ejecutar con ventana:  Godot_console --path . tests/vistas_intro.tscn

func _ready() -> void:
	Mision.saltar_intro = false
	Juego.modo_exploracion = false
	var m := Mision.new()
	add_child(m)
	DirAccess.make_dir_recursive_absolute("res://capturas")
	for i: int in 40:
		await get_tree().create_timer(1.0).timeout
		if i % 3 == 2:
			m.hud._esperando_llamada = false
		get_viewport().get_texture().get_image().save_png("res://capturas/intro_%02d.png" % i)
		if not Juego.control_bloqueado:
			print("FIN de la llamada en el segundo ", i)
			break
	get_tree().quit()
