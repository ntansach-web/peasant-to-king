class_name Battle
extends Node3D
## Real-time battle. Spawns both armies, runs every unit's AI in one loop,
## and reports a result dictionary. Can run without HUD for automated tests.
##
## Config (see GameState.make_battle_config):
##   friendly: [{type, soldier_id}], enemy: [{type}], battle_size: int,
##   hero: {hp, damage} or null, seed: int, no_hud: bool

signal battle_ended(result: Dictionary)

const FIELD := Vector2(24.0, 16.0)        # half extents (x, z)
const ORDERS := ["charge", "follow", "defend", "retreat"]
const ORDER_NAMES := {"charge": "Charge!", "follow": "Follow me", "defend": "Hold here", "retreat": "Fall back"}

var cfg := {}
var autopilot := false          # hero driven by AI (tests)
var manual_step := false        # tests call step() themselves
var units: Array = []
var reserves := [[], []]
var projectiles: Array = []
var popups: Array = []
var order := "follow"            # last order given (for display)
var orders := {"infantry": "follow", "archers": "follow"}
var mode := "hero"              # hero | commander | spectator
var cam_zoom := 1.0
var _free_focus := Vector3.ZERO
var hero: BattleUnit
var hero_down := false
var hero_kills := 0
var defend_anchor := Vector3(0, 0, 8)
var ended := false
var outcome := ""
var elapsed := 0.0
var enemy_total := 0
var enemy_killed := 0
var enemies_routed := false
var deployed: Array = []
var fallen: Array = []
var kills := {}
var cap := 10
var rng := RandomNumberGenerator.new()
var cam: Camera3D
var hud: BattleHUD
var _reinforce_timer := 0.0
var _cam_focus := Vector3.ZERO


func configure(c: Dictionary) -> void:
	cfg = c


func _ready() -> void:
	if cfg.is_empty():
		cfg = GameState.make_battle_config()
	rng.seed = cfg.get("seed", randi())
	cap = cfg.get("battle_size", 10)
	_build_scenery()
	_spawn_armies()
	cam = Camera3D.new()
	cam.fov = 42.0
	cam.far = 200.0
	add_child(cam)
	_cam_focus = hero.position if hero else Vector3.ZERO
	_update_camera(1.0)
	cam.make_current()
	if not cfg.get("no_hud", false):
		hud = BattleHUD.new()
		hud.battle = self
		add_child(hud)
		announce("Bandits ahead! Fight!")


func _process(delta: float) -> void:
	if manual_step:
		return
	step(minf(delta, 0.05))
	_update_camera(delta)


# ------------------------------------------------------------------ setup

func _build_scenery() -> void:
	WorldArt.add_environment(self, Color(0.62, 0.82, 0.96))
	WorldArt.ground(self, Vector2(120, 90), Palette.GRASS)
	var deco := RandomNumberGenerator.new()
	deco.seed = cfg.get("seed", 1)
	for i in 14:
		var p := Vector3(deco.randf_range(-FIELD.x, FIELD.x), 0.01, deco.randf_range(-FIELD.y, FIELD.y))
		Palette.part(self, Palette.cyl(1.0, 1.0, 0.01, 10), Palette.GRASS_DARK, p, Vector3(deco.randf_range(1, 3), 1, deco.randf_range(1, 2)))
	for i in 40:
		var p := Vector3(deco.randf_range(-FIELD.x, FIELD.x), 0.12, deco.randf_range(-FIELD.y, FIELD.y))
		var col: Color = [Color(1, 0.9, 0.3), Color(1, 0.6, 0.8), Color.WHITE][i % 3]
		Palette.part(self, Palette.sphere(0.1), col, p, Vector3.ONE, Vector3.ZERO, true)
	var trees: Array = []
	for i in 90:
		var side := i % 4
		var p := Vector3.ZERO
		match side:
			0: p = Vector3(deco.randf_range(-36, 36), 0, -FIELD.y - deco.randf_range(3, 12))
			1: p = Vector3(deco.randf_range(-36, 36), 0, FIELD.y + deco.randf_range(5, 14))
			2: p = Vector3(-FIELD.x - deco.randf_range(3, 10), 0, deco.randf_range(-26, 26))
			3: p = Vector3(FIELD.x + deco.randf_range(3, 10), 0, deco.randf_range(-26, 26))
		trees.append(p)
	WorldArt.forest(self, trees)
	for i in 6:
		var p := Vector3(deco.randf_range(-FIELD.x, FIELD.x), 0.2, deco.randf_range(-FIELD.y * 0.6, FIELD.y * 0.6))
		Palette.part(self, Palette.sphere(0.5), Color(0.6, 0.6, 0.62), p, Vector3(1.2, 0.6, 1))


