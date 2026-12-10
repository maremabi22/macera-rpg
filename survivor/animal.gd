extends Node3D
# Yaratık: dolaşır, kaçar ya da saldırır. Bayıltılıp beslenirse evcilleşir, büyükse binilir.

const D = preload("res://data.gd")
const P = preload("res://player.gd")

var g          # main.gd
var kind := ""
var info := {}
var hp := 10.0
var maxhp := 10.0
var home := Vector2.ZERO
var roam := 20.0
var state := "gez"        # gez, kac, saldir, bayil, takip, binek
var target_pos := Vector2.ZERO
var think := 0.0
var attack_cd := 0.0
var knock_t := 0.0
var tamed := false
var fed := 0
var pet_name := ""
var enemy: Node3D = null  # evcilken saldırdığı yaratık
var model: Node3D
var legs: Array = []
var walk_t := 0.0
var hurt_t := 0.0
var hp_bar: MeshInstance3D

func setup(game, k: String, pos: Vector2):
	g = game
	kind = k
	info = D.ANIMALS[k]
	maxhp = info["hp"]
	hp = maxhp
	home = pos
	roam = 18.0 if info["size"] < 2.0 else 26.0
	position = Vector3(pos.x, g.terrain.height(pos.x, pos.y), pos.y)
	target_pos = pos
	_build()

func _build():
	model = Node3D.new()
	add_child(model)
	var s: float = info["size"]
	match kind:
		"tavsan":
			var c := Color(0.75, 0.62, 0.48)
			P._sphere(model, 0.22, Vector3(0, 0.22, 0), c).scale = Vector3(1, 0.9, 1.3)
			P._sphere(model, 0.13, Vector3(0, 0.38, 0.22), c)
			P._box(model, Vector3(0.05, 0.22, 0.04), Vector3(-0.05, 0.56, 0.2), c)
			P._box(model, Vector3(0.05, 0.22, 0.04), Vector3(0.05, 0.56, 0.2), c)
			P._sphere(model, 0.07, Vector3(0, 0.26, -0.28), Color(0.95, 0.95, 0.95))
		"yengec":
			var c := Color(0.85, 0.25, 0.15)
			P._sphere(model, 0.25, Vector3(0, 0.15, 0), c).scale = Vector3(1.3, 0.5, 1)
			P._sphere(model, 0.09, Vector3(-0.3, 0.15, 0.22), c)
			P._sphere(model, 0.09, Vector3(0.3, 0.15, 0.22), c)
			P._box(model, Vector3(0.04, 0.12, 0.04), Vector3(-0.08, 0.28, 0.15), Color(0.1, 0.1, 0.1))
			P._box(model, Vector3(0.04, 0.12, 0.04), Vector3(0.08, 0.28, 0.15), Color(0.1, 0.1, 0.1))
		"domuz":
			var c := Color(0.4, 0.28, 0.2)
			P._box(model, Vector3(0.55, 0.5, 1.0), Vector3(0, 0.55, 0), c)
			P._box(model, Vector3(0.4, 0.38, 0.35), Vector3(0, 0.6, 0.6), c.darkened(0.1))
			P._box(model, Vector3(0.2, 0.16, 0.12), Vector3(0, 0.52, 0.82), Color(0.8, 0.55, 0.5))
			P._box(model, Vector3(0.04, 0.14, 0.04), Vector3(-0.13, 0.45, 0.82), Color(0.95, 0.92, 0.85))
			P._box(model, Vector3(0.04, 0.14, 0.04), Vector3(0.13, 0.45, 0.82), Color(0.95, 0.92, 0.85))
			_legs4(c, 0.2, 0.32, 0.36, 0.08)
		"dodo":
			var c := Color(0.55, 0.55, 0.62)
			P._sphere(model, 0.35, Vector3(0, 0.6, 0), c).scale = Vector3(1, 1, 1.15)
			P._sphere(model, 0.18, Vector3(0, 0.98, 0.22), c)
			P._box(model, Vector3(0.1, 0.1, 0.25), Vector3(0, 0.95, 0.45), Color(0.95, 0.8, 0.2))
			_legs2(Color(0.95, 0.75, 0.2), 0.12, 0.3, 0.04)
		"otcul":
			var c := Color(0.45, 0.6, 0.4)
			P._sphere(model, 1.0, Vector3(0, 2.3, 0), c).scale = Vector3(1.0, 0.85, 1.6)
			var neck := P._cyl(model, 0.25, 3.2, Vector3(0, 3.7, 1.9), c, 0.4)
			neck.rotation_degrees.x = 35
			P._box(model, Vector3(0.45, 0.4, 0.7), Vector3(0, 5.0, 2.95), c)
			var tail := P._cyl(model, 0.05, 2.8, Vector3(0, 2.0, -2.6), c, 0.35)
			tail.rotation_degrees.x = -70
			_legs4(c.darkened(0.15), 0.6, 1.0, 1.6, 0.28)
		"yirtici":
			var c := Color(0.75, 0.45, 0.2)
			var body := P._box(model, Vector3(0.45, 0.5, 1.1), Vector3(0, 1.1, 0), c)
			body.rotation_degrees.x = -12
			var tail := P._cyl(model, 0.04, 1.3, Vector3(0, 1.05, -1.1), c, 0.2)
			tail.rotation_degrees.x = -75
			P._box(model, Vector3(0.32, 0.32, 0.6), Vector3(0, 1.45, 0.75), c)
			P._box(model, Vector3(0.28, 0.1, 0.4), Vector3(0, 1.26, 0.85), c.darkened(0.3))
			P._box(model, Vector3(0.47, 0.08, 0.5), Vector3(0, 1.32, 0.05), Color(0.3, 0.2, 0.1))
			P._box(model, Vector3(0.05, 0.05, 0.03), Vector3(0.12, 1.52, 1.05), Color(1, 0.9, 0.1), 2.0)
			P._box(model, Vector3(0.05, 0.05, 0.03), Vector3(-0.12, 1.52, 1.05), Color(1, 0.9, 0.1), 2.0)
			_legs2(c.darkened(0.2), 0.2, 0.85, 0.09)
		"dev":
			var c := Color(0.32, 0.38, 0.25)
			var body := P._sphere(model, 1.3, Vector3(0, 3.2, 0), c)
			body.scale = Vector3(0.9, 0.95, 1.5)
			body.rotation_degrees.x = -15
			var tail := P._cyl(model, 0.1, 4.0, Vector3(0, 2.8, -3.0), c, 0.7)
			tail.rotation_degrees.x = -72
			P._box(model, Vector3(1.1, 1.0, 1.7), Vector3(0, 4.5, 2.2), c)
			P._box(model, Vector3(1.0, 0.35, 1.5), Vector3(0, 3.85, 2.3), c.darkened(0.25))
			for i in 5:
				P._box(model, Vector3(0.08, 0.18, 0.08), Vector3(-0.4 + i * 0.2, 4.0, 2.95), Color(0.95, 0.95, 0.85))
			P._box(model, Vector3(0.1, 0.1, 0.05), Vector3(0.4, 4.8, 3.05), Color(1, 0.3, 0.1), 3.0)
			P._box(model, Vector3(0.1, 0.1, 0.05), Vector3(-0.4, 4.8, 3.05), Color(1, 0.3, 0.1), 3.0)
			P._box(model, Vector3(0.12, 0.5, 0.12), Vector3(0.5, 3.0, 1.4), c)
			P._box(model, Vector3(0.12, 0.5, 0.12), Vector3(-0.5, 3.0, 1.4), c)
			_legs2(c.darkened(0.15), 0.6, 2.2, 0.35)
	var bm := QuadMesh.new()
	bm.size = Vector2(1.0, 0.1)
	hp_bar = MeshInstance3D.new()
	hp_bar.mesh = bm
	var m := P.mat(Color(0.9, 0.2, 0.2), 1.0)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	hp_bar.material_override = m
	hp_bar.position.y = _top() + 0.4
	hp_bar.visible = false
	add_child(hp_bar)

