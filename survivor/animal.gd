extends Node3D
# Yaratık: seviyesi, alfası, bayılma barı, evcilleşme, sürü, uçma, yüzme ve binek davranışı.

const D = preload("res://data.gd")
const P = preload("res://player.gd")
const C = preload("res://creatures.gd")

var g          # main.gd
var kind := ""
var info := {}
var lvl := 1
var alpha := false
var hp := 10.0
var maxhp := 10.0
var dmg := 1.0
var torpor := 0.0
var maxtorpor := 0.0
var torpor_t := 0.0     # son bayıltıcı vuruştan beri geçen süre
var tame_pts := 0.0
var tame_need := 1.0
var effect := 1.0       # evcilleştirme verimi (bayılmışken vurulursa düşer)
var eat_cd := 0.0
var home := Vector2.ZERO
var roam := 20.0
var state := "gez"      # gez, kac, saldir, bayil, takip, binek, baskin
var prey = null         # saldırdığı hedef: null = oyuncu, ya da yaratık
var target_pos := Vector2.ZERO
var think := 0.0
var attack_cd := 0.0
var tamed := false
var pet_name := ""
var mode := "takip"     # evcilken: takip / bekle
var guard_pos := Vector2.ZERO
var pet_xp := 0
var enemy: Node3D = null
var model: Node3D
var legs: Array = []
var wings: Array = []
var top := 1.0
var walk_t := 0.0
var hurt_t := 0.0
var fly_h := 0.0
var bars: Node3D
var bar_hp: MeshInstance3D
var bar_torp: MeshInstance3D
var bar_tame: MeshInstance3D
var label: Label3D
var raid := false

func setup(game, k: String, pos: Vector2, level := 1, is_alpha := false):
	g = game
	kind = k
	info = D.ANIMALS[k]
	lvl = level
	alpha = is_alpha
	home = pos
	roam = 18.0 if info["size"] < 2.0 else 26.0
	if info.get("sea", false):
		roam = 30.0
	position = Vector3(pos.x, g.ground_y(pos.x, pos.y), pos.y)
	target_pos = pos
	_build()
	recompute(true)

func recompute(full := false):
	var base_hp: float = info["hp"]
	var ratio := hp / maxhp if maxhp > 0.0 else 1.0
	maxhp = base_hp * (1.0 + 0.12 * (lvl - 1))
	dmg = float(info["dmg"]) * (1.0 + 0.06 * (lvl - 1))
	maxtorpor = float(info.get("torpor", 0)) * (1.0 + 0.1 * (lvl - 1))
	tame_need = float(info.get("tame", 1)) * (1.0 + lvl * 0.04)
	if alpha:
		maxhp *= 3.0
		dmg *= 1.8
	hp = maxhp if full else maxhp * ratio
	_update_label()

func can_tame() -> bool:
	return info.has("tame") and not alpha and not tamed

func _build():
	model = Node3D.new()
	add_child(model)
	var r: Dictionary = C.build(kind, model)
	legs = r["legs"]
	wings = r["wings"]
	top = r["top"]
	if alpha:
		model.scale = Vector3.ONE * 1.25
		top *= 1.25
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = radius() * 1.1
		tm.outer_radius = radius() * 1.35
		ring.mesh = tm
		ring.material_override = P.mat(Color(1, 0.15, 0.1), 4.0)
		ring.position.y = 0.15
		ring.name = "alfa_halka"
		add_child(ring)
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.2, 0.1)
		l.omni_range = radius() * 3.0 + 3.0
		l.light_energy = 1.5
		l.position.y = top * 0.6
		add_child(l)
	bars = Node3D.new()
	bars.position.y = top + 0.5
	add_child(bars)
	bar_hp = _bar(Color(0.9, 0.2, 0.2), 0.0)
	bar_torp = _bar(Color(0.65, 0.3, 0.95), -0.14)
	bar_tame = _bar(Color(0.3, 0.95, 0.4), -0.28)
	bars.visible = false
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 32
	label.pixel_size = 0.0009
	label.fixed_size = true
	label.outline_size = 8
	label.visibility_range_end = 40.0
	label.position.y = top + 0.85
	add_child(label)

func _bar(c: Color, y: float) -> MeshInstance3D:
	var bm := QuadMesh.new()
	bm.size = Vector2(1.2, 0.1)
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	var m := P.mat(c, 1.0)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	mi.material_override = m
	mi.position.y = y
	bars.add_child(mi)
	return mi

