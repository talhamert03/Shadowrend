class_name ScrMissionEnd
extends Scr
## ui.js showMissionEnd + _meSequence + _renderLedger — GÖREV SONU.
## Taban: me_won / me_lost (sıralı tören animasyonlarıyla). Dinamik: başlık,
## süre/kıyım, dalga satırı, yıldız defteri (açık/kapalı/yeni), çipler (mec_*),
## ustalık (çubuk dolumu / seviye atladı şeridi), ganimet (me_loot_<sandık> /
## yuvalar dolu / boş), altın sayacı, hedef satırı, düğmeler. Kart sütunu görünür
## bloklara göre yeniden dizilir; dokununca tören anında oturur.

const SEQ := [["#me-stats", 0.0], ["#me-wave", 0.12], ["#me-loot", 0.4], ["#me-rewards", 0.8],
	[".mel-row1", 1.15], [".mel-chips", 1.4], [".mel-mas", 1.6], [".me-goal", 1.8], [".me-actions", 1.95]]

var L: Lyr
var extra: Array = []          # eklenen alt katmanlar (ganimet, çipler, ustalık)
var won := false
var s := {}
var _t := 0.0
var _seqDone := false
var _tallyAt := -1.0
var _tallyN := 0
var _tallyB: Lyr.N
var _bar: Lyr.N
var _barA := 0.0
var _barB := 0.0
var _seqNodes: Array = []
var _pops: Array = []            # [düğüm, başlangıç sn, merkez] — sırayla "pop" girişi
const POP_DUR := 0.34
## kazanılan sandık uçuşu: ekranın altından zıplayarak gelir, ganimet yuvasına oturur
var _fly: Lyr = null
var _flyN: Lyr.N = null
var _flyFrom := Vector2.ZERO
var _flyLanded := false
var _flash: Node2D = null
var _flashT := -1.0
const FLY_AT := 0.8
const FLY_DUR := 1.1

func _init(game) -> void:
	super(game)
	name = "MissionEnd"
	auto_pop = false

var _vv: VictoryView = null     # zaferde sade/premium görünüm (yenilgi katman tasarımında kalır)

func _clear() -> void:
	if _vv: _vv.queue_free()
	_vv = null
	_fly = null; _flyN = null; _flyFrom = Vector2.ZERO; _flyLanded = false
	if _flySpr: _flySpr.queue_free()
	_flySpr = null
	_flash = null; _flashT = -1.0
	for e in extra: (e as Node).queue_free()
	extra.clear()
	if L: L.queue_free(); L = null
	_hfx = null
	_hbg = null
	clear_btns()

static func fmt_time(sec: float) -> String:
	var t := maxi(0, int(floor(sec)))
	return "%02d:%02d" % [t / 60, t % 60]

func show_end(w: bool, payload: Dictionary) -> void:
	_clear()
	won = w
	s = payload
	_t = 0.0
	_seqDone = false
	_tallyAt = -1.0
	_bar = null
	_bar_L = null
	if true:
		_vv = VictoryView.new() if won else DefeatView.new()
		add_child(_vv)
		_vv.setup(self, g, payload, 844.0 + Scr.dh_of(self))
		visible = true
		_dev_shots()
		return
	L = Lyr.make("me_won" if won else "me_lost")
	add_child(L)
	L.stretch_h(Scr.dh_of(self))
	var wd: Dictionary = g.world_def()
	# başlık
	var fc := bool(s.get("firstClear", false))
	if won:
		_txt("#me-eyebrow", "DÜNYA " + str(g.worldId) + " · GÖREV " + str(g.missionId) + (" · BOSS DÜŞTÜ" if s.get("bossDrop", false) else (" · İLK GEÇİŞ" if fc else " · TEKRAR")))
		_txt("#me-title", "ZAFER")
	else:
		_txt("#me-eyebrow", "DÜNYA " + str(g.worldId) + " · GÖREV " + str(g.missionId))
		_txt("#me-title", "DÜŞTÜN")
	var vs := L.find_all(".ms-v")
	if vs.size() >= 2:
		L.set_text(vs[0], fmt_time(float(s.get("time", 0))))
		L.set_text(vs[1], str(int(s.get("kills", 0))))
	_txt("#me-wave", "DALGA " + str(int(s.get("wave", 1))) + " / " + str(int(g.msn.get("waves", 0))) + " · SEVİYE " + str(int(s.get("level", 1))))
	_ledger(s.get("ledger"))
	_loot()
	# altın
	var rb := L.find(".me-ruby")
	_tallyB = null
	for k in (rb.kids if rb else []):
		if String(k.d.key) == "b": _tallyB = k
	_tallyN = int(s.get("rubies", 0))
	if _tallyB:
		L.set_text(_tallyB, "+0" if _tallyN > 0 else "+" + str(_tallyN))
	_goal()
	_buttons()
	_relayout()
	_sequence()
	_build_hero_fx()
	visible = true
	_dev_shots()

