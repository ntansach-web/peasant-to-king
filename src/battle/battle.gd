class_name Battle
extends Node3D
## Real-time battle. Spawns both armies, runs every unit's AI in one loop,
## and reports a result dictionary. Can run without HUD for automated tests.
##
## Config (see GameState.make_battle_config):
##   friendly: [{type, soldier_id}], enemy: [{type}], battle_size: int,
##   hero: {hp, damage} or null, seed: int, no_hud: bool

signal battle_ended(result: Dictionary)

const BASE_FIELD := Vector2(26.0, 19.0)   # half extents (x, z) for 10 a side
const ORDERS := ["charge", "follow", "defend", "retreat"]
const ORDER_NAMES := {"charge": "Charge! Attack the nearest bandits", "follow": "Follow me and fight near me", "defend": "Hold this spot and guard it", "retreat": "Fall back to our side"}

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
var boss_unit: BattleUnit = null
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
var time_scale := 1             # fast-forward: 1, 2 or 4
var _perf_t := 0.0             # auto quality: watches the frame rate
var _perf_frames := 0
var quality_drops := 0
var _decor_hidden := false
var field := BASE_FIELD
var crowd: CrowdRenderer
var fps_samples: Array = []
var rng := RandomNumberGenerator.new()
var cam: Camera3D
var hud: BattleHUD
var _reinforce_timer := 0.0
# Siege (cfg.siege): a wall across the field with a gate the attackers must break.
var siege := false
var wall_z := -5.0
const GATE_HALF := 1.8
var gate_hp := 0.0
var gate_max := 1.0
var _gate_node: Node3D
var _gate_label: Label3D
var _cam_focus := Vector3.ZERO


func configure(c: Dictionary) -> void:
	cfg = c


func _ready() -> void:
	if cfg.is_empty():
		cfg = GameState.make_battle_config()
	rng.seed = cfg.get("seed", randi())
	cap = cfg.get("battle_size", 10)
	var on_field := mini(cap, maxi(cfg.get("friendly", []).size(), cfg.get("enemy", []).size()))
	var grow := clampf(sqrt(float(on_field) / 10.0), 1.0, 3.2)
	field = BASE_FIELD * grow
	siege = cfg.get("siege", false)
	_build_scenery()
	if siege:
		_build_siege()
	crowd = CrowdRenderer.new()
	crowd.battle = self
	add_child(crowd)
	_spawn_armies()
	cam = Camera3D.new()
	cam.fov = 42.0
	cam.far = 400.0
	add_child(cam)
	_cam_focus = hero.position if hero else Vector3.ZERO
	cam_zoom = clampf(0.85 + field.x / BASE_FIELD.x * 0.2, 1.0, 1.5)
	_update_camera(1.0)
	cam.make_current()
	if not cfg.get("no_hud", false):
		hud = BattleHUD.new()
		hud.battle = self
		add_child(hud)
		Sfx.play("horn", -4.0)
		var bd := WorldDefs.get_boss(cfg.get("boss", ""))
		if not bd.is_empty():
			announce("%s %s: \"%s\"" % [bd["name"], "★".repeat(bd["stars"]), bd["tagline"]])
		else:
			announce(("%s! Fight!" % cfg["enemy_name"]) if cfg.has("enemy_name") else "Bandits ahead! Fight!" if not cfg.get("skirmish", false) else "%s vs %d bandits! Fight!" % [army_label(), team_count(1)])


func _process(delta: float) -> void:
	if manual_step:
		return
	# Keep game time close to real time even at low frame rates (up to 3 small
	# steps a frame), and run extra steps for fast-forward.
	var d := minf(delta, 0.15)
	var n := clampi(int(ceil(d / 0.05)), 1, 3)
	for i in n * time_scale:
		step(d / n)
	if not cfg.get("skirmish", false):
		GameState.play_time += delta
	_update_camera(delta)
	crowd.update_all(delta, cam)
	if elapsed > 2.0 and fps_samples.size() < 600:
		fps_samples.append(Engine.get_frames_per_second())
	_auto_quality(delta)


