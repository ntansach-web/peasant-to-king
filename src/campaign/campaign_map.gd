class_name CampaignMap
extends Node3D
## The open-world map: settlements, roads, forests and roaming bandit parties.
## Player steers their party with the joystick; touching a settlement opens
## its menu, and bandits that catch you start an encounter.

var party_node: Node3D
var party_label: Label3D
var bandit_nodes := {}     # id -> Node3D
var lord_nodes := {}       # lord id -> Node3D
var cam: Camera3D
var hud: MapHUD
var zoom := 0.8

var inside_settlement := ""
var paused := false        # true while a menu/encounter is open
var _walk_t := 0.0
var inside_poi := ""
var _poi_marks := {}
var guide_target = null       # Vector2: the tutorial arrow points here
var _guide: Label3D


func _ready() -> void:
	_build_world()
	party_node = Node3D.new()
	party_node.add_child(_make_hero_model())
	Palette.part(party_node, Palette.cyl(0.05, 0.05, 3.0), Palette.WOOD, Vector3(-0.8, 1.5, 0.3))
	Palette.part(party_node, Palette.box(Vector3(1.0, 0.65, 0.04)), Palette.FRIEND, Vector3(-0.3, 2.65, 0.3))
	Palette.part(party_node, Palette.sphere(0.12), Palette.GOLD, Vector3(-0.8, 3.05, 0.3))
	add_child(party_node)
	party_label = WorldArt.label(party_node, "", Vector3(0, 4.2, 0), 80, Color(0.85, 0.95, 1.0))
	party_node.position = Vector3(GameState.party_pos.x, 0, GameState.party_pos.y)
	cam = Camera3D.new()
	cam.fov = 45.0
	cam.far = 300.0
	add_child(cam)
	cam.make_current()
	_update_camera(1.0)
	_sync_bandits()
	_guide = WorldArt.label(self, "▼", Vector3.ZERO, 260, Color(1.0, 0.85, 0.2))
	_guide.outline_size = 24
	_guide.visible = false
	hud = MapHUD.new()
	hud.map = self
	add_child(hud)
	# If we start inside a settlement don't pop its menu immediately.
	inside_settlement = _settlement_at(GameState.party_pos)
	inside_poi = _poi_at(GameState.party_pos)
	GameState.changed.connect(_on_state_changed)
	_on_state_changed()


var _hero_look := ""


func _make_hero_model() -> Node3D:
	_hero_look = _look_key()
	var model := ChibiFactory.build("hero", 0, false, int(GameState.hero["level"]), GameState.equipped)
	model.scale = Vector3.ONE * 2.0
	return model


func _look_key() -> String:
	return "%s|%s" % [ChibiFactory.hero_stage(int(GameState.hero["level"])), str(GameState.equipped)]


