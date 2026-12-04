extends SceneTree
## Fotos de las cartas que conectan con los otros juegos: capturas/carta_*.png.

func _initialize() -> void:
	await process_frame
	for nombre: String in ["nacional", "interceptada"]:
		var c := CartaPantalla.abrir(root, Cartas.NACIONAL if nombre == "nacional" else Cartas.INTERCEPTADA)
		for i: int in 40:
			await process_frame
		root.get_texture().get_image().save_png("res://capturas/carta_%s.png" % nombre)
		c.queue_free()
		await process_frame
	quit()
