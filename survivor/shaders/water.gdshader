// Okyanus: dalgalar, derinliğe göre renk (turkuaz sığlık, lacivert derinlik), kıyı köpüğü, parıltı
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform sampler2D wave_n : repeat_enable, filter_linear_mipmap, hint_normal;
uniform sampler2D foam_n : repeat_enable, filter_linear_mipmap;
uniform float half_size = 300.0;
uniform vec3 shallow : source_color = vec3(0.22, 0.85, 0.8);
uniform vec3 mid : source_color = vec3(0.05, 0.5, 0.65);
uniform vec3 deep : source_color = vec3(0.02, 0.16, 0.32);
uniform float night = 0.0;

varying vec3 wpos;

float waves(vec2 p) {
	return sin(p.x * 0.11 + TIME * 1.1) * 0.2 + sin(p.y * 0.16 + TIME * 0.8) * 0.15
		+ sin((p.x + p.y) * 0.31 + TIME * 1.9) * 0.05;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 uv = (w.xz + half_size) / (2.0 * half_size);
	float h = texture(depth_map, uv).r * 16.0 - 8.0;
	float calm = smoothstep(-0.2, -3.0, h) * 0.85 + 0.15;  // kıyıda dalga küçülür
	float wv = waves(w.xz) * calm;
	VERTEX.y += wv;
	wpos = w + vec3(0.0, wv, 0.0);
}

void fragment() {
	vec2 uv = (wpos.xz + half_size) / (2.0 * half_size);
	float h = texture(depth_map, uv).r * 16.0 - 8.0;
	float depth = clamp(-h, 0.0, 8.0);
	vec3 col = mix(shallow, mid, smoothstep(0.0, 2.5, depth));
	col = mix(col, deep, smoothstep(2.5, 7.5, depth));
	float n1 = texture(foam_n, wpos.xz * 0.08 + vec2(TIME * 0.02, TIME * 0.015)).r;
	float n2 = texture(foam_n, wpos.xz * 0.13 - vec2(TIME * 0.025, -TIME * 0.01)).r;
	float shore = 1.0 - smoothstep(0.0, 1.4, depth);
	float band = sin(depth * 6.0 - TIME * 2.0) * 0.5 + 0.5;
	float foam = shore * smoothstep(0.5, 0.78, (n1 + n2) * 0.5 + band * 0.35);
	foam += smoothstep(0.86, 0.95, n1 * n2 * 1.7) * 0.3;  // açık deniz köpükleri
	foam = clamp(foam, 0.0, 1.0);
	col = mix(col, vec3(0.95, 0.97, 1.0), foam);
	col *= mix(1.0, 0.3, night);
	ALBEDO = col;
	ALPHA = max(mix(0.5, 0.93, smoothstep(0.0, 3.5, depth)), foam);
	vec3 a = texture(wave_n, wpos.xz * 0.045 + TIME * vec2(0.010, 0.012)).rgb;
	vec3 b = texture(wave_n, wpos.xz * 0.09 - TIME * vec2(0.014, 0.008)).rgb;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = mix(0.04, 0.6, foam);
	SPECULAR = 0.7;
}
