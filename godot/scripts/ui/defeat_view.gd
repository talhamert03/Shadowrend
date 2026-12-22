class_name DefeatView
extends VictoryView
## Yenilgi popup'ı (zaferin eşi): çatlayan gri madalyon, taş kurdele, dalga yolunda nereye kadar
## gelindiği (kurukafa yürüyerek düştüğün yere gelir), istatistik, ödül kartları ve düğmeler:
## reklamla diril · yeniden dene · ana menü. Arkada savaş alanı ve yağan kül görünür.

const RED := Color("#cf2436")
const RED_DK := Color("#5a0f14")
const RED_HI := Color("#ff8a6a")
const REV := Color("#f0b23c")
const REV_DK := Color("#7a4a12")

var waveNow := 1
var waveMax := 1
var tip := ""
var _ash: Array = []          # [{p, v, s, a, ph}]

func setup(h, game, payload: Dictionary, height: float) -> void:
	host = h; g = game; s = payload; H = height
	var cid: String = g.meta.selectedChar
	_hero = UITex.get_tex("res://assets/ui/art/portrait/" + cid + ".webp")
	_coin = UITex.get_tex("res://assets/fx/currency/coin.png")
	_gem = UITex.get_tex("res://assets/fx/currency/gem.png")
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
	for i in 46:
		_ash.append({"p": Vector2(randf() * W, randf_range(-H * 0.2, H)), "v": Vector2(randf_range(-8, 8), randf_range(14, 42)),
			"s": randf_range(1.0, 2.6), "a": randf_range(0.25, 0.7), "ph": randf() * TAU, "ember": randf() < 0.3})
	_build_buttons()

func _confetti_on() -> bool: return false

# ── düzen ──
func _card_h() -> float: return 572.0 if s.get("canRevive", false) else (538.0 if tip != "" else 505.0)

func _build_buttons() -> void:
	_btns.clear()
	var retry := func():
		if g.towerRun: g.start_tower()
		else: g.start_run(g.worldId, g.missionId, g.nmRun if g.nmRun else g.sealRun)
	var menu := func(): g.audio.play("click"); g.quit_to_menu()
	var bw := W - CARD_X * 2.0 - 36.0
	var bx := 195.0 - bw * 0.5
	var rev: bool = s.get("canRevive", false)
	var yb := CARD_Y + _card_h() - 18.0 - (54.0 + 9.0 + 42.0) - (65.0 if rev else 0.0)
	if rev:
		_btns.append({"r": Rect2(bx, yb, bw, 56), "label": I18n.t("REKLAM İZLE, YENİDEN DOĞ"), "sub": I18n.t("Kaldığın dalgadan devam et"), "kind": "rev", "primary": true, "cb": func(): g.revive_with_ad()})
		yb += 65.0
	_btns.append({"r": Rect2(bx, yb, bw, 54), "label": I18n.t("YENİDEN DENE"), "kind": "retry", "primary": true, "cb": retry})
	_btns.append({"r": Rect2(bx, yb + 63, bw, 42), "label": I18n.t("ANA MENÜ"), "kind": "menu", "primary": false, "cb": menu})

func _fx_tick(dt: float) -> void:
	# başlık çakılınca sarsıntı
	if _landed == 0 and t >= 0.42:
		_landed = 1
		if not Settings.data.get("rm", false): _shake = 7.0
	for A in _ash:
		A.p += (A.v as Vector2) * dt + Vector2(sin(t * 1.3 + float(A.ph)) * 10.0 * dt, 0)
		if (A.p as Vector2).y > H + 10.0:
			A.p = Vector2(randf() * W, -10.0)
	_shake = maxf(0.0, _shake - dt * 30.0)
	_shakeV = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if _shake > 0.0 else Vector2.ZERO
	_reward_tick(Settings.data.get("rm", false))

func tick(dt: float) -> void:
	t += dt
	_layout_stage()
	if not _tallyFired and t >= 1.5 and gold > 0:
		_tallyFired = true
		g.audio.play("tally")
	if t >= 3.0: done = true
	_fx_tick(dt)
	queue_redraw()

## madalyon camındaki kırık (sabit biçim; çakılma anında yayılır)
const CRACK := [[Vector2(-8, -72), Vector2(-2, -44), Vector2(-16, -22), Vector2(4, 2), Vector2(-6, 30), Vector2(10, 71)],
	[Vector2(4, 2), Vector2(28, -8), Vector2(40, -26), Vector2(66, -29)], [Vector2(-16, -22), Vector2(-38, -14), Vector2(-52, 6), Vector2(-71, 10)],
	[Vector2(-6, 30), Vector2(-26, 42), Vector2(-34, 63)], [Vector2(28, -8), Vector2(36, 16), Vector2(58, 42)]]

