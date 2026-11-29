extends Node2D
## Vela de osso: chama animada e luz quente que tremula.

@export var light_color := Color(1.0, 0.7, 0.4)
@export var light_energy := 1.1
@export var light_radius := 80.0

var _t := 0.0
var light: PointLight2D

@onready var flame: Sprite2D = $Sprite2D


func _ready() -> void:
	light = PointLight2D.new()
	light.texture = LightTex.radial()
	light.texture_scale = light_radius / 64.0
	light.color = light_color
	light.energy = light_energy
	light.position = Vector2(0, -12)
	add_child(light)
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	flame.frame = int(_t * 8.0) % 3
	light.energy = light_energy * (0.86 + 0.14 * sin(_t * 13.0) * sin(_t * 7.3 + 1.0))
