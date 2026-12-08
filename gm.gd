extends RefCounted
class_name GM
## Game Master (oyun yöneticisi): kozmik görünüş (kanat, pelerin, taç, "GM" yazılı aura).
## Sadece Online.GM_NAME hesabıyla giriş yapan oyuncu GM olur.

const C1 := Color("#5a1fb8")   # koyu mor
const C2 := Color("#2f7dff")   # mavi
const C3 := Color("#c98bff")   # açık mor
const SCALE := 1.3             # GM, normal karakterlerden %30 büyük
const CROWN_Y := 2.22          # tacın yüksekliği (model biriminde)

## Yıldızlı, dalgalanan mor-mavi kozmik desen.
const COSMIC := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 c1 : source_color = vec4(0.35, 0.12, 0.72, 1.0);
uniform vec4 c2 : source_color = vec4(0.18, 0.49, 1.0, 1.0);
uniform float star_scale = 14.0;
uniform float glow = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void fragment() {
	float wave = 0.5 + 0.5 * sin(lp.x * 3.1 + lp.y * 4.3 - TIME * 1.1);
	float g = clamp(lp.y * 0.45 + 0.15, 0.0, 1.0);
	vec3 base = mix(c1.rgb, c2.rgb, g * 0.55 + wave * 0.35);
	vec3 q = lp * star_scale;
	vec3 cell = floor(q);
	float r = h(cell);
	float d = length(fract(q) - 0.5);
	float star = step(0.88, r) * smoothstep(0.28, 0.0, d) * (0.55 + 0.45 * sin(TIME * 3.0 + r * 50.0));
	ALBEDO = base * 0.45;
	ROUGHNESS = 0.35;
	EMISSION = base * 0.75 * glow + vec3(1.0, 0.95, 1.0) * star * 3.5;
}
"""

## Yerdeki kozmik halka: iki halka, rünler, ortada parıltı.
const RING := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float outer = smoothstep(0.05, 0.0, abs(r - 0.9));
	float inner = smoothstep(0.03, 0.0, abs(r - 0.66)) * 0.9;
	float runes = step(0.5, fract(a / 6.2831 * 24.0 + TIME * 0.05)) * smoothstep(0.04, 0.0, abs(r - 0.78));
	float sw = 0.5 + 0.5 * sin(a * 3.0 - r * 9.0 + TIME * 2.0);
	vec3 col = mix(c1.rgb, c2.rgb, sw);
	float fill = (1.0 - smoothstep(0.0, 0.92, r)) * 0.35 * (0.6 + 0.4 * sw);
	vec2 cell = floor(p * 18.0);
	float st = step(0.94, h(cell)) * smoothstep(0.35, 0.0, length(fract(p * 18.0) - 0.5)) * step(r, 0.9);
	st *= 0.5 + 0.5 * sin(TIME * 4.0 + h(cell) * 40.0);
	float pulse = 0.8 + 0.2 * sin(TIME * 2.5);
	ALBEDO = (col * (outer + inner + runes * 0.9 + fill) * 1.7 + vec3(1.0) * st * 1.2) * pulse;
	ALPHA = 1.0;
}
"""

## Altın kanat: koyudan parlağa altın, üstünden kayan ışık şeridi ve yanıp sönen yıldızlar.
const GOLD := """
shader_type spatial;
render_mode cull_disabled;
uniform float glow = 1.0;
uniform float star_scale = 12.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void fragment() {
	float g = clamp(lp.y * 0.55 + 0.25, 0.0, 1.0);
	vec3 base = mix(vec3(0.78, 0.42, 0.06), vec3(1.0, 0.88, 0.38), g);
	float band = abs(fract(lp.y * 0.6 - lp.x * 0.3 - TIME * 0.5) - 0.5);
	float sweep = smoothstep(0.12, 0.0, band);
	vec3 q = lp * star_scale;
	vec3 cell = floor(q);
	float r = h(cell);
	float d = length(fract(q) - 0.5);
	float star = step(0.8, r) * smoothstep(0.3, 0.0, d) * (0.5 + 0.5 * sin(TIME * 4.0 + r * 60.0));
	ALBEDO = base * 0.7;
	METALLIC = 0.85;
	ROUGHNESS = 0.22;
	EMISSION = base * 0.85 * glow + vec3(1.0, 0.93, 0.62) * sweep * 1.0 * glow + vec3(1.0, 0.98, 0.88) * star * 3.0;
}
"""

static var _cosmic: Shader
static var _ring: Shader
static var _gold: Shader


static func gold_mat(glow := 1.0, scale := 12.0) -> ShaderMaterial:
	if _gold == null:
		_gold = Shader.new()
		_gold.code = GOLD
	var m := ShaderMaterial.new()
	m.shader = _gold
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("star_scale", scale)
	return m


static func cosmic_mat(glow := 1.0, scale := 14.0) -> ShaderMaterial:
	if _cosmic == null:
		_cosmic = Shader.new()
		_cosmic.code = COSMIC
	var m := ShaderMaterial.new()
	m.shader = _cosmic
	m.set_shader_parameter("c1", C1)
	m.set_shader_parameter("c2", C2)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("star_scale", scale)
	return m