## geliştirici: meshots=<yol.png> — törenin karelerini kaydet
func _dev_shots() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mefrom="): _vv.t = float(a.substr(7))      # geliştirici: töreni bu saniyeden başlat
		if a.begins_with("meshots="):
			var path := a.substr(8)
			var i := 0
			for tt in [0.3, 0.7, 1.0, 1.4, 1.8, 2.4, 3.4]:
				var idx := i
				get_tree().create_timer(tt).timeout.connect(func(): get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % idx)))
				i += 1

## Büyük başlık töreni: kartın başlığı yerine ekranın üstünde dev ZAFER / DÜŞTÜN.
## Zafer: dönen altın ışınlar, parlayan halka, savrulan konfeti, 3 yıldız sırayla çakılır.
## Yenilgi: kızıl nabız, aşağı süzülen küller, çatlayan başlık sarsıntısı.
var _hfx: Node2D = null
var _hbg: Node2D = null
var _confetti: Array = []
func _build_hero_fx() -> void:
	var tn := L.find_id("#me-title")
	if tn == null: return
	var r := L.rect_of(tn)
	L.set_hidden(tn, true)
	_hfx = Node2D.new()
	_hfx.position = Vector2(r.get_center().x, r.position.y + r.size.y * 0.5 + 8.0)
	add_child(_hfx)
	extra.append(_hfx)
	_confetti.clear()
	var cols := [Color("#f6cf74"), Color("#ff6a3a"), Color("#fbf1dc"), Color("#f0b23c"), Color("#7ad8ff")] if won else [Color("#5a1418"), Color("#3a0a10"), Color("#ff3a4a")]
	for i in (60 if won else 30):
		_confetti.append({"p": Vector2(randf_range(-170, 170), randf_range(-60, 10)), "v": Vector2(randf_range(-90, 90), randf_range(-320, -120)) if won else Vector2(randf_range(-20, 20), randf_range(10, 50)),
			"c": cols[randi() % cols.size()], "r": randf() * TAU, "w": randf_range(-6, 6), "s": randf_range(3.0, 6.0), "d": randf() * 0.4})
	# ışınlar/hale kartın ARKASINDA (yazıların üstüne binmesin)
	var hbg := Node2D.new()
	hbg.position = _hfx.position
	add_child(hbg)
	move_child(hbg, L.get_index())
	extra.append(hbg)
	_hbg = hbg
	hbg.draw.connect(func():
		var t := _t
		var pop := clampf(t / 0.35, 0.0, 1.0)
		if won:
			# dönen ışın demeti
			for i in 16:
				var a := t * 0.4 + i * TAU / 16.0
				var L2 := 230.0 * pop
				var pts := PackedVector2Array([Vector2.ZERO, Vector2(cos(a - 0.07), sin(a - 0.07)) * L2, Vector2(cos(a + 0.07), sin(a + 0.07)) * L2])
				hbg.draw_colored_polygon(pts, Color(1.0, 0.8, 0.3, 0.13))
			# genişleyen halka
			var rk := fmod(t, 1.6) / 1.6
			hbg.draw_arc(Vector2.ZERO, 40 + rk * 150, 0, TAU, 64, Color(1, 0.85, 0.4, 0.5 * (1.0 - rk)), 3.0, true)
		else:
			var pk := 0.5 + 0.5 * sin(t * 2.4)
			for k in 4: hbg.draw_circle(Vector2.ZERO, 70.0 + k * 26.0, Color(0.6, 0.05, 0.08, (0.07 + 0.05 * pk) * pop))
	)
	var title := I18n.t("ZAFER" if won else "DÜŞTÜN")
	var f := UIK.font(true, 1000, 1.0)
	_hfx.draw.connect(func():
		var t := _t
		var pop := clampf(t / 0.35, 0.0, 1.0)
		var sc := UIK.bez(0.2, 1.8, 0.4, 1.0, pop) * (1.0 + 0.03 * sin(t * 3.0))
		# konfeti / kül
		for c in _confetti:
			var tt: float = t - c.d
			if tt <= 0.0: continue
			var p: Vector2 = c.p + c.v * tt + Vector2(0, 260.0 * tt * tt) if won else c.p + c.v * tt
			var al := clampf(1.6 - tt * 0.6, 0.0, 1.0) if won else clampf(1.0 - tt * 0.2, 0.0, 0.8)
			if al <= 0.0: continue
			var ang: float = c.r + c.w * tt
			_hfx.draw_set_transform(p, ang, Vector2.ONE)
			_hfx.draw_rect(Rect2(-c.s * 0.5, -c.s * 0.25, c.s, c.s * 0.5), Color(c.c, al))
		_hfx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# başlık: kalın mürekkep gölge + parlak dolgu (yenilgide sarsıntı)
		var sh := Vector2.ZERO
		if not won and t < 0.6: sh = Vector2(randf_range(-3, 3), randf_range(-2, 2)) * (1.0 - t / 0.6)
		var fs := 64
		var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_hfx.draw_set_transform(sh, -0.04 if won else 0.03, Vector2(sc, sc))
		var o := Vector2(-tw * 0.5, fs * 0.35)
		_hfx.draw_string_outline(f, o + Vector2(3, 6), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(0, 0, 0, 0.85))
		_hfx.draw_string_outline(f, o, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color("#1a0a06"))
		var fill := Color("#f6cf74") if won else Color("#cf2436")
		_hfx.draw_string(f, o, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fill)
		_hfx.draw_string(f, o + Vector2(0, -2), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.25 if won else 0.08))
		_hfx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))

