extends Node2D
## geliştirici: efekt sayfası — savaşı açmadan yetenek/süper efektlerini ızgara hâlinde çizer.
##   godot --path . res://tools/fx_sheet.tscn -- ids=seher_m,cellat_m out=/yol.png [ult=1]
## Her satır bir yetenek, sütunlar zaman; çizim süresi (ms, bu makinede) konsola yazılır.
class FakeP: 
	var x := 0.0; var y := 0.0; var hp := 100.0; var maxHp := 100.0
class FakeSk:
	var shots := []
	var fx = null
class FakeG:
	var player := FakeP.new()
	var skills := FakeSk.new()
	var renderer3d = null
	var state := "playing"
	func in_view(_a, _b, _c = 0.0) -> bool: return true
const TT := [0.08, 0.2, 0.38, 0.6, 0.82]
const CW := 250.0
const CH := 260.0
var g := FakeG.new()
var U: Ultimate
var fx: SkillFx
var layers: Array = []
func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.substr(k.length() + 1)
	return d
func _ready() -> void:
	U = Ultimate.new(g); fx = SkillFx.new(g); g.skills.fx = fx
	var ids := _arg("ids").split(",")
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(int(CW * TT.size()), int(CH * ids.size()))
	var bg := Sprite2D.new()
	bg.texture = load(_arg("bg", "res://assets/world/w1.webp")) if ResourceLoader.exists(_arg("bg", "res://assets/world/w1.webp")) else null
	if bg.texture: bg.centered = false; add_child(bg)
	else: RenderingServer.set_default_clear_color(Color("#3a4a4e"))
	for id in ids:
		if _arg("ult") != "": _ult_row(id, ids.find(id))
		else: _row(id, ids.find(id))
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_arg("out", "user://fx.png"))
	get_tree().quit()
func _def(id: String) -> Dictionary:
	if HeroSkills.GEAR_SKILLS.has(id):
		var d: Dictionary = HeroSkills.GEAR_SKILLS[id].duplicate(); d["gid"] = id; return d
	for h in D.HERO_SKILLS:
		for d in D.HERO_SKILLS[h]:
			if str(d.id) == id: return d
	return {}
func _row(id: String, r: int) -> void:
	var d := _def(id)
	var col := Color(str(d.c))
	var m := SkillFx.motif(d)
	var R := float(d.get("r", 60.0))
	var ms := 0.0; var mx := 0.0; var tri := 0
	for i in TT.size():
		var t: float = TT[i]
		fx.reset(); g.skills.shots.clear()
		var P := Vector2.ZERO
		match str(d.kind):
			"nova", "frost": fx.add("nova", m, 0, 0, 1.25 if m in ["web", "ice", "clock", "bone"] else 1.0, col, R)
			"strike": fx.add("strike", m, 0, 0, 1.35, col, R, {"fall": 0.35})
			"flame": fx.add("geyser", m, 0, 0, 0.9, col, R, {"fall": 0.12})
			"pull": fx.add("pull" if i < 4 else "implode", m, 0, 0, 0.95 if i < 4 else 0.6, col, R)
			"haste": fx.add("haste", "", 0, 0, 3.0, col, 60.0)
			"heal": fx.add("heal", "", 0, 0, 1.3, col, 92.0)
			"chain": fx.add("chain", m, 0, 0, 0.75, col, 420.0, {"pts": PackedVector2Array([Vector2(-100, 30), Vector2(-40, -60), Vector2(20, 40), Vector2(60, -50), Vector2(105, 30)])})
			"bolts":
				if i == 0: fx.add("cast", "", 0, 0, 0.5, col, 50.0)
				elif i == 4: fx.add("hit", m, 0, 0, 0.32, col, 34.0)
				else:
					for k in 3:
						var H := PackedVector2Array()
						for q in 9: H.append(Vector2(-110 + q * 13 + 40 * (i - 1), (k - 1) * 60 + sin(q * 0.5 + k) * 14))
						g.skills.shots.append({"x": H[8].x + 10, "y": H[8].y, "vx": 1.0, "vy": 0.2, "t": t, "col": col, "m": m, "h": H, "i": k + i})
		for e in fx.L:
			e.s = 3.7 + r
			e.t = t if str(d.kind) != "bolts" else (0.15 if i == 0 else 0.1)
			if e.k == "implode": e.t = 0.2
		var T0 := Time.get_ticks_usec()
		fx.render(U)
		var dt := (Time.get_ticks_usec() - T0) / 1000.0
		ms += dt; mx = maxf(mx, dt)
		tri += _emit(Transform2D(Vector2(0.85, 0), Vector2(0, 0.66), Vector2((i + 0.5) * CW, (r + 0.68) * CH)))
	print("FX ", id, " ort ", snappedf(ms / TT.size(), 0.01), " enk ", snappedf(mx, 0.01), " uc ", tri / TT.size())
	var l := Label.new(); l.text = id + "  " + str(d.name); l.position = Vector2(6, r * CH + 4); add_child(l)
