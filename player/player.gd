class_name Player
extends CharacterBody2D
## O esqueleto do Ossuário.
##
## Cena (player/player.tscn):
## Player (CharacterBody2D)        <- este script, grupo "player"
## ├── CollisionShape2D
## ├── Visual (Node2D)             <- o AnimatedSprite2D é criado aqui por código
## ├── AttackHitbox (Hitbox)       <- o golpe (máscara: EnemyHurtbox)
## ├── Hurtbox (Hurtbox)           <- onde o esqueleto apanha (camada: PlayerHurtbox)
## └── Camera2D (PlayerCamera)
##
## O golpe NÃO trava o personagem: ele roda "por cima" do movimento,
## então dá para andar, pular e dar dash (que cancela o golpe) enquanto ataca.

signal died
signal ember_changed(value: int, maximum: int)   ## brasa (energia das magias)

@export_group("Movimento")
@export var speed := 160.0
@export var accel := 1100.0               ## arranque no chão (~0,16 s até a velocidade máxima)
@export var turn_accel := 2600.0           ## virar para o outro lado no chão (derrapa um tiquinho)
@export var friction := 1300.0             ## parar no chão (escorrega ~1/2 tile)
@export var air_accel := 1000.0            ## no ar o corpo carrega o embalo
@export var air_friction := 480.0
@export var hard_landing := 0.75           ## fração da queda máxima que conta como queda pesada
@export var landing_lag := 0.11            ## depois de uma queda pesada anda devagar esse tempo

@export_group("Pulo")
@export var jump_velocity := -600.0
@export var gravity := 2450.0
@export var fall_gravity_mult := 1.6
@export var max_fall_speed := 780.0
@export var jump_cut := 0.35
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.12
@export var double_jump_mult := 0.9         ## força do pulo no ar (Vértebras de Mariposa)

@export_group("Dash")
@export var dash_speed := 440.0
@export var dash_time := 0.16
@export var dash_cooldown := 0.45
@export var dash_ease_out := 0.35          ## parte final do dash que desacelera suave (0 = para seco)

@export_group("Ataque")
@export var attack_time := 0.24             ## duração do golpe (animação)
@export var attack_active_ratio := 0.55     ## parte do golpe em que o hitbox está ligado
@export var attack_cooldown := 0.08
@export var attack_buffer_time := 0.12
@export var attack_damage := 1
@export var attack_move_mult := 1.0         ## 1 = o golpe não segura o movimento
@export var hitbox_offset := 22.0           ## distância do centro do corpo até o golpe
@export var hitbox_size := Vector2(28, 28)
@export var recoil_speed := 110.0           ## empurrão para trás ao acertar de lado
@export var pogo_velocity := -480.0         ## impulso ao acertar para baixo

@export_group("Visual")
@export var sprite_sheet: Texture2D = preload("res://art/player_sheet.png")
@export var sprite_offset := Vector2(0, 0)  ## alinha os pés do sprite com a colisão
@export var dash_ghost_interval := 0.055    ## rastro do dash (0 = desliga)
@export var squash_amount := 0.22           ## "amassa" ao cair (0 = desliga)

@export_group("Magia")
@export var ember_max := 99                 ## brasa máxima (3 cargas)
@export var ember_per_hit := 11             ## brasa ganha por golpe que acerta
@export var spell_cost := 33
@export var spell_cooldown := 0.35
@export var cast_time := 0.28               ## pose de conjurar (anda devagar enquanto isso)
@export var slam_speed := 620.0             ## Tremor no ar: velocidade da queda

@export_group("Vitalidade")
@export var starting_ribs := 2              ## costelas iniciais (absorvem golpes)

@export_group("Dano")
@export var hurt_time := 0.25
@export var knockback := Vector2(220.0, -270.0)
@export var invincible_time := 1.0

@export_group("Penalidades de ossos quebrados")
@export var arm_broken_reach_mult := 0.6
@export var arm_broken_attack_time_mult := 1.5
@export var spine_broken_jump_mult := 0.8
@export var spine_broken_speed_mult := 0.85
## coluna quebrada também desativa o dash

enum State { NORMAL, DASH, HURT, SPAWN, DEAD, SLAM, CUTSCENE, RESTING }

# Sprite sheet: quadros de 32x32, uma animação por linha (gerada por art/tools/make_player.py).
# [nome, linha, quantidade de quadros, fps, repete?]
const FRAME_SIZE := Vector2i(32, 32)
const FEET_Y := 10.0   # distância do centro até os pés
const WINGS := preload("res://art/fx/double_jump_wings.png")
const DJ_RING := preload("res://art/fx/double_jump_ring.png")
const DUST := preload("res://art/world/dust.png")
const SLASH := preload("res://art/fx/slash.png")
const HIT_SPARK := preload("res://art/fx/hit_spark.png")
const FX_FRAMES := 4
const ANIMS := [
	[&"idle", 0, 6, 6.0, true],
	[&"run", 1, 8, 14.0, true],
	[&"jump", 2, 3, 12.0, false],
	[&"fall", 3, 3, 8.0, true],
	[&"attack_side", 4, 4, 16.0, false],
	[&"attack_up", 5, 4, 16.0, false],
	[&"attack_down", 6, 4, 16.0, false],
	[&"dash", 7, 5, 30.0, false],
	[&"hurt", 8, 2, 10.0, false],
	[&"death", 9, 6, 9.0, false],
	[&"double_jump", 10, 6, 20.0, false],
	[&"rise", 11, 8, 9.0, false],
	[&"cast", 12, 4, 16.0, false],
	[&"kneel", 13, 3, 8.0, false],
	[&"take_rib", 14, 4, 6.0, false],
	[&"apex", 15, 2, 8.0, false],
	[&"land", 16, 2, 14.0, false],
]

var state: State = State.NORMAL
var facing := 1
var last_safe_position := Vector2.ZERO   ## último lugar firme no chão (para a cruz)

