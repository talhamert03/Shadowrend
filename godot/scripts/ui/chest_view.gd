class_name ChestView
extends VictoryView
## Sandık inceleme popup'ı: sandık gökten kartın içine düşer (toz, şok halkası, sarsıntı), zincirli
## kilit etrafına dolanır; içinden çıkanlar yay çizip kendi yuvasına konar. Dokununca sandık zıplar,
## çözme başlayınca zincirler kırılıp savrulur, açılırken titreyip parlar. Mantık ScrChestInspect'te.

const BOX := Rect2(35, 72, 320, 280)       # 3B sandık kutusu (kart birimi)
const GROUND := Vector2(195, 283)          # sandığın bastığı zemin
const FALL := 0.12
const ITEMS_AT := 0.72
var scr                       # ScrChestInspect
var slot := 0
var type := ""
var st := ""                  # locked · busy · unlocking · adused · ready
var tier := 1
var col := Color.WHITE
var stage: ChestStage
var top: Node2D
var items: Array = []         # [{tex, val, name, chance, hue}]
var btns: Array = []          # [{r, label, sub, kind, cb, gem}]
var btnT := 0.0
var closing := false
var _pressId := ""
var _hit := -1
var _poke := -9.0
var _break := -1.0
var _links: Array = []        # [{p, r, v, w, face}]
var _openAt := -1.0
var _openCb: Callable
var _rings: Array = []        # [{t0, k}]
var _clip: StyleBoxFlat

func begin(h, game, i: int, height: float) -> void:
	scr = h; g = game; slot = i; H = height
	type = str(g.chests.slots[i].t)
	tier = ChestStage.tier_of(type)
	col = ChestModel.glow_of(tier)
	_coin = UITex.get_tex("res://assets/fx/currency/coin.png")
	_gem = UITex.get_tex("res://assets/fx/currency/gem.png")
	_items()
	stage = ChestStage.new()
	add_child(stage)
	stage.setup(BOX.size.x, BOX.size.y)
	stage.set_screen(Vector2(390, 420), Vector2(35, 130))
	stage.set_chest(type)
	stage.p = {"posY": 400.0, "shadowK": 0.0}
	top = Node2D.new()
	top.draw.connect(_draw_top)
	add_child(top)
	_make_links()
	set_state(scr._state_name())
	_layout_stage()

func _card_h() -> float: return 486.0 if btns.size() < 2 else 540.0
func _card() -> Rect2: return Rect2(CARD_X, 142.0, W - CARD_X * 2.0, _card_h())
func _layout_stage() -> void:
	if not is_inside_tree(): return
	var sf := UIK.safe(get_viewport())
	var tot := 76.0 + _card_h()
	var room := H - float(sf[0]) - float(sf[2]) - 24.0
	var k := clampf(room / tot, 0.6, 1.0)
	var y0 := float(sf[0]) + 12.0 + maxf(0.0, room - tot * k) * 0.42
	var u := t / 0.36
	var kk := k * (0.6 + 0.4 * _ease_back(u) if u < 1.0 else 1.0)
	_m = Transform2D(0, Vector2(kk, kk), 0, Vector2(W * 0.5, y0 + tot * k * 0.5) - Vector2(195, 66.0 + tot * 0.5) * kk + _shakeV)
	if stage:
		stage.transform = _m * Transform2D(0, BOX.position)
		stage.modulate.a = 1.0