func _spawn_armies() -> void:
	var hero_cfg = cfg.get("hero", null)
	if hero_cfg != null:
		hero = _spawn("hero", 0, -1, Vector3(0, 0, FIELD.y - 6), hero_cfg)
		defend_anchor = hero.position
	var friends: Array = cfg.get("friendly", [])
	for i in friends.size():
		if i < cap:
			var u := _spawn(friends[i]["type"], 0, friends[i].get("soldier_id", -1), _formation_pos(0, i), {})
			u.slot_offset = _slot_offset(i)
		else:
			reserves[0].append(friends[i])
	var foes: Array = cfg.get("enemy", [])
	enemy_total = foes.size()
	for i in foes.size():
		if i < cap:
			_spawn(foes[i]["type"], 1, -1, _formation_pos(1, i), {})
		else:
			reserves[1].append(foes[i])


func _formation_pos(team: int, i: int) -> Vector3:
	var row := i / 5
	var col := i % 5
	var x := (col - 2) * 1.7 + rng.randf_range(-0.2, 0.2)
	if team == 0:
		return Vector3(x, 0, FIELD.y - 4.0 + row * 1.6)
	return Vector3(x, 0, -FIELD.y + 4.0 - row * 1.6 + 2.0 * (row % 2))


func _slot_offset(i: int) -> Vector3:
	var row := i / 5
	var col := i % 5
	return Vector3((col - 2) * 1.6, 0, 2.2 + row * 1.6)


func _spawn(type: String, team: int, soldier_id: int, pos: Vector3, stats: Dictionary) -> BattleUnit:
	var u := BattleUnit.new()
	u.position = pos
	add_child(u)
	u.setup(type, team, stats)
	u.soldier_id = soldier_id
	u.rotation.y = 0.0 if team == 0 else PI
	units.append(u)
	if team == 0 and soldier_id >= 0:
		deployed.append(soldier_id)
	return u


# ------------------------------------------------------------------ commands

static func group_of(u: BattleUnit) -> String:
	return "archers" if u.ranged else "infantry"


## Gives an order to "all", "infantry" or "archers".
## Hero = you steer with the joystick. Commander = hero fights on its own and
## the camera pulls back for giving orders. Spectator = free camera, just watch.
func set_mode(m: String) -> void:
	mode = m
	_free_focus = _cam_focus
	cam_zoom = 1.0 if m == "hero" else 1.6
	if hud:
		hud.refresh_mode()
	announce({"hero": "Hero mode: you fight!", "commander": "Commander mode: lead your army", "spectator": "Spectator mode: enjoy the view"}[m])


func player_controls_hero() -> bool:
	return mode == "hero" and not autopilot


func set_order(o: String, group := "all") -> void:
	if not o in ORDERS:
		return
	order = o
	if o == "defend":
		defend_anchor = hero.position if hero and hero.is_active() else _team_centroid(0)
	for g in orders:
		if group == "all" or group == g:
			orders[g] = o
	for u in units:
		if u.team == 0:
			u.retarget_timer = 0.0
	var who: String = {"all": "Everyone", "infantry": "Infantry", "archers": "Archers"}[group]
	announce("%s: %s" % [who, ORDER_NAMES[o]])
	if hud:
		hud.refresh_orders()


func flee() -> void:
	_finish("fled")


