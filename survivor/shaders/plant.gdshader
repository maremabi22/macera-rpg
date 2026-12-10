// Süs bitkileri ve mercanlar: düz renk, hafif sallanma
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform float wind = 0.5;
uniform float glow = 0.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	VERTEX.x += sin(TIME * 1.3 + w.x * 0.4 + w.z * 0.3) * 0.06 * h * wind;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * glow;
	ROUGHNESS = 0.8;
}