func _items() -> void:
	var C: Dictionary = ChestSystem.chests()[type]
	var rng := func(a) -> String: return JS.s(a[0]) if float(a[0]) == float(a[1]) else JS.s(a[0]) + "–" + JS.s(a[1])
	var gt: Texture2D = UITex.get_tex("res://assets/ui/art/gear/" + ["b_deri", "b_deri", "b_cevik", "w_nd_kilic", "w_ep_kilic", "w_ef_kilic", "w_ef_kilic", "w_ejderkabza"][tier] + ".png")
	var ht: Texture2D = UITex.get_tex("res://assets/ui/art/herocard/" + str(g.meta.selectedChar) + ".png")
	if JS.truthy(C.get("pureLegendary")):
		items = [{"tex": gt, "val": "%80", "name": "EFSANE EŞYA", "chance": 1.0, "hue": Color("#ffb52e")},
			{"tex": ht, "val": "%20", "name": "EFSANE KAHRAMAN", "chance": 1.0, "hue": Color("#ff5a3c"), "hero": true}]
		return
	items = [{"tex": _coin, "val": rng.call(C.rubies), "name": "ALTIN", "chance": 1.0, "hue": Color("#d99a2b")},
		{"tex": gt, "val": "x" + rng.call(C.gear), "name": "EŞYA", "chance": float(C.gearChance), "hue": Color("#7a5cff") if tier >= 4 else Color("#3f7bd8")}]
	var hc = C.get("heroCards")
	if hc is Array: items.append({"tex": ht, "val": "x" + rng.call(hc), "name": "KART", "chance": JS.num(C, "packChance", 1.0), "hue": Color("#c23b4e"), "hero": true})
	if JS.truthy(C.get("stoneChance")): items.append({"tex": _gem, "val": rng.call(C.stoneDrop), "name": "GEM", "chance": float(C.stoneChance), "hue": Color("#2fae8c")})

## durum değişti: düğmeler yenilenir, kilit çözülmeye başladıysa zincir kırılır
func set_state(s2: String) -> void:
	if s2 == st: return
	var was := st
	st = s2
	btns.clear()
	btnT = t
	var x := CARD_X + 18.0
	var w := W - x * 2.0
	var y := 556.0
	match st:
		"ready": btns.append({"r": Rect2(x, y, w, 58), "label": "SANDIĞI AÇ", "kind": "gold", "cb": func(): scr._open_chest()})
		"locked": btns.append({"r": Rect2(x, y, w, 58), "label": "KİLİDİ ÇÖZ", "kind": "gold", "cb": func(): scr._unlock()})
		"busy": btns.append({"r": Rect2(x, y, w, 58), "label": "TAMAM", "kind": "steel", "cb": func(): scr.close()})
		_:
			btns.append({"r": Rect2(x, y, w, 58), "label": "HEMEN AÇ", "kind": "gold", "gem": true, "cb": func(): scr._instant()})
			if st == "unlocking": btns.append({"r": Rect2(x, y + 66, w, 46), "label": "REKLAM İZLE  ·  −30 DK", "kind": "steel", "ad": true, "cb": func(): scr._ad_boost()})
	if (was == "locked" or was == "busy") and _break < 0.0 and st != "locked" and st != "busy": _break_chains()
	elif was == "" and st != "locked" and st != "busy": _links.clear()
	if st == "ready" and was != "" and was != "ready":
		g.audio.play("ultready")
		_rings.append({"t0": t, "k": 1.3})
		poke()

func poke() -> void:
	if t - _poke < 0.3 or t < 1.0: return
	_poke = t
	g.audio.play("chestlatch")
	for i in 7: stage.spawn_spark()

func open_burst(cb: Callable) -> void:
	if _openAt >= 0.0: return
	_openAt = t
	_openCb = cb
	g.audio.play("chestrare")

# ── zincirler ──
func _make_links() -> void:
	_links.clear()
	for d in 2:
		var a := Vector2(78, 158) if d == 0 else Vector2(312, 158)
		var b := Vector2(312, 268) if d == 0 else Vector2(78, 268)
		var n := 13
		for i in n:
			var u := i / float(n - 1)
			var p := a.lerp(b, u) + Vector2(0, sin(u * PI) * 9.0)
			_links.append({"p": p, "r": (b - a).angle() + (0.12 if i % 2 else -0.05), "v": Vector2.ZERO, "w": 0.0, "face": i % 2 == 0, "at": 0.5 + u * 0.16 + d * 0.06})

func _break_chains() -> void:
	_break = t
	_shake = 9.0
	g.audio.play("chestburst")
	_rings.append({"t0": t, "k": 1.0})
	for L in _links:
		var dv: Vector2 = (L.p as Vector2) - Vector2(195, 215)
		L.v = dv.normalized() * randf_range(180, 420) + Vector2(randf_range(-60, 60), randf_range(-320, -120))
		L.w = randf_range(-14, 14)
	for k in 30:
		var a := randf() * TAU
		_sparks.append({"p": Vector2(195, 212), "v": Vector2(cos(a), sin(a)) * randf_range(140, 460), "life": randf_range(0.35, 0.7), "l0": 0.7, "c": GOLD_HI if k % 2 else col.lightened(0.3)})
	for i in 9: stage.spawn_spark()