var coyote_timer := 0.0
var jump_buffer := 0.0
var can_cut_jump := false
var dash_timer := 0.0
var dash_cd := 0.0
var air_dash_available := true
var air_jumps_left := 0
var attack_timer := 0.0          # > 0: animação do golpe tocando
var attack_active_timer := 0.0   # > 0: hitbox do golpe ligado
var attack_cd := 0.0
var attack_buffer := 0.0
var attack_dir := Vector2.RIGHT
var hurt_timer := 0.0
var invincible_timer := 0.0
var ghost_timer := 0.0
var land_timer := 0.0     # > 0: segurando a pose de aterrissagem
var land_lag := 0.0       # > 0: amortecendo uma queda pesada (anda devagar)
var ember := 0
var _rest_coffin: Node2D = null
var _rest_wait := 0.0
var spell_cd := 0.0
var cast_timer := 0.0

var bones := BoneHealth.new()
var loadout := BodyLoadout.new()
var interactables: Array[Node] = []
var sprite: AnimatedSprite2D
var slash: Sprite2D
var slash_tween: Tween
var _heal_hits := 0
var _last_ribs := -1
var glow: PointLight2D
var squash_tween: Tween

@onready var visual: Node2D = $Visual
@onready var attack_hitbox: Hitbox = $AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var camera: PlayerCamera = $Camera2D


func _ready() -> void:
	add_to_group("player")
	add_child(bones)
	add_child(loadout)
	loadout.load_from(Game.equipped)
	bones.reset(_max_ribs())
	bones.died.connect(_on_died)
	loadout.part_changed.connect(_on_part_changed)

	var rect := RectangleShape2D.new()
	rect.size = hitbox_size
	attack_shape.shape = rect
	attack_hitbox.active = false
	attack_hitbox.landed.connect(_on_attack_landed)
	hurtbox.hurt.connect(_on_hurt)

	_build_sprite()
	_build_slash()
	sprite.frame_changed.connect(_on_sprite_frame)
	bones.bone_broken.connect(_on_bone_broken_sfx)
	bones.ribs_changed.connect(_on_ribs_changed_sfx)
	_last_ribs = bones.ribs
	_build_glow()
	_apply_eye_color()
	last_safe_position = global_position
	Game.register_player(self)


func _physics_process(delta: float) -> void:
	_tick_timers(delta)

	match state:
		State.NORMAL: _state_normal(delta)
		State.DASH: _state_dash(delta)
		State.HURT: _state_hurt(delta)
		State.SPAWN, State.DEAD, State.CUTSCENE: _state_passive(delta)
		State.SLAM: _state_slam(delta)
		State.RESTING: _state_resting(delta)

	var fall_speed := velocity.y
	var was_on_floor := is_on_floor()
	move_and_slide()

	if is_on_floor() and not was_on_floor and state in [State.NORMAL, State.HURT]:
		_on_landed(fall_speed)
	if is_on_floor():
		air_dash_available = true
		air_jumps_left = _max_air_jumps()
		if state == State.NORMAL:
			last_safe_position = global_position
	_update_animation(delta)


func is_dead() -> bool:
	return state == State.DEAD


func is_attacking() -> bool:
	return attack_timer > 0.0


# ---------- ESTADOS ----------

func _state_normal(delta: float) -> void:
	var move_mult := attack_move_mult if is_attacking() else 1.0
	if cast_timer > 0.0:
		move_mult = 0.35
	if land_lag > 0.0:
		move_mult *= 0.35
	_handle_horizontal(delta, move_mult)
	_handle_gravity(delta)
	_handle_jump(delta)

	if Input.is_action_just_pressed("dash") and _can_dash():
		_start_dash()
	elif Input.is_action_just_pressed("spell") and can_cast():
		_cast_spell()
	elif attack_buffer > 0.0 and attack_cd <= 0.0 and cast_timer <= 0.0:
		_start_attack()

	if Input.is_action_just_pressed("interact"):
		_interact()


func _state_dash(delta: float) -> void:
	dash_timer -= delta
	# no chão, os pés levantam poeira a cada passada
	if is_on_floor() and int((dash_time - dash_timer) / 0.04) != int((dash_time - dash_timer - delta) / 0.04):
		_spawn_dust(1)
	# velocidade cheia e, no finzinho, desacelera suave até a velocidade de corrida
	var t := 1.0 - clampf(dash_timer / dash_time, 0.0, 1.0)
	var spd := dash_speed
	if dash_ease_out > 0.0 and t > 1.0 - dash_ease_out:
		var k := (t - (1.0 - dash_ease_out)) / dash_ease_out
		spd = lerpf(dash_speed, _speed(), 1.0 - pow(1.0 - k, 3.0))
	velocity = Vector2(facing * spd, 0.0)
	if dash_timer <= 0.0:
		var dir := Input.get_axis("move_left", "move_right")
		velocity.x = dir * _speed() if dir != 0.0 else facing * _speed() * 0.5
		state = State.NORMAL


func _state_hurt(delta: float) -> void:
	hurt_timer -= delta
	_handle_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, friction * 0.5 * delta)
	if hurt_timer <= 0.0:
		state = State.NORMAL


# Renascendo ou morto: só gravidade, sem controle.
func _state_passive(delta: float) -> void:
	_handle_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _tick_timers(delta: float) -> void:
	dash_cd = maxf(dash_cd - delta, 0.0)
	spell_cd = maxf(spell_cd - delta, 0.0)
	cast_timer = maxf(cast_timer - delta, 0.0)
	land_timer = maxf(land_timer - delta, 0.0)
	land_lag = maxf(land_lag - delta, 0.0)
	attack_cd = maxf(attack_cd - delta, 0.0)
	attack_buffer = maxf(attack_buffer - delta, 0.0)
	# o ataque fica "guardado" mesmo durante o dano/dash e sai assim que der
	if state != State.DEAD and state != State.SPAWN and Input.is_action_just_pressed("attack"):
		attack_buffer = attack_buffer_time
	if attack_timer > 0.0:
		attack_timer -= delta
	if attack_active_timer > 0.0:
		attack_active_timer -= delta
		if attack_active_timer <= 0.0:
			attack_hitbox.active = false
	_update_invincibility(delta)


