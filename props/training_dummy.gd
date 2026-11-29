extends Node2D
## Boneco de treino: apanha, pisca, treme e solta fragmentos quando quebra.
## Volta quando o esqueleto morre (a cena é recarregada).

@export var max_hp := 20
@export var fragments_drop := 12
@export var knockback_shake := 3.0

var hp := 0

@onready var visual: Node2D = $Visual
@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	hp = max_hp
	hurtbox.hurt.connect(_on_hurt)


func _on_hurt(hitbox: Hitbox) -> void:
	hp -= hitbox.damage
	_flash_and_shake(signf(global_position.x - hitbox.global_position.x))
	if hp <= 0:
		hurtbox.set_deferred("monitorable", false)
		Sfx.play(&"dummy_break")
		Shard.burst(get_parent(), global_position + Vector2(0, -24), fragments_drop)
		queue_free()


func _flash_and_shake(direction: float) -> void:
	var tween := create_tween()
	visual.modulate = Color(3, 3, 3)  # pisca branco
	visual.position.x = direction * knockback_shake
	tween.tween_property(visual, "modulate", Color.WHITE, 0.1)
	tween.parallel().tween_property(visual, "position:x", 0.0, 0.1)