static func _link(d: CanvasItem, L: Dictionary, a: float) -> void:
	var X := Transform2D(float(L.r), L.p)
	var hx := 14.5; var hy := 8.5 if L.face else 3.0
	var P := PackedVector2Array()
	for i in 17:
		var q := i * TAU / 16.0
		var c := cos(q); var s := sin(q)
		P.append(X * Vector2(signf(c) * pow(absf(c), 0.6) * hx, signf(s) * pow(absf(s), 0.75) * hy))
	d.draw_polyline(P, Color(0.02, 0.02, 0.04, a), 9.5, true)
	d.draw_polyline(P, Color(0.36, 0.38, 0.46, a), 5.6, true)
	d.draw_polyline(P.slice(8, 17), Color(0.82, 0.85, 0.95, a), 2.2, true)

func _padlock(d: CanvasItem, c: Vector2, k: float) -> void:
	d.draw_set_transform_matrix(_m * Transform2D(sin(t * 2.0) * 0.05, Vector2(k, k), 0, c))
	d.draw_arc(Vector2(0, -13), 13, PI, TAU, 20, INK, 13, true)
	d.draw_arc(Vector2(0, -13), 13, PI, TAU, 20, Color("#aab0c2"), 7, true)
	d.draw_arc(Vector2(-1, -14), 14, PI * 1.05, PI * 1.6, 10, Color("#f2f5ff"), 2.4, true)
	ComicSkin.xf = _m * Transform2D(sin(t * 2.0) * 0.05, Vector2(k, k), 0, c)
	ComicSkin.button(d, Rect2(-23, -14, 46, 40), Color("#e0a030"), 11.0)
	d.draw_circle(Vector2(0, 2), 6.0, INK, true, -1.0, true)
	d.draw_colored_polygon(PackedVector2Array([Vector2(-3, 4), Vector2(3, 4), Vector2(5, 15), Vector2(-5, 15)]), INK)
	ComicSkin.xf = _m