# ---------- STATUS ATUAIS (base + partes equipadas + ossos quebrados) ----------

func _speed() -> float:
	var s := speed * loadout.mult(&"speed_mult", bones)
	if not bones.is_intact(BoneHealth.Bone.SPINE):
		s *= spine_broken_speed_mult
	return s


func _jump_vel() -> float:
	var j := jump_velocity * loadout.mult(&"jump_mult", bones)
	if not bones.is_intact(BoneHealth.Bone.SPINE):
		j *= spine_broken_jump_mult
	return j


func _max_air_jumps() -> int:
	return int(loadout.bonus(&"extra_jumps", bones))   # coluna quebrada = sem pulo duplo


## Fragmentos ganhos de um caco (Crânio Faminto multiplica).
func fragment_gain(value: int) -> int:
	return roundi(value * loadout.mult(&"fragment_mult", bones))


func eye_color() -> Color:
	return loadout.get_part(BoneHealth.Bone.SKULL).eye_color


func _apply_eye_color() -> void:
	EyeColor.apply(sprite, eye_color())
	if glow:
		glow.color = EyeColor.visible_color(eye_color()).lerp(Color(1, 0.9, 0.8), 0.55)


# Luzinha em volta do esqueleto (aparece nas fases escuras, com CanvasModulate)
func _build_glow() -> void:
	glow = PointLight2D.new()
	glow.texture = LightTex.radial()
	glow.texture_scale = 1.3
	glow.energy = 0.75
	glow.position = Vector2(0, -2)
	add_child(glow)


func can_dash_now() -> bool:
	return bones.is_intact(BoneHealth.Bone.SPINE) and dash_cd <= 0.0 \
		and (is_on_floor() or air_dash_available)


func _can_dash() -> bool:
	return can_dash_now()


func _reach() -> float:
	var r := hitbox_offset * loadout.mult(&"reach_mult", bones)
	if not bones.is_intact(BoneHealth.Bone.ARM):
		r *= arm_broken_reach_mult
	return r


func _attack_duration() -> float:
	var t := attack_time / loadout.mult(&"attack_speed_mult", bones)
	if not bones.is_intact(BoneHealth.Bone.ARM):
		t *= arm_broken_attack_time_mult
	return t


func _damage() -> int:
	return attack_damage + int(loadout.bonus(&"damage_bonus", bones))


# ---------- VITALIDADE ----------

func _max_ribs() -> int:
	return starting_ribs + Game.extra_ribs + int(loadout.bonus(&"ribs_bonus", bones))


func _on_part_changed(slot: BoneHealth.Bone, part: BodyPart) -> void:
	Game.equipped[slot] = part
	bones.set_max_ribs(_max_ribs())   # trocar parte não enche costelas
	if slot == BoneHealth.Bone.SKULL:
		_apply_eye_color()
	if slot == BoneHealth.Bone.ARM:
		_heal_hits = 0
		_refresh_sprite_frames()
	if is_on_floor():
		air_jumps_left = _max_air_jumps()


## Chamado pelo item de costela: +1 costela máxima, já cheia.
func add_rib_upgrade() -> void:
	Game.extra_ribs += 1
	bones.set_max_ribs(_max_ribs(), true)


# ---------- AÇÕES ----------

func _start_dash() -> void:
	_cancel_attack()
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		_set_facing(int(signf(dir)))
	state = State.DASH
	Sfx.play(&"dash", -2.0)
	dash_timer = dash_time
	dash_cd = dash_cooldown
	ghost_timer = 0.0
	land_timer = 0.0
	if not is_on_floor():
		air_dash_available = false
	else:
		_spawn_dust(6)
	can_cut_jump = false
	_squash(1.22, 0.86, 0.22)
	# a animação dura exatamente o dash (antecipa, explode, desliza, freia)
	var length := sprite.sprite_frames.get_frame_count(&"dash") / sprite.sprite_frames.get_animation_speed(&"dash")
	sprite.play(&"dash")
	sprite.frame = 0
	sprite.speed_scale = length / maxf(dash_time, 0.01)


func _get_attack_dir() -> Vector2:
	if Input.is_action_pressed("move_up"):
		return Vector2.UP
	# golpe para baixo só no ar (no chão, "baixo + ataque" bate para a frente)
	if Input.is_action_pressed("move_down") and not is_on_floor():
		return Vector2.DOWN
	return Vector2(facing, 0.0)


func _start_attack() -> void:
	attack_buffer = 0.0
	attack_dir = _get_attack_dir()
	var duration := _attack_duration()
	attack_timer = duration
	attack_active_timer = duration * attack_active_ratio
	attack_cd = duration + attack_cooldown

	var reach := _reach()
	attack_hitbox.position = attack_dir * reach
	attack_hitbox.damage = _damage()
	attack_hitbox.active = true
	_show_slash(reach, duration)
	_play_attack_anim(duration)
	var legendary := loadout.get_part(BoneHealth.Bone.ARM).legendary
	Sfx.play(&"swing_scythe" if legendary else &"swing", -3.0, 0.1, 1.0 / maxf(duration / attack_time, 0.5))


func _cancel_attack() -> void:
	attack_timer = 0.0
	attack_active_timer = 0.0
	attack_hitbox.active = false
	_hide_slash()


# ---------- INTERAÇÃO (itens no chão, alavancas...) ----------

func add_interactable(node: Node) -> void:
	if node not in interactables:
		interactables.append(node)


