class_name DefeatView
extends VictoryView
## Yenilgi ekranı (Clash tarzı, zafer ekranının eşi): kahraman portresi kızıl gölgeye
## gömülür, dev DÜŞTÜN başlığı çatlayarak çakılır (sarsıntı), ekrana kül yağar. Altında
## dalga ilerleme çubuğu (ne kadar yaklaştın), tek satır istatistik, ödül paneli (altın +
## ustalık), "sıradaki" ipucu kartı ve düğmeler: reklamla diril · yeniden dene · ana menü.

const RED := Color("#e8322c")
const RED_DK := Color("#5a0f14")
const RED_HI := Color("#ff8a6a")
const REV := Color("#7a4cff")
const REV_DK := Color("#2c1870")

var waveNow := 1
var waveMax := 1
var tip := ""
var _ash: Array = []          # [{p, v, s, a, ph}]
var _crack: PackedVector2Array

func setup(h, game, payload: Dictionary, height: float) -> void:
	host = h; g = game; s = payload; H = height
	var cid: String = g.meta.selectedChar
	_hero = UITex.get_tex("res://assets/ui/art/portrait/" + cid + ".webp")
	_coin = UITex.get_tex("res://assets/ui/art/icon/coin.png")
	eyebrow = I18n.t("DÜNYA " + str(g.worldId) + " · GÖREV " + str(g.missionId))
	waveNow = int(s.get("wave", 1))
	waveMax = maxi(1, int(g.msn.get("waves", 0)) if g.msn is Dictionary else 1)
	var Ld = s.get("ledger")
	if Ld is Dictionary:
		gem = int(Ld.get("starGem", 0))
		var M: Dictionary = Ld.get("mas", {})
		var cdef: Dictionary = D.CHARACTERS.get(str(M.get("id", cid)), {})
		masName = Txt.upper_tr(str(cdef.get("name", "")))
		masLv = int(M.get("after", {}).get("lv", 1))
		masA = float(M.get("before", {}).get("frac", 0.0))
		masB = float(M.get("after", {}).get("frac", 0.0))
		masGain = int(M.get("gain", 0))
		var ups: Array = M.get("ups", [])
		if ups.size():
			masA = 0.0
			masUp = I18n.t("SEVİYE ATLADI") + " · +" + str(int(M.get("gold", 0))) + " " + I18n.t("ALTIN")
			gem += int(M.get("gem", 0))
		var R: Dictionary = Ld.get("rec", {})
		if R.get("isNew", false): note = I18n.t("YENİ REKOR") + " · " + str(int(R.kills)) + " " + I18n.t("KIYIM")
	var TW = s.get("tower"); var NM = s.get("nm"); var SE = s.get("seal")
	if TW is Dictionary:
		note = I18n.t("KAT " + str(TW.next) + "'DEN DEVAM"); gem += int(TW.get("gem", 0))
	elif NM is Dictionary:
		note = I18n.t("KABUS D" + str(NM.w) + "-" + str(NM.m)); gem += int(NM.get("gem", 0))
	elif SE is Dictionary:
		note = I18n.t("MÜHÜR " + str(SE.score) + (" · EN İYİ" if SE.get("isBest", false) else ""))
	gold = int(s.get("rubies", 0))
	var G = Journey.next_goal(g)
	if G != null: tip = I18n.t(str(G.txt))
	stats = [[I18n.t("SÜRE"), ScrMissionEnd.fmt_time(float(s.get("time", 0)))], [I18n.t("KIYIM"), str(int(s.get("kills", 0)))],
		[I18n.t("SEVİYE"), str(int(s.get("level", 1)))]]
	# çatlak: başlığın üstünden geçen kırık çizgi (sabit tohum → her seferinde aynı biçim)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_crack = PackedVector2Array()
	var x := -150.0
	while x < 150.0:
		_crack.append(Vector2(x, rng.randf_range(-16.0, 10.0)))
		x += rng.randf_range(18.0, 34.0)
	_crack.append(Vector2(150.0, rng.randf_range(-10.0, 6.0)))
	for i in 46:
		_ash.append({"p": Vector2(randf() * W, randf_range(-H * 0.2, H)), "v": Vector2(randf_range(-8, 8), randf_range(14, 42)),
			"s": randf_range(1.0, 2.6), "a": randf_range(0.25, 0.7), "ph": randf() * TAU, "ember": randf() < 0.3})
	_build_buttons()

