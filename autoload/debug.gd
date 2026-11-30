extends Node
## Autoload "Debug": atalhos de teste, só em builds de debug (somem no jogo exportado).
##   R  restaura ossos e costelas
##   F8 mata o esqueleto (testar a morte e a cruz)
##   F9 apaga o save e recomeça do túmulo (ou rode com --novo-jogo)
##   F  +10 fragmentos
## Linha de comando (godot --headless --path . -- <opção>):
##   --selftest     teste geral na arena (tests/test_arena.tscn)
##   --maptest      teste de travessia do mapa principal
##   --build-level  remonta main.tscn a partir de world/levels/ossuario.txt

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	if "--maptest" in OS.get_cmdline_user_args():
		add_child(load("res://tests/map_test.gd").new())
	if "--build-level" in OS.get_cmdline_user_args():
		add_child(load("res://tools/build_level.gd").new())
	if "--selftest" in OS.get_cmdline_user_args():
		add_child(load("res://tests/selftest.gd").new())


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F9:
		Game.reset_game()
		get_tree().reload_current_scene()
		return
	if not Game.has_player() or Game.player.is_dead():
		return
	match event.keycode:
		KEY_R:
			Game.player.bones.restore_all()
		KEY_F8:
			Game.player.bones.kill()
		KEY_F:
			Game.add_fragments(10)