func _txt(key: String, v: String) -> void:
	var n := L.find(key)
	if n: L.set_text(n, v)

# ── yıldız defteri ──
func _ledger(Ld) -> void:
	var box := L.find(".me-ledger")
	if not (Ld is Dictionary):
		L.set_hidden(box, true)
		return
	var stars := L.find_all(".mel-star")
	# açık / kapalı görüntüleri yakalamadan (açık yıldız ilk ikisi, kapalı üçüncü)
	var on_tex := {}
	var off_tex := {}
	for st in stars:
		var on := String(st.d.key).contains(".on")
		for k in _desc(st):
			if k.img is Sprite2D:
				var key: String = String(k.d.key)
				var spr := k.img as Sprite2D
				if on and not on_tex.has(key): on_tex[key] = [spr.texture, spr.position, spr.scale]
				if not on and not off_tex.has(key): off_tex[key] = [spr.texture, spr.position, spr.scale]
	var mask := int(Ld.get("mask", 0))
	var nmask := int(Ld.get("newMask", 0))
	for i in stars.size():
		var st: Lyr.N = stars[i]
		var on2 := (mask >> i) & 1 == 1
		var nw := (nmask >> i) & 1 == 1
		for k in _desc(st):
			if k.img is Sprite2D:
				var src := on_tex if on2 else off_tex
				if src.has(String(k.d.key)):
					var e: Array = src[String(k.d.key)]
					var spr2 := k.img as Sprite2D
					spr2.texture = e[0]; spr2.position = e[1]; spr2.scale = e[2]
			if not nw and k.anims.size():
				k.anims = []
				L._apply(k, L.t)
			if not on2 and String(k.d.key).ends_with("::after"): L.set_hidden(k, true)
	# toplam yıldız çipi
	var tot := L.find(".mel-row1")
	var chip0: Lyr.N = null
	for k in (tot.kids if tot else []):
		if String(k.d.key).begins_with(".mel-chip"): chip0 = k
	if chip0:
		L.set_text(chip0, str(int(Ld.get("total", 0))) + " / " + str(D.WORLDS.size() * D.MISSIONS_PER_WORLD * 3))
	# çip satırı
	var chips := L.find(".mel-chips")
	for k in (chips.kids if chips else []): L.set_hidden(k, true)
	var list := []
	if int(Ld.get("starGem", 0)) > 0: list.append(["gem", "+" + str(int(Ld.starGem))])
	var TW = s.get("tower")
	var NM = s.get("nm")
	var SE = s.get("seal")
	if TW is Dictionary:
		list.append(["tower", "KAT " + str(TW.k) + (" GEÇİLDİ" if TW.get("won", false) else " · KAT " + str(TW.next) + "'DEN DEVAM")])
		if TW.get("gem", 0): list.append(["gem", "+" + str(int(TW.gem))])
	elif NM is Dictionary:
		list.append(["nm", "KABUS D" + str(NM.w) + "-" + str(NM.m) + ((" · İLK ZAFER" if NM.get("first", false) else " · GEÇİLDİ") if NM.get("won", false) else "")])
		if NM.get("gem", 0): list.append(["gem", "+" + str(int(NM.gem))])
		if NM.get("frame", false): list.append(["nmf", "KABUS ÇERÇEVESİ AÇILDI"])
	elif SE is Dictionary:
		list.append(["seal", "MÜHÜR " + str(SE.score) + (" · EN İYİ" if SE.get("isBest", false) else "")])
		for T in SE.get("fresh", []): list.append(["col", str(T.name), JS.col(T.col)])
	else:
		var R: Dictionary = Ld.get("rec", {})
		if R.get("isNew", false): list.append(["rec", "YENİ REKOR · " + str(int(R.kills)) + " KIYIM"])
		elif int(R.get("best", 0)) > 0: list.append(["dim", "EN İYİ " + str(int(R.best))])
	if chips:
		var cr := L.rect_of(chips)
		var made := []
		var tw := 0.0
		for it in list:
			var C := Lyr.make("mec_" + it[0])
			var root: Lyr.N = C.nodes[0]
			C.set_text(root, it[1])
			if it.size() > 2 and root.txt: root.txt.color = it[2]
			if root.txt:
				var pad: float = root.size.x - root.txt.text_width(String(root.d.text.str))
				C.fit_width(root, root.txt.text_width() + pad, false)
			made.append(C)
			tw += root.size.x
		tw += maxi(0, made.size() - 1) * 5
		var x := cr.position.x + (cr.size.x - tw) * 0.5
		for C in made:
			chips.node.add_child(C)
			C.position = Vector2(x - cr.position.x, 0)
			x += C.nodes[0].size.x + 5
			extra.append(C)
		if made.is_empty(): L.set_hidden(chips, true)
	# ustalık
	var M: Dictionary = Ld.get("mas", {})
	var mas := L.find(".mel-mas")
	var cdef = D.CHARACTERS.get(str(M.get("id", "")), {})
	var up: bool = M.get("ups", []).size() > 0
	if up and mas:
		var U := Lyr.make("me_mas_up")
		mas.node.add_child(U)
		extra.append(U)
		for k in mas.kids: L.set_hidden(k, true)
		if mas.img: mas.img.visible = false
		var last: Dictionary = M.ups[M.ups.size() - 1]
		var t2 := U.find(".mm-up")
		if t2: U.set_text(t2, "USTALIK SV " + str(last.lv) + " · +" + str(M.get("gold", 0)) + " ALTIN" + ((" · +" + str(M.gem) + " GEM") if M.get("gem", 0) else ""))
		var k2 := U.find(".hm-k")
		if k2: U.set_text(k2, str(cdef.get("name", "")) + " · USTALIK")
		var b2 := U.find_exact("b")
		if b2: U.set_text(b2, str(M.after.lv))
		_bar = U.find(".hm-bar")
		if _bar: _bar = _bar.kids[0] if _bar.kids.size() else null
		_barA = 0.0
		_barB = float(M.after.get("frac", 0))
		_bar_L = U
	elif mas:
		_txt(".hm-k", str(cdef.get("name", "")) + " · USTALIK")
		var b3 := L.find_exact("b", 0)
		for k in mas.kids:
			if String(k.d.key) == ".hm-medal" and k.kids.size(): b3 = k.kids[0]
		if b3: L.set_text(b3, str(M.get("after", {}).get("lv", 1)))
		_txt(".hm-note", "+" + str(int(M.get("gain", 0))) + " PUAN")
		var bar := L.find(".hm-bar")
		_bar = bar.kids[0] if bar and bar.kids.size() else null
		_barA = float(M.get("before", {}).get("frac", 0))
		_barB = float(M.get("after", {}).get("frac", 0))
		_bar_L = L
	if _bar:
		if not _bar.d.has("_w0"): _bar.d["_w0"] = _bar.size.x
		_bar.anims = []
		_set_bar(_barA)