func _confetti_on() -> bool: return false

# ── düzen ──
func _heroH() -> float: return clampf(H * 0.36, 260.0, 380.0)
func _y(k: String) -> float:
	var hh := _heroH()
	match k:
		"eyebrow": return hh - 66.0
		"title": return hh - 12.0
		"wave": return hh + 38.0
		"stats": return hh + 104.0
		"panel": return hh + 146.0 + (14.0 if note != "" else 0.0)
	return 0.0

func _build_buttons() -> void:
	_btns.clear()
	var retry := func():
		if g.towerRun: g.start_tower()
		else: g.start_run(g.worldId, g.missionId, g.nmRun if g.nmRun else g.sealRun)
	var menu := func(): g.audio.play("click"); g.quit_to_menu()
	var bw := W - 48.0
	var rev: bool = s.get("canRevive", false)
	var yb := H - 40.0 - (58.0 + 10.0 + 46.0) - (68.0 if rev else 0.0)
	if rev:
		_btns.append({"r": Rect2(24, yb, bw, 58), "label": I18n.t("REKLAM İZLE, YENİDEN DOĞ"), "sub": I18n.t("Kaldığın dalgadan devam et"), "kind": "rev", "primary": true, "cb": func(): g.revive_with_ad()})
		yb += 68.0
	_btns.append({"r": Rect2(24, yb, bw, 58), "label": I18n.t("YENİDEN DENE"), "kind": "retry", "primary": true, "cb": retry})
	_btns.append({"r": Rect2(24, yb + 68, bw, 46), "label": I18n.t("ANA MENÜ"), "kind": "menu", "primary": false, "cb": menu})

