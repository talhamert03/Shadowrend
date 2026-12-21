class_name VictoryView
extends Node2D
## Zafer ekranı (sade/premium): üstte kahramanın boyalı portresi karanlığa erir, altın ZAFER başlığı,
## üç yıldız, tek satır istatistik, tek ödül paneli (altın · gem · sandık + ustalık çubuğu) ve
## altta iki kademeli düğme. Hepsi tek çizimde; tören sırayla akar, dokununca anında oturur.

const W := 390.0
const GOLD := Color("#f2c66d")
const GOLD_HI := Color("#fff1c9")
const GOLD_DK := Color("#8a6326")
const INK := Color("#07060b")
const PANEL := Color("#14111b")
const EDGE := Color("#2c2535")
const MUTED := Color("#8d8597")
const TXT := Color("#f1ebe3")
const CHEST_TIER := {"ahsap": 1, "yaygin": 2, "kemik": 3, "kan": 4, "kadim": 5, "mistik": 6, "ejderha": 7}
const CHEST_NAME := {"ahsap": "TAHTA SANDIK", "yaygin": "GÜMÜŞ SANDIK", "kemik": "ALTIN SANDIK", "kan": "BÜYÜLÜ SANDIK", "kadim": "BUZUL SANDIK", "mistik": "MİSTİK SANDIK", "ejderha": "EJDERHA SANDIĞI"}

var host                      # ScrMissionEnd
var g
var s := {}
var H := 844.0
var t := 0.0
var done := false
var _hero: Texture2D
var _coin: Texture2D
var _star: Texture2D
var _chest: Texture2D
var _btns: Array = []         # [{r: Rect2, label, primary, cb, at}]
var _press := -1
var _starsAt: Array = []
var _starSnd := 0
var _tallyFired := false
# veri
var eyebrow := ""
var mask := 0
var newMask := 0
var starLabels: Array = []
var gold := 0
var gem := 0
var chestKey := ""
var chestFull := false
var masName := ""
var masLv := 1
var masA := 0.0
var masB := 0.0
var masGain := 0
var masUp := ""
var note := ""
var stats: Array = []
# Clash tarzı efektler
var _confetti: Array = []     # [{p, v, r, w, c, sp}]
var _sparks: Array = []       # [{p, v, life, c}]
var _landed := 0              # çakılan yıldız sayısı (kıvılcım + sarsıntı bir kez)
var _shake := 0.0
var _confettiFired := false

func setup(h, game, payload: Dictionary, height: float) -> void:
	host = h; g = game; s = payload; H = height
	var cid: String = g.meta.selectedChar
	_hero = UITex.get_tex("res://assets/ui/art/portrait/" + cid + ".webp")
	_coin = UITex.get_tex("res://assets/ui/art/icon/coin.png")
	_star = UITex.get_tex("res://assets/ui/art/icon/star.png")
	var fc := bool(s.get("firstClear", false))
	eyebrow = I18n.t("DÜNYA " + str(g.worldId) + " · GÖREV " + str(g.missionId)) + "  ·  " + I18n.t("BOSS DÜŞTÜ" if s.get("bossDrop", false) else ("İLK GEÇİŞ" if fc else "TEKRAR"))
	var Ld = s.get("ledger")
	if Ld is Dictionary:
		mask = int(Ld.get("mask", 0)); newMask = int(Ld.get("newMask", 0))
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
	for r in Ledger.STAR_RULES: starLabels.append(I18n.t(str(r.label)))
	var TW = s.get("tower"); var NM = s.get("nm"); var SE = s.get("seal")
	if TW is Dictionary:
		note = I18n.t("KAT " + str(TW.k) + " GEÇİLDİ"); gem += int(TW.get("gem", 0))
	elif NM is Dictionary:
		note = I18n.t("KABUS D" + str(NM.w) + "-" + str(NM.m) + (" · İLK ZAFER" if NM.get("first", false) else " · GEÇİLDİ")); gem += int(NM.get("gem", 0))
	elif SE is Dictionary:
		note = I18n.t("MÜHÜR " + str(SE.score) + (" · EN İYİ" if SE.get("isBest", false) else ""))
	gold = int(s.get("rubies", 0))
	var ch = s.get("chest")
	if ch != null and str(ch) != "":
		chestKey = str(ch)
		_chest = ChestIcon.tex_of(int(CHEST_TIER.get(chestKey, 1)), 120.0)
	chestFull = bool(s.get("chestFull", false))
	var lost = s.get("chestLost")
	if chestFull and lost != null and str(lost) != "":
		chestKey = str(lost)          # dolu yuvada da hangi sandığın çıktığı gösterilir
		_chest = ChestIcon.tex_of(int(CHEST_TIER.get(chestKey, 1)), 120.0)
	if chestFull and _chest == null: _chest = ChestIcon.tex_of(1, 120.0)
	stats = [[I18n.t("SÜRE"), ScrMissionEnd.fmt_time(float(s.get("time", 0)))], [I18n.t("KIYIM"), str(int(s.get("kills", 0)))],
		[I18n.t("SEVİYE"), str(int(s.get("level", 1)))]]
	_build_buttons()