func _top() -> float:
	match kind:
		"otcul": return 5.4
		"dev": return 5.3
		"yirtici": return 1.8
		"domuz": return 0.9
		"dodo": return 1.2
	return 0.6

func _legs4(c: Color, hw: float, hl: float, leg_h: float, r: float):
	for p in [Vector2(-hw, hl), Vector2(hw, hl), Vector2(-hw, -hl), Vector2(hw, -hl)]:
		var piv := Node3D.new()
		piv.position = Vector3(p.x, leg_h, p.y)
		model.add_child(piv)
		P._cyl(piv, r, leg_h, Vector3(0, -leg_h * 0.5, 0), c)
		legs.append(piv)

func _legs2(c: Color, hw: float, leg_h: float, r: float):
	for x in [-hw, hw]:
		var piv := Node3D.new()
		piv.position = Vector3(x, leg_h, 0)
		model.add_child(piv)
		P._cyl(piv, r, leg_h, Vector3(0, -leg_h * 0.5, 0), c)
		P._box(piv, Vector3(r * 2.5, r, r * 4.0), Vector3(0, -leg_h, r * 1.2), c)
		legs.append(piv)

func flat_pos() -> Vector2:
	return Vector2(position.x, position.z)

func radius() -> float:
	return 0.4 + float(info["size"]) * 0.5

func can_ride() -> bool:
	return tamed and float(info["size"]) >= 0.9

func display_name() -> String:
	if tamed:
		return pet_name
	return info["name"]