# ------------------------------------------------------------------ simulation

func step(delta: float) -> void:
	if ended:
		return
	elapsed += delta
	var friends: Array = []
	var foes: Array = []
	for u in units:
		if u.is_active():
			(friends if u.team == 0 else foes).append(u)
	for u in friends:
		_think(u, delta, foes)
	for u in foes:
		_think(u, delta, friends)
	var active: Array = friends + foes
	for u in active:
		u.position += u.velocity * delta
	_separate(active)
	for u in active:
		u.position.x = clampf(u.position.x, -FIELD.x, FIELD.x)
		u.position.z = clampf(u.position.z, -FIELD.y - (3.0 if u.routing else 0.0), FIELD.y)
		if u.routing and u.position.z <= -FIELD.y - 2.5:
			u.fled = true
			u.visible = false
	for u in units:
		u.animate(delta)
	_step_projectiles(delta)
	_step_popups(delta)
	_cleanup()
	_reinforce_timer -= delta
	if _reinforce_timer <= 0.0:
		_reinforce_timer = 1.0
		_reinforce()
	_check_morale()
	_check_end()


func _think(u: BattleUnit, delta: float, enemies: Array) -> void:
	u.attack_timer -= delta
	if u.is_hero and player_controls_hero():
		var mv := _player_input()
		var dir := Vector3(mv.x, 0, mv.y)
		u.velocity = dir * u.speed
		var t := _nearest(u, enemies, u.attack_range + 0.4)
		if t and u.attack_timer <= 0.0:
			_attack(u, t)
		if dir.length() > 0.1:
			u.face(dir)
		elif t:
			u.face(t.position - u.position)
		return
	if u.routing:
		u.velocity = Vector3(0, 0, -1) * u.speed * 1.15
		u.face(u.velocity)
		return
	var mode := "charge"
	if u.team == 0 and not u.is_hero:
		mode = orders[group_of(u)]
		if mode == "follow" and (hero == null or not hero.is_active()):
			mode = "charge"
	elif u.is_hero and not autopilot:
		mode = "guard"
	var goal := u.position
	var engage := INF
	match mode:
		"guard":
			engage = 6.0
		"follow":
			goal = hero.position + u.slot_offset
			engage = u.attack_range if u.ranged else 7.0
		"defend":
			goal = defend_anchor + u.slot_offset
			engage = u.attack_range if u.ranged else 4.5
		"retreat":
			goal = Vector3(clampf(u.position.x, -FIELD.x, FIELD.x), 0, FIELD.y - 0.5 - u.slot_offset.z * 0.3)
			engage = 1.2 if not u.ranged else 0.0
	u.retarget_timer -= delta
	if u.retarget_timer <= 0.0 or u.target == null or not u.target.is_active():
		u.retarget_timer = 0.35 + rng.randf() * 0.25
		u.target = _nearest(u, enemies, engage)
	if u.target and u.target.is_active():
		var to := u.target.position - u.position
		to.y = 0
		var d := to.length()
		# defenders don't chase far from their post
		if mode == "defend" and not u.ranged and u.position.distance_to(goal) > 7.0:
			u.target = null
		elif d > u.attack_range:
			u.velocity = to / maxf(d, 0.001) * u.speed
			u.face(to)
			return
		else:
			u.velocity = Vector3.ZERO
			u.face(to)
			if u.attack_timer <= 0.0:
				_attack(u, u.target)
			return
	# no target: go to formation goal
	if mode == "charge" or mode == "guard":
		u.velocity = Vector3.ZERO
		return
	var g := goal - u.position
	g.y = 0
	var gd := g.length()
	if gd > 0.35:
		var spd := u.speed * (1.25 if mode == "retreat" else 1.0) * clampf(gd, 0.4, 1.0)
		u.velocity = g / gd * spd
		u.face(g)
	else:
		u.velocity = Vector3.ZERO
		u.face(Vector3(0, 0, -1))


