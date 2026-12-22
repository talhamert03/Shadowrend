class_name VictoryView
extends Node2D
## Zafer popup'ı: savaş alanı arkada karartılmış görünür; ortanın biraz üstünde büyük kart yaylanarak
## iner. Kartın tepesinden taşan kahraman madalyonu + kurdele, üç yıldız, istatistik, ödül kartları
## (altın ve gemler havada uçuşup kartına girer), en son sandık gökten düşüp sekerek yuvasına oturur.
## Hepsi tek çizimde; tören sırayla akar, dokununca anında oturur.

const W := 390.0
const GOLD := Color("#f2c66d")
const GOLD_HI := Color("#fff1c9")
const GOLD_DK := Color("#8a6326")
const INK := Color("#07060b")
const PANEL := Color("#1c1a25")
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
var _gem: Texture2D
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
	_coin = UITex.get_tex("res://assets/fx/currency/coin.png")
	_gem = UITex.get_tex("res://assets/fx/currency/gem.png")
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

# ── düzen: kart sahne biriminde (390 genişlik); ekrana bütün olarak sığdırılır ──
const CARD_X := 17.0
const CARD_Y := 92.0
const CHEST_AT := 2.15            # sandığın düşmeye başladığı an
const CHEST_FALL := 0.42
var _m := Transform2D.IDENTITY
var _shakeV := Vector2.ZERO
var _coins: Array = []            # uçan altın/gem: {a, b, c, t0, d, tex, sz}
var _coinsMade := false
var _thud := false
func _card_h() -> float: return 550.0
func _card() -> Rect2: return Rect2(CARD_X, CARD_Y, W - CARD_X * 2.0, _card_h())
func _layout_stage() -> void:
	if not is_inside_tree(): return
	var sf := UIK.safe(get_viewport())
	var top := CARD_Y - 74.0                       # madalyonun tepesi
	var tot := CARD_Y + _card_h() - top
	var room := H - float(sf[0]) - float(sf[2]) - 24.0
	var k := clampf(room / tot, 0.6, 1.0)
	# ortanın biraz üstü
	var y0 := float(sf[0]) + 12.0 + maxf(0.0, room - tot * k) * 0.42
	var u := t / 0.42
	var pop := 0.62 + 0.38 * _ease_back(u) if u < 1.0 else 1.0
	var kk := k * pop
	var ctr := Vector2(W * 0.5, y0 + tot * k * 0.5)       # ekrandaki kart merkezi
	var sc := Vector2(W * 0.5, top + tot * 0.5)           # sahnedeki kart merkezi
	_m = Transform2D(0, Vector2(kk, kk), 0, ctr - sc * kk + _shakeV + Vector2(0, -60.0 * (1.0 - _ease_out(u))))
func _xf(T := Transform2D.IDENTITY) -> void:
	ComicSkin.xf = _m * T
	draw_set_transform_matrix(ComicSkin.xf)
func _xf0() -> void:
	ComicSkin.xf = Transform2D.IDENTITY
	draw_set_transform_matrix(Transform2D.IDENTITY)
static func _at(c: Vector2, k := 1.0, rot := 0.0) -> Transform2D:
	return Transform2D(rot, Vector2(k, k), 0, c)
const MEDAL_C := Vector2(195, 78)
const MEDAL_K := 0.74
func _star_c(i: int) -> Vector2: return Vector2(195 + (i - 1) * 100.0, 236.0 if i == 1 else 246.0)

func _part(id: String, c: Vector2, col := Color.WHITE) -> void: ComicSkin.part(self, id, c, col)