# ── zaman ──
func tick(dt: float) -> void:
	t += dt
	_layout_stage()
	var S := 1.52 if tier == 7 else 1.3
	var bo := ChestSystem.bounce(t - FALL) if t > FALL else [1.0, 0.0, -1]
	var y: float = 170.0 * float(bo[0])
	var sq: float = bo[1]
	var ci: int = bo[2]
	if ci > _hit:
		_hit = ci
		if ci < 3:
			if ci == 0: ChestSystem.land_sfx(g, type)
			_shake = maxf(_shake, [9.0, 4.0, 2.0][ci])
			_rings.append({"t0": t, "k": [1.0, 0.6, 0.35][ci]})
			for k in [22, 10, 4][ci]:
				var a := randf_range(-PI, 0.0)
				_sparks.append({"p": GROUND + Vector2(randf_range(-46, 46), 0), "v": Vector2(cos(a), sin(a) * 0.6) * randf_range(120, 360), "life": randf_range(0.3, 0.6), "l0": 0.6, "c": GOLD_HI if k % 2 else col.lightened(0.25)})
	var rot := 0.0
	var shx := 0.0
	var ready := st == "ready"
	var pulse := 0.5 + 0.5 * sin(t * 3.2)
	var seam := 0.55 + pulse * 0.45 if ready else (0.15 + pulse * 0.25 if st == "unlocking" or st == "adused" else 0.0)
	var f := t - 1.4
	if ci >= 3 and f > 0.0:
		# bekleyiş: hazırsa içindekiler dışarı çıkmak ister gibi zıplar; değilse ağır ağır nefes alır
		var per := 1.7 if ready else 3.4
		var h := fmod(f, per) / 0.55
		if h < 1.0 and (ready or st == "unlocking" or st == "adused"):
			y += sin(h * PI) * (13.0 if ready else 4.0)
			rot = sin(h * TAU * 2.0) * (0.07 if ready else 0.03) * (1.0 - h)
			sq += 0.25 * sin(h * PI * 2.0) * (1.0 - h) * (1.0 if ready else 0.3)
		sq += 0.05 * sin(t * 2.2)
	var pk := t - _poke
	if pk < 0.7:
		if pk < 0.34:
			y += sin(pk / 0.34 * PI) * 26.0
			rot += sin(pk / 0.34 * TAU) * 0.16
		else: sq += 0.55 * exp(-(pk - 0.34) * 13.0)
	var zoom := 1.0
	if _openAt >= 0.0:
		var ou := clampf((t - _openAt) / 0.42, 0.0, 1.0)
		shx = sin(t * 95.0) * 3.4 * ou
		rot += sin(t * 71.0) * 0.05 * ou
		zoom = 1.0 + 0.13 * ou
		seam = 1.0
		_shake = 5.0 * ou
		if ou >= 1.0 and _openCb.is_valid():
			var cb := _openCb
			_openCb = Callable()
			cb.call()
			return
	stage.p = {"posY": y, "scaleX": S * zoom * (1.0 + 0.16 * sq), "scaleY": S * zoom * (1.0 - 0.18 * sq), "scaleZ": S * zoom, "open": 0.0, "seam": seam,
		"shakeX": shx, "rotZ": rot, "shadowK": clampf(1.0 - y / 170.0, 0.0, 1.0)}
	if _break >= 0.0:
		for L in _links:
			L.v += Vector2(0, 1150) * dt
			L.p += L.v * dt
			L.r += L.w * dt
		if t - _break > 1.2: _links.clear(); _break = -1.0
	for P in _sparks:
		P.v *= (1.0 - 3.4 * dt)
		P.p += P.v * dt
		P.life = float(P.life) - dt
	_sparks = _sparks.filter(func(P): return float(P.life) > 0.0)
	_rings = _rings.filter(func(R): return t - float(R.t0) < 0.55)
	_shake = maxf(0.0, _shake - dt * 30.0)
	_shakeV = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if _shake > 0.0 and not Settings.data.get("rm", false) else Vector2.ZERO
	queue_redraw()
	top.queue_redraw()

# ── çizim ──
func _draw() -> void:
	_layout_stage()
	var a := _a(0.0, 0.2)
	var full := UIK.screen_rect(self)
	draw_rect(full, Color(0.02, 0.015, 0.035, 0.78 * a))
	_xf()
	var ready := st == "ready"
	var r := _card()
	ComicSkin.beams(self, Vector2(195, 200), 430.0, Color(col, (0.34 if ready else 0.16) * _a(0.3, 0.5)), t * 0.14, 13)
	ComicSkin.soft(self, r.get_center(), Vector2(r.size.x * 0.72, r.size.y * 0.62), Color(0, 0, 0, 0.6 * a))
	ComicSkin.nine(self, "panel", r, 1.9, Color("#272431", a))
	ComicSkin.nine(self, "panel_gloss", r, 1.9, Color(1, 1, 1, a))
	# sahne: sandık renginde ışıklı oyuk, zemin taşı ve dönen huzmeler
	var sr := Rect2(r.position + Vector2(12, 12), Vector2(r.size.x - 24, 176))
	ComicSkin.nine(self, "inset", sr, 1.3, Color(col.darkened(0.72), a))
	var lit := _a(FALL + 0.34, 0.4)
	ComicSkin.soft(self, Vector2(195, 226), Vector2(168, 96), Color(col.darkened(0.15), 0.75 * lit))
	ComicSkin.beams(self, Vector2(195, 232), 96.0, Color(col.lightened(0.35), (0.5 if ready else 0.28) * lit), -t * 0.22, 11)
	ComicSkin.xf = _m
	draw_set_transform_matrix(_m * Transform2D(0, Vector2(1, 0.27), 0, GROUND + Vector2(0, 4)))
	draw_circle(Vector2.ZERO, 128, Color(col.darkened(0.82), a), true, -1.0, true)
	draw_circle(Vector2(0, -14), 122, Color(col.darkened(0.6), a), true, -1.0, true)
	draw_arc(Vector2(0, -14), 108, 0, TAU, 56, Color(col.lightened(0.2), (0.45 + 0.3 * sin(t * 2.4)) * lit), 5.0, true)
	for i in 12:
		var q := Vector2.from_angle(i * TAU / 12.0 + t * 0.25)
		draw_line(Vector2(0, -14) + q * 86, Vector2(0, -14) + q * 100, Color(col.lightened(0.4), 0.6 * lit), 5.0, true)
	_xf()
	# yükselen zerreler
	for i in 12:
		var v := fposmod(t * (0.16 + 0.05 * (i % 3)) + i * 0.381, 1.0)
		var p := Vector2(195 + sin(i * 2.4 + t * 0.4) * (60 + 7 * i), 288 - v * 120)
		ComicSkin.soft(self, p, Vector2(5, 5) * (1.0 - v * 0.5), Color(col.lightened(0.5), sin(v * PI) * 0.8 * lit))
	_status()
	_slots()
	_pity()
	_buttons()
	var cr := _close_r()
	var ca := _a(0.3, 0.25)
	if ca > 0.0: ComicSkin.close_btn(self, cr if _pressId != "x" else cr.grow(-2))
	_xf0()

