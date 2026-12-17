shader_type spatial;
// Pencereden giren güneş huzmesi: toz/buhar içinde görünen ışık hacmi (sahte hacimsel ışık).
// Silindirin ortası parlak, kenarları yumuşak; iki ucunda söner; yavaş akan toz dokusu.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 beam_color : source_color = vec4(1.0, 0.82, 0.58, 1.0);
uniform float strength = 0.06;
uniform float fade_start = 0.25;   // pencere ucunda sönme (UV.y)
uniform float fade_end = 0.85;     // duvar ucunda sönme

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float core = pow(facing, 2.2);
	float along = smoothstep(0.0, fade_start, UV.y) * (1.0 - smoothstep(fade_end, 1.0, UV.y));
	float dust = 0.75 + 0.25 * noise(vec2(UV.x * 18.0, UV.y * 6.0 - TIME * 0.08));
	ALBEDO = beam_color.rgb * strength * core * along * dust;
}
