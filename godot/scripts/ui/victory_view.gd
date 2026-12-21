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

# ── düzen: 684 birimlik sahne; kısa ekranda bütün olarak küçülür, uzun ekranda ortalanır ──
const STAGE := 676.0
var _m := Transform2D.IDENTITY
func _stage_room() -> float: return H - 160.0
func _layout_stage() -> void:
	var k := clampf(_stage_room() / STAGE, 0.6, 1.0)
	_m = Transform2D(0, Vector2(k, k), 0, Vector2(W * 0.5 * (1.0 - k), maxf(0.0, _stage_room() - STAGE) * 0.42))
func _xf(T := Transform2D.IDENTITY) -> void:
	ComicSkin.xf = _m * T
	draw_set_transform_matrix(ComicSkin.xf)
func _xf0() -> void:
	ComicSkin.xf = Transform2D.IDENTITY
	draw_set_transform_matrix(Transform2D.IDENTITY)
static func _at(c: Vector2, k := 1.0, rot := 0.0) -> Transform2D:
	return Transform2D(rot, Vector2(k, k), 0, c)
const MEDAL_C := Vector2(195, 166)
func _star_c(i: int) -> Vector2: return Vector2(195 + (i - 1) * 112.0, 368.0 if i == 1 else 380.0)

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
	_layout_stage()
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
		var cols := [Color("#f6cf74"), Color("#ff6a3a"), Color("#fbf1dc"), Color("#f0b23c"), Color("#7ad8ff"), Color("#ff5fa2")]
		for i in 70:
			var an := randf_range(-PI * 0.92, -PI * 0.08)
			var sp := randf_range(260.0, 620.0)
			_confetti.append({"p": _m * Vector2(195 + randf_range(-60, 60), 250.0), "v": Vector2(cos(an), sin(an)) * sp,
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
	var fa := _a(0.0, 0.28)
	var ym := lerpf(full.position.y, full.end.y, 0.62)
	_vgrad(Rect2(full.position, Vector2(full.size.x, ym - full.position.y)), Color(top, fa), Color(mid, fa))
	_vgrad(Rect2(full.position.x, ym, full.size.x, full.end.y - ym), Color(mid, fa), Color("#08070b", fa))
	var c: Vector2 = _m * MEDAL_C
	if ray > 0.0: _draw_rays(c, 640.0, ray * _a(0.1, 0.6), glow, 13)
	ComicSkin.soft(self, c, Vector2(330, 330), Color(glow, 0.34 * fa))

func _plate_eyebrow() -> void:
	var ea := _a(0.1, 0.35)
	if ea <= 0.0: return
	var f := UIK.font(false, 800, 0.6)
	var sz := _fit(eyebrow, f, 12, W - 90)
	var w := f.get_string_size(eyebrow, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 30.0
	_xf(_at(Vector2(0, -14.0 * (1.0 - ea))))
	ComicSkin.nine(self, "inset", Rect2(195 - w * 0.5, 36, w, 26), 0.92, Color(1, 1, 1, ea))
	_text(eyebrow, Vector2(195, 53.5), sz, Color("#ffe6b4", ea), f)

## kahraman madalyonu: yuvarlak portre + metal çerçeve, yaylanarak gelir
func _medallion(ring: String, tint: Color, back: Color) -> void:
	var u := (t - 0.05) / 0.45
	if u <= 0.0: return
	var k := _ease_back(u)
	var a := minf(1.0, u * 3.0)
	_xf(_at(MEDAL_C, maxf(0.01, k)))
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
	ComicSkin.ribbon(self, id, _m * Transform2D(tilt, Vector2(195, 288)), title, t - at, 46)

func _stats_strip(y: float, at: float) -> void:
	var sa := _a(at, 0.35)
	if sa <= 0.0: return
	_xf(_at(Vector2(0, 12.0 * (1.0 - sa))))
	ComicSkin.nine(self, "inset", Rect2(24, y, W - 48, 48), 1.1, Color(1, 1, 1, sa))
	var fv := UIK.font(true, 1000)
	var fk := UIK.font(false, 700, 0.4)
	for i in stats.size():
		var cx := W * 0.5 + (i - 1) * 112.0
		_text(str(stats[i][1]), Vector2(cx, y + 24), 21, Color(1, 1, 1, sa), fv, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 4)
		_text(str(stats[i][0]), Vector2(cx, y + 39), 10, Color("#b9b2c4", sa), fk)
		if i > 0: draw_line(Vector2(cx - 56, y + 11), Vector2(cx - 56, y + 37), Color(1, 1, 1, 0.12 * sa), 1.0)
	if note != "":
		var f := UIK.font(true, 1000)
		var sz := _fit(note, f, 12, 220)
		var w := f.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 24.0
		ComicSkin.nine(self, "btn", Rect2(195 - w * 0.5, y + 41, w, 20), 0.6, Color(ComicSkin.GOLD, sa))
		_text(note, Vector2(195, y + 55), sz, Color("#2a1806", sa), f)

## ödül kartları: sırayla zıplayarak gelir, miktar sayılarak artar
func _reward_cards(y: float, at: float, ch := 104.0) -> void:
	var cards := [["coin", gold, ""]]
	if gem > 0: cards.append(["gem", gem, ""])
	if chestKey != "": cards.append(["chest", 0, I18n.t(str(CHEST_NAME.get(chestKey, "SANDIK")))])
	elif chestFull: cards.append(["chest", 0, I18n.t("SANDIK")])
	var cw := 106.0
	var gap := 10.0
	var x0 := 195.0 - (cards.size() * cw + (cards.size() - 1) * gap) * 0.5
	var f := UIK.font(true, 1000)
	for i in cards.size():
		var C: Array = cards[i]
		var u := (t - at - i * 0.16) / 0.4
		if u <= 0.0: continue
		var k := _ease_back(u)
		var a := minf(1.0, u * 4.0)
		var cc := Vector2(x0 + i * (cw + gap) + cw * 0.5, y + ch * 0.5)
		_xf(_at(cc, k, 0.10 * (1.0 - minf(1.0, u))))
		var r := Rect2(-cw * 0.5, -ch * 0.5, cw, ch)
		var isch: bool = C[0] == "chest"
		var tone := Color("#5b4bb0") if C[0] == "gem" else (ComicSkin.CRIMSON if isch else Color("#b9791c"))
		if isch: ComicSkin.nine(self, "glow", r.grow(1.0), 1.0, Color(ComicSkin.GOLD, a * (0.45 + 0.3 * sin(t * 3.4))))
		ComicSkin.nine(self, "panel", r, 1.0, Color(tone.lerp(ComicSkin.COAL, 0.45), a))
		ComicSkin.soft(self, Vector2(0, -8), Vector2(cw * 0.52, ch * 0.5), Color(tone.lightened(0.35), 0.55 * a))
		ComicSkin.nine(self, "panel_gloss", r, 1.0, Color(1, 1, 1, a))
		ComicSkin.nine(self, "rim" if isch else "rim_thin", r, 1.0, Color(1, 1, 1, a))
		var bob := sin(t * 2.4 + i * 1.3) * 1.6 if u > 1.0 else 0.0
		var ic := Vector2(0, -12 + bob)
		if isch and _chest:
			draw_texture_rect(_chest, Rect2(ic - Vector2(43, 45), Vector2(86, 86)), false, Color(1, 1, 1, a))
			_text(String(C[2]), Vector2(0, ch * 0.5 - 13), _fit(String(C[2]), f, 14, cw - 14), Color(1, 1, 1, a), f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 5)
			if chestFull:
				var fp := UIK.font(true, 1000)
				var pl := I18n.t("YUVALAR DOLU")
				var ps := _fit(pl, fp, 11, cw - 10)
				var pw := fp.get_string_size(pl, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x + 16.0
				ComicSkin.nine(self, "btn", Rect2(-pw * 0.5, -ch * 0.5 - 9, pw, 20), 0.6, Color(ComicSkin.CRIMSON, a))
				_text(pl, Vector2(0, -ch * 0.5 + 4.5), ps, Color(1, 1, 1, a), fp)
		else:
			var tex := _coin if C[0] == "coin" else _gem
			if tex:
				var ts := tex.get_size()
				var q := ts * (58.0 / maxf(ts.x, ts.y))
				draw_texture_rect(tex, Rect2(ic - q * 0.5, q), false, Color(1, 1, 1, a))
			var tk := _ease_out((t - at - i * 0.16 - 0.2) / 0.6)
			_text("+" + str(int(round(float(C[1]) * tk))), Vector2(0, ch * 0.5 - 12), 23, Color(1, 1, 1, a), f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 6)
		# inişte yıldız kıvılcımı
		var g := (u - 0.6) / 1.1
		if g > 0.0 and g < 1.0: ComicSkin.glint(self, Vector2(cw * 0.36, -ch * 0.38), 20.0 * sin(g * PI), Color(1, 0.97, 0.85, sin(g * PI)))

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
	_text(mlab, Vector2(30, y), _fit(mlab, f, 11, 330.0 - rw - 12.0), Color(1, 1, 1, 0.9 * a), f, HORIZONTAL_ALIGNMENT_LEFT)
	_text(right, Vector2(W - 30, y), rsz, Color(ComicSkin.YEL, a), f, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(28, y + 7, W - 56, 12), lerpf(masA, masB, _ease_out((t - at - 0.3) / 0.7)), ComicSkin.GOLD, a)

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
	_bg(Color("#5a1424"), Color("#1d1019"), Color("#ffb648"), 0.17)
	_plate_eyebrow()
	_medallion("ring_win", Color.WHITE, Color("#6d1626"))
	# ── yıldızlar (kurdelenin altından) ──
	var fsl := UIK.font(false, 800, 0.1)
	for i in 3:
		var c := _star_c(i)
		var sk := 1.16 if i == 1 else 0.92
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
		_text(lab, Vector2(195 + (i - 1) * 112.0, 441), _fit(lab, fsl, 11, 108.0), Color(1, 1, 1, (0.95 if on else 0.45) * su), fsl)
	_ribbon("rib_win", I18n.t("ZAFER") + "!", 0.28)
	_stats_strip(454.0, 1.25)
	_reward_cards(524.0 if note != "" else 518.0, 1.5)
	_mastery(644.0, 1.85)
	_xf0()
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
