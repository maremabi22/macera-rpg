// Çimen tutamları: dipten uca renk geçişi ve rüzgârda dalgalanma.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 root : source_color = vec4(0.2, 0.42, 0.15, 1.0);
uniform vec4 tip : source_color = vec4(0.55, 0.8, 0.35, 1.0);

varying float hk;

void vertex() {
	hk = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = sin(TIME * 1.8 + w.x * 0.4 + w.z * 0.3) * 0.09 + sin(TIME * 3.3 + w.x * 1.7) * 0.025;
	VERTEX.x += s * hk;
	VERTEX.z += s * 0.6 * hk;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = mix(root.rgb, tip.rgb, hk) * COLOR.rgb;
	ROUGHNESS = 0.9;
}