func _close_r() -> Rect2: return Rect2(332, 152, 34, 36)
func _odds_r() -> Rect2: return Rect2(262, 502, 93, 32)

func _status() -> void:
	var a := _a(0.55, 0.3)
	if a <= 0.0: return
	var f := UIK.font(true, 900)
	var c := Vector2(195, 377)
	var u := _ease_back((t - 0.55) / 0.35)
	_xf(_at(c, 0.7 + 0.3 * u))
	if st == "unlocking" or st == "adused":
		var S0 = g.chests.slots[slot]
		var left := maxf(0.0, float(S0.at) - Clock.now()) if S0 else 0.0
		var tot := float(ChestSystem.chests()[type].time) * 1000.0
		var k := clampf(1.0 - left / maxf(1.0, tot), 0.0, 1.0) * _a(0.7, 0.6)
		var br := Rect2(-150, -13, 300, 26)
		_bar(br, maxf(k, 0.03), GOLD, a)
		# dolumun içinde akan ışık
		var fw := 297.0 * k
		if fw > 30.0:
			var x := -148.0 + fmod(t * 90.0, fw + 40.0) - 40.0
			ComicSkin.soft(self, Vector2(clampf(x, -140, -148 + fw - 12), 0), Vector2(26, 10), Color(1, 1, 0.85, 0.55 * a))
		_text(I18n.t(ChestSystem.fmt_dur(left).strip_edges()), Vector2(0, 6), 17, Color(1, 1, 1, a), f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 6)
	else:
		var lab := I18n.t("HAZIR") + "!" if st == "ready" else I18n.t(ChestSystem.fmt_dur(g.chests.lock_ms(slot)).strip_edges())
		var sub := "" if st == "ready" else I18n.t("AÇILMA SÜRESİ" if st == "locked" else "ÖNCE DİĞER SANDIK")
		var fs := UIK.font(false, 800, 0.1)
		var sw := fs.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var lw := f.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var w := lw + sw + (62.0 if sub != "" else 44.0)
		var pulse := 0.5 + 0.5 * sin(t * 4.6)
		if st == "ready": ComicSkin.soft(self, Vector2.ZERO, Vector2(w * 0.8, 40), Color(GOLD, (0.3 + 0.4 * pulse) * a))
		ComicSkin.nine(self, "btn" if st == "ready" else "inset", Rect2(-w * 0.5, -15, w, 30), 0.9, Color(ComicSkin.GOLD, a) if st == "ready" else Color(0.09, 0.08, 0.12, a))
		if sub == "": _text(lab, Vector2(0, 6), 18, Color(1, 1, 1, a), f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 6)
		else:
			var cc := Vector2(-w * 0.5 + 19, 0)      # saat: akrep-yelkovan döner
			draw_circle(cc, 9, Color(GOLD, a), true, -1.0, true)
			draw_circle(cc, 6.4, Color("#17141d", a), true, -1.0, true)
			draw_line(cc, cc + Vector2.from_angle(t * 2.4) * 5.2, Color(1, 1, 1, a), 1.8, true)
			draw_line(cc, cc + Vector2.from_angle(t * 0.3) * 3.6, Color(GOLD_HI, a), 1.8, true)
			_text(sub, Vector2(-w * 0.5 + 34, 4.5), 12, Color(MUTED.lightened(0.25), a), fs, HORIZONTAL_ALIGNMENT_LEFT)
			_text(lab, Vector2(w * 0.5 - 14, 6), 18, Color(GOLD_HI, a), f, HORIZONTAL_ALIGNMENT_RIGHT, -1.0, 4)
	_xf()

