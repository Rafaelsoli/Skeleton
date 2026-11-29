class_name Shard
extends CharacterBody2D
## Fragmento de osso (a moeda do jogo). Sai pulando, quica no chão
## e é puxado pelo esqueleto quando ele chega perto.

@export var value := 1
@export var gravity := 700.0
@export var magnet_radius := 60.0
@export var magnet_speed := 280.0
@export var collect_radius := 10.0
@export var homing := false   ## true = voa até o esqueleto de qualquer distância (cruz quebrada)

var _age := 0.0
var _collected := false


func _ready() -> void:
	reset_physics_interpolation()


## Espalha `total` fragmentos a partir de um ponto (boneco destruído, cruz quebrada...).
static func burst(parent: Node, at: Vector2, total: int, homing: bool = false, max_count: int = 10) -> void:
	if total <= 0 or parent == null:
		return
	var scene: PackedScene = load("res://props/shard.tscn")
	var count := clampi(ceili(total / 3.0), 1, max_count)
	for i in count:
		var s: Shard = scene.instantiate()
		s.value = total / count + (1 if i < total % count else 0)
		s.homing = homing
		s.position = at
		s.velocity = Vector2(randf_range(-110.0, 110.0), randf_range(-260.0, -150.0))
		parent.add_child.call_deferred(s)


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_age += delta
	if _age > 0.35 and Game.has_player() and not Game.player.is_dead():
		var to := Game.player.global_position - global_position
		var dist := to.length()
		if dist < collect_radius:
			_collect()
			return
		if dist < magnet_radius or (homing and _age > 0.6):
			# puxado pelo esqueleto (atravessa paredes de propósito)
			velocity = velocity.move_toward(to.normalized() * magnet_speed, 1600.0 * delta)
			global_position += velocity * delta
			return

	velocity.y += gravity * delta
	var col := move_and_collide(velocity * delta)
	if col:
		velocity = velocity.bounce(col.get_normal()) * 0.45
		velocity.x *= 0.8


func _collect() -> void:
	_collected = true
	# Crânio Faminto multiplica; os da cruz já foram multiplicados quando você pegou
	var gain := value if homing or not Game.has_player() else Game.player.fragment_gain(value)
	Game.add_fragments(gain)
	Sfx.play(&"fragment", -8.0, 0.15)
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "scale", Vector2(1.8, 1.8), 0.12)
	t.tween_property(self, "modulate:a", 0.0, 0.12)
	t.chain().tween_callback(queue_free)
