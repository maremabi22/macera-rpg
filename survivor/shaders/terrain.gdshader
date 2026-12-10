// Arazi: biyom rengi + doku gürültüsü + kayalık yamaçlar + ıslak kumsal + kar + parlayan lav
shader_type spatial;
render_mode diffuse_lambert;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float lava_glow = 1.0;

varying vec3 wpos;
varying vec3 wnrm;

vec3 to_lin(vec3 c) { return pow(c, vec3(2.2)); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = NORMAL;
}

void fragment() {
	vec3 base = to_lin(COLOR.rgb);
	float n1 = texture(noise_tex, wpos.xz * 0.018).r;
	float n2 = texture(noise_tex, wpos.xz * 0.19).r;
	float n3 = texture(noise_tex, wpos.xz * 1.1).r;
	float slope = 1.0 - clamp(wnrm.y, 0.0, 1.0);
	vec3 col = base * (0.75 + 0.5 * n1) * (0.86 + 0.28 * n2) * (0.9 + 0.2 * n3);
	// kayalık yamaçlar: dik yerlerde çatlaklı kaya
	vec3 rock = mix(to_lin(vec3(0.46, 0.43, 0.4)), base, 0.35);
	float cracks = smoothstep(0.42, 0.5, texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y * 3.0) * 0.12).r);
	rock *= (0.65 + 0.6 * n2) * (1.0 - cracks * 0.35);
	float rk = smoothstep(0.30, 0.48, slope + (n2 - 0.5) * 0.25);
	col = mix(col, rock, rk);
	// ıslak kumsal
	float wet = 1.0 - smoothstep(-0.3, 0.6, wpos.y);
	col *= 1.0 - 0.42 * wet;
	// kar: yüksek ve düz yerler
	float snow = smoothstep(25.0, 28.5, wpos.y + (n2 - 0.5) * 4.0) * (1.0 - rk * 0.8);
	col = mix(col, vec3(0.86, 0.89, 0.95), snow);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.3, wet) - snow * 0.3;
	SPECULAR = 0.25 + wet * 0.3;
	float lava = COLOR.a;
	if (lava > 0.01) {
		float flow = texture(noise_tex, wpos.xz * 0.12 + vec2(TIME * 0.03, TIME * 0.02)).r;
		float flow2 = texture(noise_tex, wpos.xz * 0.4 - vec2(TIME * 0.05, 0.0)).r;
		vec3 hot = mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.7, 0.15), flow * flow2);
		ALBEDO = mix(col, vec3(0.08, 0.02, 0.0), lava);
		EMISSION = hot * lava * (1.2 + 3.0 * flow) * lava_glow;
		ROUGHNESS = 0.6;
	}
}
