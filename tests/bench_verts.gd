extends SceneTree
func _init():
	for t in ["peasant","swordsman","archer","bandit","bandit_slinger","bandit_chief"]:
		var m: Array = ChibiFactory.crowd_meshes(t, 0)
		var b: ArrayMesh = m[0]
		var a: ArrayMesh = m[1]
		print(t, " body verts ", b.surface_get_array_len(0), " tris ", b.surface_get_array_index_len(0)/3, " arm verts ", a.surface_get_array_len(0))
	quit()
