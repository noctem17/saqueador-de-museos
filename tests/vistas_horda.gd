extends Node3D
## Modo horda: Mostro en la plaza, las oleadas llegan y él dispara solo al enemigo
## más cercano. Fotos en capturas/horda_NN.png. Ejecutar:  Godot_console --path . tests/vistas_horda.tscn

var _m: Mision
var _foto: int = 0


func _ready() -> void:
	Mision.saltar_intro = true
	_m = Mision.new()
	add_child(_m)
	await get_tree().process_frame
	for g: Node in get_tree().get_nodes_in_group("guardias"):
		g.queue_free()
	var j: Jugador = _m.jugador
	Juego.alarma = true
	j.cambiar_a_mostro(_m.mapa.spawn_mostro, Vector3(0, 0, 60))
	j.cambiar_arma("escopeta" if "escopeta" in OS.get_cmdline_user_args() else "pistola")
	j.activar_camara()
	Juego.control_bloqueado = false
	_m.horda = Horda.new()
	_m.add_child(_m.horda)
	_m.horda.empezar(_m)
	var bajas_antes: int = 0
	var fin: int = Time.get_ticks_msec() + 75000
	var t_foto: int = 0
	while Time.get_ticks_msec() < fin:
		await get_tree().physics_frame
		j.vida = maxi(j.vida, 30)   # Que no se muera en la prueba.
		var objetivo: Guardia = null
		var mejor: float = 1e9
		for g: Node in get_tree().get_nodes_in_group("guardias"):
			var gg := g as Guardia
			if gg.estado == Guardia.Estado.MUERTO:
				continue
			var d: float = gg.global_position.distance_to(j.global_position)
			if d < mejor:
				mejor = d
				objetivo = gg
		if objetivo and mejor < 7.0 and not "pasivo" in OS.get_cmdline_user_args():
			var cab: Vector3 = objetivo.global_position + Vector3.UP * 1.2
			j.look_at(Vector3(cab.x, j.global_position.y, cab.z), Vector3.UP)
			var piv: Node3D = j.get_child(1)
			var o: Vector3 = j.punto_cabeza()
			piv.rotation.x = atan2(cab.y - o.y, Vector2(cab.x - o.x, cab.z - o.z).length())
			if j._enfriar_disparo <= 0.0 and not j.recargando():
				if j.balas <= 0:
					j._iniciar_recarga()
				else:
					j.disparar()
		if Time.get_ticks_msec() - t_foto > 2500:
			t_foto = Time.get_ticks_msec()
			if "pasivo" in OS.get_cmdline_user_args():
				# Vista desde afuera, para ver a los zombies llegar.
				var c := Camera3D.new()
				add_child(c)
				c.global_position = j.global_position + Vector3(3.5, 3.0, 4.5)
				c.look_at(j.global_position + Vector3.UP)
				c.make_current()
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://capturas/horda_%02d.png" % _foto)
				c.queue_free()
				j.activar_camara()
			else:
				get_viewport().get_texture().get_image().save_png("res://capturas/horda_%02d.png" % _foto)
			_foto += 1
			var z: int = 0
			var c: int = 0
			for g: Node in get_tree().get_nodes_in_group("guardias"):
				if g is Horda.Zombie and (g as Guardia).estado != Guardia.Estado.MUERTO: z += 1
				if g is Horda.Curandero and (g as Guardia).estado != Guardia.Estado.MUERTO: c += 1
			for g: Node in get_tree().get_nodes_in_group("guardias"):
				if g is Horda.Zombie and (g as Guardia).estado != Guardia.Estado.MUERTO:
					var zz := g as Horda.Zombie
					print("   Z pos ", zz.global_position.snapped(Vector3.ONE * 0.1), " dist ", snappedf(zz.global_position.distance_to(j.global_position), 0.1), " vel ", zz.velocity.snapped(Vector3.ONE * 0.1), " grita ", snappedf(zz._gritando, 0.1), " sin_avance ", snappedf(zz._sin_avance, 0.1), " fin ", zz._agente.is_navigation_finished())
			print("t=%ds oleada %d zombies %d curanderos %d bajas %d vida %d botiquines %d FPS %d" % [_foto * 2.5, _m.horda.oleada, z, c, _m.get("_bajas_mostro"), j.vida, _m.find_children("*", "Area3D", false, false).filter(func(n: Node) -> bool: return n is Horda.Botiquin).size(), Engine.get_frames_per_second()])
	get_tree().quit()