func _build_buttons() -> void:
	var nm: Dictionary = D.nextMission(g.progress)
	var tower = s.get("tower"); var nmr = s.get("nm")
	var showNext: bool = tower != null or nmr != null or not (int(nm.w) == g.worldId and int(nm.m) == g.missionId)
	var nextLbl := ""
	if showNext:
		nextLbl = ("KAT " + str(tower.next) + " →") if tower != null else ("SONRAKİ KABUS" if nmr != null else (("DÜNYA " + str(nm.w)) if int(nm.w) != g.worldId else "SONRAKİ GÖREV"))
	var nxt := func():
		if g.towerRun: g.start_tower(); return
		if g.nmRun: g.start_nightmare(); return
		var n2: Dictionary = D.nextMission(g.progress)
		g.start_run(int(n2.w), int(n2.m))
	var menu := func(): g.audio.play("click"); g.quit_to_menu()
	var bw := W - CARD_X * 2.0 - 36.0
	var yb := CARD_Y + _card_h() - (124.0 if showNext else 76.0) - 6.0
	# büyük düğme ana menüye döner; altında (varsa) sıradaki bölüme geçiş
	_btns.append({"r": Rect2(195 - bw * 0.5, yb, bw, 56), "label": I18n.t("ANA MENÜ"), "primary": true, "cb": menu})
	if showNext:
		_btns.append({"r": Rect2(195 - bw * 0.5, yb + 66, bw, 44), "label": I18n.t(nextLbl) + ("" if nextLbl.ends_with("→") else "  →"), "primary": false, "cb": nxt})

func finish() -> void:
	if done: return
	done = true
	t = maxf(t, CHEST_AT + CHEST_FALL if chestKey != "" or chestFull else 2.6)

func tick(dt: float) -> void:
	t += dt
	_layout_stage()
	# yıldız sesleri sırayla
	for i in 3:
		if _starSnd == i and t >= _star_at(i) + 0.2:
			_starSnd += 1
			if (mask >> i) & 1: g.audio.play("star")
	if not _tallyFired and t >= 1.75 and gold > 0:
		_tallyFired = true
		g.audio.play("tally")
	if t >= 3.4: done = true
	_fx_tick(dt)
	queue_redraw()

func _fx_tick(dt: float) -> void:
	var rm: bool = Settings.data.get("rm", false)
	if not _confettiFired and t >= 0.22 and not rm and _confetti_on():
		_confettiFired = true
		var cols := [Color("#f6cf74"), Color("#ff6a3a"), Color("#fbf1dc"), Color("#f0b23c"), Color("#7ad8ff"), Color("#ff5fa2")]
		for i in 70:
			var an := randf_range(-PI * 0.92, -PI * 0.08)
			var sp := randf_range(260.0, 620.0)
			_confetti.append({"p": _m * Vector2(195 + randf_range(-60, 60), 150.0), "v": Vector2(cos(an), sin(an)) * sp,
				"r": randf() * TAU, "w": randf_range(-9.0, 9.0), "c": cols[i % cols.size()], "sz": Vector2(randf_range(5, 9), randf_range(3, 5)), "ph": randf() * TAU})
	# yıldız çakılması: kıvılcım + ekran sarsıntısı
	while _landed < 3 and t >= _star_at(_landed) + 0.21:
		var i := _landed
		_landed += 1
		if (mask >> i) & 1 == 0 or rm: continue
		var c: Vector2 = _m * _star_c(i)
		_shake = maxf(_shake, 5.0 if i == 1 else 3.5)
		for k in 14:
			var a := randf() * TAU
			var v := randf_range(90.0, 260.0)
			_sparks.append({"p": c, "v": Vector2(cos(a), sin(a)) * v, "life": randf_range(0.35, 0.6), "l0": 0.6, "c": GOLD_HI if k % 2 else GOLD})
	for C in _confetti:
		C.v = Vector2(C.v.x * (1.0 - 1.6 * dt), C.v.y * (1.0 - 1.1 * dt) + 520.0 * dt)
		C.p += C.v * dt + Vector2(sin(t * 5.0 + float(C.ph)) * 22.0 * dt, 0)
		C.r = float(C.r) + float(C.w) * dt
	_reward_tick(rm)
	_confetti = _confetti.filter(func(C): return C.p.y < H + 30.0)
	for P in _sparks:
		P.v *= (1.0 - 4.0 * dt)
		P.p += P.v * dt
		P.life = float(P.life) - dt
	_sparks = _sparks.filter(func(P): return float(P.life) > 0.0)
	_shake = maxf(0.0, _shake - dt * 28.0)
	_shakeV = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if _shake > 0.0 else Vector2.ZERO