## If the battle runs slowly, lower the cost on the fly: first sharper-vs-faster
## graphics, then fewer soldiers on the field at once (the rest wait as reserves).
func _auto_quality(delta: float) -> void:
	if elapsed < 2.0 or cfg.get("no_hud", false):
		return
	_perf_t += delta
	_perf_frames += 1
	if _perf_t < 3.0:
		return
	var fps := _perf_frames / _perf_t
	_perf_t = 0.0
	_perf_frames = 0
	if fps >= 22.0:
		return
	if not GameState.fast_graphics:
		GameState.fast_graphics = true
		GameState.apply_graphics(get_viewport())
	elif not _decor_hidden:
		_decor_hidden = true
		for n in get_tree().get_nodes_in_group("battle_decor"):
			n.visible = false
		crowd.cheap = true
	elif cap > 12:
		cap = maxi(12, int(cap * 0.7))
		GameState.auto_cap = mini(GameState.auto_cap, cap)
	else:
		return
	quality_drops += 1
	if hud:
		announce("Lowering detail to keep things smooth")


# ------------------------------------------------------------------ setup

func _build_scenery() -> void:
	WorldArt.add_environment(self, Color(0.62, 0.82, 0.96))
	WorldArt.ground(self, field * 2.0 + Vector2(90, 70), Palette.GRASS)
	WorldArt.meadow(self, field, cfg.get("seed", 1))


func _spawn_armies() -> void:
	var hero_cfg = cfg.get("hero", null)
	if hero_cfg != null:
		hero = _spawn("hero", 0, -1, Vector3(0, 0, _start_z()), hero_cfg)
		hero.look_level = int(hero_cfg.get("level", 1))
		hero.gear = hero_cfg.get("gear", {})
		hero.make_node(self)
		defend_anchor = hero.position
	var friends: Array = cfg.get("friendly", [])
	for i in friends.size():
		if i < cap:
			_spawn(friends[i]["type"], 0, friends[i].get("soldier_id", -1), Vector3.ZERO, {}, friends[i].get("faction", ""))
		else:
			reserves[0].append(friends[i])
	assign_slots(0)
	var anchor0 := Vector3(0, 0, _start_z())
	for u in units:
		if u.team == 0 and not u.is_hero:
			u.position = anchor0 + u.slot_offset
	var foes: Array = cfg.get("enemy", [])
	enemy_total = foes.size()
	for i in foes.size():
		if i < cap:
			_spawn(foes[i]["type"], 1, -1, Vector3.ZERO, {}, foes[i].get("faction", ""))
		else:
			reserves[1].append(foes[i])
	assign_slots(1)
	var anchor1 := Vector3(0, 0, -_start_z() + 1.0)
	if siege:
		anchor1 = Vector3(0, 0, wall_z - 3.0)   # defenders wait behind the wall
	for u in units:
		if u.team == 1:
			u.position = anchor1 + Vector3(-u.slot_offset.x, 0, -u.slot_offset.z) + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
			u.rotation.y = PI


const SLOT_GAP := 1.45        # side-to-side room in a block (Nick: less bunched)
const ROW_GAP := 1.35         # front-to-back room between ranks


## Armies start a short march apart, even on big fields.
func _start_z() -> float:
	return minf(field.y - 5.0, 16.0)


## Arranges a team into neat blocks: infantry in front, archers behind.
## slot_offset is relative to the hero (follow) or anchor (hold), facing -Z.
func assign_slots(team: int) -> void:
	var inf: Array = []
	var arc: Array = []
	for u in units:
		if u.team == team and u.is_active() and not u.is_hero:
			(arc if u.ranged else inf).append(u)
	var z := 2.2
	for list in [inf, arc]:
		if list.is_empty():
			continue
		var cols := clampi(int(ceil(sqrt(list.size() * 3.0))), 5, 24)
		cols = mini(cols, list.size())
		var rows := int(ceil(float(list.size()) / cols))
		for i in list.size():
			var r: int = i / cols
			var c: int = i % cols
			var in_row: int = cols if r < rows - 1 else list.size() - r * cols
			list[i].slot_offset = Vector3((c - (in_row - 1) / 2.0) * SLOT_GAP, 0, z + r * ROW_GAP)
		z += rows * ROW_GAP + 1.4