func take_hit(dmg: float, from_player: bool):
	hp -= dmg
	hurt_t = 0.25
	hp_bar.visible = true
	if hp <= 0.0:
		return
	if tamed:
		return
	if state == "bayil":
		return
	var mood: String = info["mood"]
	# bayılma: evcilleştirilebilen yaratık canı azalınca bayılır
	if info.has("tame") and hp < maxhp * 0.3:
		state = "bayil"
		knock_t = 40.0
		model.rotation.z = PI * 0.5
		g.toast(info["name"] + " bayıldı! Yemeği varsa yanına gidip besle: " + D.item_name(info["eats"]))
		return
	if mood == "kac":
		state = "kac"
		think = 4.0
	elif from_player:
		state = "saldir"

func feed() -> bool:
	# true: evcilleşti
	fed += 1
	knock_t = 40.0
	if fed >= int(info["tame"]):
		tamed = true
		state = "takip"
		pet_name = g.pet_names[randi() % g.pet_names.size()]
		hp = maxhp
		model.rotation.z = 0.0
		hp_bar.visible = false
		return true
	return false

func _move_towards(dest: Vector2, speed: float, delta: float) -> bool:
	var p := flat_pos()
	var dir := dest - p
	var dist := dir.length()
	if dist < 0.3:
		return false
	var step := minf(speed * delta, dist)
	var np := p + dir / dist * step
	var h: float = g.terrain.height(np.x, np.y)
	if h < 0.15 and kind != "yengec" and state != "binek":
		return false
	if h < -1.0:
		return false
	position.x = np.x
	position.z = np.y
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), delta * 8.0)
	walk_t += delta * speed * 2.2
	return true

func _process(delta):
	if g == null or g.paused_world:
		return
	attack_cd = maxf(attack_cd - delta, 0.0)
	if hurt_t > 0.0:
		hurt_t -= delta
		model.scale = Vector3.ONE * (1.0 + hurt_t * 0.4)
	var moved := false
	var ppos: Vector2 = g.player_flat()
	var dp := flat_pos().distance_to(ppos)
	var speed: float = info["speed"]
	match state:
		"binek":
			position = g.player.position
			rotation.y = g.player.rotation.y
			moved = g.player.moving
			walk_t += delta * 10.0 if moved else 0.0
		"bayil":
			knock_t -= delta
			if knock_t <= 0.0:
				state = "gez"
				fed = 0
				hp = maxhp * 0.5
				model.rotation.z = 0.0
		"takip":
			if enemy and is_instance_valid(enemy) and enemy.hp > 0.0 and enemy.state != "bayil" and enemy.flat_pos().distance_to(ppos) < 25.0:
				var ed := flat_pos().distance_to(enemy.flat_pos())
				if ed > radius() + enemy.radius() + 0.3:
					moved = _move_towards(enemy.flat_pos(), speed * 1.1, delta)
				elif attack_cd <= 0.0:
					attack_cd = 1.2
					_lunge()
					g.animal_hit(enemy, float(info["dmg"]) * 1.5, false)
			else:
				enemy = null
				if dp > 4.0 + radius():
					moved = _move_towards(ppos, speed * (1.3 if dp > 10.0 else 1.0), delta)
				if dp > 40.0:
					position = g.player.position + Vector3(2, 0, 2)
			hp = minf(hp + delta * 0.5, maxhp)
		"kac":
			think -= delta
			var away := flat_pos() - ppos
			if away.length() < 0.1:
				away = Vector2(1, 0)
			moved = _move_towards(flat_pos() + away.normalized() * 5.0, speed, delta)
			if think <= 0.0:
				state = "gez"
		"saldir":
			if dp > 30.0 or g.player_dead or g.on_boat:
				state = "gez"
			elif dp > radius() + 0.8:
				moved = _move_towards(ppos, speed, delta)
			elif attack_cd <= 0.0:
				attack_cd = 1.4
				_lunge()
				g.damage_player(float(info["dmg"]), info["name"])
		_:  # gez
			think -= delta
			if think <= 0.0:
				think = randf_range(2.0, 6.0)
				var a := randf() * TAU
				target_pos = home + Vector2(cos(a), sin(a)) * randf() * roam
			moved = _move_towards(target_pos, speed * 0.35, delta)
			var mood: String = info["mood"]
			if mood == "kac" and dp < 5.0 and not g.on_boat:
				state = "kac"
				think = 3.0
			elif mood == "vahsi" and dp < 13.0 and not g.player_dead and not g.on_boat:
				state = "saldir"
	if state != "binek":
		position.y = lerpf(position.y, maxf(g.terrain.height(position.x, position.z), -0.3), minf(delta * 10.0, 1.0))
	var sw := sin(walk_t) * 0.5 if moved else 0.0
	for i in legs.size():
		legs[i].rotation.x = sw * (1.0 if i % 2 == 0 else -1.0) * (1.0 if i < 2 else -1.0)
	if hp_bar.visible:
		hp_bar.scale.x = clampf(hp / maxhp, 0.02, 1.0)

func _lunge():
	var tw := create_tween()
	tw.tween_property(model, "position:z", 0.5, 0.1)
	tw.tween_property(model, "position:z", 0.0, 0.2)
