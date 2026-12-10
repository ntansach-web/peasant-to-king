extends Node
## Map fps under the software renderer (weak-phone proxy). Prints avg fps at two zooms.

var main: Node


func _ready() -> void:
	main = load("res://src/main.gd").new()
	add_child(main)
	await get_tree().process_frame
	GameState.new_game()
	GameState.tutorial_step = Tutorial.DONE
	GameState.fast_graphics = true
	GameState.scene_requested.emit("map")
	for i in 30:
		await get_tree().process_frame
	var map: CampaignMap = main.current
	for z in [1.0, 2.0]:
		map.set_zoom(z)
		for i in 20:
			await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		var n := 0
		while Time.get_ticks_msec() - t0 < 4000:
			await get_tree().process_frame
			n += 1
		print("MAPBENCH zoom %.1f: %.1f fps" % [z, n / ((Time.get_ticks_msec() - t0) / 1000.0)])
	get_tree().quit()
