extends Node
## Frame-rate benchmark for big battles on whatever renderer runs it.
##   xvfb-run godot --path . --rendering-driver opengl3 res://tests/bench.tscn -- 200 spectator
var main: Node

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 100
	var m := args[1] if args.size() > 1 else "hero"
	main = load("res://src/main.gd").new()
	add_child(main)
	await get_tree().process_frame
	GameState.battle_size = 0
	GameState.fast_graphics = args.size() > 2 and args[2] == "fast"
	GameState.apply_graphics(get_viewport())
	GameState.start_skirmish(n)
	for i in 5:
		await get_tree().process_frame
	var b: Battle = main.current
	b.autopilot = true
	b.set_mode(m)
	b.manual_step = true
	if "nomeadow" in args:
		for c in b.get_children():
			if c is MultiMeshInstance3D:
				c.visible = false
	if "nocrowd" in args:
		b.crowd.visible = false
	var sim_us := 0
	var t0 := Time.get_ticks_usec()
	var frames := 0
	var worst := 0.0
	var last := t0
	while frames < 240 and not b.ended:
		var s0 := Time.get_ticks_usec()
		b.step(1.0 / 30.0)
		b._update_camera(1.0 / 30.0)
		b.crowd.update_all(1.0 / 30.0, b.cam)
		sim_us += Time.get_ticks_usec() - s0
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		frames += 1
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / frames
	print("BENCH n=%d mode=%s units=%d frames=%d avg=%.1fms (%.0f fps) worst=%.0fms sim+prep=%.1fms" % [n, m, b.units.size(), frames, ms, 1000.0 / ms, worst, sim_us / 1000.0 / frames])
	get_tree().quit()
