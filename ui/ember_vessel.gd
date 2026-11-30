class_name EmberVessel
extends Control
## "Líquido" de brasa dentro do vaso da HUD (a energia das magias, como a alma do HK).
## Desenhado em pixel art: linhas horizontais recortadas num círculo, com a superfície
## ondulando. Sobe/desce suavemente quando a brasa muda.

@export var radius := 12.0
var color := Color(0.9, 0.35, 0.2)
var level := 0.0          ## 0..1 alvo
var _shown := 0.0
var _t := 0.0
var _flash := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(radius * 2, radius * 2)
	size = custom_minimum_size


func set_level(v: float, flash: bool = false) -> void:
	level = clampf(v, 0.0, 1.0)
	if flash:
		_flash = 1.0


func _process(delta: float) -> void:
	_t += delta
	_shown = lerpf(_shown, level, 1.0 - exp(-delta * 6.0))
	_flash = maxf(_flash - delta * 2.5, 0.0)
	queue_redraw()


func _draw() -> void:
	if _shown < 0.01:
		return
	var d := radius * 2.0
	var surface := d * (1.0 - _shown)          # y da superfície (0 = topo)
	var base := Color(color.r, color.g, color.b, 0.5 + 0.15 * sin(_t * 2.0))
	var top := color.lerp(Color.WHITE, 0.45 + 0.3 * _flash)
	for y in range(int(d)):
		var cy := y + 0.5 - radius
		var half := sqrt(maxf(radius * radius - cy * cy, 0.0))
		if half < 1.0:
			continue
		var x0 := int(radius - half)
		var x1 := int(radius + half)
		for x in range(x0, x1):
			# superfície ondulada (duas ondas somadas)
			var wave := sin(x * 0.55 + _t * 3.0) * 1.0 + sin(x * 0.23 - _t * 1.7) * 0.6
			var sy := surface + wave * (0.4 + 0.6 * minf(_shown, 1.0 - _shown) * 2.0)
			if y < floorf(sy):
				continue
			var c := base
			if y == int(floorf(sy)):
				c = top                                   # crista brilhante
			elif y > d - 4:
				c = base.darkened(0.25)                   # fundo mais escuro
			elif (x + y + int(_t * 6.0)) % 9 == 0:
				c = base.lightened(0.25)                  # brilhozinho mexendo
			if _flash > 0.0:
				c = c.lerp(Color.WHITE, _flash * 0.4)
			draw_rect(Rect2(x, y, 1, 1), c)
