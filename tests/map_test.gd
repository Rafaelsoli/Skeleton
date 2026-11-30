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


const X := 200   # o ossuário começa na coluna 200 (o cemitério vem antes)


# Segura para a direita pulando de vez em quando (subir degraus de 1 tile)
func _climb(dir: int, frames: int, stop_x: float) -> void:
	var move := "move_right" if dir > 0 else "move_left"
	Input.action_press(move)
	for i in frames:
		if p.global_position.x * dir > stop_x * dir and p.is_on_floor():
			break
		if i % 24 == 0:
			Input.action_press("jump")
		elif i % 24 == 12:
			Input.action_release("jump")
		await _frames(1)
	Input.action_release("jump")
	Input.action_release(move)
	await _frames(30)


func _walk(dir: int, frames: int) -> void:
	var move := "move_right" if dir > 0 else "move_left"
	Input.action_press(move)
	await _frames(frames)
	Input.action_release(move)
	await _frames(40)


func _run() -> void:
	print("MAPTEST: início")
	await _frames(240)   # sai do túmulo
	p = Game.player
	var mariposa: BodyPart = load("res://player/parts/vertebras_mariposa.tres")
	var comum: BodyPart = load("res://player/parts/coluna_comum.tres")

	_check(p.is_on_floor() and p.state == Player.State.NORMAL, "começa em pé no cemitério")
	_check(absf(p.global_position.x - 9.5 * T) < 24.0, "começa no túmulo do cemitério (x=%.0f)" % p.global_position.x)

	# ---- cemitério ----
	await _jump(_feet(28, 23), 1, 10, false)
	_check(_on(30, 34, 21), "Covas Rasas: sobe no montinho")
	await _jump(_feet(38, 26), 1, 4, false)
	_check(_on(40, 60, 23), "Covas Rasas: sai da cova aberta")
	await _jump(_feet(59, 23), 1, 4, false)
	_check(_on(61, 62, 21), "Colina: 1º degrau (x=%.1f y=%.1f)" % [p.global_position.x / T, (p.global_position.y + 10) / T])
	await _jump(_feet(62, 21), 1, 6, false)
	_check(_on(65, 66, 21), "Colina: pula o poço do túnel")
	await _jump(_feet(66, 21), 1, 10, false)
	_check(_on(67, 70, 19), "Colina: 2º degrau")
	await _jump(_feet(70, 19), 1, 10, false)
	_check(_on(71, 84, 17), "Colina: topo")
	p.global_position = _feet(63.5, 21)
	p.velocity = Vector2.ZERO
	await _frames(90)
	_check(_on(62, 86, 29), "cai no Túnel das Raízes pelo poço")
	p.global_position = _feet(85, 29)
	await _frames(20)
	await _climb(1, 400, 92.5 * T)
	_check(p.is_on_floor() and p.global_position.x > 92 * T and absf(p.global_position.y + 10.0 - 23 * T) < 3.0,
		"sai do túnel pelos degraus da ravina (x=%.0f y=%.0f)" % [p.global_position.x, p.global_position.y])
	p.bones.restore_all()
	await _jump(_feet(95, 23), 1, 10, false)
	_check(_on(98, 102, 23) and p.bones.ribs == p.bones.max_ribs, "Valas: pula a cova com estacas")
	await _jump(_feet(117, 23), 1, 6, false)
	_check(_on(118, 118, 20), "Mausoléus: degrau do 1º")
	await _jump(_feet(118, 20), 1, 8, false)
	_check(_on(119, 123, 18), "Mausoléus: telhado do 1º")
	await _jump(_feet(123, 18), 1, 14, false)
	_check(_on(126, 132, 15), "Mausoléus: telhado do 2º (o alto)")
	await _jump(_feet(132, 15), 1, 14, false)
	_check(_on(136, 140, 17), "Mausoléus: telhado do 3º")
	await _jump(_feet(145, 23), 1, 6, false)
	_check(_on(146, 149, 20), "Capela: 1ª plataforma")
	await _jump(_feet(149, 20), 1, 10, false)
	_check(_on(151, 154, 17), "Capela: 2ª plataforma")
	await _jump(_feet(154, 17), 1, 10, false)
	_check(_on(156, 159, 14), "Capela: 3ª plataforma")
	await _jump(_feet(159, 14), 1, 10, false)
	_check(_on(161, 163, 12), "Capela: plataforma do buraco do telhado")
	await _jump(_feet(163, 12), 1, 10, false)
	_check(_on(165, 167, 9), "Capela: sobe no telhado")
	await _walk(1, 50)
	_check(_on(169, 174, 9), "entra na torre do sino")
	await _jump(_feet(170, 9), 1, 8, false)
	_check(_on(171, 174, 6), "torre: 1º andar")
	await _jump(_feet(172, 6), -1, 8, false)
	_check(_on(169, 171, 3), "torre: alto, perto do sino")
	p.global_position = _feet(182, 23)
	p.velocity = Vector2.ZERO
	await _frames(20)
	await _walk(1, 300)
	_check(p.is_on_floor() and p.global_position.x > (X + 2) * T and absf(p.global_position.y + 10.0 - 26 * T) < 3.0,
		"desce a cripta e chega no ossuário (x=%.0f)" % p.global_position.x)

	# ---- ossuário ----
	await _jump(_feet(X + 13, 26), 1, 6, false)
	_check(_on(X + 15, X + 18, 23), "sobe na rocha da costela (x=%.0f y=%.0f)" % [p.global_position.x, p.global_position.y])

	await _jump(_feet(X + 27, 26), 1, 8, false)
	_check(_on(X + 30, X + 33, 23), "cripta -> plataforma da caverna")

	await _jump(_feet(X + 44, 28), 1, 10, false)
	_check(_on(X + 49, X + 52, 28), "fosso: pula até o pilar do meio")
	await _jump(_feet(X + 52, 28), 1, 10, false)
	_check(_on(X + 56, X + 84, 28), "fosso: do pilar para o outro lado")

	await _jump(_feet(X + 73, 28), 0, 0, false)
	_check(_on(X + 71, X + 74, 25), "poço: chão -> 1ª plataforma")
	await _jump(_feet(X + 74, 25), 1, 10, false)
	_check(_on(X + 77, X + 80, 22), "poço: 1ª -> 2ª plataforma")
	await _jump(_feet(X + 77, 22), -1, 10, false)
	_check(_on(X + 71, X + 74, 19), "poço: 2ª -> 3ª plataforma")
	await _jump(_feet(X + 74, 19), 1, 10, false)
	_check(_on(X + 77, X + 80, 16), "poço: 3ª -> 4ª plataforma")
	await _jump(_feet(X + 80, 16), 0, 0, false)
	_check(_on(X + 79, X + 82, 13), "poço: 4ª -> 5ª plataforma")
	await _jump(_feet(X + 82, 13), 1, 8, false)
	_check(_on(X + 85, X + 119, 10), "poço: sai no corredor de cima")

	p.bones.restore_all()
	await _jump(_feet(X + 90, 10), 1, 14, false)
	_check(_on(X + 96, X + 119, 10) and p.bones.ribs == p.bones.max_ribs, "corredor: pula os espinhos sem se machucar")

	p.loadout.equip(comum)
	await _jump(_feet(X + 106, 10), 0, 0, true)
	_check(not _on(X + 105, X + 108, 4), "beiral do Rei Caído NÃO dá sem pulo duplo")
	p.loadout.equip(mariposa)
	await _jump(_feet(X + 106, 10), 0, 0, true)
	_check(_on(X + 105, X + 108, 4), "beiral do Rei Caído com pulo duplo (atravessa a plataforma por baixo)")

	p.loadout.equip(comum)
	await _jump(_feet(X + 39, 20), 1, 4, true, 28)
	_check(not _on(X + 42, X + 48, 13), "prateleira alta da caverna NÃO dá sem pulo duplo")
	p.loadout.equip(mariposa)
	await _jump(_feet(X + 39, 20), 1, 4, true, 28)
	_check(_on(X + 42, X + 48, 13), "prateleira alta da caverna com pulo duplo")
	p.loadout.equip(comum)

	await _jump(_feet(X + 119, 10), 1, 10, false)
	var landed_y := p.global_position.y
	_check(p.is_on_floor() and landed_y > 10 * T, "corredor -> desce para o santuário (y=%.0f)" % landed_y)

	# volta: santuário -> plataformas -> corredor, só com pulo simples
	await _jump(_feet(X + 126, 26), -1, 4, false)
	_check(_on(X + 121, X + 124, 22), "volta: chão do santuário -> plataforma baixa")
	await _jump(_feet(X + 124, 22), 1, 10, false)
	_check(_on(X + 126, X + 129, 18), "volta: plataforma baixa -> do meio")
	await _jump(_feet(X + 126, 18), -1, 10, false)
	_check(_on(X + 121, X + 124, 14), "volta: do meio -> plataforma alta")
	await _jump(_feet(X + 121, 14), -1, 8, false)
	_check(_on(X + 85, X + 119, 10), "volta: plataforma alta -> corredor")

	await _jump(_feet(X + 136, 26), 1, 6, false)
	_check(_on(X + 138, X + 142, 24), "sobe no altar da foice")

	# mapa e regiões
	_check(Game.discovered.has("Portão do Cemitério"), "título do Portão do Cemitério apareceu ao começar")
	_check(Game.discovered.size() >= 14, "regiões descobertas pelo caminho (%d)" % Game.discovered.size())
	var seen := Game.explored_for(get_tree().current_scene)
	var ones := 0
	for b in seen:
		ones += b
	_check(ones > seen.size() / 4, "mapa revelado ao explorar (%d de %d tiles)" % [ones, seen.size()])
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