func _spawn(type: String, team: int, soldier_id: int, pos: Vector3, stats: Dictionary, faction := "") -> BattleUnit:
	var u := BattleUnit.new()
	u.position = pos
	u.setup(type, team, stats)
	u.faction = faction
	u.soldier_id = soldier_id
	u.rotation.y = 0.0 if team == 0 else PI
	units.append(u)
	if u.is_boss:
		# bosses get the detailed model and a name tag, like the hero
		u.make_node(self)
		boss_unit = u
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
	cam_zoom = clampf(0.85 + field.x / BASE_FIELD.x * 0.2, 1.0, 1.5) if m == "hero" else clampf(1.4 * field.x / BASE_FIELD.x, 1.6, 3.5)
	if hud:
		hud.refresh_mode()
	announce({"hero": "Hero mode: you fight! (tap Mode to switch)", "commander": "Lead mode: your hero fights alone, you give orders", "spectator": "Watch mode: sit back. Tap Mode again to give orders"}[m])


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


func average_fps() -> float:
	if fps_samples.is_empty():
		return 0.0
	var s := 0.0
	for f in fps_samples:
		s += f
	return s / fps_samples.size()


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
	_grids = [_build_grid(friends), _build_grid(foes)]
	for u in friends:
		_think(u, delta, foes)
	for u in foes:
		_think(u, delta, friends)
	var active: Array = friends + foes
	if siege:
		for u in active:
			_siege_think(u, delta)
	for u in active:
		u.position += u.velocity * delta
	_separate(active)
	if siege:
		for u in active:
			_wall_clamp(u)
	for u in active:
		u.position.x = clampf(u.position.x, -field.x, field.x)
		u.position.z = clampf(u.position.z, -field.y - (3.0 if u.routing else 0.0), field.y)
		if u.routing and u.position.z <= -field.y - 2.5:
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
	var sprint := 1.0
	if u.team == 0 and not u.is_hero:
		mode = orders[group_of(u)]
		if mode == "charge" and u.target and u.target.is_active():
			sprint = 1.2
		if (mode == "follow" or mode == "guard") and (hero == null or not hero.is_active()):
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
			goal = Vector3(clampf(u.position.x, -field.x, field.x), 0, field.y - 0.5 - u.slot_offset.z * 0.3)
			engage = 1.2 if not u.ranged else 0.0
	u.retarget_timer -= delta
	if u.retarget_timer <= 0.0 or u.target == null or not u.target.is_active():
		u.retarget_timer = 0.35 + rng.randf() * 0.25
		u.target = _nearest(u, enemies, engage)
		if u.type == "bandit_scout":
			# scouts slip past the front line to hunt archers
			var r := _nearest_ranged(u, enemies, 22.0)
			if r:
				u.target = r
	if u.target and u.target.is_active():
		var to := u.target.position - u.position
		to.y = 0
		var d := to.length()
		# defenders don't chase far from their post
		if mode == "defend" and not u.ranged and u.position.distance_to(goal) > 7.0:
			u.target = null
		elif d > u.attack_range:
			u.velocity = to / maxf(d, 0.001) * u.speed * sprint
			u.face(to)
			return
		else:
			u.velocity = Vector3.ZERO
			u.face(to)
			if u.attack_timer <= 0.0:
				_attack(u, u.target)
			return
	# no target: go to formation goal
	if mode == "charge" or (mode == "guard" and u.is_hero):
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


# ------------------------------------------------------------------ siege

