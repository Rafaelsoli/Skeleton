class_name SpellProjectile
extends Node2D
## Projétil de magia (osso arremessado, corte espectral...).
## Anda em linha reta, anima a sprite em loop, acerta Hurtboxes de inimigos e some
## ao chegar no alcance (ou na primeira parede/acerto, conforme as opções).

@export var speed := 320.0
@export var max_range := 220.0
@export var damage := 2
@export var pierce := false            ## atravessa inimigos (acerta cada um uma vez)
@export var stops_on_walls := true
@export var spin := 0.0                ## gira a sprite (rad/s)
@export var frame_rate := 16.0
@export var hit_size := Vector2(14, 10)

var direction := 1.0
var texture: Texture2D
var hframes := 4
var trail_color := Color(0, 0, 0, 0)   ## alfa > 0 liga um rastro de partículas

var _travelled := 0.0
var _t := 0.0
var _sprite: Sprite2D
var _hitbox: Hitbox
var _dying := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.hframes = hframes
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
	rect.size = hit_size
	shape.shape = rect
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_hitbox.landed.connect(_on_landed)

	if trail_color.a > 0.0:
		var p := CPUParticles2D.new()
		p.texture = preload("res://art/fx/ember.png")
		p.amount = 18
		p.lifetime = 0.45
		p.local_coords = false
		p.direction = Vector2(-direction, 0)
		p.spread = 35.0
		p.initial_velocity_min = 10.0
		p.initial_velocity_max = 40.0
		p.gravity = Vector2(0, -20)
		p.color = trail_color
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(4, hit_size.y / 2.0)
		add_child(p)


func _physics_process(delta: float) -> void:
	if _dying:
		return
	_t += delta
	_sprite.frame = int(_t * frame_rate) % hframes
	if spin != 0.0:
		_sprite.rotation += spin * delta * direction
	var step := speed * delta
	var next := global_position + Vector2(direction * step, 0)
	if stops_on_walls:
		var q := PhysicsRayQueryParameters2D.create(global_position, next + Vector2(direction * 4, 0), Layers.bit(Layers.WORLD))
		if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			_die(true)
			return
	global_position = next
	_travelled += step
	if _travelled >= max_range:
		_die(false)


func _on_landed(_target: Hurtbox, damaged: bool) -> void:
	if damaged and not pierce:
		_die(true)


func _die(impact: bool) -> void:
	if _dying:
		return
	_dying = true
	_hitbox.active = false
	if impact:
		var p := CPUParticles2D.new()
		p.texture = preload("res://art/world/chip.png")
		p.one_shot = true
		p.amount = 8
		p.lifetime = 0.5
		p.explosiveness = 1.0
		p.direction = Vector2(-direction, -0.5)
		p.spread = 60.0
		p.initial_velocity_min = 40.0
		p.initial_velocity_max = 110.0
		p.gravity = Vector2(0, 500)
		add_child(p)
		p.emitting = true
	var t := create_tween()
	t.tween_property(_sprite, "modulate:a", 0.0, 0.18)
	t.tween_interval(0.4)
	t.tween_callback(queue_free)