const CW2 := 76.0
func _slot_c(i: int) -> Vector2:
	var n := items.size()
	var cw := CW2 if n > 2 else 150.0
	return Vector2(195.0 + (i - (n - 1) * 0.5) * (cw + 7.0), 445)
func _slots() -> void:
	var f := UIK.font(true, 900)
	var fs := UIK.font(false, 800, 0.06)
	var cw := CW2 if items.size() > 2 else 150.0
	for i in items.size():
		var I: Dictionary = items[i]
		var c := _slot_c(i)
		var ba := _a(0.45 + i * 0.05, 0.25)
		if ba <= 0.0: continue
		_xf(_at(c))
		var r := Rect2(-cw * 0.5, -46, cw, 92)
		ComicSkin.nine(self, "inset", r, 0.9, Color(0.09, 0.08, 0.12, ba))
		# sandıktan fırlayıp döne döne yuvasına konar
		var u := (t - ITEMS_AT - i * 0.1) / 0.44
		if u <= 0.0: continue
		var X := _at(c)
		if u < 1.0:
			var e := u * u * (3.0 - 2.0 * u)
			var p := Vector2(195, 215).lerp(Vector2(lerpf(195, c.x, 0.7), 95), e).lerp(Vector2(lerpf(195, c.x, 0.7), 95).lerp(c, e), e)
			X = Transform2D((1.0 - e) * (1.6 if i % 2 else -1.6), Vector2(maxf(0.12, absf(cos((1.0 - e) * PI * 1.5))), 1.0) * lerpf(0.3, 1.12, e), 0, p)
		else:
			var lu := (t - ITEMS_AT - i * 0.1 - 0.44)
			X = _at(c + Vector2(0, -2.0 * sin(t * 2.0 + i * 0.9)), 1.0 + 0.12 * exp(-lu * 14.0))
			if lu < 0.35: ComicSkin.soft(self, Vector2.ZERO, Vector2(80, 80) * (0.7 + lu), Color(1, 0.95, 0.8, 0.9 * (1.0 - lu / 0.35)))
		_xf(X)
		var hue: Color = I.hue
		ComicSkin.nine(self, "panel", r.grow(-2), 0.85, hue.darkened(0.28))
		ComicSkin.nine(self, "panel_gloss", r.grow(-2), 0.85, Color(1, 1, 1, 0.8))
		ComicSkin.beams(self, Vector2(0, -12), 36.0, Color(hue.lightened(0.5), 0.5), t * 0.5 + i, 9)
		var tex: Texture2D = I.tex
		if tex:
			var sz := tex.get_size()
			var k := minf(54.0 / sz.x, 54.0 / sz.y) * (1.12 if I.get("hero", false) else 1.0)
			draw_texture_rect(tex, Rect2(Vector2(0, -14) - sz * k * 0.5, sz * k), false)
		var vs := _fit(I.val, f, 19, cw - 12)
		_text(I.val, Vector2(0, 27), vs, Color.WHITE, f, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 6)
		var nm := I18n.t(I.name)
		_text(nm, Vector2(0, 39), _fit(nm, fs, 10, cw - 10), Color(1, 1, 1, 0.8), fs)
		var gl := fmod(t + i * 0.6, 3.2) / 0.6
		if u > 1.6 and gl < 1.0: ComicSkin.glint(self, Vector2(18, -32), 15.0 * sin(gl * PI), Color(1, 1, 0.92, sin(gl * PI)))
		# olasılık pulu
		var pu := (t - ITEMS_AT - i * 0.1 - 0.6) / 0.25
		if float(I.chance) < 0.999 and pu > 0.0:
			_xf(_at(c + Vector2(cw * 0.5 - 15, -43), _ease_back(pu)))
			ComicSkin.nine(self, "btn", Rect2(-19, -9, 38, 18), 0.55, Color("#14111b"))
			_text("%" + str(int(round(float(I.chance) * 100.0))), Vector2(0, 4), 11, GOLD_HI, f)
	_xf()