func _update_label():
	if label == null:
		return
	var t := ""
	if tamed:
		t = "%s (Sv.%d)" % [pet_name, lvl]
		label.modulate = Color(0.6, 1.0, 0.65)
	elif alpha:
		t = "ALFA %s Sv.%d" % [info["name"], lvl]
		label.modulate = Color(1.0, 0.35, 0.3)
	else:
		t = "%s Sv.%d" % [info["name"], lvl]
		label.modulate = Color(1, 1, 1)
	label.text = t

func flat_pos() -> Vector2:
	return Vector2(position.x, position.z)

func radius() -> float:
	return 0.4 + float(info["size"]) * 0.5

func can_ride() -> bool:
	return tamed and info.get("ride", false)

func is_flyer() -> bool:
	return info.get("fly", false)

func is_sea() -> bool:
	return info.get("sea", false)

func display_name() -> String:
	if tamed:
		return pet_name
	return info["name"]

func xp_value() -> int:
	return int(float(info["xp"]) * (1.0 + lvl * 0.05) * (4.0 if alpha else 1.0))

func take_hit(amount: float, torp: float, attacker):
	# attacker: null = oyuncu, ya da saldıran yaratık / "taret"
	hp -= amount
	hurt_t = 0.25
	if state == "bayil":
		if amount > 0.0:
			effect = maxf(effect - 0.08, 0.3)
		return
	if tamed or hp <= 0.0:
		return
	if maxtorpor > 0.0 and torp > 0.0:
		torpor += torp
		torpor_t = 0.0
		if torpor >= maxtorpor:
			_knock_out()
			return
	var mood: String = info["mood"]
	if mood == "kac":
		state = "kac"
		think = 5.0
	elif g.peace:
		state = "kac"
		think = 4.0
	elif not (attacker is String):
		prey = attacker
		state = "saldir"

func _knock_out():
	state = "bayil"
	torpor = maxtorpor
	model.rotation.z = PI * 0.5
	fly_h = 0.0
	if can_tame():
		g.toast("%s bayıldı! Yanına git ve besle (sevdiği: %s). Uyanmasın diye Uyku Meyvesi ver." % [info["name"], D.item_name(info["eats"][0])], Color(0.8, 0.6, 1.0))

func is_passive() -> bool:
	return info.get("passive", false) and can_tame()

func feed(food: String) -> bool:
	# true: evcilleşti
	if is_passive() and state != "bayil":
		state = "gez"
		think = 3.0
	if food == "uyku":
		torpor = minf(torpor + maxtorpor * 0.25, maxtorpor)
		return false
	tame_pts += D.food_value(kind, food)
	eat_cd = 1.2
	if tame_pts >= tame_need:
		_become_pet()
		return true
	return false

func _become_pet():
	tamed = true
	state = "takip"
	mode = "takip"
	var bonus := int(lvl * 0.5 * effect)
	lvl += bonus
	pet_name = g.pet_names[randi() % g.pet_names.size()]
	model.rotation.z = 0.0
	torpor = 0.0
	recompute(true)
	if has_meta("group"):
		remove_meta("group")

func gain_pet_xp(n: int):
	pet_xp += n
	while pet_xp >= 40 + lvl * 10:
		pet_xp -= 40 + lvl * 10
		lvl += 1
		recompute()
		hp = minf(hp + maxhp * 0.2, maxhp)
		g.toast("%s seviye atladı! Sv.%d" % [pet_name, lvl], Color(0.6, 1.0, 0.65))

func _can_stand(np: Vector2) -> bool:
	var h: float = g.terrain.height(np.x, np.y)
	if is_sea():
		return h < -1.6
	if is_flyer() and fly_h > 0.5:
		return absf(np.x) < g.terrain.HALF - 6.0 and absf(np.y) < g.terrain.HALF - 6.0
	if h < 0.15 and kind != "yengec":
		return false
	if h < -1.0:
		return false
	if g.in_shield(np) and not tamed:
		return false
	return true

func _move_towards(dest: Vector2, speed: float, delta: float) -> bool:
	var p := flat_pos()
	var dir := dest - p
	var dist := dir.length()
	if dist < 0.3:
		return false
	var step := minf(speed * delta, dist)
	var np := p + dir / dist * step
	if not _can_stand(np):
		target_pos = home
		return false
	position.x = np.x
	position.z = np.y
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), minf(delta * 8.0, 1.0))
	walk_t += delta * speed * 2.2 / maxf(float(info["size"]), 0.6)
	return true

func _prey_pos() -> Vector2:
	if prey == null:
		return g.player_flat()
	return prey.flat_pos()

