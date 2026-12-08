// Dokulu (texture'lı) hazır modeller için: kameranın önünde kalan kısımları şeffaflaştırır
// ve ağaçları rüzgârda hafifçe sallar.
shader_type spatial;

uniform vec3 hero_pos;
uniform vec3 cam_pos;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool use_instance_color = false;
uniform bool fade = true;
uniform float sway = 0.0;

varying vec3 wpos;

void vertex() {
	if (sway > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float h = max(VERTEX.y, 0.0);
		float k = sway * h * h;
		VERTEX.x += sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.21) * k;
		VERTEX.z += cos(TIME * 1.07 + w.z * 0.31 + w.x * 0.13) * k * 0.7;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fade) {
		vec3 seg = hero_pos + vec3(0.0, 1.0, 0.0) - cam_pos;
		float t = clamp(dot(wpos - cam_pos, seg) / dot(seg, seg), 0.0, 1.0);
		float d = length(wpos - (cam_pos + seg * t));
		if (t < 0.97 && d < 3.2) {
			ivec2 p = ivec2(FRAGCOORD.xy);
			if (d < 2.2 || ((p.x + p.y) % 2) == 0) {
				discard;
			}
		}
	}
	vec3 c = texture(tex, UV).rgb * tint.rgb;
	if (use_instance_color) {
		c *= COLOR.rgb;
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