func _build_siege() -> void:
	var garrison := 0
	for e in cfg.get("enemy", []):
		garrison += 1
	gate_max = 1200.0 + garrison * 50.0
	gate_hp = gate_max
	var stone := Palette.STONE
	for sx in [-1.0, 1.0]:
		var w := field.x + 6.0 - GATE_HALF
		var cx: float = sx * (GATE_HALF + w / 2.0)
		Palette.part(self, Palette.box(Vector3(w, 1.5, 1.2)), stone, Vector3(cx, 0.75, wall_z))
		var n := int(w / 1.4)
		for i in n:
			var x: float = sx * (GATE_HALF + 0.7 + i * 1.4)
			Palette.part(self, Palette.box(Vector3(0.7, 0.45, 1.3)), stone.lightened(0.08), Vector3(x, 1.7, wall_z))
		# gate towers
		Palette.part(self, Palette.cyl(1.0, 1.1, 2.6, 10), stone.darkened(0.05), Vector3(sx * (GATE_HALF + 0.9), 1.3, wall_z))
		Palette.part(self, Palette.cyl(0.0, 1.25, 1.1, 10), Color(0.80, 0.25, 0.22), Vector3(sx * (GATE_HALF + 0.9), 3.15, wall_z))
	_gate_node = Node3D.new()
	add_child(_gate_node)
	Palette.part(_gate_node, Palette.box(Vector3(GATE_HALF * 2.0, 1.9, 0.5)), Palette.WOOD, Vector3(0, 0.95, wall_z))
	for y in [0.45, 1.5]:
		Palette.part(_gate_node, Palette.box(Vector3(GATE_HALF * 2.0 + 0.05, 0.16, 0.56)), Palette.STEEL.darkened(0.3), Vector3(0, y, wall_z))
	_gate_label = WorldArt.label(self, "", Vector3(0, 3.0, wall_z), 72, Color(1.0, 0.85, 0.4))
	_update_gate_label()


func gate_up() -> bool:
	return siege and gate_hp > 0.0


func _update_gate_label() -> void:
	if _gate_label:
		_gate_label.text = "Gate %d" % int(ceil(gate_hp)) if gate_up() else ""


func hit_gate(attacker: BattleUnit, dmg: float) -> void:
	if not gate_up():
		return
	gate_hp -= dmg
	if crowd:
		crowd.add_sparks(Vector3(attacker.position.x, 1.2, wall_z + 0.3), 3, Color(0.85, 0.65, 0.35))
	_sound("hit", Vector3(0, 0, wall_z), -6.0, 0.08)
	if gate_hp <= 0.0:
		gate_hp = 0.0
		if _gate_node:
			_gate_node.visible = false
		if crowd:
			crowd.add_sparks(Vector3(0, 1.0, wall_z), 20, Color(0.7, 0.5, 0.3))
		_sound("clang", Vector3(0, 0, wall_z), 4.0, 0.0)
		announce("The gate is broken! Storm the castle!")
	_update_gate_label()


## Siege rules on top of the normal AI: attackers bash the gate while it
## stands, defenders hold behind it, and everyone uses the gap to cross.
func _siege_think(u: BattleUnit, delta: float) -> void:
	var side := 1.0 if u.position.z > wall_z else -1.0
	var gate_front := Vector3(clampf(u.slot_offset.x * 0.35, -GATE_HALF + 0.5, GATE_HALF - 0.5), 0, wall_z + side * 1.4)
	if gate_up():
		if u.team == 0 and not u.ranged and side > 0.0:
			var t := u.target
			var reachable: bool = t != null and t.is_active() and t.position.z > wall_z
			var controlled: bool = u.is_hero and player_controls_hero()
			if controlled:
				if u.attack_timer <= 0.0 and absf(u.position.x) < GATE_HALF + 0.6 and u.position.z - wall_z < 2.4 and not reachable:
					u.attack_timer = u.cooldown
					u.play_attack()
					hit_gate(u, u.damage)
				return
			if not reachable:
				var to := gate_front - u.position
				to.y = 0
				if to.length() > 0.9:
					u.velocity = to.normalized() * u.speed
					u.face(to)
				else:
					u.velocity = Vector3.ZERO
					u.face(Vector3(0, 0, -1))
					if u.attack_timer <= 0.0:
						u.attack_timer = u.cooldown * rng.randf_range(0.9, 1.1)
						u.play_attack()
						hit_gate(u, u.damage)
		elif u.team == 1 and not u.ranged and not u.routing:
			# defenders hold the yard behind the gate
			var t := u.target
			if t == null or not t.is_active() or t.position.z > wall_z:
				var post := Vector3(clampf(u.slot_offset.x * 0.5, -6.0, 6.0), 0, wall_z - 2.2 - absf(u.slot_offset.z) * 0.3)
				var to := post - u.position
				to.y = 0
				u.velocity = to.normalized() * u.speed if to.length() > 0.5 else Vector3.ZERO
				if to.length() > 0.5:
					u.face(to)
		return
	# gate broken: route through the gap when the goal is on the other side
	if absf(u.position.x) > GATE_HALF - 0.4 and u.velocity.z * side < 0.0 and absf(u.position.z - wall_z) < 3.5:
		var gap := Vector3(clampf(u.position.x, -GATE_HALF + 0.6, GATE_HALF - 0.6), 0, wall_z + side * 0.2)
		var to := gap - u.position
		to.y = 0
		u.velocity = to.normalized() * maxf(u.velocity.length(), u.speed * 0.8)


