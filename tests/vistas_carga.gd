extends SceneTree
## El menú (con la carta) y la pantalla de carga al entrar al museo. Fotos en
## capturas/carga_NN.png.
## Ejecutar con ventana:  Godot_console --path . -s tests/vistas_carga.gd

var _n: int = 0


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var juego: Node = root.get_node("Juego")
	var habia: bool = juego.carta_entregada()
	juego.entregar_carta()
	change_scene_to_file(juego.ESCENA_MENU)
	await _foto(1.2)
	if not habia:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(juego.ARCHIVO_PROGRESO))
	load("res://scripts/mision.gd").set("saltar_intro", true)
	load("res://scripts/carga.gd").call("ir_a", juego.ESCENA_MISION)
	for i: int in 16:
		await _foto(0.25)
	quit()


func _foto(espera: float) -> void:
	await create_timer(espera, true, false, true).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://capturas/carga_%02d.png" % _n)
	_n += 1
