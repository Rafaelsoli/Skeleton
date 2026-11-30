class_name Hurtbox
extends Area2D
## Área que RECEBE dano. O dono (inimigo, boneco, cruz, player) conecta no sinal `hurt`.

signal hurt(hitbox: Hitbox)
## Qualquer golpe que encostar (mesmo sem dano). Ex.: o sino da capela.
signal touched(hitbox: Hitbox)

## false = não toma dano, mas ainda conta como acerto (ex.: espinhos para pogo).
@export var takes_damage := true
## Um golpe para baixo que encosta aqui faz o pogo.
@export var pogo := true

## Enquanto true, golpes são ignorados (dash, piscando depois de apanhar...).
var invincible := false


func _ready() -> void:
	monitoring = false  # só precisa ser "vista" pelas Hitboxes


## Chamado pela Hitbox. Devolve true se o dano foi aceito.
func receive_hit(hitbox: Hitbox) -> bool:
	touched.emit(hitbox)
	if not takes_damage or invincible:
		return false
	hurt.emit(hitbox)
	return true
