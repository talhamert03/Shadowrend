extends SceneTree
## geliştirici: el kemiği yerel uzayında parmak kökleri (tutuş ekseni ayarı için)
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var inst: Node3D = (load(a[0]) as PackedScene).instantiate()
	get_root().add_child(inst)
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	for side in ["Right", "Left"]:
		var h := sk.find_bone(side + "Hand")
		var hg := sk.get_bone_global_rest(h)
		var names := []
		for i in sk.get_bone_count():
			var n := sk.get_bone_name(i)
			if n.begins_with(side + "Hand") and sk.get_bone_parent(i) == h: names.append(n)
		for n in names:
			var p := hg.affine_inverse() * sk.get_bone_global_rest(sk.find_bone(n)).origin
			print(side, " ", n, " local=", p, "  len=", p.length())
	quit()
