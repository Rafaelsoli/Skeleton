shader_type canvas_item;
// Troca a cor da brasa dos olhos (pixels vermelhos/laranja da arte) pela cor do crânio equipado.

uniform bool enabled = false;
uniform vec4 eye_color : source_color = vec4(0.91, 0.28, 0.19, 1.0);

const vec3 EMBER = vec3(232.0, 72.0, 48.0) / 255.0;
const vec3 GLOW = vec3(255.0, 170.0, 110.0) / 255.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (enabled) {
		if (distance(c.rgb, EMBER) < 0.06) {
			c.rgb = eye_color.rgb;
		} else if (distance(c.rgb, GLOW) < 0.06) {
			c.rgb = mix(eye_color.rgb, vec3(1.0), 0.5);
		}
	}
	COLOR = c * tint;
}