func _prey_valid() -> bool:
	if prey == null:
		if g.player_dead:
			return false
		if is_sea():
			return g.player_in_water()
		if g.on_boat and not is_flyer():
			return false
		return not g.player_flying()
	return is_instance_valid(prey) and prey.hp > 0.0 and prey.state != "binek"

func _prey_radius() -> float:
	if prey == null:
		return 0.4
	return prey.radius()

func _bite():
	attack_cd = 1.4 if info["size"] < 2.5 else 1.8
	_lunge()
	if info.has("spit"):
		g.spit_fx(position + Vector3(0, top * 0.7, 0), Vector3(_prey_pos().x, 1.0, _prey_pos().y))
	if prey == null:
		if g.peace:
			state = "gez"
			return
		g.damage_player(dmg, info["name"], self)
	else:
		g.animal_hit(prey, dmg, 0.0, self)

func _look_for_prey():
	if g.peace:
		return
	var aggro := 13.0 + float(info["size"]) * 2.5
	if raid:
		aggro = 30.0
	var p := flat_pos()
	if not g.player_dead and p.distance_to(g.player_flat()) < aggro and not g.player_flying():
		if is_sea() == g.player_in_water() and not (g.on_boat and not is_sea()):
			prey = null
			state = "saldir"
			return
	for a in g.animals:
		if a.tamed and a.state != "binek" and a.flat_pos().distance_to(p) < aggro * 0.8 and a.is_sea() == is_sea():
			prey = a
			state = "saldir"
			return

func _process(delta):
	if g == null or g.paused_world:
		return
	KaraKutu.mark(18, kind)
	attack_cd = maxf(attack_cd - delta, 0.0)
	eat_cd = maxf(eat_cd - delta, 0.0)
	if hurt_t > 0.0:
		hurt_t -= delta
		model.scale = Vector3.ONE * (1.25 if alpha else 1.0) * (1.0 + hurt_t * 0.4)
	var ppos: Vector2 = g.player_flat()
	var dp := flat_pos().distance_to(ppos)
	# uzaktakiler daha seyrek düşünür
	if not tamed and not raid and state in ["gez", "kac"]:
		var far: float = [70.0, 105.0, 140.0][g.quality]
		if dp > far:
			model.visible = false
			if Engine.get_process_frames() % 30 != get_instance_id() % 30:
				return
			delta *= 30.0
		elif dp > far * 0.45:
			model.visible = true
			if Engine.get_process_frames() % 6 != get_instance_id() % 6:
				return
			delta *= 6.0
		else:
			model.visible = true
	var moved := false
	var speed: float = info["speed"]
	# bayılma barı azalır
	if state != "bayil" and torpor > 0.0:
		torpor_t += delta
		if torpor_t > 4.0:
			torpor = maxf(torpor - maxtorpor * 0.03 * delta, 0.0)
	match state:
		"binek":
			position = g.player.position
			rotation.y = g.player.rotation.y
			moved = g.player.moving
			if moved:
				walk_t += delta * 10.0
			fly_h = 0.0
		"bayil":
			torpor -= maxtorpor * 0.006 * delta
			if torpor <= 0.0:
				torpor = 0.0
				state = "saldir" if info["mood"] != "kac" and not g.peace else "kac"
				prey = null
				think = 5.0
				tame_pts *= 0.5
				model.rotation.z = 0.0
				g.toast(info["name"] + " uyandı!", Color(1, 0.6, 0.4))
		"takip":
			_pet_logic(delta, ppos, dp, speed)
			moved = _pet_moved
			hp = minf(hp + delta * maxhp * 0.004, maxhp)
		"kac":
			think -= delta
			var away := flat_pos() - ppos
			if away.length() < 0.1:
				away = Vector2(1, 0)
			moved = _move_towards(flat_pos() + away.normalized() * 6.0, speed * 1.1, delta)
			if think <= 0.0:
				state = "gez"
			if is_flyer():
				fly_h = lerpf(fly_h, 7.0, delta)
		"saldir":
			if not _prey_valid() or flat_pos().distance_to(_prey_pos()) > 40.0 or (prey == null and g.in_shield(ppos)):
				state = "gez"
				prey = null
				raid = false
			else:
				var reach := radius() + _prey_radius() + 0.6
				if info.has("spit"):
					reach = info["spit"]
				var d := flat_pos().distance_to(_prey_pos())
				if d > reach:
					moved = _move_towards(_prey_pos(), speed, delta)
				else:
					var dir := _prey_pos() - flat_pos()
					rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), minf(delta * 10.0, 1.0))
					if attack_cd <= 0.0:
						_bite()
			if is_flyer():
				fly_h = lerpf(fly_h, 1.5, delta * 2.0)
		"baskin":
			moved = _move_towards(target_pos, speed * 0.8, delta)
			think -= delta
			if think <= 0.0:
				think = 1.0
				_look_for_prey()
		_:  # gez
			think -= delta
			if think <= 0.0:
				think = randf_range(2.0, 6.0)
				var a := randf() * TAU
				target_pos = home + Vector2(cos(a), sin(a)) * randf() * roam
				if info["mood"] == "vahsi":
					_look_for_prey()
			moved = _move_towards(target_pos, speed * (0.6 if is_flyer() else 0.35), delta)
			var mood: String = info["mood"]
			if mood == "kac" and dp < 6.0 + float(info["size"]) and not g.on_boat and not g.player_flying():
				state = "kac"
				think = 3.0
			if is_flyer():
				fly_h = lerpf(fly_h, 6.0 + float(info["size"]) * 2.0, delta * 0.5)
	if state != "binek":
		var gy: float = g.ground_y(position.x, position.z)
		if is_sea():
			gy = -0.9
		position.y = lerpf(position.y, gy + fly_h, minf(delta * 8.0, 1.0))
	# bacak ve kanat
	var sw := sin(walk_t) * 0.5 if moved else 0.0
	for i in legs.size():
		legs[i].rotation.x = sw * (1.0 if i % 2 == 0 else -1.0)
	if wings.size() > 0:
		var flying = fly_h > 0.5 or (state == "binek" and g.player_flying())
		var f := sin(Time.get_ticks_msec() * 0.008) * 0.5 if flying else 0.9
		wings[0].rotation.z = -f
		wings[1].rotation.z = f
	if is_sea():
		model.rotation.y = sin(Time.get_ticks_msec() * 0.004) * 0.15 if moved else 0.0
	# barlar ve isim yazısı
	var near := dp < 26.0
	label.visible = near
	var show_bars := near and (hp < maxhp or torpor > 0.0 or state == "bayil")
	bars.visible = show_bars
	if show_bars:
		bar_hp.scale.x = clampf(hp / maxhp, 0.02, 1.0)
		bar_torp.visible = maxtorpor > 0.0 and not tamed
		if bar_torp.visible:
			bar_torp.scale.x = clampf(torpor / maxtorpor, 0.02, 1.0)
		bar_tame.visible = state == "bayil" and can_tame()
		if bar_tame.visible:
			bar_tame.scale.x = clampf(tame_pts / tame_need, 0.02, 1.0)

