class_name PlayerCamera
extends Camera2D
## Câmera do esqueleto, calma, no estilo do Hollow Knight:
## - segue com amortecimento suave (não gruda no personagem);
## - olha um pouco à frente na direção em que você corre, devagar;
## - na vertical fica parada nos pulos pequenos e só acompanha quando você
##   pisa num chão novo, sobe muito ou cai;
## - tremor de tela por cima (shake).
## Fica solta do player (top_level) e é movida aqui, no passo de física.

@export_group("Seguir")
@export var height_offset := -28.0      ## enquadra o esqueleto um pouco abaixo do centro
@export var smooth_x := 0.32            ## segundos para alcançar o alvo na horizontal
@export var smooth_y := 0.42            ## idem na vertical
@export var smooth_y_falling := 0.14    ## caindo rápido a câmera desce mais depressa
@export var dead_zone_x := 12.0         ## pixels que o alvo anda sem a câmera mexer

@export_group("Olhar à frente")
@export var look_ahead := 34.0
@export var look_ahead_idle := 10.0     ## parado ainda olha um pouquinho para a frente
@export var look_ahead_time := 0.9      ## quanto demora para virar o olhar

@export_group("Vertical")
@export var jump_tolerance := 64.0      ## pode subir isso num pulo sem a câmera ir junto

var _player: Player
var _vel := Vector2.ZERO
var _look := 0.0
var _anchor_y := 0.0
var _focus := Vector2.ZERO          # ponto que a câmera persegue (antes da zona morta)
var _strength := 0.0
var _time := 0.0
var _duration := 0.0
var _kick := Vector2.ZERO          # empurrão com mola (aterrissagem pesada afunda a câmera)
var _kick_vel := Vector2.ZERO


func _ready() -> void:
	_player = get_parent() as Player
	top_level = true
	position_smoothing_enabled = false   # o amortecimento é feito aqui
	snap()


## Pula direto para o esqueleto (início, renascer, teleporte).
func snap() -> void:
	if _player == null:
		return
	_anchor_y = _player.global_position.y
	_look = _player.facing * look_ahead_idle
	_focus = _target()
	global_position = _clamp_to_limits(_focus)
	_vel = Vector2.ZERO
	reset_physics_interpolation()


## Treme a tela. Um tremor fraco não corta um forte que ainda está acontecendo.
func shake(strength: float, duration: float) -> void:
	var current := _strength * (_time / maxf(_duration, 0.001))
	if strength >= current:
		_strength = strength
		_duration = duration
		_time = duration


## Dá um "tranco" na câmera que volta com mola (ex.: Vector2(0, 4) ao cair pesado).
func kick(v: Vector2) -> void:
	_kick_vel += v * 22.0


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	# mola criticamente amortecida do tranco
	var k_stiff := 260.0
	_kick_vel += (-_kick * k_stiff - _kick_vel * 2.0 * sqrt(k_stiff)) * delta
	_kick += _kick_vel * delta
	var p := _player.global_position
	var vy := _player.velocity.y

	# vertical: âncora só muda ao pisar, ao subir demais ou ao cair abaixo dela
	if _player.is_on_floor():
		_anchor_y = p.y
	elif p.y > _anchor_y:
		_anchor_y = p.y
	elif p.y < _anchor_y - jump_tolerance:
		_anchor_y = p.y + jump_tolerance

	# olhar à frente, virando devagar
	var moving := absf(_player.velocity.x) > 20.0
	var want := _player.facing * (look_ahead if moving else look_ahead_idle)
	_look = lerpf(_look, want, 1.0 - exp(-delta / maxf(look_ahead_time, 0.01) * 3.0))

	# zona morta horizontal
	var target := _target()
	if absf(target.x - _focus.x) > dead_zone_x:
		_focus.x = target.x - signf(target.x - _focus.x) * dead_zone_x
	_focus.y = target.y
	var goal := _clamp_to_limits(_focus)

	var sy := smooth_y_falling if vy > 380.0 else smooth_y
	var pos := global_position
	pos.x = _smooth_damp(pos.x, goal.x, 0, smooth_x, delta)
	pos.y = _smooth_damp(pos.y, goal.y, 1, sy, delta)
	global_position = pos

	# tremor
	if _time > 0.0:
		_time -= delta
		var k := maxf(_time / _duration, 0.0)
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _strength * k + _kick.round()
	else:
		offset = _kick.round()


func _target() -> Vector2:
	return Vector2(_player.global_position.x + _look, _anchor_y + height_offset)


# Mola criticamente amortecida (sem "quicar"), como o SmoothDamp clássico
func _smooth_damp(current: float, target: float, axis: int, smooth_time: float, delta: float) -> float:
	var st := maxf(0.0001, smooth_time)
	var omega := 2.0 / st
	var x := omega * delta
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := current - target
	var temp := (_vel[axis] + omega * change) * delta
	_vel[axis] = (_vel[axis] - omega * temp) * e
	return target + (change + temp) * e


# Mantém o alvo dentro dos limites da fase (senão a mola "empurra" a borda e fica estranho)
func _clamp_to_limits(v: Vector2) -> Vector2:
	var half := get_viewport_rect().size / 2.0 / zoom
	var lo := Vector2(limit_left, limit_top) + half
	var hi := Vector2(limit_right, limit_bottom) - half
	if lo.x <= hi.x:
		v.x = clampf(v.x, lo.x, hi.x)
	if lo.y <= hi.y:
		v.y = clampf(v.y, lo.y, hi.y)
	return v
