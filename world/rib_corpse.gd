class_name RibCorpse
extends Node2D
## Ossada de outro esqueleto. Chegue perto e aperte E: o seu esqueleto se ajoelha,
## quebra uma costela dela e encaixa no próprio peito (+1 costela máxima).
## Rara de propósito. O estado (já pegou ou não) sobrevive à morte.

@export var pickup_id := ""   ## vazio = usa o caminho do nó

var taken := false
var _player: Player

@onready var sprite: Sprite2D = $Sprite2D
@onready var area: Area2D = $Area2D
@onready var prompt: Label = $Prompt


func _ready() -> void:
	add_to_group("map_items")
	if pickup_id == "":
		pickup_id = str(get_path())
	taken = Game.pickups.has(pickup_id)
	sprite.frame = 1 if taken else 0
	prompt.visible = false
	prompt.add_theme_font_override("font", UIFonts.body())
	area.body_entered.connect(_on_enter)
	area.body_exited.connect(_on_exit)
	if not taken:
		_soft_glow()


func interact(p: Player) -> void:
	if taken:
		return
	taken = true
	Game.pickups[pickup_id] = null
	prompt.visible = false
	p.remove_interactable(self)
	p.take_rib_from(self)


## Chamado pelo esqueleto no meio da cena.
func break_rib() -> void:
	sprite.frame = 1
	var t := create_tween()
	sprite.modulate = Color(2, 2, 2)
	t.tween_property(sprite, "modulate", Color.WHITE, 0.3)
	var p := CPUParticles2D.new()
	p.texture = preload("res://art/world/chip.png")
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.gravity = Vector2(0, 400)
	p.position = Vector2(4, -10)
	add_child(p)
	p.emitting = true


func _on_enter(body: Node) -> void:
	if taken or not body is Player:
		return
	_player = body
	_player.add_interactable(self)
	prompt.visible = true


func _on_exit(body: Node) -> void:
	if body == _player:
		_player.remove_interactable(self)
		_player = null
		prompt.visible = false


# Brilho fraquinho na costela que dá para tirar (para chamar a atenção sem gritar)
func _soft_glow() -> void:
	var g := Sprite2D.new()
	g.texture = LightTex.radial()
	g.scale = Vector2(0.35, 0.25)
	g.position = Vector2(4, -10)
	g.modulate = Color(1.0, 0.85, 0.6, 0.0)
	g.z_index = -1
	add_child(g)
	var t := g.create_tween().set_loops()
	t.tween_property(g, "modulate:a", 0.35, 1.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(g, "modulate:a", 0.05, 1.4).set_trans(Tween.TRANS_SINE)
	g.set_meta("loop", t)
	tree_exiting.connect(t.kill)
