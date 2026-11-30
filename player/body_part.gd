class_name BodyPart
extends Resource
## Uma parte do corpo trocável (braço, coluna ou crânio).
## Para criar uma nova: no painel Arquivos, botão direito → Novo → Recurso → BodyPart,
## salve em player/parts/ e preencha os valores no Inspetor.

@export var display_name := "Osso comum"
@export var slot: BoneHealth.Bone = BoneHealth.Bone.ARM
@export_multiline var description := ""
@export var icon: Texture2D            ## ícone próprio (vazio = ícone padrão do slot)
@export var legendary := false         ## moldura dourada no inventário e brilho no chão

@export_group("Braço")
@export var damage_bonus := 0          ## somado ao dano do golpe
@export var reach_mult := 1.0          ## alcance do golpe
@export var attack_speed_mult := 1.0   ## maior = golpe mais rápido
@export var hits_to_heal := 0          ## a cada N acertos recupera 1 costela (0 = não)
@export var sprite_sheet: Texture2D    ## troca o visual do esqueleto (ex.: carregando a foice)
@export var slash_texture: Texture2D   ## troca o efeito do golpe (4 quadros lado a lado)

@export_group("Magia")
## Magia do braço (gasta brasa, tecla K): &"bone_throw", &"quake", &"spectral" ou vazio.
@export var spell: StringName = &""
@export var spell_name := ""
@export_multiline var spell_description := ""

@export_group("Coluna")
@export var jump_mult := 1.0
@export var speed_mult := 1.0
@export var extra_jumps := 0           ## pulos no ar (1 = pulo duplo)

@export_group("Crânio")
@export var ribs_bonus := 0            ## costelas máximas extras
@export var fragment_mult := 1.0       ## multiplica os fragmentos coletados
@export var eye_color := Color(0, 0, 0, 0)   ## cor dos olhos (alfa 0 = brasa vermelha padrão)

const MULT_LABELS := {
	"reach_mult": "Alcance",
	"attack_speed_mult": "Vel. golpe",
	"jump_mult": "Pulo",
	"speed_mult": "Velocidade",
	"fragment_mult": "Fragmentos",
}


## Texto curto com os bônus, para HUD e itens.
func describe() -> String:
	var bits := PackedStringArray()
	if damage_bonus != 0:
		bits.append("Dano %+d" % damage_bonus)
	for key in MULT_LABELS:
		var m: float = get(key)
		if not is_equal_approx(m, 1.0):
			bits.append("%s %+d%%" % [MULT_LABELS[key], roundi((m - 1.0) * 100.0)])
	if ribs_bonus != 0:
		bits.append("Costelas %+d" % ribs_bonus)
	if hits_to_heal > 0:
		bits.append("Cura a cada %d acertos" % hits_to_heal)
	if extra_jumps == 1:
		bits.append("Pulo duplo")
	elif extra_jumps > 1:
		bits.append("%d pulos no ar" % extra_jumps)
	if bits.is_empty():
		return "sem bônus"
	return ", ".join(bits)


const SLOT_ICONS := {
	BoneHealth.Bone.ARM: preload("res://art/hud/arm.png"),
	BoneHealth.Bone.SPINE: preload("res://art/hud/spine.png"),
	BoneHealth.Bone.SKULL: preload("res://art/hud/skull.png"),
}


func get_icon() -> Texture2D:
	return icon if icon else SLOT_ICONS[slot]


static func make_default(for_slot: BoneHealth.Bone) -> BodyPart:
	var p := BodyPart.new()
	p.slot = for_slot
	p.display_name = "%s comum" % BoneHealth.NAMES[for_slot]
	return p
