// Kamera ile karakter arasında kalan ağaç kısımlarını şeffaflaştırır,
// böylece ağaçlar karakteri kapatmaz.
shader_type spatial;

uniform vec3 hero_pos;
uniform vec3 cam_pos;
uniform vec4 base_color : source_color = vec4(1.0);
uniform bool use_instance_color = false;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 seg = hero_pos + vec3(0.0, 1.0, 0.0) - cam_pos;
	float t = clamp(dot(wpos - cam_pos, seg) / dot(seg, seg), 0.0, 1.0);
	float d = length(wpos - (cam_pos + seg * t));
	if (t < 0.97 && d < 3.2) {
		ivec2 p = ivec2(FRAGCOORD.xy);
		if (d < 2.2 || ((p.x + p.y) % 2) == 0) {
			discard;
		}
	}
	vec3 c = base_color.rgb;
	if (use_instance_color) {
		c *= COLOR.rgb;
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