var _bar_L: Lyr

func _set_bar(f: float) -> void:
	if _bar == null: return
	var par: Lyr.N = _bar_L.by_id.get(str(_bar.d.parent))
	var full: float = par.size.x if par else _bar.size.x
	_bar_L.fit_width(_bar, maxf(0.001, full * clampf(f, 0, 1)), false)

func _desc(n: Lyr.N) -> Array:
	var out := []
	for k in n.kids:
		out.append(k)
		out.append_array(_desc(k))
	return out

# ── ganimet ──
func _loot() -> void:
	var lt := L.find("#me-loot")
	if lt == null: return
	var ch = s.get("chest")
	var key := ""
	if ch != null and str(ch) != "": key = "me_loot_" + str(ch)
	elif s.get("chestFull", false): key = "me_loot_full"
	if key != "" and FileAccess.file_exists(Lyr.BASE + key + ".json"):
		for k in lt.kids: L.set_hidden(k, true)
		var C := Lyr.make(key)
		lt.node.add_child(C)
		extra.append(C)
		var art := C.find(".me-chest-art")
		if art and won:
			_fly = C; _flyN = art; _flyLanded = false
			C.set_dyn(art)          # durağan düğüm: ek dönüşüm her kare uygulansın
			art.extra = Transform2D(0, Vector2.ONE * 0.001, 0, Vector2.ZERO)
		var nt := C.find(".me-chest-note")
		if nt: C.set_text(nt, "BOSS GANİMETİ · ANA EKRANDA BEKLİYOR" if s.get("bossDrop", false) else "ANA EKRANDA SENİ BEKLİYOR")
		var h: float = C.nodes[0].size.y
		lt.size.y = h
	elif won:
		# boş ganimet: yalnız dolgu (12 + 2 px)
		for k in lt.kids: L.set_hidden(k, true)
		lt.size.y = 14

