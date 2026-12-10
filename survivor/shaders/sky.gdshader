// Gökyüzü: renk geçişi, güneş ve hâlesi, ay, yıldızlar
shader_type sky;

uniform vec3 top_col : source_color = vec3(0.25, 0.5, 0.9);
uniform vec3 hor_col : source_color = vec3(0.7, 0.82, 0.95);
uniform vec3 ground_col : source_color = vec3(0.3, 0.4, 0.5);
uniform float night = 0.0;
uniform vec3 moon_dir = vec3(-0.4, 0.6, -0.7);

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453); }

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(hor_col, top_col, smoothstep(-0.02, 0.45, h));
	col = mix(col, ground_col, smoothstep(0.0, -0.2, h));
	if (LIGHT0_ENABLED) {
		float sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
		col += LIGHT0_COLOR * (smoothstep(0.9993, 0.9997, sd) * 6.0 + pow(sd, 12.0) * 0.35 + pow(sd, 3.0) * 0.08) * (1.0 - night);
	}
	// yıldızlar
	vec3 p = d * 260.0;
	vec3 cell = floor(p);
	float r = hash(cell);
	vec3 f = fract(p) - 0.5;
	float star = step(0.996, r) * smoothstep(0.35, 0.0, length(f)) * smoothstep(0.0, 0.25, h);
	star *= 0.6 + 0.4 * sin(TIME * 2.0 + r * 50.0);
	col += vec3(star) * night * 2.0;
	// ay
	float md = dot(d, normalize(moon_dir));
	col += vec3(0.92, 0.94, 1.0) * smoothstep(0.9988, 0.9992, md) * night * 1.6;
	col += vec3(0.3, 0.35, 0.5) * pow(max(md, 0.0), 30.0) * night * 0.4;
	COLOR = col;
}
