extends SceneTree
## geliştirici: klip boyunca sağ el konumu/hızı (kalçaya göre) — godot --headless -s tools/anim_probe.gd -- <res glb> <klip> <t0> <t1>
var ap: AnimationPlayer
var sk: Skeleton3D
var t := 0.0
var t1 := 0.0
var prev := Vector3.ZERO
var n := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var inst: Node3D = (load(a[0]) as PackedScene).instantiate()
	get_root().add_child(inst)
	ap = inst.find_child("AnimationPlayer", true, false)
	sk = inst.find_children("*", "Skeleton3D", true, false)[0]
	ap.play(a[1]); ap.pause()
	t = float(a[2]); t1 = float(a[3])
	ap.seek(t, true)
func _process(_d: float) -> bool:
	n += 1
	if n < 3: return false
	var g := func(b: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin
	var p: Vector3 = g.call("RightHand"); var h: Vector3 = g.call("Hips"); var hd: Vector3 = g.call("Head")
	var hb := sk.global_transform.basis * sk.get_bone_global_pose(sk.find_bone("Hips")).basis
	var r := hb.inverse() * (p - h)
	var fz := hb.z.normalized()
	print("fwdZ=(%.2f %.2f) " % [fz.x, fz.z], "%.2f hand=(%.2f %.2f %.2f) head=(%.2f %.2f %.2f) hips=(%.2f %.2f %.2f) v=%.2f" % [t, r.x, r.y, r.z, hd.x - h.x, hd.y - h.y, hd.z - h.z, h.x, h.y, h.z, (p - prev).length() * 30.0])
	prev = p
	t += 1.0 / 30.0
	if t > t1: return true
	ap.seek(t, true)
	return false