## Nobody walks through stone: only the open gate lets units cross.
func _wall_clamp(u: BattleUnit) -> void:
	var open_gap := not gate_up() and absf(u.position.x) < GATE_HALF
	if open_gap:
		return
	var d := u.position.z - wall_z
	if absf(d) < 1.0:
		var side := 1.0 if u.velocity.z <= 0.0 and d >= 0.0 else (-1.0 if d < 0.0 else 1.0)
		if u.team == 0 and gate_up():
			side = 1.0
		elif u.team == 1 and gate_up():
			side = -1.0
		u.position.z = wall_z + side * 1.0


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


const GRID_CELL := 4.0
var _grids: Array = [{}, {}]


func _build_grid(list: Array) -> Dictionary:
	var g := {}
	for u in list:
		var key := Vector2i(floori(u.position.x / GRID_CELL), floori(u.position.z / GRID_CELL))
		if g.has(key):
			g[key].append(u)
		else:
			g[key] = [u]
	return g


## Nearest active enemy. Big armies search a grid ring by ring instead of
## checking every enemy, which keeps hundreds of soldiers cheap.
func _nearest(u: BattleUnit, list: Array, max_d: float) -> BattleUnit:
	if list.size() <= 24:
		return _nearest_linear(u, list, max_d)
	var g: Dictionary = _grids[1 - u.team]
	var cx := floori(u.position.x / GRID_CELL)
	var cz := floori(u.position.z / GRID_CELL)
	var best: BattleUnit = null
	var best_d := max_d * max_d
	var reach := minf(max_d, 20.0)
	var max_ring := int(ceil(reach / GRID_CELL))
	for r in max_ring + 1:
		if best != null and (r - 1) * GRID_CELL > sqrt(best_d):
			break
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if absi(dx) != r and absi(dz) != r:
					continue
				var cell = g.get(Vector2i(cx + dx, cz + dz))
				if cell == null:
					continue
				for e in cell:
					if not e.is_active():
						continue
					var d: float = u.position.distance_squared_to(e.position)
					if d < best_d:
						best_d = d
						best = e
	if best == null and max_d > reach:
		return _nearest_linear(u, list, max_d)
	return best