## ödül uçuşu: madalyondan fışkıran altın/gemler yay çizip kendi kartına girer; sandık inince toz + sarsıntı
func _reward_tick(rm: bool) -> void:
	if not _coinsMade and t >= _cards_at + 0.1:
		_coinsMade = true
		if not rm and t < _cards_at + 0.6:
			var ix := 0
			for R in [[_coin, gold, 9], [_gem, gem, 6]]:
				if int(R[1]) <= 0 and ix > 0: continue
				if int(R[1]) > 0:
					for k in mini(int(R[2]), int(R[1])):
						_coins.append({"a": MEDAL_C + Vector2(randf_range(-20, 20), 30), "b": _card_c(ix) + Vector2(randf_range(-10, 10), -14),
							"c": Vector2(randf_range(40, 350), randf_range(150, 270)), "t0": t + k * 0.055 + ix * 0.16, "d": randf_range(0.42, 0.58), "tex": R[0], "sz": randf_range(17, 24)})
				ix += 1
	_coins = _coins.filter(func(C): return t < float(C.t0) + float(C.d))
	if not _thud and (chestKey != "" or chestFull) and t >= CHEST_AT + CHEST_FALL:
		_thud = true
		g.audio.play("chestthud")
		if not rm:
			_shake = maxf(_shake, 8.0)
			var c: Vector2 = _m * (_card_c(_card_n() - 1) + Vector2(0, 26))
			var col := _chest_col()
			for k in 26:
				var a := randf_range(-PI, 0.0) if k % 3 else randf() * TAU
				_sparks.append({"p": c, "v": Vector2(cos(a), sin(a)) * randf_range(120.0, 380.0), "life": randf_range(0.4, 0.75), "l0": 0.75, "c": GOLD_HI if k % 2 else col.lightened(0.3)})

var _cards_at := 1.35
var _cards_y := 366.0
const CARD_CH := 92.0
func _chest_col() -> Color: return ChestModel.glow_of(int(CHEST_TIER.get(chestKey, 1)))
func _card_n() -> int: return 1 + (1 if gem > 0 else 0) + (1 if chestKey != "" or chestFull else 0)
func _card_c(i: int) -> Vector2:
	var cw := 100.0
	var gap := 9.0
	var n := _card_n()
	return Vector2(195.0 - (n * cw + (n - 1) * gap) * 0.5 + i * (cw + gap) + cw * 0.5, _cards_y + CARD_CH * 0.5)

func _confetti_on() -> bool: return true

## Clash tarzı yıldız çakılması: büyükten hızla iner, hafif ezilip oturur
static func _slam(u: float) -> float:
	if u <= 0.0: return 2.2
	if u < 0.5:
		var k := u / 0.5
		return lerpf(2.2, 0.86, k * k)
	var v := (u - 0.5) / 0.5
	return 1.0 - 0.14 * exp(-v * 5.0) * cos(v * 9.0)

func _draw_rays(c: Vector2, r: float, a: float, col: Color, n := 13) -> void:
	ComicSkin.beams(self, c, r, Color(col, a), t * 0.16, n)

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

func _star_at(i: int) -> float: return 0.85 + i * 0.24

static func _ease_back(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	var c1 := 1.9
	return 1.0 + (c1 + 1.0) * pow(u - 1.0, 3.0) + c1 * pow(u - 1.0, 2.0)

static func _ease_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0)

func _a(at: float, dur := 0.35) -> float: return _ease_out((t - at) / dur)

# ── çizim yardımcıları ──
func _text(txt: String, pos: Vector2, size: int, col: Color, f: Font, align := HORIZONTAL_ALIGNMENT_CENTER, w := -1.0, ol := 0) -> void:
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER: x -= tw * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: x -= tw
	if ol > 0:
		draw_string_outline(f, Vector2(x, pos.y + 1.6), txt, HORIZONTAL_ALIGNMENT_LEFT, w, size, ol, Color(0.05, 0.03, 0.07, col.a))
		draw_string_outline(f, Vector2(x, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, w, size, ol, Color(0.05, 0.03, 0.07, col.a))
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

# ── sahne parçaları (yenilgi ekranıyla ortak) ──
func _bg(top: Color, mid: Color, glow: Color, ray: float) -> void:
	var full := UIK.screen_rect(self)
	var fa := _a(0.0, 0.3)
	# savaş alanı görünür kalır: yumuşak karartma, kenarlara doğru koyulaşır
	draw_rect(full, Color(0.02, 0.015, 0.035, 0.5 * fa))
	_vgrad(Rect2(full.position, Vector2(full.size.x, full.size.y * 0.3)), Color(0, 0, 0, 0.45 * fa), Color(0, 0, 0, 0))
	_vgrad(Rect2(full.position.x, full.end.y - full.size.y * 0.3, full.size.x, full.size.y * 0.3), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55 * fa))
	var c: Vector2 = _m * MEDAL_C
	if ray > 0.0: _draw_rays(c, 520.0, ray * _a(0.2, 0.6), glow, 13)
	ComicSkin.soft(self, c, Vector2(260, 260), Color(glow, 0.40 * fa))
	# kart
	_xf()
	var r := _card()
	ComicSkin.soft(self, r.get_center() + Vector2(0, 16), Vector2(r.size.x * 0.72, r.size.y * 0.62), Color(0, 0, 0, 0.6 * fa))
	ComicSkin.nine(self, "panel", r, 1.9, Color(mid, fa))
	ComicSkin.nine(self, "panel_gloss", r, 1.9, Color(1, 1, 1, fa))
	# tepe yarısında renkli ışık (kurdelenin arkası)
	ComicSkin.soft(self, Vector2(195, r.position.y + 86), Vector2(r.size.x * 0.5, 92), Color(top.lightened(0.2), 0.75 * fa))