# ── hedef satırı ──
func _goal() -> void:
	var gl := L.find(".me-goal")
	if gl == null: return
	var J = g._journey if g._journey is Dictionary else {}
	var news := []
	var dly = J.get("daily")
	if dly is Dictionary and dly.get("fresh", []).size():
		news.append("GÜNLÜK ✓ " + Txt.upper_tr(str(dly.fresh[0])) + (" · TAHTA SANDIK KAZANDIN" if dly.get("chest", false) else ""))
	if J.get("ghostRec", false): news.append("HAYALETİNİ GEÇTİN · YENİ EĞRİ KAYDEDİLDİ")
	var G = Journey.next_goal(g)
	var nw := L.find(".mg-news")
	var nx := L.find(".mg-next")
	if nw:
		if news.is_empty(): L.set_hidden(nw, true)
		else: L.set_text(nw, " · ".join(news))
	if nx:
		if G == null: L.set_hidden(nx, true)
		else:
			# hap: [i] SIRADAKİ · <b> — b metnine göre genişler, satırda ortalı kalır
			for k in nx.kids:
				if String(k.d.key) == "b":
					var w0: float = k.size.x
					L.set_text(k, str(G.txt))
					var nw2: float = k.txt.text_width()
					L.fit_width(k, nw2, false)
					var dw: float = nw2 - w0
					L.fit_width(nx, nx.size.x + dw, true)
	if news.is_empty() and G == null: L.set_hidden(gl, true)
	elif nw and nx:
		var dy := 0.0 if not news.is_empty() else -(nx.pos.y - nw.pos.y)
		if dy != 0.0:
			L.move(nx, nx.pos + Vector2(0, dy))
			gl.size.y += dy