func _draw() -> void:
	_layout_stage()
	_bg(Color("#4a5674"), Color("#252836"), Color("#6d7fa8"), 0.0)
	# kül + kor
	var fa := _a(0.0, 0.3)
	for A in _ash:
		var p: Vector2 = A.p
		var aa := float(A.a) * fa
		if A.ember: draw_circle(p, float(A.s) * 0.8, Color(1.0, 0.5, 0.25, aa * (0.6 + 0.4 * sin(t * 6.0 + float(A.ph)))))
		else: draw_circle(p, float(A.s), Color(0.62, 0.64, 0.7, aa * 0.5))
	_plate_eyebrow()
	_medallion("ring_lose", Color(0.50, 0.52, 0.62), Color("#262b3a"))
	var ck := clampf((t - 0.42) / 0.22, 0.0, 1.0)
	if ck > 0.0:
		_xf(_at(MEDAL_C, MEDAL_K))
		for L in CRACK:
			var pts := PackedVector2Array(L).slice(0, maxi(2, int(ceil(L.size() * ck))))
			draw_polyline(pts, Color(0.03, 0.03, 0.06, 0.95), 4.0, true)
			draw_polyline(pts, Color(0.86, 0.9, 1.0, 0.55), 1.2, true)
	_ribbon("rib_lose", I18n.t("YENİLGİ"), 0.24, -0.02)
	# ── dalga çubuğu: ne kadar yaklaştın ──
	var wa := _a(0.7, 0.35)
	if wa > 0.0:
		_xf(_at(Vector2(0, 10.0 * (1.0 - wa))))
		var f := UIK.font(true, 1000)
		_text(I18n.t("DALGA " + str(waveNow) + " / " + str(waveMax)), Vector2(195, 229), 19, Color(1, 1, 1, wa), f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 5)
		var br := Rect2(48, 244, W - 96, 18)
		var k := clampf((float(waveNow) - 0.5) / float(waveMax), 0.0, 1.0) * _ease_out((t - 0.85) / 0.7)
		_bar(br, k, ComicSkin.CRIMSON.lightened(0.08), wa)
		for i in range(1, waveMax):
			var xx := br.position.x + br.size.x * float(i) / float(waveMax)
			draw_line(Vector2(xx, br.position.y + 3), Vector2(xx, br.end.y - 3), Color(0, 0, 0, 0.55 * wa), 2.0)
		# düştüğün yer: kurukafa madalyonu
		var sk := Vector2(br.position.x + br.size.x * k, br.get_center().y)
		ComicSkin.medal(self, sk, 17.0, Color("#5b6478"))
		var bn := Color(0.97, 0.94, 0.9, wa)
		draw_circle(sk + Vector2(0, -1.5), 6.0, bn, true, -1.0, true)
		draw_rect(Rect2(sk + Vector2(-3.4, 2), Vector2(6.8, 5)), bn)
		for sg in [-1.0, 1.0]: draw_circle(sk + Vector2(2.4 * sg, -1.4), 1.8, Color("#20242f", wa), true, -1.0, true)
	_cards_at = 1.0
	_cards_y = 340.0 if note != "" else 334.0
	_stats_strip(276.0, 0.85)
	_reward_cards()
	_mastery(448.0 if note != "" else 443.0, 1.3)
	# ── ipucu ──
	var ta := _a(1.55, 0.35)
	if tip != "" and ta > 0.0 and not s.get("canRevive", false):
		_xf(_at(Vector2(0, 10.0 * (1.0 - ta))))
		var tr := Rect2(CARD_X + 18, 467, W - CARD_X * 2 - 36, 30)
		ComicSkin.nine(self, "inset", tr, 0.95, Color(1, 1, 1, ta))
		var ft := UIK.font(false, 800, 0.2)
		var tx := I18n.t("SIRADAKİ") + ": " + tip
		_text(tx, Vector2(195, 486.5), _fit(tx, ft, 12, tr.size.x - 24), Color(ComicSkin.YEL, ta), ft)
	_xf()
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
			if B.kind == "rev":
				ComicSkin.nine(self, "glow", r.grow(2.0), 1.1, Color(GOLD, (0.3 + 0.25 * sin(t * 4.4)) * ba))
			ComicSkin.button(self, r, Color(ComicSkin.GOLD if B.kind == "rev" else ComicSkin.CRIMSON, ba), 15.0)
			ComicSkin.sweep(self, r, t + i * 0.4, 2.8, 0.24 * ba)
			var lx := r.get_center().x
			if B.kind == "rev":
				# oynat ikonu
				var pc := Vector2(r.position.x + 32, r.get_center().y)
				draw_circle(pc, 15.0, Color(1, 1, 1, 0.95 * ba))
				draw_colored_polygon(PackedVector2Array([pc + Vector2(-4, -7), pc + Vector2(7, 0), pc + Vector2(-4, 7)]), Color(REV_DK, ba))
				lx += 18.0
				var lsz := _fit(String(B.label), fb, 19, r.size.x - 90)
				_text_o(String(B.label), Vector2(lx, r.get_center().y + 1), lsz, ba, fb)
				var fs2 := UIK.font(false, 600, 1.0)
				_text(String(B.sub), Vector2(lx, r.get_center().y + 17), _fit(String(B.sub), fs2, 10, r.size.x - 80), Color(1, 1, 1, 0.8 * ba), fs2)
			else:
				var lsz2 := _fit(String(B.label), fb, 24, r.size.x - 30)
				_text_o(String(B.label), Vector2(lx, r.get_center().y + lsz2 * 0.36), lsz2, ba, fb)
		else:
			ComicSkin.button(self, r, Color(ComicSkin.STEEL, ba), 14.0)
			var fk5 := fb
			var lsz3 := _fit(String(B.label), fk5, 17, r.size.x - 20)
			_text_o(String(B.label), Vector2(r.get_center().x, r.get_center().y + lsz3 * 0.33 - 1.0), lsz3, ba, fk5)
	_draw_coins()
	_xf0()

## beyaz, koyu kontürlü düğme yazısı (Clash düğme dili)
func _text_o(txt: String, pos: Vector2, size: int, a: float, f: Font) -> void:
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(pos.x - tw * 0.5, pos.y)
	draw_string_outline(f, p + Vector2(0, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.45 * a))
	draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.1, 0.04, 0.06, 0.8 * a))
	draw_string(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, a))