func remove_interactable(node: Node) -> void:
	interactables.erase(node)


# Interage só com o mais próximo (antes, dois itens juntos trocavam ao mesmo tempo).
func _interact() -> void:
	var best: Node2D = null
	for n in interactables:
		if is_instance_valid(n) and (best == null or \
				n.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = n
	if best:
		best.interact(self)


# ---------- MORTE E RENASCIMENTO ----------

## Sai do túmulo: sem controle até a animação acabar.
func start_rise() -> void:
	state = State.SPAWN
	velocity = Vector2.ZERO
	_set_facing(1)
	sprite.play(&"rise")
	reset_physics_interpolation()   # teleportou: não "deslizar" até o túmulo
	camera.snap()


func _on_died() -> void:
	state = State.DEAD
	_cancel_attack()
	velocity.x = 0.0
	hurtbox.set_deferred("monitorable", false)
	sprite.speed_scale = 1.0
	sprite.play(&"death")
	Sfx.play(&"death", 0.0, 0.0)
	visual.modulate.a = 1.0
	HitStop.stop(0.2, 0.1)
	camera.shake(6.0, 0.35)
	died.emit()
	Game.player_died(self)


func _on_animation_finished() -> void:
	if state == State.SPAWN and sprite.animation == &"rise":
		state = State.NORMAL


# ---------- DANO ----------

func _is_invulnerable() -> bool:
	return state in [State.DASH, State.SPAWN, State.DEAD, State.SLAM, State.CUTSCENE, State.RESTING] \
		or invincible_timer > 0.0


func _on_hurt(hitbox: Hitbox) -> void:
	take_damage(hitbox.damage, hitbox.global_position)


## Costelas absorvem; depois quebram ossos. Também pode ser chamado direto por scripts.
func take_damage(_amount: int, from_position: Vector2) -> void:
	if _is_invulnerable():
		return

	bones.take_hit()  # se for o último osso, chama _on_died
	if state == State.DEAD:
		return

	invincible_timer = invincible_time
	hurt_timer = hurt_time
	_cancel_attack()
	state = State.HURT
	can_cut_jump = false

	var dir := signf(global_position.x - from_position.x)
	if dir == 0.0:
		dir = -facing
	velocity = Vector2(dir * knockback.x, knockback.y)
	Sfx.play(&"hurt", 0.0, 0.05)
	HitStop.stop(0.08)
	camera.shake(4.0, 0.2)


func _update_invincibility(delta: float) -> void:
	hurtbox.invincible = _is_invulnerable()
	if invincible_timer > 0.0:
		invincible_timer -= delta
		visual.modulate.a = 0.35 if int(invincible_timer * 16.0) % 2 == 0 else 1.0
	else:
		visual.modulate.a = 1.0


# ---------- COMBATE / GAME FEEL ----------

func _on_attack_landed(target: Hurtbox, damaged: bool) -> void:
	if damaged:
		HitStop.stop(0.05)
		camera.shake(2.0, 0.1)
		_spawn_hit_spark(target)
		_count_heal_hit()
		add_ember(ember_per_hit)   # só o golpe do braço enche a brasa (magias não)
		Sfx.play(&"hit", 0.0, 0.1)

	# pogo: golpe para baixo em qualquer coisa "pogável" (inimigo, boneco, espinho...)
	if attack_dir == Vector2.DOWN and (damaged or target.pogo):
		velocity.y = pogo_velocity
		coyote_timer = 0.0
		can_cut_jump = false        # soltar o pulo não corta o pogo
		dash_cd = 0.0               # como no Hollow Knight: o pogo devolve o dash
		air_dash_available = true
		air_jumps_left = _max_air_jumps()   # e o pulo duplo também
		Sfx.play(&"pogo", -3.0)
	elif damaged and attack_dir.x != 0.0:
		velocity.x = -attack_dir.x * recoil_speed


# ---------- FÍSICA ----------

func _set_facing(dir: int) -> void:
	facing = dir
	visual.scale.x = absf(visual.scale.x) * facing


func _handle_horizontal(delta: float, mult: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	var grounded := is_on_floor()
	if dir != 0.0:
		# durante o golpe a direção fica travada (o arco não "vira" no meio)
		if not is_attacking():
			_set_facing(int(signf(dir)))
		var a := accel if grounded else air_accel
		if grounded and signf(velocity.x) == -signf(dir) and absf(velocity.x) > 40.0:
			a = turn_accel
			if absf(velocity.x) > _speed() * 0.7 and land_timer <= 0.0:
				_spawn_dust(2)   # derrapada
		velocity.x = move_toward(velocity.x, dir * _speed() * mult, a * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, (friction if grounded else air_friction) * delta)


func _handle_gravity(delta: float) -> void:
	var g := gravity
	if velocity.y > 0.0:
		g *= fall_gravity_mult
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)


func _handle_jump(delta: float) -> void:
	if is_on_floor():
		coyote_timer = coyote_time
		can_cut_jump = false
	else:
		coyote_timer -= delta

	if Input.is_action_just_pressed("jump"):
		jump_buffer = jump_buffer_time
	else:
		jump_buffer -= delta

	if jump_buffer > 0.0 and coyote_timer > 0.0:
		velocity.y = _jump_vel()
		jump_buffer = 0.0
		coyote_timer = 0.0
		can_cut_jump = true
		_squash(0.88, 1.12)
		if is_on_floor():
			_spawn_dust(3)   # empurra o chão
		Sfx.play(&"jump", -3.0)
	elif Input.is_action_just_pressed("jump") and coyote_timer <= 0.0 and air_jumps_left > 0 and _max_air_jumps() > 0:
		_double_jump()

	if can_cut_jump and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut
		can_cut_jump = false


func _double_jump() -> void:
	air_jumps_left -= 1
	velocity.y = _jump_vel() * double_jump_mult
	jump_buffer = 0.0
	can_cut_jump = true
	if not is_attacking():
		sprite.speed_scale = 1.0
		sprite.play(&"double_jump")
		sprite.frame = 0
	_spawn_wings()
	Sfx.play(&"double_jump", -2.0)


# ---------- MAGIA (brasa) ----------

func add_ember(amount: int) -> void:
	var before := ember
	ember = clampi(ember + amount, 0, ember_max)
	if ember != before:
		ember_changed.emit(ember, ember_max)
		if ember / spell_cost > before / spell_cost:
			Sfx.play(&"ember_ready", -6.0, 0.0)


func current_spell() -> StringName:
	return loadout.get_part(BoneHealth.Bone.ARM).spell


func can_cast() -> bool:
	return ember >= spell_cost and spell_cd <= 0.0 and current_spell() != &"" \
		and bones.is_intact(BoneHealth.Bone.ARM)


func _spell_damage(base: int) -> int:
	return base + int(loadout.bonus(&"damage_bonus", bones))


func _cast_spell() -> void:
	var spell := current_spell()
	add_ember(-spell_cost)
	spell_cd = spell_cooldown
	_cancel_attack()
	attack_buffer = 0.0
	if spell == &"quake" and not is_on_floor():
		# Tremor no ar: despenca e solta as ondas ao tocar o chão
		state = State.SLAM
		velocity = Vector2(0, slam_speed)
		Sfx.play(&"dash", -4.0, 0.0, 0.7)
		return
	cast_timer = cast_time
	var length := sprite.sprite_frames.get_frame_count(&"cast") / sprite.sprite_frames.get_animation_speed(&"cast")
	sprite.play(&"cast")
	sprite.frame = 0
	sprite.speed_scale = length / cast_time
	velocity.x -= facing * 70.0    # recuo
	if not is_on_floor():
		velocity.y = minf(velocity.y, -60.0)   # paradinha no ar ao conjurar
	await get_tree().create_timer(cast_time * 0.3, false).timeout   # sai no quadro de "soltar"
	if state == State.DEAD:
		return
	match spell:
		&"bone_throw": _spawn_bone_throw()
		&"spectral": _spawn_spectral()
		&"quake": _spawn_quake()


func _state_slam(delta: float) -> void:
	velocity = Vector2(0, slam_speed)
	if is_on_floor():
		state = State.NORMAL
		_spawn_quake()


func _spawn_projectile(p: SpellProjectile, offset: Vector2) -> void:
	p.direction = facing
	var parent := get_parent() as Node2D
	p.position = parent.to_local(global_position + Vector2(offset.x * facing, offset.y))
	parent.add_child(p)


func _spawn_bone_throw() -> void:
	var p := SpellProjectile.new()
	p.texture = preload("res://art/fx/spell_bone.png")
	p.speed = 340.0
	p.max_range = 230.0
	p.damage = _spell_damage(2)
	p.spin = 18.0
	p.hit_size = Vector2(10, 10)
	_spawn_projectile(p, Vector2(12, -2))
	Sfx.play(&"spell_bone", -2.0)
	camera.shake(1.5, 0.1)


func _spawn_spectral() -> void:
	var p := SpellProjectile.new()
	p.texture = preload("res://art/fx/spell_spectral.png")
	p.speed = 300.0
	p.max_range = 330.0
	p.damage = _spell_damage(3)
	p.pierce = true
	p.stops_on_walls = false
	p.hit_size = Vector2(16, 36)
	p.frame_rate = 12.0
	p.trail_color = Color(0.75, 0.5, 1.0, 0.7)
	_spawn_projectile(p, Vector2(16, -2))
	Sfx.play(&"spell_spectral", 0.0)
	camera.shake(2.5, 0.15)
	HitStop.stop(0.04, 0.2)


func _spawn_quake() -> void:
	var parent := get_parent() as Node2D
	for dir in [-1.0, 1.0]:
		var w := Shockwave.new()
		w.direction = dir
		w.damage = _spell_damage(3)
		w.position = parent.to_local(global_position + Vector2(dir * 10, FEET_Y))
		parent.add_child(w)
	_spawn_dust(14)
	_squash(1.3, 0.75, 0.25)
	Sfx.play(&"spell_quake", 0.0, 0.0)
	camera.shake(6.0, 0.3)
	HitStop.stop(0.07, 0.15)


# ---------- DESCANSO NO CAIXÃO (ponto de salvamento) ----------

## Anda até o caixão, pula para dentro e senta. Cura e salva (Coffin.rest).
func rest_at(coffin: Coffin) -> void:
	if state != State.NORMAL or not is_on_floor():
		return
	state = State.CUTSCENE
	_cancel_attack()
	cast_timer = 0.0
	attack_buffer = 0.0
	var stand := coffin.stand_position(global_position.x)
	var guard := 0
	while absf(global_position.x - stand.x) > 2.0 and guard < 240:
		var dir := signf(stand.x - global_position.x)
		_set_facing(int(dir))
		velocity.x = dir * 80.0
		_play(&"run")
		sprite.speed_scale = 0.7
		await get_tree().physics_frame
		guard += 1
	velocity = Vector2.ZERO
	sprite.speed_scale = 1.0
	coffin.open_lid()
	await get_tree().create_timer(0.3).timeout
	# pulinho para dentro do caixão
	_set_facing(1 if coffin.sit_position().x > global_position.x else -1)
	sprite.play(&"jump")
	await _hop_to(coffin.sit_position(), 0.32, 14.0)
	_sit(coffin)
	Sfx.play(&"land", -6.0)
	_squash(1.2, 0.8, 0.2)
	var first: bool = coffin.rest(self)
	visual.modulate = Color(1.8, 1.5, 1.2)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.6)
	Sfx.play(&"heal", -2.0, 0.0)
	_rest_wait = 1.2 if first else 0.5


