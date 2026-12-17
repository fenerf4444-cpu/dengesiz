shader_type canvas_item;
// Hafif sinematik vinyet + sıcak köşe kararması.
uniform float strength = 0.5;
uniform vec4 tint : source_color = vec4(0.22, 0.13, 0.07, 1.0);
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.0, 1.25);
	float v = smoothstep(0.32, 0.85, length(d));
	COLOR = vec4(tint.rgb, v * strength);
}