func _emit(X: Transform2D) -> int:
		var tri := 0
		var j := 0
		for B in [U._GM, U._GA, U._U, U._G, U._M, U._T]:
			tri += B.V.size() / 3
			if B.V.size() >= 3:
				var n := Node2D.new()
				if j in [1, 3, 5]:
					var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; n.material = cm
				var V: PackedVector2Array = B.V; var C: PackedColorArray = B.C
				n.transform = X
				n.draw.connect(func(): ComicSkin.draw_tris(n, V, Color.WHITE, C))
				add_child(n)
			B.V = PackedVector2Array(); B.C = PackedColorArray()
			j += 1
		return tri
## süper satırı: ateşleme katmanı + üç yuva (varsa) — gerçek savaştaki çizim yolu (Ultimate.render)
func _ult_row(id: String, r: int) -> void:
	U.reset(4, id)
	var K = Ultimate.KIND.get(U.id.k)
	var ms := 0.0; var mx := 0.0; var tri := 0
	var T2 := [0.12, 0.3, 0.62, 1.0, 1.5]
	for i in 5:
		fx.reset()
		U.t = T2[i]; U.ox = 0.0; U.oy = 0.0; U.fx = 1.2
		U.wave.merge({"on": true, "t": U.t, "dur": 2.2, "r": minf(300.0, U.t * 280.0)}, true)
		for s in U.S: s.on = false
		if K:
			for q in 6:
				var an := q * TAU / 6.0 + 0.4
				var s: Dictionary = U.S[q]
				var x := cos(an) * 150.0; var y := sin(an) * 150.0
				s.merge({"on": true, "x": x, "y": y, "sx": x - 170, "sy": y - 560, "t": U.t - 0.12 * q, "seed": q * 3.3, "a": an, "sc": 1.0, "d": 0.0}, true)
				var po: float = s.t - K.fall
				if po > 0 and po < 0.6 and U.id.k in ["meteor", "cannon", "bolt", "anvil"]:
					fx.boom(x, y, U.id.hr, U.id.col, U.id.c2); fx.L[fx.L.size() - 1].t = po
		var T0 := Time.get_ticks_usec()
		U.render(); fx.render(U)
		var dt := (Time.get_ticks_usec() - T0) / 1000.0
		ms += dt; mx = maxf(mx, dt)
		tri += _emit(Transform2D(Vector2(0.48, 0), Vector2(0, 0.38), Vector2((i + 0.5) * CW, (r + 0.66) * CH)))
	print("FX ", id, " ort ", snappedf(ms / 5, 0.01), " enk ", snappedf(mx, 0.01), " uc ", tri / 5)
	var l := Label.new(); l.text = id + "  " + str(U.id.name); l.position = Vector2(6, r * CH + 4); add_child(l)
