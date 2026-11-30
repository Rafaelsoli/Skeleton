class_name Shockwave
extends Node2D
## Onda de espinhos de osso que corre pelo chão (magia Tremor do Fêmur Pesado).
## Some ao bater numa parede, ao acabar o chão ou ao atingir o alcance.

const TEX := preload("res://art/fx/spell_quake.png")

@export var speed := 240.0
@export var max_range := 170.0
@export var damage := 3

var direction := 1.0
var _travelled := 0.0
var _t := 0.0
var _sprite: Sprite2D
var _hitbox: Hitbox
var _dying := false


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 4
	_sprite.offset = Vector2(0, -16)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.flip_h = direction < 0.0
	_sprite.z_index = 3
	add_child(_sprite)
	_hitbox = Hitbox.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = Layers.bit(Layers.ENEMY_HURTBOX)
	_hitbox.damage = damage
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 22)
	shape.shape = rect
	shape.position = Vector2(0, -11)
	_hitbox.add_child(shape)
	add_child(_hitbox)


func _physics_process(delta: float) -> void:
	if _dying:
		return
	_t += delta
	_sprite.frame = mini(int(_t * 22.0), 2) if _t < 0.14 else 1 + int(_t * 14.0) % 2
	var step := speed * delta
	var space := get_world_2d().direct_space_state
	var ahead := global_position + Vector2(direction * (step + 6), -6)
	var wall := space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -6), ahead, Layers.bit(Layers.WORLD)))
	var below := space.intersect_ray(PhysicsRayQueryParameters2D.create(ahead, ahead + Vector2(0, 12), Layers.bit(Layers.WORLD)))
	if not wall.is_empty() or below.is_empty():
		_die()
		return
	global_position.x += direction * step
	_travelled += step
	if _travelled >= max_range:
		_die()


func _die() -> void:
	_dying = true
	_hitbox.active = false
	_sprite.frame = 3
	var t := create_tween()
	t.tween_property(_sprite, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)
