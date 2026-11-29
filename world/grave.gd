class_name Grave
extends Node2D
## Túmulo de onde o esqueleto sai ao começar e depois de cada morte.
## A origem do nó fica no nível do chão.

const DIRT := preload("res://art/world/dirt.png")

@export var spawn_offset := Vector2(8, -10)   ## onde o centro do esqueleto aparece

@onready var stone: Sprite2D = $Stone


func _ready() -> void:
	add_to_group("grave")


func spawn_position() -> Vector2:
	return global_position + spawn_offset


func play_rise() -> void:
	Sfx.play(&"rise", -2.0, 0.0)
	var dirt := CPUParticles2D.new()
	dirt.texture = DIRT
	dirt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dirt.position = Vector2(spawn_offset.x, -2)
	dirt.amount = 24
	dirt.lifetime = 0.7
	dirt.explosiveness = 0.2
	dirt.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dirt.emission_rect_extents = Vector2(6, 1)
	dirt.direction = Vector2.UP
	dirt.spread = 35.0
	dirt.initial_velocity_min = 50.0
	dirt.initial_velocity_max = 110.0
	dirt.gravity = Vector2(0, 380)
	dirt.scale_amount_min = 0.7
	dirt.scale_amount_max = 1.3
	dirt.z_index = 2
	add_child(dirt)
	dirt.emitting = true

	# a lápide treme enquanto ele cava
	var t := create_tween()
	for i in 8:
		t.tween_property(stone, "position:x", 1.0 if i % 2 == 0 else -1.0, 0.05)
	t.tween_property(stone, "position:x", 0.0, 0.05)

	await get_tree().create_timer(0.8).timeout
	dirt.emitting = false
	await get_tree().create_timer(dirt.lifetime + 0.1).timeout
	dirt.queue_free()
