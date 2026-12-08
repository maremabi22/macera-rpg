// Geçit kapısındaki dönen girdap (vortex): ortaya doğru dönen parlak sarmal.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 col_a : source_color = vec4(0.55, 0.3, 1.0, 1.0);
uniform vec4 col_b : source_color = vec4(0.9, 0.8, 1.0, 1.0);
uniform float speed = 1.0;
uniform float arch = 0.0;   // 1: üstü yuvarlak kemer biçimi

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	uv.y = -uv.y;
	float mask;
	vec2 c = uv;
	if (arch > 0.5) {
		// alt kısım dikdörtgen, üst kısım yarım daire
		float d = uv.y > 0.25 ? length(vec2(uv.x, (uv.y - 0.25) / 0.75)) : abs(uv.x);
		mask = (1.0 - smoothstep(0.84, 1.0, d)) * smoothstep(-1.0, -0.9, uv.y);
		c = vec2(uv.x, (uv.y - 0.1) * 0.8);
	} else {
		mask = 1.0 - smoothstep(0.75, 1.0, length(uv));
	}
	float r = length(c);
	float a = atan(c.y, c.x);
	float t = TIME * speed;
	float sw = a + 4.0 / (r + 0.25) - t * 2.2;
	float arms = 0.5 + 0.5 * sin(sw * 3.0);
	float n = noise(vec2(sw * 1.5, r * 5.0 - t * 3.0));
	float v = arms * 0.65 + n * 0.55;
	vec3 col = mix(col_a.rgb, col_b.rgb, smoothstep(0.55, 1.1, v));
	float core = 1.0 - smoothstep(0.0, 0.45, r);
	col += col_b.rgb * core * 0.9;
	float edge = smoothstep(0.55, 0.95, r) * 0.6;
	float inten = (0.45 + v * 0.75 + core) * mask + edge * mask;
	ALBEDO = col * inten;
	ALPHA = clamp(inten, 0.0, 1.0);
}
