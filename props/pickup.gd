extends Area2D
## Item de chão. Pega ao encostar.
## kind = RIB  -> +1 costela máxima na hora.
## kind = PART -> o osso vai para a COLEÇÃO; equipe quando quiser no inventário (Tab),
##                como os amuletos do Hollow Knight.
## O estado do item sobrevive à morte (fica guardado no autoload Game).

enum Kind { PART, RIB }

@export var kind: Kind = Kind.PART
@export var part: BodyPart   ## arquivo .tres em player/parts/
@export var pickup_id := ""  ## vazio = usa o caminho do nó (único por cena)

const RIB_ICON := preload("res://art/hud/rib.png")
const SPARK := preload("res://art/world/chip.png")

var _icon: Sprite2D
var _taken := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.bit(Layers.PLAYER)
	monitorable = false
	if pickup_id == "":
		pickup_id = str(get_path())
	if Game.pickups.has(pickup_id) or (kind == Kind.PART and Game.owns(part)):
		queue_free()
		return
	if kind == Kind.PART and part == null:
		push_warning("Pickup %s sem BodyPart." % name)
		queue_free()
		return

	if get_node_or_null("CollisionShape2D") == null:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(18, 24)
		shape.shape = rect
		add_child(shape)

	_icon = Sprite2D.new()
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == Kind.RIB:
		_icon.texture = RIB_ICON
	else:
		_icon.texture = part.get_icon()
		EyeColor.apply(_icon, part.eye_color if part.slot == BoneHealth.Bone.SKULL else Color(0, 0, 0, 0))
	add_child(_icon)
	var bob := create_tween().set_loops()
	bob.tween_property(_icon, "position:y", -3.0, 0.8).set_trans(Tween.TRANS_SINE)
	bob.tween_property(_icon, "position:y", 0.0, 0.8).set_trans(Tween.TRANS_SINE)

	if kind == Kind.PART and part.legendary:
		_add_legendary_aura()
	add_to_group("map_items")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if _taken or not body is Player:
		return
	_taken = true
	if kind == Kind.RIB:
		body.add_rib_upgrade()
		Sfx.play(&"pickup", 0.0, 0.0)
	else:
		Game.collect_part(part)
		Sfx.play(&"pickup_legendary" if part.legendary else &"pickup", 0.0, 0.0)
	Game.pickups[pickup_id] = null
	set_deferred("monitoring", false)
	var t := create_tween().set_parallel(true)
	t.tween_property(_icon, "scale", Vector2(2.2, 2.2), 0.25)
	t.tween_property(_icon, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(queue_free)


# Brilho violeta pulsando e faíscas subindo (item lendário)
func _add_legendary_aura() -> void:
	var glow_tex := GradientTexture2D.new()
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(0.5, 0.0)
	glow_tex.width = 48
	glow_tex.height = 48
	var g := Gradient.new()
	g.set_color(0, Color(0.7, 0.45, 1.0, 0.45))
	g.set_color(1, Color(0.7, 0.45, 1.0, 0.0))
	glow_tex.gradient = g
	var glow := Sprite2D.new()
	glow.texture = glow_tex
	glow.z_index = -1
	add_child(glow)
	var pulse := glow.create_tween().set_loops()
	pulse.tween_property(glow, "scale", Vector2(1.25, 1.25), 0.9).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)

	var p := CPUParticles2D.new()
	p.texture = SPARK
	p.amount = 10
	p.lifetime = 1.2
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(8, 4)
	p.direction = Vector2.UP
	p.spread = 15.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 25.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.7
	p.color = Color(0.8, 0.6, 1.0, 0.8)
	add_child(p)