var _pet_moved := false

func _pet_logic(delta: float, ppos: Vector2, dp: float, speed: float):
	_pet_moved = false
	var anchor := ppos if mode == "takip" else guard_pos
	# düşman ara
	if enemy == null or not is_instance_valid(enemy) or enemy.hp <= 0.0 or enemy.state == "bayil" or enemy.tamed:
		enemy = null
		for a in g.animals:
			if a.tamed or a.hp <= 0.0 or a.state == "bayil":
				continue
			if a.state in ["saldir", "baskin"] and a.flat_pos().distance_to(anchor) < 18.0 and a.is_sea() == is_sea():
				enemy = a
				break
	if enemy and enemy.flat_pos().distance_to(anchor) < 30.0:
		var ed := flat_pos().distance_to(enemy.flat_pos())
		if ed > radius() + enemy.radius() + 0.4:
			_pet_moved = _move_towards(enemy.flat_pos(), speed * 1.1, delta)
		elif attack_cd <= 0.0:
			attack_cd = 1.2
			_lunge()
			g.animal_hit(enemy, dmg * 1.3, 0.0, self)
		if is_flyer():
			fly_h = lerpf(fly_h, 1.0, delta * 2.0)
		return
	enemy = null
	var dist := flat_pos().distance_to(anchor)
	var keep := 3.5 + radius()
	if dist > keep:
		_pet_moved = _move_towards(anchor, speed * (1.3 if dist > 10.0 else 1.0), delta)
	if mode == "takip" and dp > 45.0 and not g.on_boat:
		var tp: Vector2 = ppos + Vector2(2.5, 2.5)
		if _can_stand(tp):
			position = Vector3(tp.x, g.ground_y(tp.x, tp.y), tp.y)
	if is_flyer():
		fly_h = lerpf(fly_h, 0.0, delta * 2.0)

func _lunge():
	var tw := create_tween()
	tw.tween_property(model, "position:z", 0.5, 0.1)
	tw.tween_property(model, "position:z", 0.0, 0.2)