func _nearest_ranged(u: BattleUnit, list: Array, max_d: float) -> BattleUnit:
	var best: BattleUnit = null
	var best_d := max_d * max_d
	for e in list:
		if not e.ranged or not e.is_active():
			continue
		var d: float = u.position.distance_squared_to(e.position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _nearest_linear(u: BattleUnit, list: Array, max_d: float) -> BattleUnit:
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
		var dist := u.position.distance_to(t.position)
		var miss := rng.randf() < 0.15 + 0.15 * dist / u.attack_range
		p.setup(u, t, dmg, miss, u.type != "bandit_slinger" and not u.bomber)
		p.is_bomb = u.bomber
		projectiles.append(p)
		_sound("bow", u.position, -8.0, 0.07)
	else:
		if crowd:
			var yaw := atan2(-(t.position.x - u.position.x), -(t.position.z - u.position.z))
			var col := Color(1, 0.95, 0.7) if u.is_hero else (Color(0.75, 0.9, 1.0) if u.team == 0 else Color(1, 0.7, 0.6))
			# the trail appears when the weapon comes down, not at the wind-up
			var delay := u.swing_time() * BattleUnit.STRIKE
			crowd.add_slash(u.position + Vector3(0, 0.55 * u.scale, 0), yaw, col, delay, 1.25 if u.is_hero or u.is_boss or u.type == "bandit_brute" else 1.0)
		_hit(u, t, dmg)


func _hit(attacker: BattleUnit, t: BattleUnit, dmg: float) -> void:
	if not t.is_active():
		return
	var killed := t.take_damage(dmg)
	if crowd:
		var big := attacker != null and attacker.is_hero
		crowd.add_sparks(t.position + Vector3(0, 0.6 * t.scale, 0), 6 if big else 3, Color(1, 0.9, 0.35) if t.team == 1 else Color(1, 0.5, 0.4))
	if attacker:
		var away := t.position - attacker.position
		away.y = 0
		if away.length() > 0.01:
			var kb := 0.45 if attacker.is_hero else (0.7 if attacker.type == "bandit_brute" or attacker.is_boss else 0.18)
			t.position += away.normalized() * kb / t.scale
	var hero_hit := (attacker != null and attacker.is_hero) or t.is_hero
	_sound("clang" if t.armor >= 2.0 else "hit", t.position, 0.0 if hero_hit else -4.0, 0.0 if hero_hit else 0.06)
	if hero_hit:
		popup(t.position + Vector3(0, 1.9 * t.scale + 0.3, 0), str(int(dmg)), Color(1, 0.9, 0.3) if t.team == 1 else Color(1, 0.4, 0.4), 104)
	elif popups.size() < 14 and t.position.distance_to(_cam_focus) < 9.0:
		popup(t.position + Vector3(0, 1.6 * t.scale + 0.2, 0), str(int(dmg)), Color(1, 1, 1) if t.team == 1 else Color(1, 0.6, 0.55), 64)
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


## Pushes overlapping units apart using a spatial grid (fast with hundreds).
func _separate(active: Array) -> void:
	var grid := {}
	var n := active.size()
	var cells := PackedInt32Array()
	cells.resize(n)
	for i in n:
		var u: BattleUnit = active[i]
		var key := (int(floor(u.position.x)) + 4096) * 8192 + int(floor(u.position.z)) + 4096
		cells[i] = key
		if grid.has(key):
			grid[key].append(i)
		else:
			grid[key] = [i]
	for i in n:
		var a: BattleUnit = active[i]
		var key := cells[i]
		for dx in [-8192, 0, 8192]:
			for dz in [-1, 0, 1]:
				var list = grid.get(key + dx + dz)
				if list == null:
					continue
				for j in list:
					if j <= i:
						continue
					var b: BattleUnit = active[j]
					# friends keep a little personal space so lines stay readable
					var R := a.radius + b.radius + (0.3 if a.team == b.team else 0.0)
					var ddx := b.position.x - a.position.x
					var ddz := b.position.z - a.position.z
					var l2 := ddx * ddx + ddz * ddz
					if l2 < R * R:
						var l := sqrt(l2)
						if l < 0.001:
							ddx = rng.randf_range(-1, 1)
							ddz = rng.randf_range(-1, 1)
							l = sqrt(ddx * ddx + ddz * ddz)
						var push := (R - l) * 0.5 / l
						var wa := 0.25 if a.is_hero else 1.0
						var wb := 0.25 if b.is_hero else 1.0
						a.position.x -= ddx * push * wa
						a.position.z -= ddz * push * wa
						b.position.x += ddx * push * wb
						b.position.z += ddz * push * wb


func _step_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Projectile = projectiles[i]
		if p.step(delta):
			if p.is_bomb:
				_explode(p)
			elif not p.miss and p.target and p.target.is_active():
				_hit(p.shooter, p.target, p.damage)
			projectiles.remove_at(i)


## Mad Molly's bomb: everyone on the other side near the blast takes damage.
const BOMB_RADIUS := 2.4


func _explode(p: Projectile) -> void:
	var at := p.position
	at.y = 0.0
	if crowd:
		crowd.add_sparks(at + Vector3(0, 0.4, 0), 14, Color(1.0, 0.55, 0.15))
		crowd.add_sparks(at + Vector3(0, 0.3, 0), 8, Color(0.3, 0.28, 0.28))
	_sound("clang", at, 2.0, 0.05)
	var shooter: BattleUnit = p.shooter
	for u in units:
		if u.team == shooter.team or not u.is_active():
			continue
		var d := Vector2(u.position.x - at.x, u.position.z - at.z).length()
		if d < BOMB_RADIUS:
			_hit(shooter, u, maxf(1.0, roundf(p.damage * (1.0 - d / BOMB_RADIUS * 0.5))))


func _cleanup() -> void:
	for i in range(units.size() - 1, -1, -1):
		var u: BattleUnit = units[i]
		if (not u.alive and u.death_time() > 4.0) or u.fled:
			units.remove_at(i)
			u.free_node()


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
			var x := rng.randf_range(-field.x * 0.4, field.x * 0.4)
			var pos := Vector3(x, 0, field.y - 0.5) if team == 0 else Vector3(x, 0, -field.y + 0.5)
			_spawn(r["type"], team, r.get("soldier_id", -1), pos, {}, r.get("faction", ""))
			active += 1
			if team == 0:
				announce("Reinforcements arrive!")
		assign_slots(team)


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
		announce("%s are running away!" % ("The bandits" if enemy_name() == "Bandits" else enemy_name()))


func _check_end() -> void:
	var friends_alive: int = reserves[0].size()
	var foes_fighting: int = reserves[1].size()
	var all_friends_at_edge := true
	for u in units:
		if not u.is_active():
			continue
		if u.team == 0:
			friends_alive += 1
			if u.position.z < field.y - 2.0:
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
	# Bandits that ran away count as beaten too, so every screen agrees.
	var beaten := enemy_total if outcome == "victory" else enemy_killed
	return {"outcome": outcome, "enemy_killed": enemy_killed, "enemy_beaten": beaten, "enemy_total": enemy_total,
		"fallen": fallen.duplicate(), "kills": kills.duplicate(), "deployed": deployed.duplicate(),
		"hero_kills": hero_kills, "hero_down": hero_down, "duration": elapsed}


# ------------------------------------------------------------------ presentation

func enemy_name() -> String:
	return cfg.get("enemy_name", "Bandits")


func team_count(team: int) -> int:
	var n: int = reserves[team].size()
	for u in units:
		if u.team == team and u.is_active() and not (team == 1 and u.routing):
			n += 1
	return n


## "Your army 200 + Hero" style label so equal sides read as equal.
func army_label() -> String:
	var n := team_count(0)
	var tag := " (with %s)" % str(cfg.get("ally_name", "")).split(" ")[-1] if cfg.get("ally_name", "") != "" else ""
	if hero and hero.is_active():
		return "Your army %d + Hero%s" % [n - 1, tag]
	return "Your army %d%s" % [n, tag]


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
		_free_focus.x = clampf(_free_focus.x, -field.x, field.x)
		_free_focus.z = clampf(_free_focus.z, -field.y, field.y)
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


## Positional-ish sound: quieter the further it is from the camera focus.
func _sound(name: String, pos: Vector3, base_db: float, gap: float) -> void:
	if cfg.get("no_hud", false):
		return
	var d := pos.distance_to(_cam_focus)
	if d > 28.0:
		return
	Sfx.play(name, base_db - d * 0.35, gap)


func popup(pos: Vector3, text: String, color: Color, size := 96) -> void:
	if cfg.get("no_hud", false):
		return
	var l := WorldArt.label(self, text, pos + Vector3(rng.randf_range(-0.3, 0.3), 0, 0), size, color)
	popups.append({"node": l, "t": 0.0})


func _step_popups(delta: float) -> void:
	for i in range(popups.size() - 1, -1, -1):
		var p: Dictionary = popups[i]
		p["t"] += delta
		var l: Label3D = p["node"]
		l.position.y += delta * 1.5
		var fade := clampf(1.2 - p["t"], 0.0, 1.0)
		l.modulate.a = fade
		l.outline_modulate.a = fade * fade
		if p["t"] > 1.2:
			l.queue_free()
			popups.remove_at(i)