func _build_world() -> void:
	WorldArt.add_environment(self)
	var half := WorldDefs.MAP_HALF
	WorldArt.ground(self, half * 2.0 + Vector2(60, 60), Palette.GRASS)
	# kingdom regions: snowy north, sandy south-east, misty north-east (Oakmere stays green)
	for r in WorldDefs.REGIONS:
		var c: Vector2 = r["center"]
		var rad: float = r["radius"]
		Palette.part(self, Palette.cyl(1.0, 1.0, 0.01, 40), r["tint"].lerp(Palette.GRASS, 0.35), Vector3(c.x, 0.003, c.y), Vector3(rad * 1.12, 1, rad * 1.12))
		Palette.part(self, Palette.cyl(1.0, 1.0, 0.01, 40), r["tint"], Vector3(c.x, 0.006, c.y), Vector3(rad, 1, rad))
	# lakes
	for lk in [[Vector2(-30, -2), Vector2(9, 6)], [Vector2(70, -70), Vector2(12, 8)], [Vector2(-100, 30), Vector2(7, 10)]]:
		Palette.part(self, Palette.cyl(1.0, 1.0, 0.02, 24), Color(0.35, 0.62, 0.92), Vector3(lk[0].x, 0.05, lk[0].y), Vector3(lk[1].x, 1, lk[1].y))
		Palette.part(self, Palette.cyl(1.0, 1.0, 0.02, 24), Color(0.95, 0.9, 0.7), Vector3(lk[0].x, 0.03, lk[0].y), Vector3(lk[1].x + 0.8, 1, lk[1].y + 0.8))
	# roads between settlements
	for l in WorldDefs.ROADS:
		WorldArt.road(self, WorldDefs.get_settlement(l[0])["pos"], WorldDefs.get_settlement(l[1])["pos"])
	# settlements
	var i := 0
	for s in WorldDefs.SETTLEMENTS:
		var p := Vector3(s["pos"].x, 0, s["pos"].y)
		match s["kind"]:
			"town": WorldArt.town(self, p, 100 + i)
			"village": WorldArt.village(self, p, 200 + i)
			"castle": WorldArt.castle(self, p)
		WorldArt.label(self, s["name"], p + Vector3(0, 7.5 if s["kind"] != "village" else 4.5, 0), 96, Color(1.0, 0.95, 0.8))
		i += 1
	for p in WorldDefs.POIS:
		var pp := Vector3(p["pos"].x, 0, p["pos"].y)
		WorldArt.poi(self, pp, p["kind"])
		WorldArt.label(self, WorldDefs.POI_TEXT[p["kind"]]["title"], pp + Vector3(0, 3.4, 0), 64, Color(1.0, 0.95, 0.8))
		_poi_marks[p["id"]] = WorldArt.label(self, "!", pp + Vector3(0, 4.6, 0), 140, Color(1.0, 0.85, 0.2))
	for h in WorldDefs.HIDEOUTS:
		var camp := WorldArt.hideout(self, Vector3(h.x, 0, h.y))
		var cl := WorldArt.label(self, "Empty camp", Vector3(h.x, 2.6, h.y), 48, Color(0.85, 0.85, 0.8, 0.8))
		_camp_nodes.append({"pos": h, "node": camp, "label": cl})
	# forests (avoid settlements and roads loosely)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var trees: Array = []
	var target := int(420.0 * (half.x * half.y) / (70.0 * 50.0) * 0.7)   # a bit sparser on the big map
	var tries := 0
	while trees.size() < target and tries < 40000:
		tries += 1
		var p := Vector2(rng.randf_range(-half.x - 20, half.x + 20), rng.randf_range(-half.y - 20, half.y + 20))
		var ok := true
		for s in WorldDefs.SETTLEMENTS:
			if p.distance_to(s["pos"]) < 9.0:
				ok = false
		for h in WorldDefs.HIDEOUTS:
			if p.distance_to(h) < 4.0:
				ok = false
		if p.distance_to(Vector2(-30, -2)) < 11.0 or p.distance_to(Vector2(70, -70)) < 14.0 or p.distance_to(Vector2(-100, 30)) < 12.0:
			ok = false
		for pp in WorldDefs.POIS:
			if p.distance_to(pp["pos"]) < 3.0:
				ok = false
		# clump trees: keep only where a cheap noise says "forest"
		var n := sin(p.x * 0.11) + cos(p.y * 0.13) + sin((p.x + p.y) * 0.07)
		var outside := absf(p.x) > half.x or absf(p.y) > half.y
		if ok and (n > 0.9 or outside):
			trees.append(Vector3(p.x, 0, p.y))
	# one forest mesh per map chunk, so the camera only draws what's near
	var chunks := {}
	for t in trees:
		var key := Vector2i(floori(t.x / 60.0), floori(t.z / 60.0))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(t)
	for key in chunks:
		WorldArt.forest(self, chunks[key], 140.0)
	# snowy peaks along the north edge, a few rocky ones elsewhere
	for x in range(-150, 160, 26):
		WorldArt.mountain(self, Vector3(x + rng.randf_range(-6, 6), 0, -half.y - 14 + rng.randf_range(-6, 4)), rng.randf_range(12, 18))
	for m in [Vector3(-150, 0, -40), Vector3(-152, 0, 30), Vector3(152, 0, -50), Vector3(154, 0, 20), Vector3(-30, 0, -112), Vector3(60, 0, -110)]:
		WorldArt.mountain(self, m, rng.randf_range(10, 16))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if not paused:
		step(delta, hud.get_move() if hud else Vector2.ZERO)
	_update_camera(delta)
	for sails in get_tree().get_nodes_in_group("windmill_sails"):
		sails.rotation.z -= delta * 0.8