func _pity() -> void:
	var a := _a(1.0, 0.3)
	if a <= 0.0: return
	var fs := UIK.font(false, 800, 0.06)
	var f := UIK.font(true, 900)
	var n: int = g.chests.pity_count(type)
	var PN := ChestSystem.pity_n(type)
	var x := 35.0
	_text(I18n.t("EFSANE GARANTİSİ"), Vector2(x, 514), 11, Color(TXT, 0.85 * a), fs, HORIZONTAL_ALIGNMENT_LEFT)
	_text(str(n) + "/" + str(PN), Vector2(x + 214, 514), 13, Color(GOLD_HI, a), f, HORIZONTAL_ALIGNMENT_RIGHT, -1.0, 4)
	_bar(Rect2(x, 520, 214, 11), float(n) / PN * _a(1.1, 0.7), Color("#ff7a2e"), a)
	var o := _odds_r()
	if _pressId == "odds": o = o.grow(-2)
	ComicSkin.button(self, o, Color(ComicSkin.STEEL, a), 10.0)
	var ol := I18n.t("OLASILIKLAR")
	_text(ol, o.get_center() + Vector2(0, 3), _fit(ol, fs, 11, o.size.x - 14), Color(TXT, a), fs)

func _buttons() -> void:
	var fb := UIK.font(true, 800, 2.0)
	var t1 := maxf(0.85, btnT)
	for i in btns.size():
		var B: Dictionary = btns[i]
		var u := (t - t1 - i * 0.07) / 0.32
		if u <= 0.0: continue
		var ba := minf(1.0, u * 3.0)
		var gold2: bool = B.kind == "gold"
		var bs := 0.7 + 0.3 * _ease_back(u) if u < 1.0 else (1.0 + 0.018 * sin((t - t1) * 4.2) if gold2 else 1.0)
		if _pressId == "b" + str(i): bs = 0.95
		var r: Rect2 = B.r
		r = Rect2(r.get_center() - r.size * bs * 0.5, r.size * bs)
		if gold2: ComicSkin.nine(self, "glow", r.grow(2), 1.1, Color(GOLD, (0.28 + 0.25 * sin((t - t1) * 4.2)) * ba))
		ComicSkin.button(self, r, Color(ComicSkin.GOLD if gold2 else ComicSkin.STEEL, ba), 15.0)
		if gold2: ComicSkin.sweep(self, r, t, 2.6, 0.26 * ba)
		var lab := I18n.t(B.label)
		var cost := str(int(g.chests.skip_cost_for(slot))) if B.get("gem", false) else ""
		var icw := 0.0
		var sz := 25 if gold2 else 17
		var cw := 0.0
		if cost != "":
			cw = fb.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			icw = cw + 50.0
		elif B.get("ad", false): icw = 26.0
		sz = _fit(lab, fb, sz, r.size.x - 34 - icw)
		var lw := fb.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var x0 := r.get_center().x - (lw + icw) * 0.5
		var by := r.get_center().y + sz * 0.33 - 1.0
		if B.get("ad", false):
			var pc := Vector2(x0 + 8, r.get_center().y - 1.5)
			draw_colored_polygon(PackedVector2Array([pc + Vector2(-6, -8), pc + Vector2(8, 0), pc + Vector2(-6, 8)]), Color(GOLD, ba))
			x0 += icw
		_text(lab, Vector2(x0, by), sz, Color(1, 1, 1, ba), fb, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 5)
		if cost != "":
			draw_texture_rect(_gem, Rect2(x0 + lw + 14, r.get_center().y - 15, 28, 28), false, Color(1, 1, 1, ba))
			_text(cost, Vector2(x0 + lw + 46, by), sz, Color(1, 1, 1, ba), fb, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 5)

