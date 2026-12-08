// Masalsı ağaçlar: renk köşelerden gelir (vertex color), alfa = parlama miktarı.
// Rüzgârda sallanır, kameranın önünde kalınca şeffaflaşır, yaprak kenarları hafif ışık alır.
shader_type spatial;

uniform vec3 hero_pos;
uniform vec3 cam_pos;
uniform bool fade = true;
uniform float sway = 0.03;
uniform float glow = 1.4;
uniform float rim = 0.22;

varying vec3 wpos;
varying float gl;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float k = sway * h * h;
	VERTEX.x += sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.21) * k;
	VERTEX.z += cos(TIME * 1.07 + w.z * 0.31 + w.x * 0.13) * k * 0.7;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gl = COLOR.a;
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
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = COLOR.rgb * (gl * glow + fr * rim);
}