## One simulation tick (exposed so tests can drive the map).
func step(delta: float, move: Vector2) -> void:
	GameState.encounter_grace = maxf(0.0, GameState.encounter_grace - delta)
	GameState.play_time += delta
	var pos := GameState.party_pos
	var moving := move.length() > 0.1
	if moving:
		pos += move.limit_length(1.0) * GameState.map_speed() * delta
		var half := WorldDefs.MAP_HALF
		pos.x = clampf(pos.x, -half.x, half.x)
		pos.y = clampf(pos.y, -half.y, half.y)
		GameState.party_pos = pos
		party_node.rotation.y = lerp_angle(party_node.rotation.y, atan2(-move.x, -move.y), 0.3)
		_walk_t += delta * 10.0
		party_node.get_child(0).position.y = absf(sin(_walk_t)) * 0.25
	else:
		party_node.get_child(0).position.y = 0.0
	party_node.position = Vector3(pos.x, 0, pos.y)
	# time flows on the map (faster while travelling)
	GameState.advance_time(delta / Balance.DAY_SECONDS * (1.0 if moving else 0.5))
	_step_bandits(delta)
	_sync_bandits()
	_step_lords(delta)
	_sync_lords()
	# points of interest
	var poi := _poi_at(pos)
	if poi != inside_poi:
		inside_poi = poi
		if poi != "" and hud:
			hud.open_poi(poi)
	_refresh_poi_marks()
	if _guide:
		_guide.visible = guide_target != null
		if guide_target != null:
			var gt: Vector2 = guide_target
			_guide.position = Vector3(gt.x, 7.5 + sin(Time.get_ticks_msec() / 220.0) * 0.6, gt.y)
	# settlements
	var here := _settlement_at(pos)
	if here != inside_settlement:
		inside_settlement = here
		if here != "" and hud:
			hud.open_settlement(here)
	# encounters
	if GameState.encounter_grace <= 0.0 and inside_settlement == "":
		for l in GameState.lords:
			# peaceful lords only talk if you walk up to them
			var fighting := float(l.get("fight_until", 0.0)) > 0.0
			var reach := Balance.ENCOUNTER_RADIUS * (2.2 if fighting else 1.0)
			if GameState.lord_active(l) and l["pos"].distance_to(pos) < reach and (moving or GameState.at_war(l["faction"])):
				if hud:
					hud.open_lord(l["id"])
				else:
					GameState.start_lord_battle(l["id"])
				return
		for b in GameState.bandits:
			if b["pos"].distance_to(pos) < Balance.ENCOUNTER_RADIUS:
				if hud:
					hud.open_encounter(b["id"])
				else:
					GameState.start_battle(b["id"])
				return


func _poi_at(pos: Vector2) -> String:
	for p in WorldDefs.POIS:
		if pos.distance_to(p["pos"]) < 3.2:
			return p["id"]
	return ""


## A bobbing "!" over places you can use right now.
func _refresh_poi_marks() -> void:
	for id in _poi_marks:
		var l: Label3D = _poi_marks[id]
		l.visible = GameState.poi_ready(id)
		l.position.y = 4.6 + sin(Time.get_ticks_msec() / 300.0) * 0.25


func _settlement_at(pos: Vector2) -> String:
	for s in WorldDefs.SETTLEMENTS:
		if pos.distance_to(s["pos"]) < Balance.SETTLEMENT_RADIUS:
			return s["id"]
	return ""


func _step_bandits(delta: float) -> void:
	var ppos := GameState.party_pos
	var player_safe := inside_settlement != "" or GameState.encounter_grace > 0.0
	# a fresh start is safe: gangs leave you alone until you've hired help
	if GameState.stats["battles_won"] == 0 and GameState.roster.count() <= Balance.START_PEASANTS:
		player_safe = true
	for b in GameState.bandits:
		if float(b.get("held_until", 0.0)) > GameState.day:
			b["chasing"] = false
			continue   # busy fighting a lord
		var bpos: Vector2 = b["pos"]
		var dest: Vector2
		var speed := Balance.BANDIT_WANDER_SPEED
		var is_boss: bool = b.get("boss", "") != ""
		if not player_safe and not is_boss and bpos.distance_to(ppos) < Balance.BANDIT_SIGHT:
			dest = ppos
			speed = Balance.BANDIT_CHASE_SPEED
			b["chasing"] = true
		else:
			b["chasing"] = false
			dest = b["wander"]
			if bpos.distance_to(dest) < 1.0:
				var home: Vector2 = b["home"]
				var r := 0.35 if is_boss else 1.0   # bosses stay near their hideout
				b["wander"] = home + Vector2(GameState.rng.randf_range(-12, 12), GameState.rng.randf_range(-9, 9)) * r
				dest = b["wander"]
		var to := dest - bpos
		if to.length() > 0.01:
			bpos += to.normalized() * minf(speed * delta, to.length())
		# bandits steer clear of settlements (guards!)
		for s in WorldDefs.SETTLEMENTS:
			var away: Vector2 = bpos - s["pos"]
			if away.length() < Balance.SETTLEMENT_RADIUS + 2.0:
				bpos = s["pos"] + away.normalized() * (Balance.SETTLEMENT_RADIUS + 2.0)
		b["pos"] = bpos


