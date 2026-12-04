extends SceneTree
## Foto del menú con el panel de Opciones abierto: capturas/opciones.png.

func _initialize() -> void:
	change_scene_to_file("res://escenas/menu.tscn")
	for i: int in 10:
		await process_frame
	current_scene.call("_abrir_opciones")
	for i: int in 20:
		await process_frame
	root.get_texture().get_image().save_png("res://capturas/opciones.png")
	quit()
