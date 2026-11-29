class_name DeathCross
extends Node2D
## Cruz com os restos do esqueleto, deixada onde ele morreu.
## Quebre com golpes para recuperar os fragmentos que ficaram com ela.
## Se morrer de novo antes, a cruz antiga (e os fragmentos dela) se perdem.

const CHIP := preload("res://art/world/chip.png")

@export var hits_to_break := 3

var _hits := 0
var _broken := false

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	hurtbox.hurt.connect(_on_hurt)
	EyeColor.apply(sprite, Game.cross.get("eye_color", Color(0, 0, 0, 0)))
	# "respira" de leve para chamar atenção
	var t := create_tween().set_loops()
	t.tween_property(sprite, "scale", Vector2(1.0, 1.04), 1.1).set_trans(Tween.TRANS_SINE)
	t.tween_property(sprite, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_SINE)


func _on_hurt(_hitbox: Hitbox) -> void:
	if _broken:
		return
	_hits += 1
	_burst(6)
	Sfx.play(&"cross_hit")
	_shake()
	if _hits >= hits_to_break:
		_break()
	else:
		sprite.frame = mini(_hits, sprite.hframes - 1)


func _break() -> void:
	_broken = true
	hurtbox.set_deferred("monitorable", false)
	_burst(26)
	Sfx.play(&"cross_break", 0.0, 0.0)
	HitStop.stop(0.12)
	Shard.burst(get_parent(), global_position + Vector2(0, -20), Game.take_cross_fragments(), true)
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(3, 3, 3, 1), 0.05)
	t.tween_property(sprite, "modulate:a", 0.0, 0.25)
	await get_tree().create_timer(1.5).timeout
	queue_free()


func _shake() -> void:
	var t := create_tween()
	sprite.modulate = Color(2.5, 2.5, 2.5)
	t.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	t.parallel().tween_property(sprite, "rotation", 0.08, 0.04)
	t.tween_property(sprite, "rotation", -0.06, 0.05)
	t.tween_property(sprite, "rotation", 0.0, 0.05)


func _burst(amount: int) -> void:
	var p := CPUParticles2D.new()
	p.texture = CHIP
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.position = Vector2(0, -26)
	p.one_shot = true
	p.amount = amount
	p.lifetime = 1.0
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 200.0
	p.gravity = Vector2(0, 600)
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.z_index = 2
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