func _player_input() -> Vector2:
	var v := Vector2.ZERO
	if hud and hud.joystick:
		v = hud.joystick.output
	var k := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if k != Vector2.ZERO:
		v = k.normalized()
	return v.limit_length(1.0)


func _nearest(u: BattleUnit, list: Array, max_d: float) -> BattleUnit:
	var best: BattleUnit = null
	var best_d := max_d * max_d
	for e in list:
		if not e.is_active():
			continue
		var d: float = u.position.distance_squared_to(e.position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _attack(u: BattleUnit, t: BattleUnit) -> void:
	u.attack_timer = u.cooldown * rng.randf_range(0.9, 1.1)
	u.play_attack()
	var dmg := maxf(1.0, roundf(u.damage * rng.randf_range(0.85, 1.15) - t.armor))
	if u.ranged:
		var p := Projectile.new()
		add_child(p)
		var dist := u.position.distance_to(t.position)
		var miss := rng.randf() < 0.15 + 0.15 * dist / u.attack_range
		p.setup(u, t, dmg, miss, u.type == "archer")
		projectiles.append(p)
	else:
		_hit(u, t, dmg)


func _hit(attacker: BattleUnit, t: BattleUnit, dmg: float) -> void:
	if not t.is_active():
		return
	var killed := t.take_damage(dmg)
	if (attacker and attacker.is_hero) or t.is_hero:
		popup(t.position + Vector3(0, 2.0, 0), str(int(dmg)), Color(1, 0.9, 0.3) if t.team == 1 else Color(1, 0.4, 0.4))
	if killed:
		_on_killed(t, attacker)


func _on_killed(t: BattleUnit, killer: BattleUnit) -> void:
	t.velocity = Vector3.ZERO
	if killer and is_instance_valid(killer):
		killer.kills += 1
		if killer.team == 0:
			if killer.is_hero:
				hero_kills += 1
			elif killer.soldier_id >= 0:
				kills[killer.soldier_id] = kills.get(killer.soldier_id, 0) + 1
	if t.team == 1:
		enemy_killed += 1
	elif t.is_hero:
		hero_down = true
		announce("You were knocked out! Your troops fight on...")
	elif t.soldier_id >= 0:
		fallen.append(t.soldier_id)


func _separate(active: Array) -> void:
	var n := active.size()
	const R := 0.85
	for i in n:
		var a: BattleUnit = active[i]
		for j in range(i + 1, n):
			var b: BattleUnit = active[j]
			var dx := b.position.x - a.position.x
			var dz := b.position.z - a.position.z
			var l2 := dx * dx + dz * dz
			if l2 < R * R:
				var l := sqrt(l2)
				if l < 0.001:
					dx = rng.randf_range(-1, 1)
					dz = rng.randf_range(-1, 1)
					l = sqrt(dx * dx + dz * dz)
				var push := (R - l) * 0.5 / l
				var wa := 0.25 if a.is_hero else 1.0
				var wb := 0.25 if b.is_hero else 1.0
				a.position.x -= dx * push * wa
				a.position.z -= dz * push * wa
				b.position.x += dx * push * wb
				b.position.z += dz * push * wb


func _step_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Projectile = projectiles[i]
		if p.step(delta):
			if not p.miss and p.target and p.target.is_active():
				_hit(p.shooter if is_instance_valid(p.shooter) else null, p.target, p.damage)
			projectiles.remove_at(i)
			p.queue_free()


func _cleanup() -> void:
	for i in range(units.size() - 1, -1, -1):
		var u: BattleUnit = units[i]
		if (not u.alive and u.death_time() > 6.0) or u.fled:
			units.remove_at(i)
			u.queue_free()


func _reinforce() -> void:
	for team in [0, 1]:
		if reserves[team].is_empty():
			continue
		var active := 0
		for u in units:
			if u.team == team and u.is_active() and not u.is_hero and not u.routing:
				active += 1
		while active < cap and not reserves[team].is_empty():
			var r: Dictionary = reserves[team].pop_front()
			var x := rng.randf_range(-8, 8)
			var pos := Vector3(x, 0, FIELD.y - 0.5) if team == 0 else Vector3(x, 0, -FIELD.y + 0.5)
			var u := _spawn(r["type"], team, r.get("soldier_id", -1), pos, {})
			u.slot_offset = _slot_offset(deployed.size() % cap)
			active += 1
			if team == 0:
				announce("Reinforcements arrive!")


func _check_morale() -> void:
	if enemies_routed or enemy_total < 4:
		return
	var remaining: int = reserves[1].size()
	for u in units:
		if u.team == 1 and u.is_active():
			remaining += 1
	if remaining > 0 and remaining <= int(ceil(enemy_total * Balance.ROUT_FRACTION)):
		enemies_routed = true
		reserves[1].clear()
		for u in units:
			if u.team == 1 and u.is_active():
				u.routing = true
				u.target = null
		announce("The bandits are running away!")


func _check_end() -> void:
	var friends_alive: int = reserves[0].size()
	var foes_fighting: int = reserves[1].size()
	var all_friends_at_edge := true
	for u in units:
		if not u.is_active():
			continue
		if u.team == 0:
			friends_alive += 1
			if u.position.z < FIELD.y - 2.0:
				all_friends_at_edge = false
		elif not u.routing:
			foes_fighting += 1
	if foes_fighting == 0:
		_finish("victory")
	elif friends_alive == 0:
		_finish("defeat")
	elif orders["infantry"] == "retreat" and orders["archers"] == "retreat" and hero_down and all_friends_at_edge:
		_finish("fled")


func _finish(o: String) -> void:
	if ended:
		return
	ended = true
	outcome = o
	var res := make_result()
	battle_ended.emit(res)
	if hud:
		hud.show_result(res)


func make_result() -> Dictionary:
	return {"outcome": outcome, "enemy_killed": enemy_killed, "enemy_total": enemy_total,
		"fallen": fallen.duplicate(), "kills": kills.duplicate(), "deployed": deployed.duplicate(),
		"hero_kills": hero_kills, "hero_down": hero_down, "duration": elapsed}


# ------------------------------------------------------------------ presentation

func team_count(team: int) -> int:
	var n: int = reserves[team].size()
	for u in units:
		if u.team == team and u.is_active() and not (team == 1 and u.routing):
			n += 1
	return n


func _team_centroid(team: int) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for u in units:
		if u.team == team and u.is_active():
			sum += u.position
			n += 1
	return sum / n if n > 0 else Vector3.ZERO


func _update_camera(delta: float) -> void:
	var focus := _cam_focus
	if mode != "hero":
		var mv := _player_input()
		_free_focus += Vector3(mv.x, 0, mv.y) * 14.0 * cam_zoom * delta
		_free_focus.x = clampf(_free_focus.x, -FIELD.x, FIELD.x)
		_free_focus.z = clampf(_free_focus.z, -FIELD.y, FIELD.y)
		focus = _free_focus
	elif hero and hero.is_active():
		focus = hero.position
	else:
		var c := _team_centroid(0)
		if c != Vector3.ZERO:
			focus = c
	_cam_focus = _cam_focus.lerp(focus, minf(1.0, delta * 5.0))
	cam.position = _cam_focus + Vector3(0, 12.5, 12.0) * cam_zoom
	cam.look_at(_cam_focus + Vector3(0, 0, -1.0), Vector3.UP)


func announce(text: String) -> void:
	if hud:
		hud.announce(text)


func popup(pos: Vector3, text: String, color: Color) -> void:
	if cfg.get("no_hud", false):
		return
	var l := WorldArt.label(self, text, pos, 96, color)
	popups.append({"node": l, "t": 0.0})


func _step_popups(delta: float) -> void:
	for i in range(popups.size() - 1, -1, -1):
		var p: Dictionary = popups[i]
		p["t"] += delta
		var l: Label3D = p["node"]
		l.position.y += delta * 1.5
		l.modulate.a = clampf(1.2 - p["t"], 0.0, 1.0)
		if p["t"] > 1.2:
			l.queue_free()
			popups.remove_at(i)
