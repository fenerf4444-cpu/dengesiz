shader_type spatial;
// Clear glass with screen-space refraction, Fresnel reflection and thickness-tinted edges.
render_mode blend_mix, depth_draw_always, cull_back, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(0.92, 0.97, 0.96, 1.0);
uniform float refraction = 0.035;
uniform float edge_darkening = 0.55;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	vec2 off = NORMAL.xy * refraction * (0.4 + fres);
	vec3 bg = textureLod(screen_tex, SCREEN_UV - off, 0.0).rgb;
	vec3 through = bg * mix(vec3(1.0), tint.rgb, 0.6 + fres * 0.4) * (1.0 - edge_darkening * fres);
	ALBEDO = vec3(0.0);
	// kenarlarda parlak yansıma çizgisi: cam boş arka plan önünde de seçilir
	float rim = smoothstep(0.55, 1.0, 1.0 - ndv);
	EMISSION = through + vec3(1.0, 0.98, 0.94) * rim * 0.22 + vec3(0.02, 0.03, 0.025);
	METALLIC = 0.0;
	ROUGHNESS = 0.03;
	SPECULAR = 0.75;
	ALPHA = 1.0;
}
