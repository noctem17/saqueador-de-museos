extends Node3D
## Fotos del cuarto de vigilancia. Quedan en capturas/oficina_NN.png.
## Ejecutar con ventana:  Godot_console --path . tests/vistas_oficina.tscn
const TOMAS: Array = [
	[Vector3(28.8, 1.7, 27.3), Vector3(25.5, 0.9, 22.6)],
	[Vector3(23.0, 1.7, 23.0), Vector3(28.0, 1.0, 27.5)],
	[Vector3(26.0, 1.3, 24.6), Vector3(26.0, 0.9, 22.4)],
	[Vector3(27.0, 1.7, 24.0), Vector3(22.3, 1.2, 26.5)],
	[Vector3(24.4, 1.2, 24.2), Vector3(26.0, 0.5, 23.85)],
]
func _ready() -> void:
	Mision.saltar_intro = true
	Juego.modo_exploracion = true
	var m := Mision.new()
	add_child(m)
	await get_tree().process_frame
	var cam := Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	for i: int in TOMAS.size():
		cam.global_position = TOMAS[i][0]
		cam.look_at(TOMAS[i][1])
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://capturas/oficina_%02d.png" % i)
	Juego.modo_exploracion = false
	get_tree().quit()
