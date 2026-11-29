class_name EyeColor
## Aplica a cor dos olhos do crânio equipado em qualquer sprite/ícone do esqueleto.
## Cor com alfa 0 = cor original (brasa vermelha).

const SHADER := preload("res://art/shaders/eye_color.gdshader")
const DEFAULT := Color("e84830")


static func apply(item: CanvasItem, color: Color) -> void:
	var mat := item.material as ShaderMaterial
	if mat == null or mat.shader != SHADER:
		mat = ShaderMaterial.new()
		mat.shader = SHADER
		item.material = mat
	mat.set_shader_parameter("enabled", color.a > 0.0)
	mat.set_shader_parameter("eye_color", color)


## Cor que deve aparecer de fato (para brilhos e textos).
static func visible_color(color: Color) -> Color:
	return color if color.a > 0.0 else DEFAULT