## Renasce sentado dentro do caixão (depois de morrer ou ao abrir o jogo salvo).
func start_from_coffin(coffin: Coffin) -> void:
	global_position = coffin.sit_position()
	reset_physics_interpolation()
	_sit(coffin)
	_rest_wait = 1.1
	camera.snap()
	coffin.wake()


func _sit(coffin: Coffin) -> void:
	state = State.RESTING
	_rest_coffin = coffin
	velocity = Vector2.ZERO
	_set_facing(1)
	sprite.speed_scale = 1.0
	sprite.play(&"kneel")
	sprite.pause()
	sprite.frame = 1


func _state_resting(delta: float) -> void:
	velocity = Vector2.ZERO
	if _rest_wait > 0.0:
		_rest_wait -= delta
		return
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0 or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("attack") \
			or Input.is_action_just_pressed("dash"):
		_leave_rest(-1 if dir < 0.0 else 1)


func _leave_rest(dir: int) -> void:
	state = State.CUTSCENE
	var coffin := _rest_coffin as Coffin
	_rest_coffin = null
	_set_facing(dir)
	sprite.play(&"jump")
	var ground_y: float = (coffin.global_position.y if coffin else global_position.y + 8.0) - FEET_Y
	var out_x: float = (coffin.global_position.x if coffin else global_position.x) + (54.0 if dir > 0 else -30.0)   # passa da fogueira
	await _hop_to(Vector2(out_x, ground_y), 0.3, 12.0)
	velocity = Vector2(dir * 40.0, 0.0)
	state = State.NORMAL
	_on_landed(max_fall_speed * 0.4)


