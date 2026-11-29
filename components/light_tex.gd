class_name LightTex
## Textura radial compartilhada pelas luzes (velas, esqueleto, itens).

static var _radial: GradientTexture2D


static func radial() -> GradientTexture2D:
	if _radial == null:
		_radial = GradientTexture2D.new()
		_radial.width = 128
		_radial.height = 128
		_radial.fill = GradientTexture2D.FILL_RADIAL
		_radial.fill_from = Vector2(0.5, 0.5)
		_radial.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.45, Color(1, 1, 1, 0.45))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		_radial.gradient = g
	return _radial
