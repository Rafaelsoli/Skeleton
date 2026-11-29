class_name BoneHealth
extends Node
## Vida do esqueleto em duas camadas:
## 1) COSTELAS (vitalidade): absorvem os golpes primeiro. O máximo pode aumentar.
## 2) OSSOS: depois das costelas, cada golpe quebra um osso (braço ou coluna).
##    Com só o crânio de pé, o próximo golpe mata.

enum Bone { ARM, SPINE, SKULL }

signal bone_broken(bone: Bone)
signal bone_restored(bone: Bone)
signal ribs_changed(current: int, maximum: int)
signal died

const NAMES := {
	Bone.ARM: "Braço",
	Bone.SPINE: "Coluna",
	Bone.SKULL: "Crânio",
}

var intact := {
	Bone.ARM: true,
	Bone.SPINE: true,
	Bone.SKULL: true,
}
var ribs := 0
var max_ribs := 0
var dead := false


func is_intact(bone: Bone) -> bool:
	return intact[bone]


## Começa inteiro e com todas as costelas.
func reset(maximum_ribs: int) -> void:
	dead = false
	for bone in intact:
		intact[bone] = true
	max_ribs = maxi(maximum_ribs, 0)
	ribs = max_ribs
	ribs_changed.emit(ribs, max_ribs)


func take_hit() -> void:
	if dead:
		return

	# 1) costelas absorvem primeiro
	if ribs > 0:
		ribs -= 1
		ribs_changed.emit(ribs, max_ribs)
		return

	# 2) depois quebram os ossos (crânio é a última vida)
	var candidates := [Bone.ARM, Bone.SPINE].filter(func(b): return intact[b])
	if candidates.is_empty():
		kill()
	else:
		_break(candidates.pick_random())


func kill() -> void:
	if dead:
		return
	_break(Bone.SKULL)
	dead = true
	died.emit()


## Muda o máximo de costelas.
## fill_new = true só para upgrades permanentes: as costelas novas já vêm cheias.
## Trocar partes do corpo NÃO enche costelas (antes dava para curar trocando o crânio).
func set_max_ribs(new_max: int, fill_new: bool = false) -> void:
	new_max = maxi(new_max, 0)
	var diff := new_max - max_ribs
	max_ribs = new_max
	if fill_new and diff > 0:
		ribs += diff
	ribs = clampi(ribs, 0, max_ribs)
	ribs_changed.emit(ribs, max_ribs)


func heal_ribs(amount: int = 1) -> void:
	if dead:
		return
	ribs = mini(ribs + amount, max_ribs)
	ribs_changed.emit(ribs, max_ribs)


func restore(bone: Bone) -> void:
	if dead or intact[bone]:
		return
	intact[bone] = true
	bone_restored.emit(bone)


func restore_all() -> void:
	for bone in intact:
		restore(bone)
	heal_ribs(max_ribs)


func _break(bone: Bone) -> void:
	intact[bone] = false
	bone_broken.emit(bone)
