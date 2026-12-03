extends SceneTree
## Prueba del castigo por abandonar el robo. Guarda y restaura la sección
## [castigo] de user://progreso.cfg para no tocar la partida de quien la corra.
## Ejecutar:  Godot_console --headless --path . -s tests/prueba_castigo.gd


func _initialize() -> void:
	_iniciar.call_deferred()


func _iniciar() -> void:
	root.add_child((load("res://tests/prueba_castigo_cuerpo.gd") as Script).new())