# ── düğmeler ──
func _buttons() -> void:
	var nm: Dictionary = D.nextMission(g.progress)
	var tower = s.get("tower")
	var nmr = s.get("nm")
	var showNext: bool = won and (tower != null or nmr != null or not (int(nm.w) == g.worldId and int(nm.m) == g.missionId))
	var bn := L.find("#btn-me-next")
	var br := L.find("#btn-me-retry")
	var bv := L.find("#btn-me-revive")
	if bn:
		L.set_hidden(bn, not showNext)
		if showNext:
			L.set_text(bn, ("KAT " + str(tower.next) + " →") if tower != null else ("SONRAKİ KABUS →" if nmr != null else (("DÜNYA " + str(nm.w) + "'E GEÇ") if int(nm.w) != g.worldId else "SONRAKİ GÖREV")))
	if br:
		L.set_hidden(br, won)
		L.set_text(br, "TEKRAR OYNA" if won else "YENİDEN DENE")
	if bv: L.set_hidden(bv, won or not s.get("canRevive", false))
	btn(L, L.find("#btn-me-menu"), func(): g.audio.play("click"); g.quit_to_menu())
	btn(L, br, func():
		if g.towerRun: g.start_tower()
		else: g.start_run(g.worldId, g.missionId, g.nmRun if g.nmRun else g.sealRun))
	btn(L, bv, func(): g.revive_with_ad())
	btn(L, bn, func():
		if g.towerRun: g.start_tower(); return
		if g.nmRun: g.start_nightmare(); return
		var n2: Dictionary = D.nextMission(g.progress)
		g.start_run(int(n2.w), int(n2.m)))

func _relayout() -> void:
	var card := L.find("#me-card")
	var act := L.find(".me-actions")
	if act:
		var bl := []
		for k in act.kids: bl.append(k)
		var dh := L.relayout_col(act, bl)
		act.size.y = float(act.d.get("_h0", act.d.box[3])) + dh
		# diriliş varken en üstte: göz önce "yeniden doğ"a gitsin (ana menü altına iner)
		var bm := L.find("#btn-me-menu")
		var bv := L.find("#btn-me-revive")
		if bm and bv and not bv.hidden and not bm.hidden and bv.pos.y > bm.pos.y:
			var y0 := bm.pos.y
			var gap := bv.pos.y - (bm.pos.y + bm.size.y)
			L.move(bv, Vector2(bv.pos.x, y0))
			L.move(bm, Vector2(bm.pos.x, y0 + bv.size.y + gap))
	var items := []
	for k in card.kids:
		if String(k.d.get("kind", "el")) == "el": items.append(k)
	var dh2 := L.relayout_col(card, items)
	var h0: float = card.d.get("_h0", card.d.box[3])
	L.resize_h(card, h0 + dh2)
	# kart ekranda dikey ortalı
	L.move(card, Vector2(card.pos.x, float(card.d.get("_y0", card.d.box[1])) - dh2 * 0.5))