## Lords travel between their kingdom's places; at war they hunt you, and
## they clear out small bandit gangs they run into.
func _step_lords(delta: float) -> void:
	var ppos := GameState.party_pos
	var player_safe := inside_settlement != "" or GameState.encounter_grace > 0.0
	for l in GameState.lords:
		if not GameState.lord_active(l):
			continue
		var lpos: Vector2 = l["pos"]
		var dest: Vector2 = l["dest"]
		var speed := 4.5
		l["chasing"] = false
		# mid-battle: stand and fight until it's decided (you can walk up and join)
		if float(l.get("fight_until", 0.0)) > 0.0:
			if GameState.day >= float(l["fight_until"]):
				var msg := GameState.resolve_lord_fight(l)
				if hud and msg != "" and lpos.distance_to(ppos) < 40.0:
					hud.toast(msg, 3.0)
			continue
		var tgt: String = l.get("target", "")
		var prey := {} if tgt != "" else _lord_prey(l)
		if not prey.is_empty():
			dest = prey["pos"]
			speed = 6.0
			if lpos.distance_to(dest) < 2.5:
				GameState.start_lord_fight(l, {"kind": prey["kind"], "id": prey["id"]})
				if hud and lpos.distance_to(ppos) < 30.0:
					hud.toast("%s is fighting %s! Walk over to join in." % [l["name"], prey["name"]], 3.5)
				continue
		if not prey.is_empty():
			pass
		elif tgt != "":
			# marching on one of your castles, then camping outside it
			var cpos: Vector2 = WorldDefs.get_settlement(tgt)["pos"] + Vector2(0, 5.5)
			dest = cpos
			if lpos.distance_to(cpos) < 1.0 and float(l.get("siege_until", 0.0)) <= 0.0:
				l["siege_until"] = GameState.day + 2.0
				if hud and GameState.owner_of(tgt) == "player":
					hud.toast("%s is besieging %s! Beat them within 2 days or keep a strong garrison." % [l["name"], WorldDefs.get_settlement(tgt)["name"]], 5.0)
		elif GameState.at_war(l["faction"]) and not player_safe and lpos.distance_to(ppos) < Balance.BANDIT_SIGHT:
			dest = ppos
			speed = 9.0
			l["chasing"] = true
		elif lpos.distance_to(dest) < 1.0:
			var own: Array = []
			for s in WorldDefs.SETTLEMENTS:
				if GameState.owner_of(s["id"]) == l["faction"]:
					own.append(s["pos"])
			var base: Vector2 = own[GameState.rng.randi() % own.size()] if not own.is_empty() else lpos
			# at war: often ride out to raid toward the nearest enemy lord (Nick: more lord battles)
			var foe := {}
			for o in GameState.lords:
				if o != l and GameState.lord_active(o) and GameState.factions_at_war(l["faction"], o["faction"]) \
						and (foe.is_empty() or o["pos"].distance_to(lpos) < foe["pos"].distance_to(lpos)):
					foe = o
			if not foe.is_empty() and foe["pos"].distance_to(lpos) < 90.0 and GameState.rng.randf() < 0.6:
				base = foe["pos"]
			l["dest"] = base + Vector2(GameState.rng.randf_range(-14, 14), GameState.rng.randf_range(-10, 10))
			var half := WorldDefs.MAP_HALF - Vector2(4, 4)
			l["dest"] = Vector2(clampf(l["dest"].x, -half.x, half.x), clampf(l["dest"].y, -half.y, half.y))
			dest = l["dest"]
		var to := dest - lpos
		if to.length() > 0.01:
			lpos += to.normalized() * minf(speed * delta, to.length())
		l["pos"] = lpos


