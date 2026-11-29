class_name PlayerCamera
extends Camera2D
## Câmera do esqueleto com tremor de tela.

var _strength := 0.0
var _time := 0.0
var _duration := 0.0


## Treme a tela. Um tremor fraco não corta um forte que ainda está acontecendo.
func shake(strength: float, duration: float) -> void:
	var current := _strength * (_time / maxf(_duration, 0.001))
	if strength >= current:
		_strength = strength
		_duration = duration
		_time = duration


func _process(delta: float) -> void:
	if _time > 0.0:
		_time -= delta
		var k := maxf(_time / _duration, 0.0)
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _strength * k
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO
