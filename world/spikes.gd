extends Node2D
## Espinhos de osso: machucam ao encostar e servem de apoio para o pogo
## (o Hurtbox deles não toma dano, só "aceita" o golpe para baixo).

@export var damage := 1

@onready var hitbox: Hitbox = $Hitbox


func _ready() -> void:
	hitbox.damage = damage