## Something nearby worth fighting: a smaller bandit gang or an enemy lord.
func _lord_prey(l: Dictionary) -> Dictionary:
	var lpos: Vector2 = l["pos"]
	if GameState.at_war(l["faction"]) and lpos.distance_to(GameState.party_pos) < Balance.BANDIT_SIGHT:
		return {}
	for o in GameState.lords:
		if o != l and GameState.lord_active(o) and float(o.get("fight_until", 0.0)) <= 0.0 \
				and GameState.factions_at_war(l["faction"], o["faction"]) and o["pos"].distance_to(lpos) < 30.0:
			return {"kind": "lord", "id": o["id"], "pos": o["pos"], "name": o["name"]}
	for b in GameState.bandits:
		if b.get("boss", "") == "" and float(b.get("held_until", 0.0)) <= GameState.day \
				and int(b["size"]) < int(l["size"]) and b["pos"].distance_to(lpos) < 22.0:
			return {"kind": "bandit", "id": b["id"], "pos": b["pos"], "name": "a bandit gang"}
	return {}


func _sync_lords() -> void:
	for l in GameState.lords:
		var n: Node3D = lord_nodes.get(l["id"])
		if n == null:
			n = Node3D.new()
			var col := FactionDefs.color(l["faction"])
			var m := ChibiFactory.build("swordsman", 1, false, 1, {}, l["faction"])
			m.scale = Vector3.ONE * 1.7
			n.add_child(m)
			Palette.part(n, Palette.cyl(0.05, 0.05, 3.0), Palette.WOOD, Vector3(0.8, 1.5, 0.3))
			Palette.part(n, Palette.box(Vector3(0.9, 0.62, 0.05)), col, Vector3(1.3, 2.65, 0.3))
			Palette.part(n, Palette.box(Vector3(0.3, 0.3, 0.06)), FactionDefs.get_faction(l["faction"])["colors"][1], Vector3(1.3, 2.65, 0.29))
			var lb := WorldArt.label(n, "", Vector3(0, 4.0, 0), 56, col.lightened(0.45))
			lb.name = "Label"
			add_child(n)
			lord_nodes[l["id"]] = n
		var target := Vector3(l["pos"].x, 0, l["pos"].y)
		var dir := target - n.position
		if dir.length() > 0.01:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.x, -dir.z), 0.2)
		n.position = target
		# big map: only draw parties near the camera (cheap culling for phones)
		n.visible = target.distance_to(Vector3(cam.position.x, 0, cam.position.z)) < 70.0 * maxf(1.0, zoom) or GameState.day < GameState.scouted_until
		n.visible = n.visible and GameState.lord_active(l)
		var lbl: Label3D = n.get_node("Label")
		var fighting_now := float(l.get("fight_until", 0.0)) > 0.0
		lbl.modulate = Color(1.0, 0.45, 0.35) if fighting_now else Color.WHITE
		lbl.font_size = 72 if fighting_now else 56
		if fighting_now:
			n.get_child(0).rotation.y = sin(Time.get_ticks_msec() / 90.0) * 0.6   # swinging away
		lbl.text = "%s%s\n%s (%d)" % ["At war! " if GameState.at_war(l["faction"]) else ("⚔ Fighting! " if float(l.get("fight_until", 0.0)) > 0.0 else ""), l["name"], FactionDefs.short_name(l["faction"]), l["size"]]


var _camp_nodes: Array = []


