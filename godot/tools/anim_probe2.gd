extends SceneTree
## geliştirici: klip boyunca iki el (model uzayı: x sağ/sol, y yukarı, z ileri) + hız — vuruş anını bulmak için
## godot --headless --path . -s tools/anim_probe2.gd -- <res glb> <klip> [adım]
var ap: AnimationPlayer
var sk: Skeleton3D
var inst: Node3D
var t := 0.0
var L := 0.0
var st := 1.0 / 15.0
var pr := Vector3.ZERO
var pl := Vector3.ZERO
var n := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	inst = (load(a[0]) as PackedScene).instantiate()
	get_root().add_child(inst)
	ap = inst.find_child("AnimationPlayer", true, false)
	sk = inst.find_children("*", "Skeleton3D", true, false)[0]
	if a.size() > 2: st = float(a[2])
	ap.play(a[1]); ap.pause()
	L = ap.current_animation_length
	print("len %.2f" % L)
	ap.seek(0.0, true)
func _process(_d: float) -> bool:
	n += 1
	if n < 3: return false
	var g := func(b: String) -> Vector3: return inst.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin)
	var r: Vector3 = g.call("RightHand"); var l: Vector3 = g.call("LeftHand"); var h: Vector3 = g.call("Hips"); var hd: Vector3 = g.call("Head")
	print("%.2f R(%+.2f %+.2f %+.2f) vR=%.1f  L(%+.2f %+.2f %+.2f) vL=%.1f  hips(%+.2f %+.2f %+.2f) head(%+.2f %+.2f)" % [t, r.x, r.y, r.z, (r - pr).length() / st, l.x, l.y, l.z, (l - pl).length() / st, h.x, h.y, h.z, hd.x - h.x, hd.z - h.z])
	pr = r; pl = l
	t += st
	if t > L + 0.001: return true
	ap.seek(t, true)
	return false
