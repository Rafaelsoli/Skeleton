class_name BodyLoadout
extends Node
## Partes do corpo equipadas: uma por slot (braço, coluna, crânio).
## Se um osso estiver QUEBRADO, a parte equipada nele fica inativa.

signal part_changed(slot: BoneHealth.Bone, part: BodyPart)

var equipped := {}   # BoneHealth.Bone -> BodyPart


func _init() -> void:
	for slot in BoneHealth.Bone.values():
		equipped[slot] = BodyPart.make_default(slot)


## Restaura as partes salvas (Game.equipped) depois de renascer.
func load_from(saved: Dictionary) -> void:
	for slot in saved:
		if saved[slot] is BodyPart:
			equipped[slot] = saved[slot]


func get_part(slot: BoneHealth.Bone) -> BodyPart:
	return equipped[slot]


## Equipa a parte e devolve a que estava no slot (para ficar no chão).
func equip(part: BodyPart) -> BodyPart:
	var old: BodyPart = equipped[part.slot]
	equipped[part.slot] = part
	part_changed.emit(part.slot, part)
	return old


## Produto de um multiplicador (ex.: &"speed_mult") nas partes ativas.
func mult(property: StringName, health: BoneHealth = null) -> float:
	var v := 1.0
	for slot in equipped:
		if health != null and not health.is_intact(slot):
			continue
		v *= float(equipped[slot].get(property))
	return v


## Soma de um bônus (ex.: &"damage_bonus") nas partes ativas.
func bonus(property: StringName, health: BoneHealth = null) -> float:
	var v := 0.0
	for slot in equipped:
		if health != null and not health.is_intact(slot):
			continue
		v += float(equipped[slot].get(property))
	return v