func _fx_tick(dt: float) -> void:
	# başlık çakılınca sarsıntı
	if _landed == 0 and t >= 0.34:
		_landed = 1
		if not Settings.data.get("rm", false): _shake = 7.0
	for A in _ash:
		A.p += (A.v as Vector2) * dt + Vector2(sin(t * 1.3 + float(A.ph)) * 10.0 * dt, 0)
		if (A.p as Vector2).y > H + 10.0:
			A.p = Vector2(randf() * W, -10.0)
	_shake = maxf(0.0, _shake - dt * 30.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if _shake > 0.0 else Vector2.ZERO

func tick(dt: float) -> void:
	t += dt
	if not _tallyFired and t >= 1.5 and gold > 0:
		_tallyFired = true
		g.audio.play("tally")
	if t >= 3.0: done = true
	_fx_tick(dt)
	queue_redraw()

func _draw() -> void:
	var full := UIK.screen_rect(self)
	var fa := _a(0.0, 0.3)
	draw_rect(full, Color(INK, 0.95 * fa))
	var hh := _heroH()
	# ── kahraman portresi: kızıl, solgun, karanlığa gömülü ──
	if _hero:
		var ha := _a(0.0, 0.8)
		var ts := _hero.get_size()
		var zoom := 1.02 + 0.05 * _ease_out(t / 3.0)      # yenilgide hafif içe çekilir
		var dw := W * zoom
		var dh := dw * ts.y / ts.x
		var dst := Rect2((W - dw) * 0.5, hh - dh * 0.76, dw, dh)
		draw_texture_rect(_hero, dst, false, Color(0.62, 0.36, 0.38, 0.85 * ha))
		draw_rect(Rect2(full.position.x, full.position.y, full.size.x, hh), Color(0.35, 0.02, 0.05, 0.28 * ha))
		_vgrad(Rect2(full.position.x, hh - 210, full.size.x, 210), Color(INK, 0.0), Color(INK, fa))
		draw_rect(Rect2(full.position.x, hh, full.size.x, full.end.y - hh), Color(INK, fa))
		_vgrad(Rect2(full.position.x, full.position.y, full.size.x, 140), Color(INK, 0.8 * fa), Color(INK, 0.0))
	# kızıl nabız (başlık arkası)
	var ty := _y("title")
	var pulse := 0.75 + 0.25 * sin(t * 2.4)
	var ga := _a(0.25, 0.5)
	for k in 7:
		draw_circle(Vector2(W * 0.5, ty - 16), 170.0 - k * 22.0, Color(0.55, 0.04, 0.06, 0.05 * ga * pulse))
	# kül + kor
	for A in _ash:
		var p: Vector2 = A.p
		var aa := float(A.a) * fa
		if A.ember:
			var fl := 0.6 + 0.4 * sin(t * 6.0 + float(A.ph))
			draw_circle(p, float(A.s) * 1.6, Color(1.0, 0.35, 0.15, 0.10 * aa * fl))
			draw_circle(p, float(A.s) * 0.7, Color(1.0, 0.55, 0.3, aa * fl))
		else:
			draw_circle(p, float(A.s), Color(0.55, 0.52, 0.56, aa * 0.6))
	# ── üst satır ──
	var fl2 := UIK.font(false, 700, 2.4)
	var ea := _a(0.1, 0.4)
	_text(eyebrow, Vector2(W * 0.5, _y("eyebrow")), _fit(eyebrow, fl2, 12, W - 60), Color(RED_HI, 0.85 * ea), fl2)
	# ── DÜŞTÜN: büyükten çakılır, çatlar ──
	var ft := UIK.font(true, 900, 6.0)
	var title := I18n.t("DÜŞTÜN")
	var pa := clampf((t - 0.08) / 0.26, 0.0, 1.0)
	if pa > 0.0:
		var sc := lerpf(2.4, 1.0, pa * pa) if pa < 1.0 else 1.0 - 0.06 * exp(-(t - 0.34) * 9.0) * cos((t - 0.34) * 26.0)
		var fs := _fit(title, ft, 58, W - 64)
		var tw := ft.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_set_transform(Vector2(W * 0.5, ty), -0.025, Vector2(sc, sc))
		var o := Vector2(-tw * 0.5, 0)
		var al := minf(1.0, pa * 2.0)
		draw_string_outline(ft, o + Vector2(0, 5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0, 0, 0, 0.6 * al))
		draw_string_outline(ft, o, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(RED_DK, al))
		draw_string(ft, o, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(RED, al))
		draw_string(ft, o + Vector2(0, -2), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.75, 0.65, 0.16 * al))
		# çatlak: çakılma anında soldan sağa yayılır
		var ck := clampf((t - 0.34) / 0.25, 0.0, 1.0)
		if ck > 0.0 and _crack.size() > 1:
			var cut := int(ceil((_crack.size() - 1) * ck)) + 1
			var pts := PackedVector2Array()
			for i in mini(cut, _crack.size()):
				pts.append(_crack[i] * Vector2(tw / 300.0, 1.0) + Vector2(0, -fs * 0.32))
			if pts.size() > 1:
				draw_polyline(pts, Color(0, 0, 0, 0.85 * al), 3.2, true)
				draw_polyline(pts, Color(1, 0.6, 0.5, 0.35 * al), 1.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# ── dalga ilerleme çubuğu (ne kadar yaklaştın) ──
	var wy := _y("wave")
	var wa := _a(0.6, 0.4)
	if wa > 0.0:
		var fk := UIK.font(false, 600, 2.0)
		var wl := I18n.t("DALGA " + str(waveNow) + " / " + str(waveMax))
		_text(wl, Vector2(W * 0.5, wy - 12), 11, Color(MUTED, wa), fk)
		var br := Rect2(48, wy, W - 96, 12)
		_rrect(Rect2(br.position + Vector2(0, 2), br.size), 6, Color(0, 0, 0, 0.5 * wa))
		_rrect_b(br, 6, Color("#1c1622", wa), Color(EDGE, wa))
		var reached := clampf((float(waveNow) - 0.5) / float(waveMax), 0.0, 1.0)
		var fk2 := reached * _ease_out((t - 0.75) / 0.7)
		if fk2 > 0.01:
			var fr := Rect2(br.position + Vector2(1.5, 1.5), Vector2(maxf(9.0, (br.size.x - 3) * fk2), br.size.y - 3))
			_rrect(fr, 5, Color(RED, wa))
			_rrect(Rect2(fr.position, Vector2(fr.size.x, 3)), 2, Color(RED_HI, 0.5 * wa))
		# dalga çentikleri
		for i in range(1, waveMax):
			var xx := br.position.x + br.size.x * float(i) / float(waveMax)
			draw_line(Vector2(xx, br.position.y + 2), Vector2(xx, br.end.y - 2), Color(INK, 0.8 * wa), 2.0)
		# kurukafa işareti: düştüğün yer
		var sx := br.position.x + (br.size.x) * fk2
		var sk := Vector2(sx, br.get_center().y)
		draw_circle(sk, 11.0, Color(INK, wa))
		draw_circle(sk, 9.5, Color(RED_DK, wa))
		draw_circle(sk + Vector2(0, -1), 5.2, Color(0.95, 0.9, 0.85, wa))
		draw_rect(Rect2(sk + Vector2(-3, 2), Vector2(6, 4)), Color(0.95, 0.9, 0.85, wa))
		draw_circle(sk + Vector2(-2.0, -1.5), 1.5, Color(RED_DK, wa))
		draw_circle(sk + Vector2(2.0, -1.5), 1.5, Color(RED_DK, wa))
		# bitiş bayrağı
		var ex := Vector2(br.end.x, br.get_center().y)
		draw_line(ex + Vector2(4, 8), ex + Vector2(4, -14), Color(MUTED, wa), 2.0)
		draw_colored_polygon(PackedVector2Array([ex + Vector2(5, -14), ex + Vector2(17, -10), ex + Vector2(5, -6)]), Color(GOLD, 0.8 * wa))
	# ── istatistik ──
	var st_y := _y("stats")
	var sa := _a(0.85, 0.4)
	var fv := UIK.font(false, 700, 0.5)
	var fk3 := UIK.font(false, 600, 2.0)
	for i in stats.size():
		var cx := W * 0.5 + (i - 1) * 118.0
		_text(str(stats[i][1]), Vector2(cx, st_y + 6 - 6 * (1.0 - sa)), 24, Color(TXT, sa), fv)
		_text(str(stats[i][0]), Vector2(cx, st_y + 24), 10, Color(MUTED, sa), fk3)
		if i > 0: draw_line(Vector2(cx - 59, st_y - 14), Vector2(cx - 59, st_y + 22), Color(EDGE, sa), 1.0)
	if note != "":
		_text(note, Vector2(W * 0.5, st_y + 46), 11, Color(GOLD, 0.85 * sa), fk3)
	# ── ödül paneli ──
	var py := _y("panel")
	var pa2 := _a(1.05, 0.45)
	var pr := Rect2(24, py + 14.0 * (1.0 - pa2), W - 48, 104)
	if pa2 > 0.0:
		var ps := Scr.pop_k((t - 1.05) * 0.9, 0.12)
		pr = Rect2(pr.get_center() - pr.size * ps * 0.5, pr.size * ps)
		_rrect_b(pr, 16, Color(PANEL, 0.96 * pa2), Color(EDGE, pa2))
		draw_line(Vector2(pr.position.x + 40, pr.position.y + 0.5), Vector2(pr.end.x - 40, pr.position.y + 0.5), Color(RED, 0.35 * pa2), 1.0)
		var tk := clampf((t - 1.2) / 0.6, 0.0, 1.0)
		var iy := pr.position.y + 30
		var cx0 := pr.position.x + 22
		if _coin: draw_texture_rect(_coin, Rect2(cx0, iy - 15, 30, 30), false, Color(1, 1, 1, pa2))
		var gtxt := "+" + str(int(round(gold * _ease_out(tk))))
		_text(gtxt, Vector2(cx0 + 38, iy + 8), 20, Color(TXT, pa2), fv, HORIZONTAL_ALIGNMENT_LEFT)
		var gw := fv.get_string_size(gtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_text(I18n.t("ALTIN"), Vector2(cx0 + 44 + gw, iy + 7), 10, Color(MUTED, pa2), fk3, HORIZONTAL_ALIGNMENT_LEFT)
		if gem > 0:
			_gem_icon(Vector2(pr.end.x - 86, iy), 12.0, pa2)
			_text("+" + str(gem), Vector2(pr.end.x - 68, iy + 7), 18, Color(TXT, pa2), fv, HORIZONTAL_ALIGNMENT_LEFT)
		else:
			_text(I18n.t("ÖDÜLLER"), Vector2(pr.end.x - 18, iy + 6), 10, Color(MUTED, 0.7 * pa2), fk3, HORIZONTAL_ALIGNMENT_RIGHT)
		# ustalık
		var my := pr.position.y + 70
		var mx0 := pr.position.x + 18
		var mx1 := pr.end.x - 18
		var mlab := masName + " · " + I18n.t("USTALIK") + " " + str(masLv)
		var right := masUp if masUp != "" else "+" + str(masGain) + " " + I18n.t("PUAN")
		var rsz := _fit(right, fk3, 11, (mx1 - mx0) * 0.55)
		var rw := fk3.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, rsz).x
		_text(mlab, Vector2(mx0, my), _fit(mlab, fk3, 11, (mx1 - mx0) - rw - 12.0), Color(TXT, 0.9 * pa2), fk3, HORIZONTAL_ALIGNMENT_LEFT)
		_text(right, Vector2(mx1, my), rsz, Color(GOLD, pa2), fk3, HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := Rect2(mx0, my + 10, mx1 - mx0, 7)
		_rrect(bar, 4, Color("#231e2b", pa2))
		var bf := lerpf(masA, masB, _ease_out((t - 1.5) / 0.7))
		if bf > 0.005:
			var fr2 := Rect2(bar.position, Vector2(maxf(7.0, bar.size.x * clampf(bf, 0, 1)), bar.size.y))
			_rrect(fr2, 4, Color(GOLD, pa2))
			_rrect(Rect2(fr2.position, Vector2(fr2.size.x, 3)), 2, Color(GOLD_HI, 0.45 * pa2))
	# ── ipucu kartı ──
	if tip != "":
		var ta := _a(1.35, 0.4)
		if ta > 0.0:
			var tr := Rect2(24, pr.end.y + 12 + 10.0 * (1.0 - ta), W - 48, 44)
			_rrect_b(tr, 12, Color("#1b1424", 0.95 * ta), Color("#3a2a48", ta))
			var ic := Vector2(tr.position.x + 24, tr.get_center().y)
			draw_circle(ic, 12.0, Color(GOLD_DK, ta))
			draw_circle(ic, 10.5, Color(GOLD, ta))
			_text("!", Vector2(ic.x, ic.y + 6), 16, Color("#2a1806", ta), UIK.font(true, 900, 0.0))
			var fk4 := UIK.font(false, 700, 1.6)
			var head := I18n.t("SIRADAKİ")
			_text(head, Vector2(tr.position.x + 44, tr.position.y + 17), 9, Color(GOLD, 0.9 * ta), fk4, HORIZONTAL_ALIGNMENT_LEFT)
			_text(tip, Vector2(tr.position.x + 44, tr.position.y + 34), _fit(tip, fk3, 12, tr.size.x - 58), Color(TXT, ta), fk3, HORIZONTAL_ALIGNMENT_LEFT)
	# ── düğmeler ──
	var fb := UIK.font(true, 800, 2.0)
	for i in _btns.size():
		var B: Dictionary = _btns[i]
		var at := 1.45 + i * 0.1
		var ba := _a(at, 0.3)
		if ba <= 0.0: continue
		var r: Rect2 = B.r
		var bk := (t - at) / 0.42
		var bs := Scr.pop_k(bk * 0.45, 0.35) if bk < 1.0 else 1.0
		if B.kind == "rev" and bk >= 1.0: bs = 1.0 + 0.025 * sin((t - at) * 4.4)
		if _press == i: bs = 0.94
		r = Rect2(r.get_center() - r.size * bs * 0.5, r.size * bs)
		if B.primary:
			var top: Color = REV if B.kind == "rev" else Color("#e0483a")
			var dk: Color = REV_DK if B.kind == "rev" else Color("#6a1612")
			_rrect(Rect2(r.position + Vector2(0, 5), r.size), 14, Color(0, 0, 0, 0.5 * ba))
			_rrect(Rect2(r.position + Vector2(0, 3), r.size), 14, Color(dk, ba))
			_rrect(r, 14, Color(dk, ba))
			var inner := r.grow(-2.0)
			_rrect(inner, 12, Color(top, ba))
			_rrect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.48)), 12, Color(1, 1, 1, 0.16 * ba))
			var sw := fmod(t - 2.0 - i * 0.4, 2.8)
			if sw > 0.0 and sw < 0.6 and B.kind == "rev":
				var sx := inner.position.x + inner.size.x * (sw / 0.6)
				draw_polygon(PackedVector2Array([Vector2(sx - 30, inner.position.y + 2), Vector2(sx - 10, inner.position.y + 2), Vector2(sx - 30, inner.end.y - 2), Vector2(sx - 50, inner.end.y - 2)]),
					PackedColorArray([Color(1, 1, 1, 0.22 * ba), Color(1, 1, 1, 0.22 * ba), Color(1, 1, 1, 0.22 * ba), Color(1, 1, 1, 0.22 * ba)]))
			var lx := r.get_center().x
			if B.kind == "rev":
				# oynat ikonu
				var pc := Vector2(r.position.x + 32, r.get_center().y)
				draw_circle(pc, 15.0, Color(1, 1, 1, 0.95 * ba))
				draw_colored_polygon(PackedVector2Array([pc + Vector2(-4, -7), pc + Vector2(7, 0), pc + Vector2(-4, 7)]), Color(REV_DK, ba))
				lx += 18.0
				var lsz := _fit(String(B.label), fb, 16, r.size.x - 80)
				_text_o(String(B.label), Vector2(lx, r.get_center().y + 1), lsz, ba, fb)
				var fs2 := UIK.font(false, 600, 1.0)
				_text(String(B.sub), Vector2(lx, r.get_center().y + 17), _fit(String(B.sub), fs2, 10, r.size.x - 80), Color(1, 1, 1, 0.8 * ba), fs2)
			else:
				var lsz2 := _fit(String(B.label), fb, 19, r.size.x - 30)
				_text_o(String(B.label), Vector2(lx, r.get_center().y + lsz2 * 0.36), lsz2, ba, fb)
		else:
			_rrect(Rect2(r.position + Vector2(0, 3), r.size), 12, Color(0, 0, 0, 0.4 * ba))
			_rrect_b(r, 12, Color("#221c2a", ba), Color(EDGE.lightened(0.2), ba))
			var fk5 := UIK.font(false, 700, 2.0)
			var lsz3 := _fit(String(B.label), fk5, 13, r.size.x - 20)
			_text(String(B.label), Vector2(r.get_center().x, r.get_center().y + lsz3 * 0.36), lsz3, Color(TXT, 0.9 * ba), fk5)

## beyaz, koyu kontürlü düğme yazısı (Clash düğme dili)
func _text_o(txt: String, pos: Vector2, size: int, a: float, f: Font) -> void:
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(pos.x - tw * 0.5, pos.y)
	draw_string_outline(f, p + Vector2(0, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.45 * a))
	draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.1, 0.04, 0.06, 0.8 * a))
	draw_string(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, a))