# ── düzen (H'ye göre; kısa ekranda portre küçülür) ──
func _heroH() -> float: return clampf(H * 0.40, 300.0, 420.0)
func _y(k: String) -> float:
	var hh := _heroH()
	match k:
		"eyebrow": return hh - 64.0
		"title": return hh - 14.0
		"stars": return hh + 54.0
		"stats": return hh + 132.0
		"panel": return hh + 184.0
	return 0.0

func _build_buttons() -> void:
	var nm: Dictionary = D.nextMission(g.progress)
	var tower = s.get("tower"); var nmr = s.get("nm")
	var showNext: bool = tower != null or nmr != null or not (int(nm.w) == g.worldId and int(nm.m) == g.missionId)
	var nextLbl := ""
	if showNext:
		nextLbl = ("KAT " + str(tower.next) + " →") if tower != null else ("SONRAKİ KABUS" if nmr != null else (("DÜNYA " + str(nm.w) + "'E GEÇ") if int(nm.w) != g.worldId else "SONRAKİ GÖREV"))
	var nxt := func():
		if g.towerRun: g.start_tower(); return
		if g.nmRun: g.start_nightmare(); return
		var n2: Dictionary = D.nextMission(g.progress)
		g.start_run(int(n2.w), int(n2.m))
	var menu := func(): g.audio.play("click"); g.quit_to_menu()
	var bw := W - 48.0
	var yb := H - 46.0 - 52.0 - 62.0
	# büyük düğme ana menüye döner; altında (varsa) sıradaki bölüme geçiş
	_btns.append({"r": Rect2(24, yb, bw, 58), "label": I18n.t("ANA MENÜ"), "primary": true, "cb": menu})
	if showNext:
		_btns.append({"r": Rect2(24, yb + 70, bw, 46), "label": I18n.t(nextLbl) + ("" if nextLbl.ends_with("→") else "  →"), "primary": false, "cb": nxt})

func finish() -> void:
	if done: return
	done = true
	t = maxf(t, 3.0)

func tick(dt: float) -> void:
	t += dt
	# yıldız sesleri sırayla
	for i in 3:
		if _starSnd == i and t >= _star_at(i) + 0.2:
			_starSnd += 1
			if (mask >> i) & 1: g.audio.play("star")
	if not _tallyFired and t >= 1.75 and gold > 0:
		_tallyFired = true
		g.audio.play("tally")
	if t >= 3.0: done = true
	_fx_tick(dt)
	queue_redraw()