func _sync_bandits() -> void:
	# camps with nobody home look cleared (dim, labelled) until a gang moves back in
	for c in _camp_nodes:
		var home := false
		for b in GameState.bandits:
			if b["home"].distance_to(c["pos"]) < 6.0:
				home = true
				break
		c["label"].visible = not home
		c["node"].scale = Vector3.ONE if home else Vector3.ONE * 0.75
	var scouted := GameState.day < GameState.scouted_until
	var seen := {}
	for b in GameState.bandits:
		seen[b["id"]] = true
		var n: Node3D = bandit_nodes.get(b["id"])
		if n == null:
			n = Node3D.new()
			var boss := WorldDefs.get_boss(b.get("boss", ""))
			var m := ChibiFactory.build(boss["type"] if not boss.is_empty() else "bandit", 1, false)
			m.scale = Vector3.ONE * (1.9 if not boss.is_empty() else 1.5)
			n.add_child(m)
			Palette.part(n, Palette.cyl(0.04, 0.04, 2.6), Palette.WOOD, Vector3(0.8, 1.3, 0.3))
			Palette.part(n, Palette.box(Vector3(0.8, 0.5, 0.04)), Color(0.2, 0.15, 0.12), Vector3(1.2, 2.35, 0.3))
			var l := WorldArt.label(n, "", Vector3(0, 4.4 if not boss.is_empty() else 3.4, 0), 72 if not boss.is_empty() else 60, Color(1.0, 0.82, 0.3) if not boss.is_empty() else Color(1.0, 0.7, 0.6))
			l.name = "Label"
			add_child(n)
			bandit_nodes[b["id"]] = n
		var target := Vector3(b["pos"].x, 0, b["pos"].y)
		var dir := target - n.position
		if dir.length() > 0.01:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.x, -dir.z), 0.2)
		n.position = target
		# big map: only draw parties near the camera (cheap culling for phones)
		n.visible = target.distance_to(Vector3(cam.position.x, 0, cam.position.z)) < 70.0 * maxf(1.0, zoom) or GameState.day < GameState.scouted_until
		var lbl: Label3D = n.get_node("Label")
		var bd := WorldDefs.get_boss(b.get("boss", ""))
		if not bd.is_empty():
			lbl.text = "%s %s\nBoss gang (%d)" % [bd["name"], "★".repeat(bd["stars"]), b["size"]]
		else:
			lbl.text = ("! " if b.get("chasing", false) else "") + "Bandits (%d)" % b["size"]
		# a watchtower climb marks every gang clearly for a few days
		lbl.font_size = (110 if scouted else 60) if bd.is_empty() else (110 if scouted else 72)
		lbl.no_depth_test = scouted
	for id in bandit_nodes.keys():
		if not seen.has(id):
			bandit_nodes[id].queue_free()
			bandit_nodes.erase(id)


func set_zoom(z: float) -> void:
	zoom = clampf(z, 0.6, 2.0 if GameState.fast_graphics else 2.6)   # Fast mode: less zoom-out keeps weak phones smooth


func _update_camera(delta: float) -> void:
	var focus := party_node.position
	var target_pos := focus + Vector3(0, 26.0, 19.0) * zoom
	cam.position = cam.position.lerp(target_pos, minf(1.0, delta * 12.0)) if delta < 1.0 else target_pos
	cam.look_at(cam.position - Vector3(0, 26.0, 19.0), Vector3.UP)


func _on_state_changed() -> void:
	if party_node and _look_key() != _hero_look:
		# new gear or a new hero stage: swap the model (child 0)
		var old := party_node.get_child(0)
		var nm := _make_hero_model()
		party_node.add_child(nm)
		party_node.move_child(nm, 0)
		nm.rotation = old.rotation
		old.queue_free()
		party_node.remove_child(old)
	if party_label:
		# One hero model + a troop-count badge, however big the army gets (cheap on phones).
		party_label.text = "You + %d troops" % GameState.roster.count()


var _tap_marker: MeshInstance3D

## Ground ring where a tap sends the hero; fades out by itself.
func show_tap_marker(p: Vector3) -> void:
	if _tap_marker == null:
		_tap_marker = MeshInstance3D.new()
		var m := TorusMesh.new()
		m.inner_radius = 0.55
		m.outer_radius = 0.8
		m.rings = 12
		m.ring_segments = 6
		_tap_marker.mesh = m
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1, 0.95, 0.5, 0.9)
		_tap_marker.material_override = mat
		add_child(_tap_marker)
	_tap_marker.position = Vector3(p.x, 0.12, p.z)
	_tap_marker.scale = Vector3.ONE * 1.4
	_tap_marker.visible = true
	var tw := _tap_marker.create_tween()
	tw.tween_property(_tap_marker, "scale", Vector3.ONE * 0.6, 0.5)
	tw.tween_callback(func(): _tap_marker.visible = false)
