extends Node

var fallos: int = 0


func revisar(nombre: String, ok: bool) -> void:
	print("%s  %s" % ["OK  " if ok else "FAIL:", nombre])
	if not ok:
		fallos += 1


func _ready() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Juego.ARCHIVO_PROGRESO)
	var copia: Dictionary = {}
	if cfg.has_section("castigo"):
		for k: String in cfg.get_section_keys("castigo"):
			copia[k] = cfg.get_value("castigo", k)
		cfg.erase_section("castigo")
		cfg.save(Juego.ARCHIVO_PROGRESO)

	Juego.castigo_activo = true
	Juego.modo_exploracion = false
	revisar("sin robo al empezar", not Juego.robo_en_curso() and not Juego.fichado())
	Mision.saltar_intro = true
	Mision.sin_elcacas = true
	Mision.sin_horda = true
	var m := Mision.new()
	get_tree().root.add_child(m)
	for i: int in 10:
		await get_tree().process_frame
	revisar("la misión deja anotado el robo en curso", Juego.robo_en_curso())
	revisar("sin fichar, la visión es la normal", is_equal_approx(Vision.ritmo(0.0, 10.0), 0.8))

	# La X de la ventana: pregunta en vez de cerrar.
	Juego._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	revisar("cerrar con el robo a medias pregunta", m.hud._abandono.visible and get_tree().paused)
	(m.hud._abandono.find_children("*", "Button", true, false)[0] as Button).pressed.emit()
	revisar("seguir robando cierra la pregunta", not m.hud._abandono.visible and not get_tree().paused)

	# Abandonar (lo mismo que hace el botón, sin cerrar el juego).
	Juego.abandonar_robo()
	revisar("abandonar deja fichado", Juego.fichado() and not Juego.robo_en_curso())
	revisar("Mostro regaña una vez", Juego.tomar_regano() == 1 and Juego.tomar_regano() == 0)
	m.free()
	await get_tree().process_frame

	m = Mision.new()
	get_tree().root.add_child(m)
	for i: int in 10:
		await get_tree().process_frame
	revisar("la misión siguiente sabe que está fichado", Juego.es_fichado)
	var con: float = Vision.alcance_real(10.0, m.jugador)
	Juego.es_fichado = false
	var sin: float = Vision.alcance_real(10.0, m.jugador)
	Juego.es_fichado = true
	revisar("fichado lo reconocen más rápido", Vision.ritmo(0.0, 10.0) > 0.8 and con > sin)
	# Si lo atrapan sigue fichado; si escapa con algo, ya no.
	Juego.terminar_robo(false)
	revisar("atrapado sigue fichado", Juego.fichado() and not Juego.robo_en_curso())
	Juego.empezar_robo()
	Juego.terminar_robo(true)
	revisar("escapar le quita lo fichado", not Juego.fichado())
	Juego.abandonar_robo()
	Juego.abandonar_robo()
	revisar("cuenta los abandonos", Juego.tomar_regano() == 3)
	m.free()

	cfg = ConfigFile.new()
	cfg.load(Juego.ARCHIVO_PROGRESO)
	if cfg.has_section("castigo"):
		cfg.erase_section("castigo")
	for k: String in copia:
		cfg.set_value("castigo", k, copia[k])
	cfg.save(Juego.ARCHIVO_PROGRESO)
	print("RESULTADO: %d fallos" % fallos)
	get_tree().quit()