func _fx_tick(dt: float) -> void:
	var rm: bool = Settings.data.get("rm", false)
	if not _confettiFired and t >= 0.22 and not rm and _confetti_on():
		_confettiFired = true
		var cols := [Color("#ffd23a"), Color("#ff6a3a"), Color("#fff3d6"), Color("#ffb020"), Color("#7ad8ff"), Color("#ff5fa2")]
		for i in 70:
			var an := randf_range(-PI * 0.92, -PI * 0.08)
			var sp := randf_range(260.0, 620.0)
			_confetti.append({"p": Vector2(W * 0.5 + randf_range(-40, 40), _y("title") - 20.0), "v": Vector2(cos(an), sin(an)) * sp,
				"r": randf() * TAU, "w": randf_range(-9.0, 9.0), "c": cols[i % cols.size()], "sz": Vector2(randf_range(5, 9), randf_range(3, 5)), "ph": randf() * TAU})
	# yıldız çakılması: kıvılcım + ekran sarsıntısı
	while _landed < 3 and t >= _star_at(_landed) + 0.21:
		var i := _landed
		_landed += 1
		if (mask >> i) & 1 == 0 or rm: continue
		var c := Vector2(W * 0.5 + (i - 1) * 104.0, _y("stars") - (8.0 if i == 1 else 0.0))
		_shake = maxf(_shake, 5.0 if i == 1 else 3.5)
		for k in 14:
			var a := randf() * TAU
			var v := randf_range(90.0, 260.0)
			_sparks.append({"p": c, "v": Vector2(cos(a), sin(a)) * v, "life": randf_range(0.35, 0.6), "l0": 0.6, "c": GOLD_HI if k % 2 else GOLD})
	for C in _confetti:
		C.v = Vector2(C.v.x * (1.0 - 1.6 * dt), C.v.y * (1.0 - 1.1 * dt) + 520.0 * dt)
		C.p += C.v * dt + Vector2(sin(t * 5.0 + float(C.ph)) * 22.0 * dt, 0)
		C.r = float(C.r) + float(C.w) * dt
	_confetti = _confetti.filter(func(C): return C.p.y < H + 30.0)
	for P in _sparks:
		P.v *= (1.0 - 4.0 * dt)
		P.p += P.v * dt
		P.life = float(P.life) - dt
	_sparks = _sparks.filter(func(P): return float(P.life) > 0.0)
	_shake = maxf(0.0, _shake - dt * 28.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if _shake > 0.0 else Vector2.ZERO

func _confetti_on() -> bool: return true

## Clash tarzı yıldız çakılması: büyükten hızla iner, hafif ezilip oturur
static func _slam(u: float) -> float:
	if u <= 0.0: return 2.2
	if u < 0.5:
		var k := u / 0.5
		return lerpf(2.2, 0.86, k * k)
	var v := (u - 0.5) / 0.5
	return 1.0 - 0.14 * exp(-v * 5.0) * cos(v * 9.0)

func _draw_rays(c: Vector2, r: float, a: float, col: Color, n := 14) -> void:
	if a <= 0.0: return
	var rot := t * 0.35
	for i in n:
		var a0 := rot + i * TAU / n
		var a1 := a0 + TAU / n * 0.45
		draw_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r]),
			PackedColorArray([Color(col, a), Color(col, 0.0), Color(col, 0.0)]))

func _draw_particles() -> void:
	for C in _confetti:
		var sz: Vector2 = C.sz
		var sq := absf(cos(t * 7.0 + float(C.ph)))      # döne döne düşen kağıt (genişlik salınır)
		var hx := Vector2(cos(C.r), sin(C.r)) * sz.x * 0.5 * maxf(0.15, sq)
		var hy := Vector2(-sin(C.r), cos(C.r)) * sz.y * 0.5
		var p: Vector2 = C.p
		draw_colored_polygon(PackedVector2Array([p - hx - hy, p + hx - hy, p + hx + hy, p - hx + hy]), Color(C.c, clampf((H - p.y) / 200.0, 0.0, 1.0)))
	for P in _sparks:
		var k := clampf(float(P.life) / float(P.l0), 0.0, 1.0)
		var p2: Vector2 = P.p
		var dirv: Vector2 = P.v * 0.035
		draw_line(p2 - dirv, p2, Color(P.c, k), 2.5 * k + 0.5, true)

