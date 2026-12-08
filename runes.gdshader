// Yerde parlayan büyü dairesi: iç içe halkalar ve dönen rün (büyü harfi) işaretleri.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 col : source_color = vec4(0.6, 0.4, 1.0, 1.0);
uniform float speed = 0.4;
uniform float power = 1.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }

float ring(float r, float at, float w) {
	return 1.0 - smoothstep(0.0, w, abs(r - at));
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	float a = atan(uv.y, uv.x);
	float t = TIME * speed;
	float v = ring(r, 0.95, 0.03) + ring(r, 0.8, 0.02) + ring(r, 0.5, 0.025) * 0.8;
	// iki halka arasında dönen rün kutucukları
	float ra = a + t;
	float seg = floor(ra / 6.2831 * 18.0);
	float fa = fract(ra / 6.2831 * 18.0);
	float band = step(0.83, r) * step(r, 0.92);
	float glyph = step(0.25, fa) * step(fa, 0.75) * step(0.35, hash(seg)) ;
	float gv = glyph * band * (0.6 + 0.4 * step(0.5, fract((r - 0.83) * 22.0 + hash(seg + 3.0))));
	// iç yıldız: dönen üç çizgi
	float ia = a - t * 1.6;
	float star = 0.0;
	for (int i = 0; i < 3; i++) {
		float ang = ia + float(i) * 2.0944;
		vec2 dir = vec2(cos(ang), sin(ang));
		float d = abs(dot(uv, vec2(-dir.y, dir.x)));
		star += (1.0 - smoothstep(0.0, 0.02, d)) * step(r, 0.5);
	}
	float glow = (1.0 - smoothstep(0.0, 1.0, r)) * 0.35;
	float pulse = 0.8 + 0.2 * sin(TIME * 2.5);
	float i = (v + gv + star * 0.7) * pulse + glow;
	i *= power * (1.0 - smoothstep(0.96, 1.0, r));
	ALBEDO = col.rgb * i;
	ALPHA = clamp(i, 0.0, 1.0);
}
