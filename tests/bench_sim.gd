extends SceneTree
## CPU-only timing of the battle simulation (no rendering).
func _init():
	for n in [50, 200]:
		var gs = root.get_node_or_null("GameState")
		var b := Battle.new()
		b.manual_step = true
		b.configure(_cfg(n))
		root.add_child(b)
		var t0 := Time.get_ticks_usec()
		for i in 240:
			b.step(1.0 / 30.0)
		var sim := (Time.get_ticks_usec() - t0) / 240.0 / 1000.0
		t0 = Time.get_ticks_usec()
		for i in 60:
			b.crowd.update_all(1.0/30.0, b.cam)
		var draw := (Time.get_ticks_usec() - t0) / 60.0 / 1000.0
		print("SIM n=%d units=%d step=%.2fms crowd=%.2fms" % [n, b.units.size(), sim, draw])
		b.free()
	quit()

func _cfg(n):
	var f := []
	for i in n: f.append({"type": ["swordsman","archer","peasant"][i % 3], "soldier_id": -1})
	var e := []
	for i in int(n * 1.3): e.append({"type": ["bandit","bandit_slinger"][i % 2], "soldier_id": -1})
	return {"friendly": f, "enemy": e, "battle_size": n * 2, "no_hud": true, "hero": {"hp": 400, "damage": 24, "level": 5}}
