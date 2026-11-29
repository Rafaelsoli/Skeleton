class_name Hitbox
extends Area2D
## Área que CAUSA dano. Acerta Hurtboxes nas camadas da sua máscara.
##
## - continuous = false: acerta cada Hurtbox uma vez por ativação (golpes).
## - continuous = true: tenta acertar a cada frame enquanto encosta (espinhos, dano de contato).
##   Quem recebe decide se ignora (invencibilidade).

## Emitido a cada acerto. `damaged` é false quando a Hurtbox não recebe dano
## (ex.: espinhos, que só servem de apoio para o pogo).
signal landed(hurtbox: Hurtbox, damaged: bool)

@export var damage := 1
@export var continuous := false
@export var active := true:
	set(value):
		active = value
		_already_hit.clear()
		if is_inside_tree():
			set_deferred("monitoring", value)
		else:
			monitoring = value

var _already_hit: Array[Hurtbox] = []


func _ready() -> void:
	monitorable = false
	monitoring = active


func _physics_process(_delta: float) -> void:
	if not active or not monitoring:
		return
	for area in get_overlapping_areas():
		if area is Hurtbox:
			_try_hit(area)


func _try_hit(hurtbox: Hurtbox) -> void:
	if not continuous and hurtbox in _already_hit:
		return
	var damaged := hurtbox.receive_hit(self)
	if not continuous:
		_already_hit.append(hurtbox)
	landed.emit(hurtbox, damaged)
