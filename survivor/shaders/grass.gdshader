// Çimen: rüzgârda sallanan öbekler, dipte koyu uçta açık renk
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform float wind = 1.0;
varying float hgt;

void vertex() {
	hgt = clamp(VERTEX.y, 0.0, 1.0);
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = sin(TIME * 1.7 + w.x * 0.3 + w.z * 0.22) * 0.18 + sin(TIME * 3.3 + w.x * 0.9 - w.z * 0.5) * 0.05;
	VERTEX.x += s * hgt * hgt * wind;
	VERTEX.z += s * 0.6 * hgt * hgt * wind;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = mix(c * 0.45, c * 1.15, hgt);
	ROUGHNESS = 0.85;
	SPECULAR = 0.1;
}
