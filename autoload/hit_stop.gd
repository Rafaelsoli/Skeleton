extends Node
## Autoload "HitStop": congela o jogo por um instante ao acertar ou apanhar.
## Vários pedidos ao mesmo tempo não se atropelam: o tempo só volta ao normal
## quando o último terminar.

var _active := 0


func stop(duration: float = 0.05, time_scale: float = 0.05) -> void:
	_active += 1
	Engine.time_scale = minf(Engine.time_scale, time_scale)
	await get_tree().create_timer(duration, true, false, true).timeout
	_active -= 1
	if _active <= 0:
		_active = 0
		Engine.time_scale = 1.0


func reset() -> void:
	_active = 0
	Engine.time_scale = 1.0
