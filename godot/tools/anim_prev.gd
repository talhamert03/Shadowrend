extends SceneTree
# kullanım: godot -s prev.gd -- <glb> <çıktı klasörü> [kare/sn]
var ap: AnimationPlayer
var out := ""
var clips: PackedStringArray
var ci := 0
var fi := 0
var fps := 12.0
var vp: SubViewport
var root3: Node3D
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[1]
	if a.size() > 2: fps = float(a[2])
	var inst: Node3D

	inst = (load(a[0]) as PackedScene).instantiate()
	vp = SubViewport.new(); vp.size = Vector2i(360, 480) * (int(OS.get_environment("VPS")) if OS.get_environment("VPS") != "" else 1); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	root3 = Node3D.new(); vp.add_child(root3); root3.add_child(inst)
	var cam := Camera3D.new(); cam.fov = 30; root3.add_child(cam); cam.look_at_from_position(Vector3(1.6, 2.0, 4.6), Vector3(0, 0.95, 0))
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 30, 0); root3.add_child(l)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.16, 0.14, 0.2); e.ambient_light_color = Color(0.7, 0.7, 0.8); e.ambient_light_energy = 0.8; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment = e; root3.add_child(we)
	var bb := AABB()
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var tb: AABB = m.global_transform * m.get_aabb() if m.is_inside_tree() else m.get_aabb()
		bb = tb if bb.size == Vector3.ZERO else bb.merge(tb)
	print("AABB ", bb)
	var h := maxf(bb.size.y, 0.01)
	var c := bb.get_center()
	var cd := Vector3(0.45, 0.35, 1.25)
	if a.size() > 6: cd = Vector3(float(a[4]), float(a[5]), float(a[6]))
	cam.look_at_from_position(c + cd.normalized() * h * 2.7, c)
	# isteğe bağlı elde silah: HANDW=res://…glb  HANDXF="x,y,z,rx,ry,rz,ölçek" (oyun birimi; model 1/BS ölçekli)
	var hw := OS.get_environment("HANDW")
	if hw != "":
		var bs := float(OS.get_environment("BS")) if OS.get_environment("BS") != "" else 50.667
		var xf := OS.get_environment("HANDXF").split(",")
		var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
		var ba := BoneAttachment3D.new(); ba.bone_name = OS.get_environment("HANDB") if OS.get_environment("HANDB") != "" else "RightHand"
		sk.add_child(ba)
		var hn := Node3D.new(); ba.add_child(hn)
		var inv := 1.0 / bs
		var bscale := sk.global_transform.basis.get_scale().x
		inv /= bscale
		hn.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(xf[3])), deg_to_rad(float(xf[4])), deg_to_rad(float(xf[5])))).scaled(Vector3.ONE * inv * float(xf[6])), Vector3(float(xf[0]), float(xf[1]), float(xf[2])) * inv)
		if hw.begins_with("w:"):
			# oyundaki silah modeli (prosedürel ya da meta xf'li): R3Weapons kurucusu çalışmadan
			var w := RefCounted.new()
			w.set_script(load("res://scripts/render/r3_weapons.gd"))
			w.set("r3", {"MODELS": JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/models_meta.json"))})
			hn.add_child(w.call("_build_staff") if hw == "w:kazan" else w.call("_wscene", hw.substr(2)))
		else:
			hn.add_child((load(hw) as PackedScene).instantiate())
	ap = inst.find_child("AnimationPlayer", true, false)
	clips = ap.get_animation_list()
	if a.size() > 3: clips = PackedStringArray([a[3]])
	if a.size() > 8: t0 = float(a[7]); t1 = float(a[8])
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	print("CLIPS ", clips)
	_start()
func _start() -> void:
	fi = 0
	ap.play(clips[ci]); ap.seek(t0, true)
	DirAccess.make_dir_recursive_absolute(out + "/" + clips[ci])
var _wait := 0
var _pend := ""
func _process(_d: float) -> bool:
	if _wait < 3: _wait += 1; return false
	if _pend != "":
		vp.get_texture().get_image().save_png(_pend)
		_pend = ""
		if _done: return true
		return false
	var L := minf(t1, ap.get_animation(clips[ci]).length)
	var t := t0 + fi / fps
	if t > L + 0.001:
		ci += 1
		if ci >= clips.size(): return true
		_start()
		t = 0.0
	ap.seek(minf(t, L), true)
	_pend = "%s/%s/%03d.png" % [out, clips[ci], fi]
	fi += 1
	return false
var _done := false
var t0 := 0.0
var t1 := 999.0
