extends Node
## Teste de travessia do mapa principal: põe o esqueleto antes de cada salto
## importante, aperta os botões de verdade e confere onde ele cai.
##   godot --headless --path . -- --maptest

const T := 16
var failures := PackedStringArray()
var p: Player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(cond: bool, msg: String) -> void:
	print("  ", "ok: " if cond else "FALHOU: ", msg)
	if not cond:
		failures.append(msg)


# pés no topo do tile (tx, ty_floor)
func _feet(tx: float, ty_floor: int) -> Vector2:
	return Vector2(tx * T + T / 2.0, ty_floor * T - 10.0)


func _jump(start: Vector2, dir: int, run_frames: int, double: bool, hold: int = 40) -> void:
	p.global_position = start
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	await _frames(20)
	var move := "move_right" if dir > 0 else "move_left"
	if dir != 0:
		Input.action_press(move)
	await _frames(run_frames)
	Input.action_press("jump")
	await _frames(hold)
	Input.action_release("jump")
	if double:
		await _frames(2)
		Input.action_press("jump")
		await _frames(hold)
		Input.action_release("jump")
	var air := 0
	while air < 360:
		await _frames(1)
		air += 1
		if p.is_on_floor() and air > 4:
			break
	Input.action_release(move)
	await _frames(10)


func _on(tx0: int, tx1: int, ty_floor: int) -> bool:
	var x := p.global_position.x
	var feet_y := p.global_position.y + 10.0
	return p.is_on_floor() and x >= tx0 * T - 6 and x <= (tx1 + 1) * T + 6 and absf(feet_y - ty_floor * T) < 3.0


# Aperta uma tecla "de verdade" (passa pelo _input da HUD)
func _key(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(4)
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)
	await _frames(4)


func _run() -> void:
	print("MAPTEST: início")
	await _frames(240)   # sai do túmulo
	p = Game.player
	var mariposa: BodyPart = load("res://player/parts/vertebras_mariposa.tres")
	var comum: BodyPart = load("res://player/parts/coluna_comum.tres")

	_check(p.is_on_floor() and p.state == Player.State.NORMAL, "começa em pé no cemitério")

	await _jump(_feet(13, 26), 1, 6, false)
	_check(_on(15, 18, 22), "sobe na rocha da costela (x=%.0f y=%.0f)" % [p.global_position.x, p.global_position.y])

	await _jump(_feet(27, 26), 1, 8, false)
	_check(_on(30, 33, 23), "chão do cemitério -> plataforma da caverna")

	await _jump(_feet(44, 28), 1, 10, false)
	_check(_on(50, 51, 28), "fosso: pula até o pilar do meio")
	await _jump(_feet(51, 28), 1, 10, false)
	_check(_on(56, 84, 28), "fosso: do pilar para o outro lado")

	await _jump(_feet(73, 28), 0, 0, false)
	_check(_on(71, 74, 24), "poço: chão -> 1ª plataforma")
	await _jump(_feet(74, 24), 1, 14, false)
	_check(_on(79, 82, 20), "poço: 1ª -> 2ª plataforma")
	await _jump(_feet(79, 20), -1, 14, false)
	_check(_on(71, 74, 16), "poço: 2ª -> 3ª plataforma")
	await _jump(_feet(74, 16), 1, 14, false)
	_check(_on(79, 82, 12), "poço: 3ª -> 4ª plataforma")
	await _jump(_feet(82, 12), 1, 8, false)
	_check(_on(85, 119, 10), "poço: sai no corredor de cima")

	await _jump(_feet(90, 10), 1, 10, false)
	_check(_on(96, 119, 10) and p.bones.ribs == p.bones.max_ribs, "corredor: pula os espinhos sem se machucar")

	p.loadout.equip(comum)
	await _jump(_feet(106, 10), 0, 0, true)
	_check(not _on(105, 108, 4), "beiral do Rei Caído NÃO dá sem pulo duplo")
	p.loadout.equip(mariposa)
	await _jump(_feet(106, 10), 0, 0, true)
	_check(_on(105, 108, 4), "beiral do Rei Caído com pulo duplo (atravessa a plataforma por baixo)")

	p.loadout.equip(comum)
	await _jump(_feet(39, 19), 1, 4, true)
	_check(not _on(42, 48, 13), "prateleira alta da caverna NÃO dá sem pulo duplo")
	p.loadout.equip(mariposa)
	await _jump(_feet(39, 19), 1, 4, true)
	_check(_on(42, 48, 13), "prateleira alta da caverna com pulo duplo")
	p.loadout.equip(comum)

	await _jump(_feet(119, 10), 1, 10, false)
	var landed_y := p.global_position.y
	_check(p.is_on_floor() and landed_y > 10 * T, "corredor -> desce para o santuário (y=%.0f)" % landed_y)

	# volta: santuário -> plataformas -> corredor, só com pulo simples
	await _jump(_feet(126, 26), -1, 4, false)
	_check(_on(121, 124, 22), "volta: chão do santuário -> plataforma baixa")
	await _jump(_feet(124, 22), 1, 10, false)
	_check(_on(126, 129, 18), "volta: plataforma baixa -> do meio")
	await _jump(_feet(126, 18), -1, 10, false)
	_check(_on(121, 124, 14), "volta: do meio -> plataforma alta")
	await _jump(_feet(121, 14), -1, 8, false)
	_check(_on(85, 119, 10), "volta: plataforma alta -> corredor")

	await _jump(_feet(136, 26), 1, 6, false)
	_check(_on(138, 142, 24), "sobe no altar da foice")

	# mapa e regiões
	_check(Game.discovered.has("Cemitério"), "título do Cemitério apareceu ao começar")
	_check(Game.discovered.size() >= 7, "regiões descobertas pelo caminho (%d)" % Game.discovered.size())
	var seen := Game.explored_for(get_tree().current_scene)
	var ones := 0
	for b in seen:
		ones += b
	_check(ones > seen.size() / 3, "mapa revelado ao explorar (%d de %d tiles)" % [ones, seen.size()])
	var hud = get_tree().current_scene.get_node("HUD")
	await _key("map")
	_check(hud.menu.is_open() and hud.menu.tab == 1 and get_tree().paused, "M abre o mapa e pausa")
	await _key("tab_left")
	_check(hud.menu.tab == 0 and hud.inventory.visible, "Q troca para OSSOS")
	await _key("tab_right")
	_check(hud.menu.tab == 1, "E volta para o MAPA")
	await _key("map")
	await _frames(30)
	_check(not hud.menu.visible and not get_tree().paused, "M de novo fecha")

	print("MAPTEST: %s" % ("TUDO OK" if failures.is_empty() else "%d falha(s)" % failures.size()))
	get_tree().quit(0 if failures.is_empty() else 1)