func _star_at(i: int) -> float: return 0.55 + i * 0.2

static func _ease_back(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	var c1 := 1.9
	return 1.0 + (c1 + 1.0) * pow(u - 1.0, 3.0) + c1 * pow(u - 1.0, 2.0)

static func _ease_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0)

func _a(at: float, dur := 0.35) -> float: return _ease_out((t - at) / dur)

# ── çizim yardımcıları ──
func _text(txt: String, pos: Vector2, size: int, col: Color, f: Font, align := HORIZONTAL_ALIGNMENT_CENTER, w := -1.0) -> void:
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER: x -= tw * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: x -= tw
	draw_string(f, Vector2(x, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, w, size, col)

func _fit(txt: String, f: Font, size: int, maxw: float) -> int:
	var sz := size
	while sz > 8 and f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > maxw: sz -= 1
	return sz

func _rrect(r: Rect2, rad: float, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(rad))
	sb.anti_aliasing = true
	draw_style_box(sb, r)

func _rrect_b(r: Rect2, rad: float, col: Color, bcol: Color, bw := 1) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = bcol
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(int(rad))
	sb.anti_aliasing = true
	draw_style_box(sb, r)

func _vgrad(r: Rect2, c0: Color, c1: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([c0, c0, c1, c1]))

func _draw() -> void:
	var full := UIK.screen_rect(self)
	var fa := _a(0.0, 0.3)
	draw_rect(full, Color(INK, 0.93 * fa))
	var hh := _heroH()
	# ── kahraman portresi (üst), aşağı ve yanlara doğru karanlığa erir ──
	if _hero:
		var ha := _a(0.05, 0.6)
		var ts := _hero.get_size()
		var zoom := 1.06 - 0.06 * _ease_out(t / 2.5)
		var dw := W * zoom
		var dh := dw * ts.y / ts.x
		var dst := Rect2((W - dw) * 0.5, hh - dh * 0.74, dw, dh)
		var src_h := ts.y
		draw_texture_rect_region(_hero, dst, Rect2(Vector2.ZERO, Vector2(ts.x, src_h)), Color(1, 1, 1, 0.9 * ha))
		# alt erime + yan vinyet + sıcak tonlama
		_vgrad(Rect2(full.position.x, hh - 190, full.size.x, 190), Color(INK, 0.0), Color(INK, 1.0 * fa))
		draw_rect(Rect2(full.position.x, hh, full.size.x, full.end.y - hh), Color(INK, fa))
		_vgrad(Rect2(full.position.x, full.position.y, full.size.x, 120), Color(INK, 0.7 * fa), Color(INK, 0.0))
		for side in [0, 1]:
			var x0 := full.position.x if side == 0 else W - 70.0
			var x1 := x0 + 70.0 if side == 0 else full.end.x
			var c0 := Color(INK, 0.85 * fa) if side == 0 else Color(INK, 0.0)
			var c1 := Color(INK, 0.0) if side == 0 else Color(INK, 0.85 * fa)
			draw_polygon(PackedVector2Array([Vector2(x0, full.position.y), Vector2(x1, full.position.y), Vector2(x1, hh), Vector2(x0, hh)]),
				PackedColorArray([c0, c1, c1, c0]))
	# ── başlık arkası altın ışıltı ──
	var ty := _y("title")
	var ga := _a(0.15, 0.5)
	_draw_rays(Vector2(W * 0.5, ty - 18), 330.0, 0.09 * ga, GOLD)
	for k in 6:
		draw_circle(Vector2(W * 0.5, ty - 18), 150.0 - k * 22.0, Color(GOLD.r, GOLD.g * 0.8, GOLD.b * 0.5, 0.035 * ga))
	# ince altın çizgi + elmas (başlık altı)
	# ── üst satır ──
	var fl := UIK.font(false, 700, 2.4)
	var ea := _a(0.1, 0.4)
	_text(eyebrow, Vector2(W * 0.5, _y("eyebrow")), _fit(eyebrow, fl, 12, W - 60), Color(GOLD, 0.9 * ea), fl)
	# ── ZAFER ──
	var ft := UIK.font(true, 900, 6.0)
	var title := I18n.t("ZAFER")
	var pa := clampf((t - 0.15) / 0.45, 0.0, 1.0)
	if pa > 0.0:
		var sc := lerpf(1.6, 1.0, _ease_back(pa))
		var fs := _fit(title, ft, 56, W - 70)
		var tw := ft.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_set_transform(Vector2(W * 0.5, ty), 0.0, Vector2(sc, sc))
		var o := Vector2(-tw * 0.5, 0)
		var al := pa
		draw_string_outline(ft, o + Vector2(0, 4), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(0, 0, 0, 0.55 * al))
		draw_string_outline(ft, o, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(GOLD_DK, al))
		draw_string(ft, o, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(GOLD, al))
		# üst yarıya açık parıltı (metal his)
		draw_string(ft, o + Vector2(0, -1.5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(GOLD_HI, 0.35 * al))
		# geçen ışık süpürmesi
		var sw := fmod(t - 0.6, 3.2)
		if sw > 0.0 and sw < 0.7:
			var sx := lerpf(-tw * 0.7, tw * 0.7, sw / 0.7)
			draw_string(ft, o, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.18 * (1.0 - absf(sx) / (tw * 0.7))))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# süs çizgisi
	var la := _a(0.4, 0.5)
	var lw := 120.0 * la
	var ly := ty + 18.0
	draw_line(Vector2(W * 0.5 - 14 - lw, ly), Vector2(W * 0.5 - 14, ly), Color(GOLD, 0.55 * la), 1.0, true)
	draw_line(Vector2(W * 0.5 + 14, ly), Vector2(W * 0.5 + 14 + lw, ly), Color(GOLD, 0.55 * la), 1.0, true)
	var dm := 4.5
	draw_colored_polygon(PackedVector2Array([Vector2(W * 0.5, ly - dm), Vector2(W * 0.5 + dm, ly), Vector2(W * 0.5, ly + dm), Vector2(W * 0.5 - dm, ly)]), Color(GOLD, la))
	# ── yıldızlar ──
	var sy := _y("stars")
	var fsl := UIK.font(false, 600, 1.2)
	for i in 3:
		var on := (mask >> i) & 1 == 1
		var nw := (newMask >> i) & 1 == 1
		var cx := W * 0.5 + (i - 1) * 104.0
		var big := 1.0 if i != 1 else 1.22
		var cy := sy - (8.0 if i == 1 else 0.0)
		var u := (t - _star_at(i)) / 0.42
		if u <= 0.0: continue
		var k := (_slam(u) * minf(1.0, u * 4.0)) if on else _ease_out(u)
		var sz := 46.0 * big * k
		if on:
			var glow := 0.5 + 0.5 * sin(t * 2.2 + i)
			for r in 3: draw_circle(Vector2(cx, cy + 2), sz * (0.42 + r * 0.12), Color(GOLD.r, GOLD.g * 0.8, 0.25, (0.045 + 0.02 * glow) * minf(1.0, u)))
			if nw and u < 1.6:
				var rk := clampf((u - 0.4) / 1.2, 0.0, 1.0)
				draw_arc(Vector2(cx, cy), sz * (0.6 + rk * 0.9), 0, TAU, 48, Color(GOLD_HI, 0.7 * (1.0 - rk)), 2.0, true)
			if _star:
				draw_texture_rect(_star, Rect2(cx - sz * 0.5, cy - sz * 0.5 + 2, sz, sz), false, Color(GOLD_DK, 0.9))
				draw_texture_rect(_star, Rect2(cx - sz * 0.5, cy - sz * 0.5, sz, sz), false, GOLD)
				draw_texture_rect(_star, Rect2(cx - sz * 0.36, cy - sz * 0.42, sz * 0.72, sz * 0.72), false, Color(GOLD_HI, 0.35))
		else:
			if _star: draw_texture_rect(_star, Rect2(cx - sz * 0.5, cy - sz * 0.5, sz, sz), false, Color(0.16, 0.14, 0.2, 0.95))
		var lab: String = starLabels[i] if i < starLabels.size() else ""
		var lsz := _fit(lab, fsl, 10, 98.0)
		_text(lab, Vector2(cx, sy + 44.0), lsz, Color(TXT, 0.85 * minf(1.0, u)) if on else Color(MUTED, 0.6 * minf(1.0, u)), fsl)
	# ── istatistik satırı ──
	var st_y := _y("stats")
	var sa := _a(1.0, 0.4)
	var fv := UIK.font(false, 700, 0.5)
	var fk := UIK.font(false, 600, 2.0)
	for i in stats.size():
		var cx := W * 0.5 + (i - 1) * 118.0
		_text(str(stats[i][1]), Vector2(cx, st_y + 6 - 6 * (1.0 - sa)), 24, Color(TXT, sa), fv)
		_text(str(stats[i][0]), Vector2(cx, st_y + 24), 10, Color(MUTED, sa), fk)
		if i > 0: draw_line(Vector2(cx - 59, st_y - 14), Vector2(cx - 59, st_y + 22), Color(EDGE, sa), 1.0)
	if note != "":
		_text(note, Vector2(W * 0.5, st_y + 46), 11, Color(GOLD, 0.85 * sa), fk)
	# ── ödül paneli ──
	var py := _y("panel") + (12.0 if note != "" else 0.0)
	var pa2 := _a(1.2, 0.45)
	if pa2 > 0.0:
		var yoff := 14.0 * (1.0 - pa2)
		var pr := Rect2(24, py + yoff, W - 48, 150)
		_rrect_b(pr, 16, Color(PANEL, 0.96 * pa2), Color(EDGE, pa2))
		# panel üst ince altın şerit
		draw_line(Vector2(pr.position.x + 40, pr.position.y + 0.5), Vector2(pr.end.x - 40, pr.position.y + 0.5), Color(GOLD, 0.35 * pa2), 1.0)
		_text(I18n.t("ÖDÜLLER"), Vector2(W * 0.5, pr.position.y + 22), 10, Color(MUTED, pa2), fk)
		# ödül hücreleri
		var cells := []
		var tk := clampf((t - 1.4) / 0.6, 0.0, 1.0)
		cells.append(["coin", "+" + str(int(round(gold * _ease_out(tk)))), I18n.t("ALTIN")])
		if gem > 0: cells.append(["gem", "+" + str(gem), "GEM"])
		if chestKey != "": cells.append(["full" if chestFull else "chest", I18n.t(str(CHEST_NAME.get(chestKey, "SANDIK"))), I18n.t("YUVALAR DOLU") if chestFull else I18n.t("SANDIK")])
		elif chestFull: cells.append(["full", I18n.t("DOLU"), I18n.t("YUVALAR DOLU")])
		var cw := (pr.size.x - 24) / float(cells.size())
		for i in cells.size():
			var c: Array = cells[i]
			var cx := pr.position.x + 12 + cw * (i + 0.5)
			var iy := pr.position.y + 54
			var ca := clampf((t - 1.3 - i * 0.12) / 0.3, 0.0, 1.0) * pa2
			var isz := 34.0 * (0.8 + 0.2 * _ease_back((t - 1.3 - i * 0.12) / 0.4))
			var is_chest: bool = c[0] == "chest" or c[0] == "full"
			match c[0]:
				"coin": if _coin: draw_texture_rect(_coin, Rect2(cx - 46, iy - isz * 0.5, isz, isz), false, Color(GOLD, ca))
				"gem": _gem_icon(Vector2(cx - 29, iy), isz * 0.5, ca)
			if is_chest and _chest:
				# sandık ön planda: arkasında dönen ışınlar, büyük ikon, inişte zıplama
				var cc := Vector2(cx - cw * 0.5 + 34, iy - 4)
				_draw_rays(cc, 46.0, 0.22 * ca, GOLD if c[0] == "chest" else Color("#ff6a5a"), 10)
				draw_circle(cc, 26.0, Color(GOLD.r, GOLD.g * 0.7, 0.2, 0.10 * ca))
				var bob := sin(t * 2.6) * 1.5
				var csz := isz * 1.75
				draw_texture_rect(_chest, Rect2(cc.x - csz * 0.5, cc.y - csz * 0.56 + bob, csz, csz), false, Color(1, 1, 1, ca))
			var tx0 := cx - 8 if not is_chest else cx - cw * 0.5 + 68
			var vf := _fit(String(c[1]), fv, 19 if not is_chest else 14, cw - 52 if not is_chest else cw - 74)
			_text(String(c[1]), Vector2(tx0, iy + (7 if not is_chest else 2)), vf, Color(GOLD_HI if is_chest else TXT, ca), fv, HORIZONTAL_ALIGNMENT_LEFT)
			if c[0] == "full":
				# kırmızı "YUVALAR DOLU" hapı
				var pl := String(c[2])
				var psz := _fit(pl, fk, 9, cw - 50)
				var pw := fk.get_string_size(pl, HORIZONTAL_ALIGNMENT_LEFT, -1, psz).x + 14
				var prr := Rect2(tx0, iy + 8, pw, 15)
				_rrect(prr, 7, Color("#b3262b", ca))
				_text(pl, Vector2(tx0 + 7, iy + 19), psz, Color(1, 1, 1, ca), fk, HORIZONTAL_ALIGNMENT_LEFT)
			else:
				_text(String(c[2]), Vector2(tx0, iy + (21 if not is_chest else 18)), _fit(String(c[2]), fk, 9, cw - 46), Color(MUTED, ca), fk, HORIZONTAL_ALIGNMENT_LEFT)
			if i > 0: draw_line(Vector2(pr.position.x + 12 + cw * i, iy - 16), Vector2(pr.position.x + 12 + cw * i, iy + 20), Color(EDGE, ca), 1.0)
		# ustalık
		var my := pr.position.y + 104
		var mx0 := pr.position.x + 18
		var mx1 := pr.end.x - 18
		var mlab := masName + " · " + I18n.t("USTALIK") + " " + str(masLv)
		var right := masUp if masUp != "" else "+" + str(masGain)
		# iki yazı aynı satırda çakışmasın: sağdaki önce ölçülür, sol kalan genişliğe sığdırılır
		var rsz := _fit(right, fk, 11, (mx1 - mx0) * 0.55)
		var rw := fk.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, rsz).x
		var lsz := _fit(mlab, fk, 11, (mx1 - mx0) - rw - 12.0)
		_text(mlab, Vector2(mx0, my), lsz, Color(TXT, 0.9 * pa2), fk, HORIZONTAL_ALIGNMENT_LEFT)
		_text(right, Vector2(mx1, my), rsz, Color(GOLD, pa2), fk, HORIZONTAL_ALIGNMENT_RIGHT)
		var br := Rect2(mx0, my + 10, mx1 - mx0, 7)
		_rrect(br, 4, Color("#231e2b", pa2))
		var bf := lerpf(masA, masB, _ease_out((t - 1.7) / 0.7))
		if bf > 0.005:
			var fr := Rect2(br.position, Vector2(maxf(7.0, br.size.x * clampf(bf, 0, 1)), br.size.y))
			_rrect(fr, 4, Color(GOLD, pa2))
			_rrect(Rect2(fr.position, Vector2(fr.size.x, 3)), 2, Color(GOLD_HI, 0.45 * pa2))
	# ── düğmeler ──
	var fb := UIK.font(true, 800, 2.0)
	for i in _btns.size():
		var B: Dictionary = _btns[i]
		var ba := _a(1.45 + i * 0.08, 0.4)
		if ba <= 0.0: continue
		var r: Rect2 = B.r
		r.position.y += 12.0 * (1.0 - ba)
		if _press == i: r = r.grow(-2.0)
		if B.primary:
			# Clash tarzı: ana düğme yayla zıplayarak gelir, sonra hafifçe "nefes alır"
			var bk := (t - 1.45) / 0.42
			var bs := Scr.pop_k(bk * 0.45, 0.3) if bk < 1.0 else 1.0 + 0.022 * sin((t - 1.87) * 4.2)
			if _press == i: bs = 0.95
			r = Rect2(r.get_center() - r.size * bs * 0.5, r.size * bs)
			_rrect(Rect2(r.position + Vector2(0, 4), r.size), 14, Color(0, 0, 0, 0.45 * ba))
			_rrect(r, 14, Color(GOLD_DK, ba))
			var inner := r.grow(-1.5)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#e2ad4e", ba)
			sb.set_corner_radius_all(13)
			sb.anti_aliasing = true
			draw_style_box(sb, inner)
			_rrect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.5)), 13, Color(1, 0.93, 0.72, 0.28 * ba))
			# ışık süpürmesi
			var sw := fmod(t - 2.0, 2.6)
			if sw > 0.0 and sw < 0.6:
				var sx := inner.position.x + inner.size.x * (sw / 0.6)
				draw_polygon(PackedVector2Array([Vector2(sx - 30, inner.position.y + 2), Vector2(sx - 10, inner.position.y + 2), Vector2(sx - 30, inner.end.y - 2), Vector2(sx - 50, inner.end.y - 2)]),
					PackedColorArray([Color(1, 1, 1, 0.22 * ba), Color(1, 1, 1, 0.22 * ba), Color(1, 1, 1, 0.22 * ba), Color(1, 1, 1, 0.22 * ba)]))
			var lsz := _fit(String(B.label), fb, 18, r.size.x - 30)
			_text(String(B.label), Vector2(r.get_center().x, r.get_center().y + lsz * 0.36), lsz, Color("#2a1806", ba), fb)
		else:
			_rrect_b(r, 12, Color(1, 1, 1, 0.03 * ba), Color(EDGE.lightened(0.15), ba))
			var lsz2 := _fit(String(B.label), fk, 13, r.size.x - 20)
			_text(String(B.label), Vector2(r.get_center().x, r.get_center().y + lsz2 * 0.36), lsz2, Color(TXT, 0.85 * ba), fk)
	_draw_particles()

