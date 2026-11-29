extends Node3D
## Fotos de los patios y jardines, con los cuadros por segundo de cada toma.
## Quedan en capturas/jardin_NN.png. Ejecutar con ventana:  Godot_console --path . tests/vistas_jardines.tscn

const TOMAS: Array = [
	# [desde, mira a]
	[Vector3(-12, 1.7, -12), Vector3(-40, 1.5, -40)],    # Patio noroeste, desde la esquina.
	[Vector3(-58, 2.5, -58), Vector3(-25, 1.0, -25)],    # Patio noroeste, al revés.
	[Vector3(30, 8, -12), Vector3(30, 0, -45)],          # Patio noreste, desde arriba.
	[Vector3(-14, 1.7, 9), Vector3(-45, 1.0, 14)],       # Patio de la fuente.
	[Vector3(12, 1.7, 9), Vector3(45, 1.0, 14)],         # Patio oriental.
	[Vector3(0, 3.0, 52), Vector3(30, 1.0, 42)],         # Prados de la entrada desde la calle.
	[Vector3(-20, 1.7, 43), Vector3(-50, 1.0, 42)],      # Prado oeste.
]


func _ready() -> void:
	Mision.saltar_intro = true
	Juego.modo_exploracion = true
	var m := Mision.new()
	add_child(m)
	await get_tree().process_frame
	var cam := Camera3D.new()
	cam.far = 300.0
	add_child(cam)
	cam.make_current()
	DirAccess.make_dir_recursive_absolute("res://capturas")
	for i: int in TOMAS.size():
		cam.global_position = TOMAS[i][0]
		cam.look_at(TOMAS[i][1])
		await get_tree().create_timer(1.2).timeout
		print("jardin_%02d  FPS %d" % [i, Engine.get_frames_per_second()])
		get_viewport().get_texture().get_image().save_png("res://capturas/jardin_%02d.png" % i)
	Juego.modo_exploracion = false
	get_tree().quit()
