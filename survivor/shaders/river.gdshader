// Nehir ve şelale: akan su, dik yerlerde beyaz köpük
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_lambert;

uniform sampler2D foam_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D wave_n : repeat_enable, filter_linear_mipmap, hint_normal;
uniform float night = 0.0;

void fragment() {
	float steep = COLOR.r;  // 0 düz, 1 şelale
	float speed = 0.4 + steep * 2.5;
	float f1 = texture(foam_n, vec2(UV.x * 0.6, UV.y * 0.25 - TIME * speed)).r;
	float f2 = texture(foam_n, vec2(UV.x * 1.3 + 0.3, UV.y * 0.6 - TIME * speed * 1.4)).r;
	float edge = smoothstep(0.35, 0.5, abs(UV.x - 0.5));
	float foam = clamp(smoothstep(0.55, 0.8, f1 * 0.6 + f2 * 0.6) + steep * 0.8 * f2 + edge * f1 * 0.6, 0.0, 1.0);
	vec3 col = mix(vec3(0.08, 0.42, 0.55), vec3(0.92, 0.96, 1.0), foam);
	col *= mix(1.0, 0.3, night);
	ALBEDO = col;
	ALPHA = mix(0.75, 0.95, foam);
	NORMAL_MAP = texture(wave_n, vec2(UV.x, UV.y * 0.4 - TIME * speed)).rgb;
	ROUGHNESS = 0.1;
	SPECULAR = 0.6;
}
