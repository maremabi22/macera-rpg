class_name Nature
extends RefCounted
# Doğa modelleri: ağaçlar, palmiyeler, çalılar, kayalar ve cevherler.
# Her türün birkaç çeşidi bir kez üretilir; her ağaç tek bir ağ (mesh) olarak çizilir.

const VARIANTS := 6
static var _cache := {}

static func has(kind: String) -> bool:
	return kind in ["agac", "cam_agaci", "kuru_agac", "palmiye", "cali", "uyku_cali", "kaya", "bakir", "kalay", "demir", "komur", "titanyum", "altin"]

static func make(kind: String, rng: RandomNumberGenerator) -> Node3D:
	var vi := rng.randi() % VARIANTS
	var key := "%s_%d" % [kind, vi]
	if not _cache.has(key):
		_cache[key] = _design(kind, vi)
	var d: Array = _cache[key]
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = d[0]
	mi.material_override = Shape.vc_mat()
	n.add_child(mi)
	if d[1] != null:
		var gi := MeshInstance3D.new()
		gi.mesh = d[1]
		gi.material_override = Shape.vc_mat(true)
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(gi)
	return n

static func _design(kind: String, vi: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind) + vi * 7919
	var s := Shape.new()
	var gl := Shape.new()
	match kind:
		"agac":
			var h := r.randf_range(3.4, 5.0)
			var bark := Color(0.36, 0.25, 0.16)
			var bark2 := Color(0.26, 0.18, 0.12)
			var bend := Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3))
			var top := Vector3(0, h, 0) + bend
			s.tube([Vector3(0, -0.2, 0), Vector3(0, 0.35, 0), Vector3(0, h * 0.5, 0) + bend * 0.4, top],
				[0.42, 0.25, 0.2, 0.13], bark, bark2, 10, 3, {"stripe": bark2, "freq": 14.0, "jit": 0.08})
			for k in 4:  # kökler
				var a := k * TAU / 4.0 + r.randf() * 0.6
				var d := Vector3(cos(a), 0, sin(a))
				s.tube([Vector3(0, 0.25, 0) + d * 0.1, d * 0.45 + Vector3(0, 0.05, 0), d * 0.8 + Vector3(0, -0.1, 0)], [0.13, 0.09, 0.03], bark, bark2, 6, 2)
			var crown := top + Vector3(0, 0.6, 0)
			var leaf_top := Color(0.3, 0.6, 0.2).lerp(Color(0.45, 0.66, 0.22), r.randf())
			var leaf_bot := Color(0.08, 0.26, 0.09)
			if vi == 5:  # sonbahar ağacı
				leaf_top = Color(0.95, 0.6, 0.15)
				leaf_bot = Color(0.6, 0.2, 0.08)
			var nb := 4
			for k in nb:  # dallar
				var a := k * TAU / nb + r.randf() * 0.8
				var d := Vector3(cos(a), 0, sin(a))
				var b0 := Vector3(0, h * r.randf_range(0.55, 0.8), 0) + bend * 0.6
				s.tube([b0, b0 + d * 0.6 + Vector3(0, 0.5, 0), crown + d * 1.1 + Vector3(0, r.randf_range(-0.3, 0.2), 0)], [0.1, 0.07, 0.03], bark, bark2, 6, 2)
			var blobs := 9
			for k in blobs:
				var a := k * 2.4 + r.randf()
				var rr := 0.0 if k == 0 else r.randf_range(0.8, 1.5)
				var c := crown + Vector3(cos(a) * rr, r.randf_range(-0.5, 0.7) + (0.6 if k == 0 else 0.0), sin(a) * rr)
				var sz := r.randf_range(0.85, 1.25)
				s.blob(c, Vector3(sz, sz * 0.85, sz), leaf_top.lightened(r.randf_range(-0.06, 0.08)), leaf_bot, 0.28, r.randf() * 10.0, 8, 6, {"jit": 0.1})
			if vi == 3:  # elmalı ağaç
				for k in 8:
					var a := r.randf() * TAU
					s.sphere(crown + Vector3(cos(a) * 1.5, r.randf_range(-0.6, 0.4), sin(a) * 1.5), 0.11, Color(0.85, 0.15, 0.1))
		"cam_agaci":
			var h := r.randf_range(5.5, 8.0)
			var bark := Color(0.32, 0.2, 0.12)
			s.tube([Vector3(0, -0.2, 0), Vector3(0, 0.4, 0), Vector3(0, h, 0)], [0.32, 0.2, 0.05], bark, bark.darkened(0.2), 9, 2, {"stripe": bark.darkened(0.3), "freq": 10.0})
			var pc := Color(0.12, 0.35, 0.2).lerp(Color(0.2, 0.42, 0.24), r.randf())
			var tiers := 5
			var snow := vi % 2 == 0
			for k in tiers:
				var t := float(k) / tiers
				var y0 := h * (0.22 + t * 0.62)
				var R := lerpf(2.1, 0.55, t) * r.randf_range(0.9, 1.1)
				var th := h * 0.3
				var tc := pc.lightened(t * 0.1)
				var under := pc.darkened(0.45)
				if snow and k >= tiers - 2:
					tc = Color(0.92, 0.95, 1.0)
				# eteği aşağı sarkan katman
				s.tube([Vector3(0, y0 - 0.25, 0), Vector3(0, y0, 0), Vector3(0, y0 + th * 0.55, 0), Vector3(0, y0 + th, 0)],
					[R * 0.9, R, R * 0.4, 0.02], tc, under, 12, 2, {"jit": 0.08})
			s.cone(Vector3(0, h * 0.95, 0), Vector3(0, h * 1.12, 0), 0.2, Color(0.92, 0.95, 1.0) if snow else pc, 6)
		"kuru_agac":
			var h := r.randf_range(2.6, 4.0)
			var c := Color(0.45, 0.39, 0.32)
			var c2 := Color(0.3, 0.26, 0.21)
			var p1 := Vector3(r.randf_range(-0.3, 0.3), h * 0.5, r.randf_range(-0.3, 0.3))
			s.tube([Vector3(0, -0.15, 0), Vector3(0, 0.3, 0), p1, p1 + Vector3(r.randf_range(-0.4, 0.4), h * 0.5, 0)], [0.3, 0.18, 0.13, 0.04], c, c2, 9, 3, {"stripe": c2, "freq": 18.0})
			for k in 5:
				var a := k * 1.7 + r.randf()
				var d := Vector3(cos(a), 0, sin(a))
				var b0 := Vector3(0, h * (0.4 + k * 0.1), 0) + p1 * (0.4 + k * 0.1) * Vector3(1, 0, 1)
				var b1 := b0 + d * 0.7 + Vector3(0, 0.5, 0)
				s.tube([b0, b1, b1 + d * 0.5 + Vector3(r.randf_range(-0.2, 0.2), 0.45, 0)], [0.07, 0.04, 0.01], c, c2, 6, 2)
				s.tube([b1, b1 + d * 0.2 + Vector3(0, 0.35, 0.2)], [0.03, 0.008], c, c2, 4, 1)
		"palmiye":
			var lean := Vector3(r.randf_range(-1.0, 1.0), 0, r.randf_range(-1.0, 1.0)).normalized() * r.randf_range(0.6, 1.6)
			var h := r.randf_range(4.2, 5.6)
			var tr := Color(0.58, 0.46, 0.3)
			var top := Vector3(0, h, 0) + lean
			s.tube([Vector3(0, -0.1, 0), Vector3(0, h * 0.4, 0) + lean * 0.15, Vector3(0, h * 0.75, 0) + lean * 0.55, top],
				[0.24, 0.17, 0.15, 0.14], tr, tr.darkened(0.2), 9, 4, {"stripe": tr.darkened(0.35), "freq": 22.0})
			for k in 9:  # yapraklar: sarkan uzun yaprak şeritleri
				var a := k * TAU / 9.0 + r.randf() * 0.3
				var d := Vector3(cos(a), 0, sin(a))
				var ln := r.randf_range(2.0, 2.8)
				var path := [top, top + d * ln * 0.35 + Vector3(0, 0.45, 0), top + d * ln * 0.7 + Vector3(0, 0.2, 0), top + d * ln + Vector3(0, -0.6, 0)]
				var lc := Color(0.24, 0.55, 0.18).lerp(Color(0.38, 0.62, 0.2), r.randf())
				s.tube(path, [Vector2(0.08, 0.02), Vector2(0.32, 0.025), Vector2(0.26, 0.02), Vector2(0.02, 0.01)], lc, lc.darkened(0.35), 6, 3, {"stripe": lc.darkened(0.25), "freq": 30.0})
			for k in 4:
				var a := k * 1.6 + r.randf()
				s.ellipsoid(top + Vector3(cos(a) * 0.2, -0.28, sin(a) * 0.2), Vector3(0.17, 0.2, 0.17), Color(0.45, 0.3, 0.15), Color(0.32, 0.2, 0.1))
		"cali", "uyku_cali":
			var berry := Color(0.9, 0.08, 0.15) if kind == "cali" else Color(0.6, 0.25, 0.9)
			var lt := Color(0.25, 0.55, 0.2) if kind == "cali" else Color(0.25, 0.42, 0.3)
			for k in 4:
				var a := k * 1.9 + r.randf()
				var c := Vector3(cos(a) * 0.25, 0.35 + r.randf() * 0.15, sin(a) * 0.25) if k > 0 else Vector3(0, 0.45, 0)
				s.blob(c, Vector3(0.45, 0.38, 0.45), lt.lightened(r.randf() * 0.1), lt.darkened(0.55), 0.3, r.randf() * 9.0, 7, 5)
			for k in 10:
				var a := r.randf() * TAU
				var y := r.randf_range(0.2, 0.75)
				var rr := 0.55 - absf(y - 0.45) * 0.4
				var bp := Vector3(cos(a) * rr, y, sin(a) * rr)
				if kind == "uyku_cali":
					gl.sphere(bp, 0.07, berry, 6, 4)
				else:
					s.sphere(bp, 0.07, berry, 6, 4)
					s.sphere(bp + Vector3(0.02, 0.03, 0.04), 0.02, Color(1, 0.8, 0.8), 4, 3)
		"kaya":
			var gc := Color(0.55, 0.54, 0.52).lerp(Color(0.5, 0.47, 0.42), r.randf())
			s.blob(Vector3(0, 0.35, 0), Vector3(1.25, 0.85, 1.05), gc.lerp(Color(0.42, 0.5, 0.3), 0.35), gc.darkened(0.35), 0.22, r.randf() * 9.0, 11, 7, {"jit": 0.08})
			s.blob(Vector3(0.8, 0.25, 0.4), Vector3(0.6, 0.5, 0.55), gc, gc.darkened(0.35), 0.25, r.randf() * 9.0, 8, 6)
			s.blob(Vector3(-0.6, 0.1, -0.6), Vector3(0.4, 0.3, 0.35), gc, gc.darkened(0.35), 0.25, r.randf() * 9.0, 7, 5)
		"bakir", "kalay", "demir", "komur", "titanyum", "altin":
			var base := Color(0.45, 0.43, 0.42)
			var ore: Color
			match kind:
				"bakir": ore = Color(0.9, 0.5, 0.25)
				"kalay": ore = Color(0.85, 0.88, 0.92)
				"demir": ore = Color(0.65, 0.35, 0.28)
				"komur": ore = Color(0.08, 0.08, 0.08)
				"altin": ore = Color(1.0, 0.82, 0.25)
				_: ore = Color(0.75, 0.82, 0.95)
			if kind == "titanyum":
				base = Color(0.35, 0.37, 0.42)
			s.blob(Vector3(0, 0.5, 0), Vector3(1.15, 0.95, 1.05), base, base.darkened(0.4), 0.2, r.randf() * 9.0, 11, 7,
				{"spot": ore.darkened(0.2), "amt": 0.22, "scale": 3.5, "jit": 0.06})
			var tgt: Shape = gl if kind in ["titanyum", "altin"] else s
			for k in 9:  # dışarı taşan cevher damarları
				var a := r.randf() * TAU
				var y := r.randf_range(0.25, 1.05)
				var rr := 1.05 * sqrt(maxf(1.0 - pow((y - 0.5) / 0.95, 2.0), 0.15))
				var bp := Vector3(cos(a) * rr, y, sin(a) * rr)
				var out := Vector3(cos(a), (y - 0.5) * 0.8, sin(a)).normalized()
				tgt.cone(bp - out * 0.1, bp + out * r.randf_range(0.25, 0.45), r.randf_range(0.1, 0.17), ore.lightened(r.randf() * 0.15), 5)
	return [s.commit(), null if gl.empty() else gl.commit()]
