// Dünyanın zemini: gürültüyle (noise) desenlenmiş çimen, yumuşak kenarlı toprak yollar,
// taş döşeli köy meydanı ve zindanda taş karo zemin.
shader_type spatial;

uniform vec4 grass_a : source_color = vec4(0.35, 0.64, 0.25, 1.0);
uniform vec4 grass_b : source_color = vec4(0.27, 0.52, 0.2, 1.0);
uniform vec4 speck : source_color = vec4(0.9, 0.95, 0.5, 1.0);
uniform vec4 dirt : source_color = vec4(0.69, 0.54, 0.33, 1.0);
uniform vec4 plaza : source_color = vec4(0.65, 0.62, 0.56, 1.0);
uniform float plaza_r = 0.0;
uniform vec2 plaza_c = vec2(0.0);
uniform int plaza_style = 0;   // 0: toprak, 1: arnavut kaldırımı
uniform int floor_style = 0;   // 0: açık hava, 1: zindan (yollar taş karo)
uniform vec4 segs[48];          // yol parçaları: (ax, az, bx, bz)
uniform float seg_w[48];
uniform int seg_n = 0;
uniform vec4 circles[8];        // toprak açıklıklar: (x, z, yarıçap, -)
uniform int circle_n = 0;

uniform float terrain_amp = 0.0;  // tepelerin yüksekliği (0 = düz)
uniform vec4 flats[10];           // düz kalan yerler: (x, z, yarıçap, -)
uniform int flat_n = 0;

varying vec3 wpos;

// Tepeler: main.gd'deki ground_h() ile birebir aynı formül.
float hills(vec2 p) {
	float n = 0.55 * sin(p.x * 0.041 + 1.3) * cos(p.y * 0.047 - 0.7)
		+ 0.3 * sin(p.x * 0.083 + p.y * 0.061 + 2.0)
		+ 0.15 * cos(p.y * 0.12 - p.x * 0.07 + 0.5);
	float h = max(n, -0.3) + 0.3;
	float m = 1.0;
	for (int i = 0; i < flat_n; i++) {
		float d = length(p - flats[i].xy);
		m = min(m, smoothstep(flats[i].z, flats[i].z + 12.0, d));
	}
	return terrain_amp * h * m;
}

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

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.07 + 5.3) * 0.3 + noise(p * 4.13 + 9.1) * 0.15;
}

void vertex() {
	vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (terrain_amp > 0.0) {
		float h = hills(w0.xz);
		VERTEX.y += h;
		float e = 0.8;
		float hx = hills(w0.xz + vec2(e, 0.0)) - hills(w0.xz - vec2(e, 0.0));
		float hz = hills(w0.xz + vec2(0.0, e)) - hills(w0.xz - vec2(0.0, e));
		NORMAL = normalize(vec3(-hx, 2.0 * e, -hz));
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// taş döşeme deseni: harç çizgileri koyu, her taş biraz farklı tonda
vec3 stones(vec2 p, vec3 base, float sz) {
	vec2 q = p / sz;
	q.x += step(1.0, mod(floor(q.y), 2.0)) * 0.5;
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	float m = max(abs(f.x), abs(f.y));
	float stone = 1.0 - smoothstep(0.40, 0.48, m);
	float tone = 0.82 + 0.3 * hash(id) + 0.12 * noise(p * 3.0);
	return base * mix(0.6, tone, stone);
}

void fragment() {
	vec2 p = wpos.xz;
	float n = fbm(p * 0.045);
	float n2 = fbm(p * 0.3 + 17.0);
	vec3 col = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.32, 0.7, n));
	col *= 0.8 + 0.32 * n2;
	// ince çimen dokusu
	col *= 0.93 + 0.14 * noise(p * 2.6);
	// küçük renkli noktalar (çiçek / parıltı)
	vec2 cell = floor(p * 2.2);
	float sp = hash(cell);
	float sd = length(fract(p * 2.2) - 0.5);
	col = mix(col, speck.rgb, step(0.988, sp) * (1.0 - smoothstep(0.12, 0.22, sd)));

	// yollar ve açıklıklar
	float d = 1e5;
	float w = 1.8;
	for (int i = 0; i < seg_n; i++) {
		vec2 a = segs[i].xy;
		vec2 b = segs[i].zw;
		vec2 ab = b - a;
		float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
		float di = length(p - (a + ab * t)) - seg_w[i];
		d = min(d, di);
	}
	for (int i = 0; i < circle_n; i++) {
		d = min(d, length(p - circles[i].xy) - circles[i].z);
	}
	float wob = (noise(p * 0.45) - 0.5) * 1.3;
	if (floor_style == 1) {
		wob = 0.0;
	}
	float pm = 1.0 - smoothstep(-0.5, 0.45, d - wob);
	vec3 dc;
	if (floor_style == 1) {
		dc = stones(p, dirt.rgb, 1.6);
	} else {
		dc = dirt.rgb * (0.82 + 0.3 * noise(p * 1.6));
		// tekerlek izi / çakıl
		vec2 pc5 = p * 3.0;
		float peb = step(0.9, hash(floor(pc5))) * (1.0 - smoothstep(0.15, 0.3, length(fract(pc5) - 0.5)));
		dc = mix(dc, dc * 0.68, peb);
		// kenarlarda koyu çimen geçişi
		col = mix(col, col * 0.78, (1.0 - smoothstep(0.4, 1.6, d - wob)) * (1.0 - pm));
	}
	col = mix(col, dc, pm);

	// köy meydanı
	if (plaza_r > 0.0) {
		vec2 pp = p - plaza_c;
		float pr = length(pp);
		float edge = plaza_r + (noise(p * 0.7) - 0.5) * 1.2;
		float k = 1.0 - smoothstep(edge - 0.4, edge + 0.3, pr);
		vec3 pc = plaza.rgb;
		if (plaza_style == 1) {
			pc = stones(p, plaza.rgb, 0.85);
			// iç içe halka süsleri
			float ring = min(abs(pr - plaza_r * 0.42), abs(pr - plaza_r * 0.78));
			pc = mix(pc, stones(p.yx, plaza.rgb * vec3(0.78, 0.72, 0.66), 0.5), 1.0 - smoothstep(0.35, 0.5, ring));
		} else {
			pc *= 0.85 + 0.3 * noise(p * 1.4);
		}
		col = mix(col, pc, k);
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