## Pulo "de cena" em arco até `to` (sem física).
func _hop_to(to: Vector2, time: float, height: float) -> void:
	var from := global_position
	var t := 0.0
	while t < time:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var k := minf(t / time, 1.0)
		global_position = from.lerp(to, k) + Vector2(0, -sin(k * PI) * height)
	global_position = to


# ---------- COSTELA DA OSSADA (cena) ----------

## Anda até a ossada, ajoelha, quebra uma costela dela e encaixa no próprio peito.
func take_rib_from(corpse: Node2D) -> void:
	if state != State.NORMAL:
		return
	state = State.CUTSCENE
	_cancel_attack()
	cast_timer = 0.0
	var side := -1.0 if global_position.x < corpse.global_position.x else 1.0
	var stand_x: float = corpse.global_position.x + side * 18.0
	# caminha até o lado da ossada
	var guard := 0
	while absf(global_position.x - stand_x) > 2.0 and guard < 240:
		var dir := signf(stand_x - global_position.x)
		_set_facing(int(dir))
		velocity.x = dir * 70.0
		_play(&"run")
		sprite.speed_scale = 0.6
		await get_tree().physics_frame
		guard += 1
	velocity.x = 0.0
	_set_facing(int(-side))
	await get_tree().create_timer(0.25).timeout
	# ajoelha
	sprite.speed_scale = 1.0
	sprite.play(&"kneel")
	await sprite.animation_finished
	await get_tree().create_timer(0.2).timeout
	# quebra a costela
	corpse.break_rib()
	Sfx.play(&"bone_break", -2.0, 0.0, 0.85)
	camera.shake(2.0, 0.12)
	HitStop.stop(0.06, 0.1)
	sprite.play(&"take_rib")
	sprite.pause()
	sprite.frame = 0
	await get_tree().create_timer(0.45).timeout
	# a costela sai brilhando da mão, sobe e entra no peito
	sprite.frame = 1
	var rib := Sprite2D.new()
	rib.texture = preload("res://art/hud/rib.png")
	rib.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rib.z_index = 4
	rib.modulate = Color(1.6, 1.5, 1.3)
	_spawn_fx(rib, global_position + Vector2(facing * 8, 2))
	var glow := Sprite2D.new()
	glow.texture = LightTex.radial()
	glow.scale = Vector2(0.3, 0.3)
	glow.modulate = Color(EyeColor.visible_color(eye_color()), 0.7)
	rib.add_child(glow)
	glow.show_behind_parent = true
	var t := rib.create_tween()
	t.tween_property(rib, "position:y", rib.position.y - 16.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(rib, "rotation", TAU, 0.6)
	await t.finished
	await get_tree().create_timer(0.15).timeout
	var chest := (get_parent() as Node2D).to_local(global_position + Vector2(1, 2))
	t = rib.create_tween()
	t.tween_property(rib, "position", chest, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(rib, "scale", Vector2(0.4, 0.4), 0.22)
	await t.finished
	rib.queue_free()
	# encaixou!
	sprite.frame = 2
	visual.modulate = Color(2.2, 2.0, 1.8)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.5)
	_rib_burst()
	Sfx.play(&"rib_take", 0.0, 0.0)
	camera.shake(3.0, 0.2)
	HitStop.stop(0.12, 0.05)
	add_rib_upgrade()
	Game.rib_gained.emit(bones.max_ribs)
	Game.save_game()
	await get_tree().create_timer(0.5).timeout
	sprite.frame = 3
	await get_tree().create_timer(0.6).timeout
	sprite.speed_scale = 1.0
	state = State.NORMAL


func _rib_burst() -> void:
	var p := CPUParticles2D.new()
	p.texture = preload("res://art/fx/ember.png")
	p.one_shot = true
	p.amount = 24
	p.lifetime = 0.8
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.gravity = Vector2(0, -30)
	p.color = EyeColor.visible_color(eye_color()).lerp(Color.WHITE, 0.3)
	p.z_index = 4
	_spawn_fx(p, global_position + Vector2(0, 2))
	p.emitting = true
	p.finished.connect(p.queue_free)


# ---------- GAME FEEL: PESO ----------

func _on_landed(fall_speed: float) -> void:
	var k := clampf(fall_speed / max_fall_speed, 0.0, 1.0)
	if k > 0.3:
		_squash(1.0 + squash_amount * k * 1.2, 1.0 - squash_amount * k * 1.2, 0.22)
		_spawn_dust(int(4 + 10 * k))
		Sfx.play(&"land", lerpf(-10.0, 1.0, k))
		camera.kick(Vector2(0, 1.0 + 3.0 * k))   # a câmera "afunda" com o peso
		if state == State.NORMAL and not is_attacking():
			land_timer = 0.12 + 0.08 * k
			sprite.speed_scale = 1.0
			sprite.play(&"land")
		if k >= hard_landing:
			land_lag = landing_lag
			velocity.x *= 0.4
	else:
		Sfx.play(&"step", -3.0, 0.12)
	if k > 0.95:
		camera.shake(2.5, 0.12)


# Estica/amassa o sprite mantendo os pés no chão
func _squash(sx: float, sy: float, time: float = 0.18) -> void:
	if squash_amount <= 0.0:
		return
	if squash_tween:
		squash_tween.kill()
	sprite.scale = Vector2(sx, sy)
	sprite.position.y = FEET_Y * (1.0 - sy)
	squash_tween = create_tween().set_parallel(true)
	squash_tween.tween_property(sprite, "scale", Vector2.ONE, time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	squash_tween.tween_property(sprite, "position:y", 0.0, time)


func _spawn_dust(amount: int) -> void:
	var p := CPUParticles2D.new()
	p.texture = DUST
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(6, 1)
	p.direction = Vector2.UP
	p.spread = 85.0
	p.initial_velocity_min = 35.0
	p.initial_velocity_max = 80.0
	p.gravity = Vector2(0, 90)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.4
	p.color = Color(1, 1, 1, 0.8)
	_spawn_fx(p, global_position + Vector2(0, FEET_Y))
	p.emitting = true
	p.finished.connect(p.queue_free)


# ---------- SONS ligados à animação e aos ossos ----------

# Passos batem com os quadros em que o pé encosta no chão
func _on_sprite_frame() -> void:
	if sprite.animation == &"run" and sprite.frame in [1, 5] and is_on_floor():
		Sfx.play(&"step", -2.5, 0.12)   # quadros em que o corpo afunda no passo


func _on_bone_broken_sfx(bone: BoneHealth.Bone) -> void:
	if bone != BoneHealth.Bone.SKULL:
		Sfx.play(&"bone_break")


func _on_ribs_changed_sfx(current: int, _maximum: int) -> void:
	if _last_ribs >= 0 and current < _last_ribs:
		Sfx.play(&"rib_break")
	_last_ribs = current


# Coloca um efeito no mundo JÁ na posição certa. Precisa ser antes de entrar na cena:
# com a interpolação de física ligada, um nó que entra na origem e depois é movido
# solta as partículas do primeiro quadro lá na origem (era o bug da poeira nos espinhos).
func _spawn_fx(node: Node2D, at: Vector2) -> void:
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var parent := get_parent() as Node2D
	node.position = parent.to_local(at) if parent else at
	get_parent().add_child(node)


# Asas de osso do pulo duplo (a brasa delas tem a cor dos olhos)
# Pulo duplo: asas de costela batem para baixo (empurram o ar) e um anel de impulso
# se abre embaixo dos pés; o anel e o brilho seguem a cor dos olhos.
func _spawn_wings() -> void:
	var w := Sprite2D.new()
	w.texture = WINGS
	w.hframes = 6
	w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	w.flip_h = facing < 0
	w.z_index = -1
	EyeColor.apply(w, eye_color())
	_spawn_fx(w, global_position + Vector2(0, 2))
	var t := w.create_tween()
	t.tween_property(w, "frame", 5, 0.3)
	t.parallel().tween_property(w, "position:y", w.position.y + 7.0, 0.3).set_ease(Tween.EASE_OUT)
	t.tween_property(w, "modulate:a", 0.0, 0.12)
	t.tween_callback(w.queue_free)

	var ring := Sprite2D.new()
	ring.texture = DJ_RING
	ring.hframes = 6
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ring.modulate = EyeColor.visible_color(eye_color()).lerp(Color.WHITE, 0.45)
	_spawn_fx(ring, global_position + Vector2(0, FEET_Y + 1))
	var rt := ring.create_tween()
	rt.tween_property(ring, "frame", 5, 0.26)
	rt.parallel().tween_property(ring, "position:y", ring.position.y + 5.0, 0.26)
	rt.tween_callback(ring.queue_free)

	# pó de osso caindo do impulso
	var p := CPUParticles2D.new()
	p.texture = preload("res://art/world/chip.png")
	p.one_shot = true
	p.amount = 7
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = Vector2.DOWN
	p.spread = 50.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 70.0
	p.gravity = Vector2(0, 300)
	p.color = Color(1, 1, 1, 0.8)
	_spawn_fx(p, global_position + Vector2(0, FEET_Y))
	p.emitting = true
	p.finished.connect(p.queue_free)
	_squash(0.82, 1.2, 0.2)
	camera.kick(Vector2(0, -1.5))


# ---------- SPRITE E ANIMAÇÕES ----------

func _build_sprite() -> void:
	for c in visual.get_children():
		c.queue_free()   # restos de placeholders antigos
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheet.build_frames(_current_sheet(), FRAME_SIZE, ANIMS)
	sprite.offset = sprite_offset
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.add_child(sprite)
	visual.z_index = 1  # o esqueleto aparece na frente de espinhos e objetos
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play(&"idle")


# O braço equipado pode trocar o visual inteiro (ex.: Foice do Ceifador nas costas)
func _current_sheet() -> Texture2D:
	var arm := loadout.get_part(BoneHealth.Bone.ARM)
	return arm.sprite_sheet if arm.sprite_sheet else sprite_sheet


func _refresh_sprite_frames() -> void:
	if sprite == null:
		return
	var anim := sprite.animation
	var frame := sprite.frame
	sprite.sprite_frames = SpriteSheet.build_frames(_current_sheet(), FRAME_SIZE, ANIMS)
	sprite.play(anim)
	sprite.frame = frame


func _play(anim_name: StringName) -> void:
	if sprite.animation != anim_name:
		sprite.speed_scale = 1.0
		sprite.play(anim_name)


func _play_attack_anim(duration: float) -> void:
	var anim_name := &"attack_side"
	if attack_dir == Vector2.UP:
		anim_name = &"attack_up"
	elif attack_dir == Vector2.DOWN:
		anim_name = &"attack_down"
	# a animação se ajusta à duração real do golpe (braço quebrado = mais lento)
	var length := sprite.sprite_frames.get_frame_count(anim_name) / sprite.sprite_frames.get_animation_speed(anim_name)
	sprite.play(anim_name)
	sprite.frame = 0
	sprite.speed_scale = length / maxf(duration, 0.01)


func _update_animation(delta: float) -> void:
	match state:
		State.DEAD, State.SPAWN, State.CUTSCENE, State.RESTING:
			return  # morte / renascer / cenas tocam a própria animação
		State.SLAM:
			_play(&"attack_down")
		State.HURT:
			_play(&"hurt")
		State.DASH:
			_spawn_dash_ghost(delta)   # a animação foi iniciada em _start_dash
		State.NORMAL:
			if is_attacking() or cast_timer > 0.0:
				return  # golpe/magia já tocam a própria animação
			if is_on_floor():
				var running := absf(velocity.x) > 15.0
				if land_timer > 0.0 and not running:
					return  # termina de amortecer a queda
				if running:
					_play(&"run")
					# passada acompanha a velocidade real (acelerando = passos mais curtos)
					sprite.speed_scale = clampf(absf(velocity.x) / maxf(_speed(), 1.0), 0.55, 1.15)
				else:
					_play(&"idle")
			elif sprite.animation == &"double_jump" and sprite.is_playing():
				return  # deixa a cambalhota terminar
			elif velocity.y < -70.0:
				_play(&"jump")
			elif velocity.y < 90.0:
				_play(&"apex")   # flutua um instante no topo do pulo
			else:
				_play(&"fall")


# Rastro do dash: cópias do quadro atual que somem
func _spawn_dash_ghost(delta: float) -> void:
	if dash_ghost_interval <= 0.0:
		return
	ghost_timer -= delta
	if ghost_timer > 0.0:
		return
	ghost_timer = dash_ghost_interval
	var g := Sprite2D.new()
	g.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.offset = sprite_offset
	g.scale = visual.scale
	g.material = sprite.material
	g.modulate = Color(0.8, 0.75, 0.9, 0.32)
	g.z_index = 0
	_spawn_fx(g, global_position)
	var t := g.create_tween()
	t.tween_property(g, "modulate:a", 0.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(g.queue_free)


# ---------- EFEITO VISUAL DO GOLPE ----------

func _build_slash() -> void:
	slash = Sprite2D.new()
	slash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	slash.hframes = FX_FRAMES
	slash.z_index = 2
	slash.visible = false
	add_child(slash)


# Arco animado (art/fx). A arte é desenhada em volta de um centro a 1/6 da largura,
# apontando para a direita; aqui ela gira para a direção do golpe e escala com o alcance.
func _show_slash(reach: float, duration: float) -> void:
	if slash_tween:
		slash_tween.kill()
	var arm := loadout.get_part(BoneHealth.Bone.ARM)
	var tex: Texture2D = arm.slash_texture if arm.slash_texture else SLASH
	var fw := tex.get_width() / float(FX_FRAMES)
	slash.texture = tex
	slash.frame = 0
	slash.offset = Vector2(fw / 3.0, 0)
	var sc := reach / (fw * 0.46)
	slash.scale = Vector2(sc, sc)
	slash.rotation = attack_dir.angle()
	slash.flip_v = facing < 0    # sempre varre "de cima para baixo" na direção que ele olha
	slash.modulate.a = 1.0
	slash.visible = true
	slash_tween = create_tween()
	slash_tween.tween_property(slash, "frame", FX_FRAMES - 1, duration * 0.75)
	slash_tween.tween_property(slash, "modulate:a", 0.0, duration * 0.25)
	slash_tween.tween_callback(slash.hide)


func _hide_slash() -> void:
	if slash_tween:
		slash_tween.kill()
	slash.visible = false


# Estrelinha no ponto do acerto
func _spawn_hit_spark(target: Node2D) -> void:
	var s := Sprite2D.new()
	s.texture = HIT_SPARK
	s.hframes = FX_FRAMES
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = 3
	s.rotation = randf_range(-0.4, 0.4)
	if loadout.get_part(BoneHealth.Bone.ARM).legendary:
		s.modulate = Color(0.85, 0.6, 1.0)
	_spawn_fx(s, attack_hitbox.global_position.lerp(target.global_position, 0.5))
	var t := s.create_tween()
	t.tween_property(s, "frame", FX_FRAMES - 1, 0.16)
	t.tween_callback(s.queue_free)


# Foice do Ceifador: a cada N acertos volta uma costela
func _count_heal_hit() -> void:
	var need := loadout.get_part(BoneHealth.Bone.ARM).hits_to_heal
	if need <= 0 or not bones.is_intact(BoneHealth.Bone.ARM):
		return
	_heal_hits += 1
	if _heal_hits >= need:
		_heal_hits = 0
		if bones.ribs < bones.max_ribs:
			bones.heal_ribs(1)
			Sfx.play(&"heal", -3.0, 0.0)
			var t := create_tween()
			visual.modulate = Color(1.6, 1.2, 2.0)
			t.tween_property(visual, "modulate", Color.WHITE, 0.3)