## Kozmik kanatlar: "R" ve "L" dönme noktalarıyla (Wings.flap ile çırpılır).
static func wings() -> Node3D:
	var root := Node3D.new()
	var mat := gold_mat(1.1, 9.0)
	var edge := gold_mat(1.25, 12.0)
	for side: float in [1.0, -1.0]:
		var piv := Node3D.new()
		piv.name = "R" if side > 0 else "L"
		piv.position = Vector3(0.1 * side, 0, 0)
		root.add_child(piv)
		var wing := Node3D.new()
		wing.scale = Vector3(side, 1, 1)
		piv.add_child(wing)
		# üç kat tüy: uzun ana tüyler, orta tüyler, parlak kısa tüyler
		var layers := [[13, 1.55, 0.24, mat], [11, 0.95, 0.22, mat], [8, 0.5, 0.2, edge]]
		for li in layers.size():
			var L: Array = layers[li]
			var cnt: int = L[0]
			var length: float = L[1]
			for k in cnt:
				var f := float(k) / maxf(1.0, cnt - 1)
				var mi := MeshInstance3D.new()
				var ln := length * (0.5 + 0.5 * sin(PI * (0.2 + f * 0.8)))
				mi.mesh = Wings._feather(ln, float(L[2]))
				mi.material_override = L[3]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.rotation.z = -deg_to_rad(8.0 + f * 105.0)
				mi.position = Vector3(f * length * 0.16, length * 0.04, 0.02 + li * 0.03)
				wing.add_child(mi)
		# kanat ucunda parlayan yıldız
		var star := _orb(0.08, Color(1.0, 0.85, 0.35), 4.0)
		star.position = Vector3(0.75, 1.25, 0.05)
		wing.add_child(star)
	root.add_child(_gold_dust())
	return root


## Kanatlardan dökülen altın kıvılcımlar (karakter yürürken arkasında iz bırakır).
static func _gold_dust() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 1.8
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.0, 0.55, 0.08)
	p.position = Vector3(0, 0.7, -0.05)
	p.direction = Vector3(0, -1, 0)
	p.spread = 35.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.gravity = Vector3(0, -0.5, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.2))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curve
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(1.0, 0.82, 0.3)
	q.material = m
	p.mesh = q
	return p


## Başın üstünde dönen kozmik taç (halka + yıldız kristaller).
static func crown() -> Node3D:
	var root := Node3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.245
	tm.rings = 32
	tm.ring_segments = 8
	var ring := MeshInstance3D.new()
	ring.mesh = tm
	ring.material_override = cosmic_mat(2.5, 30.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	for i in 6:
		var a := TAU * i / 6.0
		var pm := PrismMesh.new()
		pm.size = Vector3(0.07, 0.16 if i % 2 == 0 else 0.11, 0.07)
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = cosmic_mat(3.0, 40.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(cos(a) * 0.225, 0.08, sin(a) * 0.225)
		root.add_child(mi)
	return root


## Kahramanın etrafında dönen üç ışık küresi.
static func orbs() -> Node3D:
	var root := Node3D.new()
	var cols := [C3, C2, Color("#ffffff")]
	for i in 3:
		var o := _orb(0.075, cols[i], 3.0)
		var a := TAU * i / 3.0
		o.position = Vector3(cos(a) * 0.85, 1.0 + 0.25 * i, sin(a) * 0.85)
		root.add_child(o)
	return root


static func _orb(r: float, c: Color, energy: float) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c.lightened(0.4)
	m.disable_fog = true
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Yerdeki aura: dönen kozmik halka, ortasında büyük "GM" yazısı ve yükselen yıldızlar.
## Dönüş: [aura düğümü, dönen halka]
static func aura(sparkles: CPUParticles3D) -> Array:
	var node := Node3D.new()
	if _ring == null:
		_ring = Shader.new()
		_ring.code = RING
	var sm := ShaderMaterial.new()
	sm.shader = _ring
	sm.set_shader_parameter("c1", C3)
	sm.set_shader_parameter("c2", C2)
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.6, 3.6)
	var ring := MeshInstance3D.new()
	ring.mesh = pm
	ring.material_override = sm
	ring.position.y = 0.05
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(ring)
	# yere yatırılmış "GM" yazısı
	var lbl := Label3D.new()
	lbl.text = "GM"
	lbl.font_size = 160
	lbl.outline_size = 36
	lbl.pixel_size = 0.0055
	lbl.modulate = Color("#f3e6ff")
	lbl.outline_modulate = Color(0.45, 0.2, 1.0, 0.85)
	lbl.shaded = false
	lbl.double_sided = true
	lbl.rotation.x = -PI / 2.0
	lbl.position = Vector3(0, 0.07, 0.75)
	lbl.name = "GMText"
	node.add_child(lbl)
	node.add_child(sparkles)
	return [node, ring]
