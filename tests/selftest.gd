extends Node
## Teste automático do ciclo principal. Roda só com:
##   godot --headless --path . -- --selftest
## (o autoload Debug carrega este script quando vê --selftest).

var failures := PackedStringArray()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


# Espera em frames de física (determinístico, mesmo rodando headless mais rápido que o normal)
func _wait(t: float) -> void:
	for i in maxi(roundi(t * Engine.physics_ticks_per_second), 1):
		await get_tree().physics_frame


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok: ", msg)
	else:
		failures.append(msg)
		print("  FALHOU: ", msg)


func _press(action: String, hold: float = 0.05) -> void:
	Input.action_press(action)
	await _wait(hold)
	Input.action_release(action)


func _find_cross() -> Node:
	for c in get_tree().current_scene.get_children():
		if c is DeathCross:
			return c
	return null


func _run() -> void:
	print("SELFTEST: início")
	get_tree().change_scene_to_file("res://tests/test_arena.tscn")
	await get_tree().scene_changed
	await _wait(0.2)
	var p: Player = Game.player
	_check(p != null, "player registrado no Game")
	_check(p.state == Player.State.SPAWN, "começa saindo do túmulo")
	await _wait(1.3)
	_check(p.state == Player.State.NORMAL, "terminou de renascer")
	_check(p.bones.ribs == 2, "começa com 2 costelas")

	# o golpe não segura o movimento
	Input.action_press("move_right")
	await _wait(0.2)
	var v0 := p.velocity.x
	await _press("attack")
	_check(p.is_attacking(), "atacou")
	_check(absf(p.velocity.x - v0) < 5.0, "golpe não segura o movimento (%.0f vs %.0f)" % [p.velocity.x, v0])
	Input.action_release("move_right")
	await _wait(0.4)

	# pular no meio do golpe
	await _press("attack")
	await _press("jump", 0.1)
	_check(p.velocity.y < 0.0, "pula durante o golpe (vy=%.0f)" % p.velocity.y)
	await _wait(1.0)

	# acertar o boneco
	var dummy := get_tree().current_scene.get_node("TrainingDummy")
	p.global_position = dummy.global_position + Vector2(-22, -10)
	p.velocity = Vector2.ZERO
	p._set_facing(1)
	await _wait(0.3)
	var hp0: int = dummy.hp
	await _press("attack")
	await _wait(0.3)
	_check(dummy.hp < hp0, "golpe acerta o boneco (%d -> %d)" % [hp0, dummy.hp])

	# pogo no boneco
	p.global_position = dummy.global_position + Vector2(0, -62)
	p.velocity = Vector2.ZERO
	Input.action_press("move_down")
	await _press("attack")
	await _wait(0.05)
	Input.action_release("move_down")
	_check(p.velocity.y < -100.0, "pogo no boneco (vy=%.0f)" % p.velocity.y)
	await _wait(1.0)

	# trocar o crânio não pode curar
	var cranio: BodyPart = load("res://player/parts/cranio_reforcado.tres")
	p.bones.take_hit()
	var ribs0 := p.bones.ribs
	var max0 := p.bones.max_ribs
	var old := p.loadout.equip(cranio)
	_check(p.bones.max_ribs == max0 + 1 and p.bones.ribs == ribs0, "crânio aumenta o máximo sem encher (%d/%d)" % [p.bones.ribs, p.bones.max_ribs])
	p.loadout.equip(old)
	p.loadout.equip(cranio)
	p.loadout.equip(old)
	_check(p.bones.ribs <= ribs0, "trocar o crânio não cura (%d -> %d)" % [ribs0, p.bones.ribs])
	p.bones.restore_all()

	# pulo duplo só com as Vértebras de Mariposa
	p.global_position = Vector2(300, 20)
	p.velocity = Vector2.ZERO
	await _wait(0.3)
	await _press("jump", 0.2)   # segura o pulo (pulo curto pousa rápido com a gravidade nova)
	await _wait(0.05)
	await _press("jump", 0.05)
	_check(p.velocity.y > -200.0, "sem a coluna certa não tem pulo duplo (vy=%.0f)" % p.velocity.y)
	await _wait(1.0)
	var spine_old := p.loadout.equip(load("res://player/parts/vertebras_mariposa.tres"))
	await _wait(0.1)
	await _press("jump", 0.2)
	await _wait(0.05)
	await _press("jump", 0.05)
	_check(p.velocity.y < -300.0 and p.air_jumps_left == 0, "pulo duplo (vy=%.0f)" % p.velocity.y)
	_check(p.sprite.animation == &"double_jump", "animação do pulo duplo")
	await _wait(0.1)
	await _press("jump", 0.05)
	_check(p.velocity.y > -300.0, "não tem terceiro pulo")
	await _wait(1.2)
	# alcança a plataforma alta
	p.global_position = Vector2(150, 20)
	p.velocity = Vector2.ZERO
	await _wait(0.2)
	Input.action_press("jump")
	await _wait(0.3)
	Input.action_release("jump")
	await _wait(0.02)
	await _press("jump", 0.3)
	await _wait(0.8)
	_check(p.is_on_floor() and p.global_position.y < -50.0, "subiu na plataforma alta (y=%.0f)" % p.global_position.y)
	p.loadout.equip(spine_old)
	p.global_position = Vector2(60, 20)
	await _wait(0.5)

	# crânio muda a cor dos olhos
	var vigia: BodyPart = load("res://player/parts/cranio_vigia.tres")
	var skull_old := p.loadout.equip(vigia)
	var mat := p.sprite.material as ShaderMaterial
	_check(mat != null and mat.get_shader_parameter("enabled") and mat.get_shader_parameter("eye_color") == vigia.eye_color, "olhos mudam de cor com o crânio")
	p.loadout.equip(skull_old)
	_check(not (p.sprite.material as ShaderMaterial).get_shader_parameter("enabled"), "crânio comum volta à brasa vermelha")

	# pegar um osso: vai para a coleção, não equipa sozinho
	var femur: BodyPart = load("res://player/parts/femur_pesado.tres")
	var hud = get_tree().current_scene.get_node("HUD")
	p.global_position = Vector2(60, 20)
	await _wait(0.3)
	_check(Game.owns(femur), "fêmur foi para a coleção")
	_check(p.loadout.get_part(BoneHealth.Bone.ARM) != femur, "pegar não equipa sozinho")
	_check(get_tree().current_scene.get_node_or_null("PickupFemur") == null, "item some do chão")
	hud._toggle_inventory()
	await _wait(0.1)
	_check(get_tree().paused and hud.inventory.visible, "Tab abre o inventário e pausa")
	hud.inventory.equip_part(femur)
	_check(p.loadout.get_part(BoneHealth.Bone.ARM) == femur, "equipa pelo inventário")
	_check(hud.inventory._part_buttons.size() >= 4, "coleção lista os ossos (%d)" % hud.inventory._part_buttons.size())
	hud._toggle_inventory()
	await _wait(0.2)
	_check(not get_tree().paused, "fecha e despausa")

	# Foice do Ceifador: visual, golpe e cura
	var foice: BodyPart = load("res://player/parts/foice_ceifador.tres")
	Game.collect_part(foice)
	hud.inventory.equip_part(foice)
	var atlas := (p.sprite.sprite_frames.get_frame_texture(&"idle", 0) as AtlasTexture).atlas
	_check(atlas == foice.sprite_sheet, "foice troca o sprite do esqueleto")
	_check(p._damage() == 3, "foice dá +2 de dano (%d)" % p._damage())
	p.bones.ribs = 0
	p.bones.ribs_changed.emit(0, p.bones.max_ribs)
	var dummy2 := get_tree().current_scene.get_node("TrainingDummy")
	p.global_position = dummy2.global_position + Vector2(-26, -10)
	p.velocity = Vector2.ZERO
	p._set_facing(1)
	await _wait(0.3)
	for i in 6:
		await _press("attack")
		await _wait(0.35)
	_check(p.slash.texture == foice.slash_texture, "golpe da foice usa o efeito próprio")
	_check(p.bones.ribs == 1, "6 acertos com a foice curam 1 costela (%d)" % p.bones.ribs)
	hud.inventory.equip_part(load("res://player/parts/braco_comum.tres"))
	_check((p.sprite.sprite_frames.get_frame_texture(&"idle", 0) as AtlasTexture).atlas == p.sprite_sheet, "voltar ao braço comum volta o visual")
	p.bones.restore_all()

	# magias: golpe enche a brasa; K gasta 33 e solta a magia do braço
	_check(p.ember > 0, "acertos enchem a brasa (%d)" % p.ember)
	p.add_ember(-p.ember)
	await _press("spell")
	_check(p.cast_timer <= 0.0 and p.ember == 0, "sem brasa não conjura")
	p.add_ember(99)
	# boneco novo e resistente (o da arena já quebrou com a foice)
	var dummy3: Node2D = load("res://props/training_dummy.tscn").instantiate()
	dummy3.position = Vector2(260, 30)
	get_tree().current_scene.add_child(dummy3)
	dummy3.hp = 999
	dummy2 = dummy3
	p.global_position = dummy2.global_position + Vector2(-80, -10)
	p.velocity = Vector2.ZERO
	p._set_facing(1)
	await _wait(0.4)
	var hp_a: int = dummy2.hp
	await _press("spell")
	_check(p.ember == 66, "magia gasta 33 de brasa (%d)" % p.ember)
	_check(p.sprite.animation == &"cast", "animação de conjurar")
	await _wait(0.6)
	_check(dummy2.hp < hp_a, "osso arremessado acerta de longe (%d -> %d)" % [hp_a, dummy2.hp])
	hud.inventory.equip_part(foice)
	await _wait(0.5)
	p.global_position = dummy2.global_position + Vector2(-150, -10)
	p.velocity = Vector2.ZERO
	p._set_facing(1)
	await _wait(0.4)
	var hp_b: int = dummy2.hp
	await _press("spell")
	await _wait(0.8)
	_check(dummy2.hp < hp_b, "corte espectral da foice acerta bem longe (%d -> %d)" % [hp_b, dummy2.hp])
	hud.inventory.equip_part(load("res://player/parts/femur_pesado.tres"))
	await _wait(0.5)
	p.global_position = dummy2.global_position + Vector2(-60, -10)
	p.velocity = Vector2.ZERO
	await _wait(0.4)
	var hp_c: int = dummy2.hp
	await _press("spell")
	await _wait(0.6)
	_check(dummy2.hp < hp_c, "tremor do fêmur corre pelo chão (%d -> %d)" % [hp_c, dummy2.hp])
	hud.inventory.equip_part(load("res://player/parts/braco_comum.tres"))
	p.bones.restore_all()
	dummy3.queue_free()
	await _wait(0.5)

	# ossada: E -> ajoelha, arranca a costela, +1 costela máxima
	var corpse: RibCorpse = load("res://world/rib_corpse.tscn").instantiate()
	corpse.pickup_id = "teste_ossada"
	corpse.position = Vector2(p.global_position.x + 40, 30)
	get_tree().current_scene.add_child(corpse)
	p.global_position.x = corpse.position.x - 10
	p.velocity = Vector2.ZERO
	await _wait(0.3)
	var max_r := p.bones.max_ribs
	await _press("interact")
	await _wait(0.2)
	_check(p.state == Player.State.CUTSCENE, "interagir com a ossada inicia a cena")
	await _wait(6.0)
	_check(p.state == Player.State.NORMAL, "cena da costela termina")
	_check(p.bones.max_ribs == max_r + 1, "ganhou uma costela da ossada (%d -> %d)" % [max_r, p.bones.max_ribs])
	_check(corpse.taken and Game.pickups.has("teste_ossada"), "ossada fica sem a costela (persistente)")
	_check(corpse.sprite.frame == 1, "sprite da ossada sem a costela")
	await _press("interact")
	await _wait(0.2)
	_check(p.state == Player.State.NORMAL, "ossada vazia não repete a cena")

	# caixão: E -> pula para dentro, cura, acende a fogueira e salva; mexer -> sai
	Game.save_enabled = true
	Game.save_path = "user://selftest_save.json"
	var coffin: Coffin = load("res://world/coffin.tscn").instantiate()
	coffin.coffin_id = "caixao_teste"
	coffin.position = Vector2(p.global_position.x + 50, 30)
	get_tree().current_scene.add_child(coffin)
	p.global_position.x = coffin.position.x - 40
	p.velocity = Vector2.ZERO
	await _wait(0.3)
	p.bones.ribs = 1
	p.bones.ribs_changed.emit(1, p.bones.max_ribs)
	_check(not coffin.lit and coffin.fire.frame == 4, "fogueira começa apagada")
	await _press("interact")
	await _wait(2.0)
	_check(p.state == Player.State.RESTING, "descansa dentro do caixão")
	_check(p.bones.ribs == p.bones.max_ribs, "descansar cura as costelas (%d)" % p.bones.ribs)
	_check(coffin.lit and Game.bench == "caixao_teste", "acende a fogueira e vira o ponto de renascer")
	_check(FileAccess.file_exists(Game.save_path), "descansar salva o jogo")
	await _wait(1.5)
	await _press("move_right", 0.1)
	await _wait(0.6)
	_check(p.state == Player.State.NORMAL and p.is_on_floor(), "andar tira ele do caixão")
	# save -> load devolve o estado
	var frag_before := Game.fragments
	Game.add_fragments(55)
	Game.save_game()
	Game.add_fragments(-Game.fragments)
	_check(Game.load_game() and Game.fragments == frag_before + 55 and Game.bench == "caixao_teste",
		"carregar o save devolve fragmentos e o caixão (%d)" % Game.fragments)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path))
	Game.save_enabled = false
	Game.bench = ""
	coffin.queue_free()
	await _wait(0.2)

	# espinhos machucam
	var spikes := get_tree().current_scene.get_node("Spikes")
	var ribs_before := p.bones.ribs
	p.global_position = spikes.global_position + Vector2(0, -12)
	await _wait(0.2)
	_check(p.bones.ribs < ribs_before, "espinho machuca (%d -> %d costelas)" % [ribs_before, p.bones.ribs])
	await _wait(1.2)

	# morrer, deixar a cruz e renascer
	for c in get_tree().current_scene.get_children():   # fragmentos soltos do boneco
		if c is Shard:
			c.queue_free()
	await _wait(0.1)
	Game.add_fragments(-Game.fragments)
	Game.add_fragments(12)
	p.global_position = Vector2(170, 0)
	await _wait(0.4)
	p.bones.kill()
	_check(p.is_dead(), "morreu")
	_check(Game.has_cross() and Game.cross.fragments == 12, "cruz guardou os 12 fragmentos")
	_check(Game.fragments == 0, "fragmentos zerados ao morrer")
	await get_tree().scene_changed
	await _wait(0.3)
	p = Game.player
	_check(p != null and p.state == Player.State.SPAWN, "renasce saindo do túmulo")
	var cross := _find_cross()
	_check(cross != null, "cruz aparece onde morreu")
	if cross:
		_check(absf(cross.global_position.y - 30.0) < 1.0, "cruz apoiada no chão (y=%.1f)" % cross.global_position.y)
	await _wait(1.3)

	# quebrar a cruz e recuperar os fragmentos
	if cross:
		p.global_position = cross.global_position + Vector2(-20, -10)
		p.velocity = Vector2.ZERO
		p._set_facing(1)
		await _wait(0.3)
		for i in 3:
			await _press("attack")
			await _wait(0.4)
		_check(not Game.has_cross(), "cruz quebrou em 3 golpes")
		await _wait(1.6)
		_check(Game.fragments == 12, "recuperou os fragmentos (%d)" % Game.fragments)

	# morrer de novo sem quebrar a cruz: a antiga some
	Game.add_fragments(5)
	Game.player.bones.kill()
	await get_tree().scene_changed
	await _wait(0.3)
	_check(Game.cross.fragments == 17, "nova cruz com 17 fragmentos")
	Game.player.bones.kill()
	await get_tree().scene_changed
	await _wait(0.3)
	_check(Game.cross.fragments == 0, "morrer de novo perde a cruz antiga")
	var count := 0
	for c in get_tree().current_scene.get_children():
		if c is DeathCross:
			count += 1
	_check(count == 1, "só existe uma cruz")

	print("SELFTEST: %s" % ("TUDO OK" if failures.is_empty() else "%d falha(s)" % failures.size()))
	get_tree().quit(0 if failures.is_empty() else 1)