# ── sıralı tören ──
func _sequence() -> void:
	var proto := []
	var act := L.find(".me-actions")
	if act:
		for A in act.anims:
			if String(A.get("name", "")).contains("meSq"): proto = [A]
	_seqNodes.clear()
	_pops.clear()
	for st in SEQ:
		var pn := L.find(st[0])
		if pn == null or pn.hidden: continue
		_pops.append([pn, float(st[1]) + 0.05, pn.size * 0.5, false])
		pn.extra = Transform2D(0, Vector2.ONE * 0.001, 0, Vector2.ZERO)
		L.set_dyn(pn)
	if proto.is_empty(): return
	for st in SEQ:
		var n := L.find(st[0])
		if n == null or n.hidden: continue
		var A: Dictionary = (proto[0] as Dictionary).duplicate(true)
		A["delay"] = float(st[1]) * 1000.0
		L.play(n, [A])
		_seqNodes.append(n)

func _finish() -> void:
	if _seqDone: return
	_seqDone = true
	# dokununca tören oturur: sandık uçuşu da anında yerine iner
	if _flyN and not _flyLanded:
		_t = maxf(_t, FLY_AT + FLY_DUR)
		_fly_tick()
	for n in _seqNodes: L.finish_anims(n)
	for pp in _pops: pp[0].extra = Transform2D.IDENTITY
	if _tallyB: L.set_text(_tallyB, "+" + str(_tallyN))
	_set_bar(_barB)

static func _find_sprite(n: Node) -> Sprite2D:
	for c in n.get_children():
		if c is Sprite2D and (c as Sprite2D).texture: return c
		var r := _find_sprite(c)
		if r: return r
	return null

var _flySpr: Sprite2D = null
var _flyTgt := Vector2.ZERO
var _flyScale := 1.0
func _fly_tick() -> void:
	if _flyN == null or _flyLanded: return
	if _t < FLY_AT:
		_flyN.extra = Transform2D(0, Vector2.ONE * 0.001, 0, Vector2.ZERO)
		return
	var vp := get_viewport().get_visible_rect().size
	if _flySpr == null:
		# kırpılan sahnenin dışında, en üst katmanda uçan kopya (asıl sandık inişte belirir)
		var src := _find_sprite(_flyN.node)
		var r := _fly.rect_of(_flyN)
		var gx := _fly.get_global_transform()
		_flyTgt = gx * r.get_center()
		_flySpr = Sprite2D.new()
		_flySpr.z_index = 50
		if src:
			_flySpr.texture = src.texture
			var tw: float = maxf(1.0, src.texture.get_width())
			_flyScale = (r.size.x * gx.get_scale().x) / tw * 1.2
		add_child(_flySpr)
		g.audio.play("throw")
	var from := Vector2(vp.x * 0.5, vp.y + 90.0)
	var u := clampf((_t - FLY_AT) / FLY_DUR, 0.0, 1.0)
	# üç sekişli yaklaşma: ileri hareket yumuşak, sekme yüksekliği her seferinde azalır
	var e := 1.0 - pow(1.0 - u, 2.2)
	var pos := from.lerp(_flyTgt, e)
	var ph := u * 3.0
	pos.y -= absf(sin(ph * PI)) * 150.0 * pow(1.0 - u, 1.2)
	var land := fmod(ph, 1.0)
	var sq := 1.0
	if land < 0.14 and u > 0.05: sq = 1.0 - 0.2 * (1.0 - land / 0.14)
	var sc := lerpf(0.7, 1.0, e) * _flyScale
	_flySpr.global_position = pos
	_flySpr.rotation = sin(u * PI * 3.0) * 0.25 * (1.0 - u)
	_flySpr.scale = Vector2(sc / sqrt(sq), sc * sq)
	if u >= 1.0:
		_flyLanded = true
		_flySpr.queue_free()
		_flySpr = null
		_flyN.extra = Transform2D.IDENTITY
		_flashT = _t
		g.audio.play("chestthud")
		g.audio.play("fieldchest")
		if _flash == null:
			var art: Node2D = _flyN.node
			_flash = Node2D.new()
			art.add_child(_flash)
			var c0 := _flyN.size * 0.5
			_flash.draw.connect(func():
				var k := clampf((_t - _flashT) / 0.5, 0.0, 1.0)
				if k >= 1.0: return
				var a := 1.0 - k
				_flash.draw_circle(c0, 40.0 + 70.0 * k, Color(1, 0.9, 0.6, 0.35 * a))
				_flash.draw_arc(c0, 50.0 + 90.0 * k, 0, TAU, 40, Color(1, 0.85, 0.4, a), 4.0 * a + 1.0)
				for i in 10:
					var an := i * TAU / 10.0 + 0.3
					var d0 := 40.0 + 80.0 * k
					_flash.draw_line(c0 + Vector2(cos(an), sin(an)) * d0, c0 + Vector2(cos(an), sin(an)) * (d0 + 18.0 * a), Color(1, 0.95, 0.7, a), 3.0))