func _gem_icon(c: Vector2, r: float, a: float) -> void:
	var top := PackedVector2Array([c + Vector2(-r, -r * 0.25), c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.5, -r * 0.8), c + Vector2(r, -r * 0.25), c + Vector2(0, r)])
	draw_colored_polygon(top, Color("#9b6bff", a))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.25), c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.5, -r * 0.8), c + Vector2(r, -r * 0.25)]), Color("#d2bcff", a))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.25), c + Vector2(r * 0.3, -r * 0.25), c + Vector2(0, r)]), Color("#b796ff", a))
	draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[4], top[0]]), Color("#3b2370", a), 1.5, true)

# ── dokunma ──
func handle(ev: InputEvent) -> bool:
	var pressed := false
	var released := false
	var pos := Vector2.ZERO
	if ev is InputEventScreenTouch:
		pressed = ev.pressed; released = not ev.pressed; pos = ev.position
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pressed = ev.pressed; released = not ev.pressed; pos = ev.position
	else:
		return false
	var lp: Vector2 = (get_global_transform_with_canvas().affine_inverse() * pos)
	if pressed:
		if not done:
			finish()
			return true
		_press = -1
		for i in _btns.size():
			if (_btns[i].r as Rect2).grow(6).has_point(lp): _press = i
		return true
	if released and _press >= 0:
		var i := _press
		_press = -1
		if (_btns[i].r as Rect2).grow(10).has_point(lp):
			g.audio.play("click")
			(_btns[i].cb as Callable).call()
		return true
	return true