func _plate_eyebrow() -> void:
	var ea := _a(0.1, 0.35)
	if ea <= 0.0: return
	var f := UIK.font(false, 800, 0.6)
	var sz := _fit(eyebrow, f, 12, W - 90)
	var w := f.get_string_size(eyebrow, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 30.0
	_xf(_at(Vector2(0, -8.0 * (1.0 - ea))))
	_text(eyebrow, Vector2(195, 201), sz, Color("#ffe6b4", ea * 0.9), f)

## kahraman madalyonu: yuvarlak portre + metal çerçeve, yaylanarak gelir
func _medallion(ring: String, tint: Color, back: Color) -> void:
	var u := (t - 0.05) / 0.45
	if u <= 0.0: return
	var k := _ease_back(u)
	var a := minf(1.0, u * 3.0)
	_xf(_at(MEDAL_C, maxf(0.01, k * MEDAL_K)))
	draw_circle(Vector2.ZERO, 72.0, Color(back, a), true, -1.0, true)
	if _hero:
		var P := PackedVector2Array()
		var UV := PackedVector2Array()
		var ts := _hero.get_size()
		var side := ts.x * 0.74 / ts.y
		var bob := 0.006 * sin(t * 1.6)
		for i in 48:
			var d := Vector2(cos(i * TAU / 48.0), sin(i * TAU / 48.0))
			P.append(d * 72.0)
			UV.append(Vector2(0.5 + d.x * 0.37, 0.05 + bob + side * (0.5 + d.y * 0.5)))
		draw_polygon(P, PackedColorArray([Color(tint, a)]), UV, _hero)
	_part(ring, Vector2.ZERO, Color(1, 1, 1, a))

func _ribbon(id: String, title: String, at: float, tilt := 0.0) -> void:
	ComicSkin.ribbon(self, id, _m * Transform2D(tilt, Vector2(195, 154)), title, t - at, 46)

func _stats_strip(y: float, at: float) -> void:
	var sa := _a(at, 0.35)
	if sa <= 0.0: return
	_xf(_at(Vector2(0, 12.0 * (1.0 - sa))))
	ComicSkin.nine(self, "inset", Rect2(CARD_X + 16, y, W - CARD_X * 2 - 32, 46), 1.1, Color(1, 1, 1, sa))
	var fv := UIK.font(true, 1000)
	var fk := UIK.font(false, 700, 0.4)
	for i in stats.size():
		var cx := W * 0.5 + (i - 1) * 104.0
		var sv := str(stats[i][1])
		# sayılar sıfırdan sayarak yükselir
		if sv.is_valid_int(): sv = str(int(round(int(sv) * _ease_out((t - at - 0.1) / 0.7))))
		_text(sv, Vector2(cx, y + 24), 21, Color(1, 1, 1, sa), fv, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 4)
		_text(str(stats[i][0]), Vector2(cx, y + 39), 10, Color("#b9b2c4", sa), fk)
		if i > 0: draw_line(Vector2(cx - 52, y + 11), Vector2(cx - 52, y + 36), Color(1, 1, 1, 0.12 * sa), 1.0)
	if note != "":
		var f := UIK.font(true, 1000)
		var sz := _fit(note, f, 12, 220)
		var w := f.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 24.0
		ComicSkin.nine(self, "btn", Rect2(195 - w * 0.5, y + 41, w, 20), 0.6, Color(ComicSkin.GOLD, sa))
		_text(note, Vector2(195, y + 55), sz, Color("#2a1806", sa), f)

## ödül kartları: sırayla zıplayarak gelir, miktar uçan altınlar kartına girdikçe sayılır.
## Sandık kartı önce boş ve ışıklı bekler; sandık gökten döne döne düşer, çarpınca halka + ışın patlar,
## iki kez seker, adı en son damga gibi basılır.
func _reward_cards() -> void:
	var at := _cards_at
	var ch := CARD_CH
	var cards := [["coin", gold]]
	if gem > 0: cards.append(["gem", gem])
	if chestKey != "" or chestFull: cards.append(["chest", 0])
	var cw := 100.0
	var f := UIK.font(true, 1000)
	for i in cards.size():
		var C: Array = cards[i]
		var u := (t - at - i * 0.14) / 0.4
		if u <= 0.0: continue
		var k := _ease_back(u)
		var a := minf(1.0, u * 4.0)
		var isch: bool = C[0] == "chest"
		var hit := t - CHEST_AT - CHEST_FALL          # sandık çarpmasından beri
		var arr := 0.0                                  # altın girişinde kart titreşimi
		if not isch and t < at + 1.2 and t > at + 0.55: arr = absf(sin((t - at) * 26.0)) * 0.035
		if isch and hit > 0.0 and hit < 0.4: arr = -0.10 * exp(-hit * 12.0) * cos(hit * 26.0)
		_xf(_at(_card_c(i), k * (1.0 + arr), 0.10 * (1.0 - minf(1.0, u))))
		var r := Rect2(-cw * 0.5, -ch * 0.5, cw, ch)
		var tone := Color("#5b4bb0") if C[0] == "gem" else (_chest_col().darkened(0.25) if isch else Color("#b9791c"))
		if isch and hit > 0.0: ComicSkin.nine(self, "glow", r.grow(1.0), 1.0, Color(_chest_col().lerp(ComicSkin.GOLD, 0.5), a * (0.5 + 0.3 * sin(t * 3.4))))
		ComicSkin.nine(self, "panel", r, 1.0, Color(tone.lerp(ComicSkin.COAL, 0.45), a))
		ComicSkin.nine(self, "panel_gloss", r, 1.0, Color(1, 1, 1, a))
		if isch:
			_chest_card(r, a, hit, f)
			continue
		ComicSkin.soft(self, Vector2(0, -8), Vector2(cw * 0.5, ch * 0.5), Color(tone.lightened(0.35), 0.55 * a))
		var bob := sin(t * 2.4 + i * 1.3) * 1.6 if u > 1.0 else 0.0
		var ic := Vector2(0, -11 + bob)
		var tex := _coin if C[0] == "coin" else _gem
		if tex:
			var ts := tex.get_size()
			var q := ts * (50.0 / maxf(ts.x, ts.y))
			draw_texture_rect(tex, Rect2(ic - q * 0.5, q), false, Color(1, 1, 1, a))
		var tk := _ease_out((t - at - i * 0.16 - 0.5) / 0.7)
		_text("+" + str(int(round(float(C[1]) * tk))), Vector2(0, ch * 0.5 - 11), 21, Color(1, 1, 1, a), f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 6)
		var gk := (u - 2.4) / 1.4
		if gk > 0.0 and gk < 1.0: ComicSkin.glint(self, Vector2(cw * 0.34, -ch * 0.36), 20.0 * sin(gk * PI), Color(1, 0.97, 0.85, sin(gk * PI)))

func _chest_card(r: Rect2, a: float, hit: float, f: Font) -> void:
	var col := _chest_col()
	var ground := Vector2(0, 24)
	if hit < 0.0:
		# bekleyen yuva: büyüyen gölge + nabız gibi atan soru işareti
		var w := 0.5 + 0.5 * sin(t * 8.0)
		ComicSkin.soft(self, Vector2.ZERO, Vector2(40, 40), Color(col, (0.25 + 0.25 * w) * a))
		var fk := clampf((t - CHEST_AT) / CHEST_FALL, 0.0, 1.0)
		if fk > 0.0: ComicSkin.soft(self, ground, Vector2(46, 14) * fk, Color(0, 0, 0, 0.8 * fk))
		else: _text("?", Vector2(0, 14), 40, Color(1, 1, 1, (0.35 + 0.25 * w) * a), f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 6)
		return
	# kademe renginde dönen ışınlar (kartın içinde kalacak yarıçap)
	var lit := minf(1.0, hit / 0.25)
	ComicSkin.beams(self, Vector2(0, -6), 47.0, Color(col.lightened(0.35), 0.55 * lit), t * 0.7, 9)
	ComicSkin.soft(self, Vector2(0, -8), Vector2(46, 42), Color(col, 0.65 * lit))
	ComicSkin.soft(self, ground, Vector2(44, 12), Color(0, 0, 0, 0.6))

## sandığın kendisi kartların üstünde çizilir (düşerken ekranın tepesinden gelir)
func _chest_fly() -> void:
	if chestKey == "" and not chestFull or _chest == null or t < CHEST_AT: return
	var i := _card_n() - 1
	var c := _card_c(i)
	var hit := t - CHEST_AT - CHEST_FALL
	var f := UIK.font(true, 1000)
	var col := _chest_col()
	var base := c + Vector2(0, 26)          # sandığın tabanı
	if hit < 0.0:
		var u := (t - CHEST_AT) / CHEST_FALL
		var e := u * u
		var y := lerpf(-240.0, 0.0, e)
		var sc := lerpf(2.1, 1.0, e)
		# hız izi
		_xf(_at(base + Vector2(0, y)))
		for q in 3:
			var hw := 26.0 - q * 8.0
			draw_polygon(PackedVector2Array([Vector2(-hw, -30), Vector2(hw, -30), Vector2(hw * 0.5, -190 * (0.5 + u)), Vector2(-hw * 0.5, -190 * (0.5 + u))]),
				PackedColorArray([Color(col.lightened(0.4), 0.30), Color(col.lightened(0.4), 0.30), Color(col, 0), Color(col, 0)]))
		_xf(_at(base + Vector2(0, y), sc, (1.0 - e) * -0.9))
		draw_texture_rect(_chest, Rect2(-42, -76, 84, 84), false, Color(1, 1, 1, minf(1.0, u * 5.0)))
		return
	# iki sönen sekme + çarpma ezilmesi
	var y2 := 0.0
	var sq := 0.0
	if hit < 0.34:
		y2 = -26.0 * sin(hit / 0.34 * PI)
		sq = 0.30 * exp(-hit * 16.0)
	elif hit < 0.56:
		y2 = -9.0 * sin((hit - 0.34) / 0.22 * PI)
		sq = 0.14 * exp(-(hit - 0.34) * 16.0)
	else:
		sq = 0.07 * exp(-(hit - 0.56) * 12.0)
		# oturduktan sonra ara sıra içinden bir şey kıpırdar gibi sallanır
		var w := fmod(hit, 2.4)
		if w > 1.8: sq += 0.05 * sin((w - 1.8) / 0.6 * PI * 3.0)
	var rot := 0.0
	var wr := fmod(hit, 2.4)
	if hit > 1.0 and wr > 1.8: rot = 0.07 * sin((wr - 1.8) * 42.0) * (1.0 - (wr - 1.8) / 0.6)
	_xf(_m_at(base + Vector2(0, y2), Vector2(1.0 + sq, 1.0 - sq), rot))
	draw_texture_rect(_chest, Rect2(-42, -76, 84, 84), false)
	# şok halkası + ışık patlaması
	if hit < 0.5:
		var k := hit / 0.5
		_xf(_m_at(base, Vector2(1.0, 0.42), 0.0))
		draw_arc(Vector2.ZERO, 20.0 + 110.0 * _ease_out(k), 0, TAU, 48, Color(1, 0.95, 0.75, 1.0 - k), 9.0 * (1.0 - k) + 1.0, true)
		draw_arc(Vector2.ZERO, 12.0 + 74.0 * _ease_out(k), 0, TAU, 48, Color(col.lightened(0.3), 1.0 - k), 5.0 * (1.0 - k) + 1.0, true)
		_xf()
		ComicSkin.soft(self, base + Vector2(0, -26), Vector2(120, 120) * (0.6 + k), Color(1, 0.94, 0.75, 0.85 * (1.0 - k) * (1.0 - k)))
	# ad damgası
	var nu := (hit - 0.42) / 0.26
	if nu > 0.0:
		var lbl := I18n.t(str(CHEST_NAME.get(chestKey, "SANDIK")))
		var ls := _fit(lbl, f, 13, 90)
		_xf(_at(c + Vector2(0, CARD_CH * 0.5 - 9), lerpf(1.9, 1.0, _ease_back(nu))))
		_text(lbl, Vector2.ZERO, ls, Color(1, 1, 1, minf(1.0, nu * 3.0)), f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 6)
	var pu := (hit - 0.75) / 0.3
	if chestFull and pu > 0.0:
		var pl := I18n.t("YUVALAR DOLU")
		var ps := _fit(pl, f, 11, 90)
		var pw := f.get_string_size(pl, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x + 16.0
		_xf(_at(c + Vector2(0, -CARD_CH * 0.5), _ease_back(pu)))
		ComicSkin.nine(self, "btn", Rect2(-pw * 0.5, -10, pw, 20), 0.6, ComicSkin.CRIMSON)
		_text(pl, Vector2(0, 3.8), ps, Color.WHITE, f)
	var gl := fmod(hit, 2.2) / 0.6
	if gl < 1.0:
		_xf()
		ComicSkin.glint(self, c + Vector2(22, -24), 22.0 * sin(gl * PI), Color(1, 0.98, 0.88, sin(gl * PI)))

static func _m_at(c: Vector2, sc: Vector2, rot: float) -> Transform2D: return Transform2D(rot, sc, 0, c)

func _draw_coins() -> void:
	_xf()
	for C in _coins:
		var u := (t - float(C.t0)) / float(C.d)
		if u <= 0.0: continue
		var e := u * u * (3.0 - 2.0 * u)
		var p: Vector2 = (C.a as Vector2).lerp(C.c, e).lerp((C.c as Vector2).lerp(C.b, e), e)
		var sz: float = float(C.sz) * (0.6 + 0.6 * sin(u * PI))
		var fl := maxf(0.25, absf(cos(u * 9.0 + float(C.sz))))
		ComicSkin.soft(self, p, Vector2(sz, sz), Color(1, 0.85, 0.4, 0.35))
		draw_texture_rect(C.tex, Rect2(p - Vector2(sz * fl, sz) * 0.5, Vector2(sz * fl, sz)), false)

func _mastery(y: float, at: float) -> void:
	var a := _a(at, 0.35)
	if a <= 0.0 or masName == "": return
	_xf()
	var f := UIK.font(false, 800, 0.2)
	var right := masUp if masUp != "" else "+" + str(masGain) + " " + I18n.t("PUAN")
	var mlab := I18n.t(masName) + " · " + I18n.t("USTALIK") + " " + str(masLv)
	# iki yazı aynı satırda çakışmasın: sağdaki önce ölçülür, sol kalan genişliğe sığdırılır
	var rsz := _fit(right, f, 11, 190.0)
	var rw := f.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, rsz).x
	_text(mlab, Vector2(38, y), _fit(mlab, f, 11, 314.0 - rw - 12.0), Color(1, 1, 1, 0.9 * a), f, HORIZONTAL_ALIGNMENT_LEFT)
	_text(right, Vector2(W - 38, y), rsz, Color(ComicSkin.YEL, a), f, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(36, y + 7, W - 72, 11), lerpf(masA, masB, _ease_out((t - at - 0.3) / 0.7)), ComicSkin.GOLD, a)

func _bar(r: Rect2, k: float, col: Color, a: float) -> void:
	var rad := r.size.y * 0.5
	_rrect(r.grow(1.5), rad + 1.5, Color("#07060a", a))
	_rrect(r, rad, Color("#1d1a24", a))
	if k > 0.004:
		var fr := Rect2(r.position + Vector2(1.5, 1.5), Vector2(maxf(r.size.y - 3.0, (r.size.x - 3.0) * clampf(k, 0, 1)), r.size.y - 3.0))
		_rrect(fr, rad, Color(col, a))
		_rrect(Rect2(fr.position + Vector2(3, 1), Vector2(maxf(0.0, fr.size.x - 6.0), fr.size.y * 0.32)), 2, Color(1, 1, 1, 0.45 * a))

func _draw() -> void:
	_layout_stage()
	_bg(Color("#8a1f33"), Color("#2b1a26"), Color("#ffb648"), 0.22)
	_plate_eyebrow()
	_medallion("ring_win", Color.WHITE, Color("#6d1626"))
	# ── yıldızlar (kurdelenin altından) ──
	var fsl := UIK.font(false, 800, 0.1)
	for i in 3:
		var c := _star_c(i)
		var sk := 0.94 if i == 1 else 0.76
		var rot := (i - 1) * 0.16
		var su := _a(0.55 + i * 0.06, 0.3)
		if su <= 0.0: continue
		_xf(_at(c, sk * su, rot))
		_part("star0", Vector2.ZERO, Color(1, 1, 1, su))
		var on := (mask >> i) & 1 == 1
		var u := (t - _star_at(i)) / 0.42
		if on and u > 0.0:
			var gl := 0.5 + 0.5 * sin(t * 2.4 + i)
			if u > 0.5: ComicSkin.soft(self, Vector2.ZERO, Vector2(78, 78), Color(1.0, 0.72, 0.25, 0.30 + 0.12 * gl))
			_xf(_at(c, sk * _slam(u), rot - 0.9 * (1.0 - minf(1.0, u * 2.0))))
			_part("star", Vector2.ZERO, Color(1, 1, 1, minf(1.0, u * 5.0)))
			if (newMask >> i) & 1 == 1 and u > 0.5 and u < 2.0:
				var rk := (u - 0.5) / 1.5
				draw_arc(Vector2.ZERO, 38.0 + rk * 46.0, 0, TAU, 48, Color(1, 0.92, 0.65, 0.8 * (1.0 - rk)), 4.0 * (1.0 - rk) + 0.5, true)
			var g := fmod(t + i * 0.9, 3.1) / 0.7
			if u > 2.0 and g < 1.0: ComicSkin.glint(self, Vector2(-13, -17), 20.0 * sin(g * PI), Color(1, 1, 0.92, sin(g * PI)))
		_xf()
		var lab: String = starLabels[i] if i < starLabels.size() else ""
		_text(lab, Vector2(195 + (i - 1) * 104.0, 298), _fit(lab, fsl, 10, 100.0), Color(1, 1, 1, (0.95 if on else 0.45) * su), fsl)
	_ribbon("rib_win", I18n.t("ZAFER") + "!", 0.28)
	_cards_y = 374.0 if note != "" else 367.0
	_stats_strip(309.0, 1.1)
	_reward_cards()
	_mastery(478.0 if note == "" else 484.0, 1.75)
	_xf()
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
			ComicSkin.nine(self, "glow", r.grow(2.0), 1.1, Color(GOLD, (0.25 + 0.25 * sin((t - 1.87) * 4.2)) * ba))
			ComicSkin.button(self, r, Color(ComicSkin.GOLD, ba), 15.0)
			ComicSkin.sweep(self, r, t, 2.6, 0.26 * ba)
			var lsz := _fit(String(B.label), fb, 25, r.size.x - 30)
			_text(String(B.label), Vector2(r.get_center().x, r.get_center().y + lsz * 0.33 - 1.0), lsz, Color(1, 1, 1, ba), fb, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 5)
		else:
			ComicSkin.button(self, r, Color(ComicSkin.STEEL, ba), 14.0)
			var lsz2 := _fit(String(B.label), fb, 17, r.size.x - 20)
			_text(String(B.label), Vector2(r.get_center().x, r.get_center().y + lsz2 * 0.33 - 1.0), lsz2, Color(TXT, ba), fb, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 4)
	_draw_coins()
	_chest_fly()
	_xf0()
	_draw_particles()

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
	var lp: Vector2 = _m.affine_inverse() * (get_global_transform_with_canvas().affine_inverse() * pos)
	if pressed:
		_press = -1
		if t > 1.9:      # düğmeler görünür görünmez basılabilir (tören bitmesi beklenmez)
			for i in _btns.size():
				if (_btns[i].r as Rect2).grow(5).has_point(lp): _press = i
		if _press < 0 and not done: finish()
		return true
	if released and _press >= 0:
		var i := _press
		_press = -1
		if (_btns[i].r as Rect2).grow(10).has_point(lp):
			g.audio.play("click")
			(_btns[i].cb as Callable).call()
		return true
	return true