func _process(dt: float) -> void:
	if not visible: return
	if _vv:
		_vv.tick(dt)
		return
	_t += dt
	if _hfx: _hfx.queue_redraw()
	if _hbg: _hbg.queue_redraw()
	_fly_tick()
	if _flash and _flashT >= 0.0:
		_flash.queue_redraw()
		# iniş anında sandık kısa bir "pop" büyümesi
		var kk := clampf((_t - _flashT) / 0.28, 0.0, 1.0)
		if _flyN and kk < 1.0:
			var ps := 1.0 + 0.22 * sin(kk * PI)
			_flyN.extra = Transform2D(0, Vector2.ONE * ps, 0, Vector2.ZERO)
		elif _flyN and kk >= 1.0 and _flyN.extra != Transform2D.IDENTITY:
			_flyN.extra = Transform2D.IDENTITY
	if not _seqDone:
		_pop_tick()
		# altın sayacı: 0,82 sn sonra 520 ms kübik
		if _tallyB and _tallyN > 0 and _t >= 0.82:
			var k := minf(1.0, (_t - 0.82) / 0.52)
			L.set_text(_tallyB, "+" + str(int(round(_tallyN * (1.0 - pow(1.0 - k, 3))))))
			if k >= 1.0 and _tallyAt < 0:
				_tallyAt = _t
				g.audio.play("tally")
		if _bar and _t >= 1.75: _set_bar(lerpf(_barA, _barB, UIK.ez(UIK.EASE, minf(1.0, (_t - 1.75) / 0.6))))
		if _t >= 2.8: _finish()

## her blok sırayla küçükten taşarak (geri yaylanma) belirir + kısa ses
func _pop_tick() -> void:
	var snd := 0
	for pp in _pops:
		var n: Lyr.N = pp[0]
		var u: float = (_t - float(pp[1])) / POP_DUR
		if u < 0.0:
			continue
		if not pp[3]:
			pp[3] = true
			snd += 1
		if u >= 1.0:
			if n.extra != Transform2D.IDENTITY: n.extra = Transform2D.IDENTITY
			continue
		# easeOutBack: 0.55 → 1.08 → 1.0
		var c1 := 2.2
		var e := 1.0 + (c1 + 1.0) * pow(u - 1.0, 3.0) + c1 * pow(u - 1.0, 2.0)
		var sc := lerpf(0.55, 1.0, e)
		var c: Vector2 = pp[2]
		n.extra = Transform2D(0, Vector2.ONE * sc, 0, c - c * sc)
	if snd > 0: g.audio.play("star")

func _input(ev: InputEvent) -> void:
	if visible and _vv:
		if _vv.handle(ev): get_viewport().set_input_as_handled()
		return
	if visible and ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed and not _seqDone:
		_finish()
	super(ev)

func hide_end() -> void:
	visible = false
	_clear()
