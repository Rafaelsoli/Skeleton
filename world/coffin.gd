class_name Coffin
extends Node2D
## Ponto de salvamento: um caixão com uma fogueira ao lado (o "banco" do Hollow Knight).
## [E] perto dele: o esqueleto pula para dentro, a fogueira acende (na 1ª vez), as costelas
## e os ossos voltam e o jogo é salvo. Morrendo, ele renasce no último caixão em que descansou.
## A origem do nó fica no chão, no meio do caixão; a fogueira fica à direita.

const FIRE_TEX := preload("res://art/cemetery/campfire.png")

@export var coffin_id := ""          ## vazio = usa o caminho do nó (único na fase)
@export var fire_offset := Vector2(34, 0)

var lit := false
var _player: Player
var _t := 0.0
var _light: PointLight2D
var _embers: CPUParticles2D
var _crackle: AudioStreamPlayer2D

@onready var back: Sprite2D = $Back
@onready var front: Sprite2D = $Front
@onready var fire: Sprite2D = $Fire
@onready var area: Area2D = $Area2D
@onready var prompt: Label = $Prompt


func _ready() -> void:
	add_to_group("coffin")
	add_to_group("map_items")
	if coffin_id == "":
		coffin_id = str(get_path())
	lit = Game.lit_fires.has(coffin_id)
	fire.position = fire_offset
	prompt.visible = false
	prompt.add_theme_font_override("font", UIFonts.body())
	area.body_entered.connect(_on_enter)
	area.body_exited.connect(_on_exit)

	_light = PointLight2D.new()
	_light.texture = LightTex.radial()
	_light.texture_scale = 2.4
	_light.color = Color(1.0, 0.62, 0.32)
	_light.position = fire_offset + Vector2(0, -10)
	add_child(_light)

	_embers = CPUParticles2D.new()
	_embers.texture = preload("res://art/fx/ember.png")
	_embers.amount = 10
	_embers.lifetime = 1.6
	_embers.position = fire_offset + Vector2(0, -10)
	_embers.direction = Vector2.UP
	_embers.spread = 25.0
	_embers.initial_velocity_min = 12.0
	_embers.initial_velocity_max = 28.0
	_embers.gravity = Vector2(4, -6)
	_embers.color = Color(1.0, 0.6, 0.3, 0.9)
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.emission_rect_extents = Vector2(4, 1)
	_embers.z_index = 3
	add_child(_embers)

	_crackle = AudioStreamPlayer2D.new()
	var stream := load("res://audio/sfx/fire_loop.wav") as AudioStreamWAV
	if stream:
		stream = stream.duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		_crackle.stream = stream
	_crackle.bus = &"SFX"
	_crackle.volume_db = -12.0
	_crackle.max_distance = 260.0
	_crackle.position = fire_offset
	add_child(_crackle)
	_apply_lit()


func _process(delta: float) -> void:
	_t += delta
	if lit:
		fire.frame = int(_t * 10.0) % 4
		_light.energy = 1.25 * (0.84 + 0.16 * sin(_t * 11.0) * sin(_t * 6.7 + 1.3))


## Onde o centro do esqueleto fica sentado dentro do caixão.
func sit_position() -> Vector2:
	return global_position + Vector2(4, -12)


## Onde ele para antes de pular para dentro (do lado de onde veio).
func stand_position(from_x: float) -> Vector2:
	var side := -1.0 if from_x < global_position.x else 1.0
	return global_position + Vector2(side * 30.0 if side < 0 else 14.0, -10)


func interact(p: Player) -> void:
	if p.state != Player.State.NORMAL:
		return
	prompt.visible = false
	p.rest_at(self)


## Chamado pelo esqueleto quando se acomoda: cura, acende a fogueira e salva.
func rest(p: Player) -> bool:
	var first := not lit
	if first:
		light_fire()
	p.bones.restore_all()
	Game.rest_at(coffin_id)
	return first


func light_fire() -> void:
	lit = true
	Game.lit_fires[coffin_id] = true
	_apply_lit()
	Sfx.play(&"fire_light", 0.0, 0.0)
	var burst := CPUParticles2D.new()
	burst.texture = preload("res://art/fx/ember.png")
	burst.one_shot = true
	burst.amount = 30
	burst.lifetime = 1.0
	burst.explosiveness = 0.9
	burst.direction = Vector2.UP
	burst.spread = 50.0
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 110.0
	burst.gravity = Vector2(0, 40)
	burst.color = Color(1.0, 0.7, 0.35)
	burst.position = fire_offset + Vector2(0, -8)
	burst.z_index = 3
	add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)
	_light.energy = 3.0
	fire.scale = Vector2(1.4, 1.6)
	create_tween().tween_property(fire, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func open_lid() -> void:
	if back.frame == 1:
		return
	back.frame = 1
	Sfx.play(&"coffin_open", -2.0)
	_puff()


func close_lid() -> void:
	back.frame = 0


## Renascendo aqui: tampa fechada que se abre com poeira.
func wake() -> void:
	back.frame = 0
	await get_tree().create_timer(0.55).timeout
	open_lid()


func _puff() -> void:
	var p := CPUParticles2D.new()
	p.texture = preload("res://art/world/dust.png")
	p.one_shot = true
	p.amount = 12
	p.lifetime = 0.6
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(16, 1)
	p.position = Vector2(0, -12)
	p.direction = Vector2.UP
	p.spread = 60.0
	p.initial_velocity_min = 15.0
	p.initial_velocity_max = 40.0
	p.gravity = Vector2(0, 30)
	p.color = Color(1, 1, 1, 0.7)
	p.z_index = 3
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _apply_lit() -> void:
	fire.frame = 0 if lit else 4
	_light.visible = lit
	_embers.emitting = lit
	if lit and _crackle.stream and is_inside_tree() and not _crackle.playing:
		_crackle.play()
	prompt.text = "[E] descansar" if lit else "[E] acender e descansar"


func _on_enter(body: Node) -> void:
	if not body is Player:
		return
	_player = body
	_player.add_interactable(self)
	prompt.visible = _player.state == Player.State.NORMAL


func _on_exit(body: Node) -> void:
	if body == _player:
		_player.remove_interactable(self)
		_player = null
		prompt.visible = false