## 3B sandığın önünde kalanlar: şok halkası, zincir, kurdele, kıvılcım
func _draw_top() -> void:
	ComicSkin.xf = _m
	for R in _rings:
		var k: float = (t - float(R.t0)) / 0.55
		top.draw_set_transform_matrix(_m * Transform2D(0, Vector2(1, 0.34), 0, GROUND))
		var rr: float = (30.0 + 190.0 * _ease_out(k)) * float(R.k)
		top.draw_arc(Vector2.ZERO, rr, 0, TAU, 56, Color(1, 0.96, 0.82, 1.0 - k), 12.0 * (1.0 - k) + 1.0, true)
		top.draw_arc(Vector2.ZERO, rr * 0.7, 0, TAU, 48, Color(col.lightened(0.3), 1.0 - k), 7.0 * (1.0 - k) + 1.0, true)
		top.draw_set_transform_matrix(_m)
		ComicSkin.soft(top, GROUND + Vector2(0, -60), Vector2(190, 170) * (0.6 + k * 0.6), Color(col.lightened(0.6), 0.7 * (1.0 - k) * (1.0 - k) * float(R.k)))
	top.draw_set_transform_matrix(_m)
	if _links.size() and t > 0.5:
		var fa := 1.0 if _break < 0.0 else clampf(1.4 - (t - _break) * 1.4, 0.0, 1.0)
		for L in _links:
			var u := (t - float(L.at) - 0.6) / 0.16      # halkalar sırayla şakırdayarak sarılır
			if u <= 0.0: continue
			_link(top, L, minf(1.0, u) * fa)
		if _break < 0.0:
			var pk := (t - 1.38) / 0.28
			if pk > 0.0: _padlock(top, Vector2(195, 214), lerpf(2.0, 1.0, _ease_back(pk)))
		top.draw_set_transform_matrix(_m)
	ComicSkin.ribbon(top, "rib_win", _m * _at(Vector2(195, 330), 0.76), I18n.t(str(CHEST_NAME.get(type, ""))), t - 0.4, 40)
	top.draw_set_transform_matrix(_m)
	for P in _sparks:
		var k := clampf(float(P.life) / float(P.l0), 0.0, 1.0)
		top.draw_line((P.p as Vector2) - (P.v as Vector2) * 0.04, P.p, Color(P.c, k), 3.4 * k + 0.5, true)
	if _openAt >= 0.0:
		var ou := clampf((t - _openAt) / 0.42, 0.0, 1.0)
		ComicSkin.soft(top, Vector2(195, 205), Vector2(260, 260) * (0.4 + ou), Color(1, 0.96, 0.85, ou * ou))
	ComicSkin.xf = Transform2D.IDENTITY
	top.draw_set_transform_matrix(Transform2D.IDENTITY)

# ── dokunma ──
func _what(p: Vector2) -> String:
	if _close_r().grow(10).has_point(p): return "x"
	if t > btnT + 0.25 and t > 0.6:
		for i in btns.size():
			if (btns[i].r as Rect2).grow(4).has_point(p): return "b" + str(i)
		if _odds_r().grow(7).has_point(p): return "odds"
	if Rect2(75, 90, 240, 205).has_point(p): return "chest"
	return "card" if _card().has_point(p) else "out"

func handle(ev: InputEvent) -> bool:
	var pressed := false
	var pos := Vector2.ZERO
	if ev is InputEventScreenTouch: pressed = ev.pressed; pos = ev.position
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT: pressed = ev.pressed; pos = ev.position
	else: return ev is InputEventScreenDrag or ev is InputEventMouseMotion
	if closing or _openAt >= 0.0: return true
	var w := _what(_m.affine_inverse() * (get_global_transform_with_canvas().affine_inverse() * pos))
	if pressed:
		_pressId = w
		if w == "chest": poke()
		return true
	var was := _pressId
	_pressId = ""
	if was != w: return true
	if w == "x" or (w == "out" and t > 0.3):
		g.audio.play("click"); scr.close()
	elif w == "odds":
		g.audio.play("click"); g.ui.show_odds(type)
	elif w.begins_with("b"): (btns[int(w.substr(1))].cb as Callable).call()
	return true
