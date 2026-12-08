extends SceneTree
func _init():
	for f in OS.get_cmdline_user_args():
		var ps: PackedScene = load(f)
		var n: Node3D = ps.instantiate()
		root.add_child(n)
		await process_frame
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var ab := AABB()
		var first := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			ab = a if first else ab.merge(a); first = false
		var h := sk.find_bone("Hips")
		var hp := sk.global_transform * sk.get_bone_global_pose(h).origin
		var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
		print(f, " aabb ", ab.position, " size ", ab.size, " hips ", hp, " anims ", ap.get_animation_list() if ap else [])
		n.queue_free()
	quit()
