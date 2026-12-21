class_name ScrBless
extends Node2D
## SUNAK SEÇİMİ: tapınak sahnesi (assets/ui/altar/bg) + üç resimli armağan kartı.
## Kristal parlar → kartlar kristalden fırlayıp yerlerine döner → dokunulan kart öne büyür,
## diğerleri küle döner, mühür vurulur → 1,05 sn sonra seçim bildirilir ve perde kalkar.
## Kart gövdesi ve yazılar bir kez çizilir; her kare yalnız ışık katmanı (_fx) yenilenir.

var g
var opt := {}
var list: Array = []
var cb: Callable
var done := false
var _t := 0.0
var _pickAt := -1.0
var _outAt := -1.0
var _picked := -1
var _press := -1
var _pressIdx := -1
var _bg: Node2D
var _fx: Node2D            # toplamalı ışık: huzme, toz, kart hâlesi
var _top: Node2D           # başlık + mühür
var _cards: Array = []     # [{node, b, i, col, home, rot}]
var _W := 390.0
var _H := 844.0
var CW := 116.0
var CH := 272.0
var _tex: Texture2D        # arka plan (çizim komutu dokuyu tutmaz)
var _hudVis := true
var _gem := Vector2.ZERO   # arka plandaki kristalin ekrandaki yeri
const ART := "res://assets/ui/altar/"
const PLUS := Color("#46d67a")
const MINUS := Color("#ff5a62")

func _init(game) -> void:
	g = game
	name = "Bless"
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func show_pick(l: Array, on_pick: Callable, o = null) -> void:
	_clear()
	if l == null or l.is_empty():
		if on_pick.is_valid(): on_pick.call(null)
		return
	list = l.slice(0, 3)
	cb = on_pick
	opt = o if o is Dictionary else {}
	done = false
	_pickAt = -1.0; _outAt = -1.0; _picked = -1; _press = -1; _pressIdx = -1
	_t = 0.0
	modulate.a = 0.0
	_build()
	visible = true
	_hudVis = g.ui.hud.visible
	g.ui.hud.visible = false       # sahne temiz: savaş göstergeleri kapalı
	g.audio.play("reveal")

func _clear() -> void:
	for C in _cards: (C.node as Node).queue_free()
	_cards.clear()
	for n in [_bg, _fx, _top]:
		if n: (n as Node).queue_free()
	_bg = null; _fx = null; _top = null; _tex = null

static func _col(b: Dictionary) -> Color:
	match str(b.get("id", "")):
		"blood": return Color("#e0283a")
		"spring": return Color("#1fae6a")
		"duel": return Color("#e59a1e")
	return Color(str(b.get("col", "#d8a24a")))

func _build() -> void:
	var vs := UIK.ui_size(get_viewport())
	_W = vs.x; _H = vs.y
	var SR := UIK.screen_rect(self)
	_tex = load(ART + "bg.webp")
	_bg = Node2D.new()
	_bg.draw.connect(_draw_bg.bind(SR))
	add_child(_bg)
	_fx = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx.material = add
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	var n := list.size()
	var gap := 9.0
	CW = minf(132.0, (minf(_W, 430.0) - 24.0 - gap * (n - 1)) / maxf(2.4, n))
	CH = CW * 2.36
	var total := n * CW + (n - 1) * gap
	var cy := _H * 0.60
	for i in n:
		var b: Dictionary = list[i]
		var col := _col(b)
		var nd := Node2D.new()
		var tex: Texture2D = null
		var p := ART + str(b.get("id", "")) + ".webp"
		if ResourceLoader.exists(p): tex = load(p)
		nd.draw.connect(_draw_card.bind(nd, col, tex))
		add_child(nd)
		_card_text(nd, b, col)
		nd.scale = Vector2.ZERO
		var home := Vector2(_W * 0.5 - total * 0.5 + CW * 0.5 + i * (CW + gap), cy)
		_cards.append({"node": nd, "b": b, "i": i, "col": col, "home": home, "rot": (i - (n - 1) * 0.5) * 0.035})
	_top = Node2D.new()
	_top.draw.connect(_draw_top)
	add_child(_top)

func _label(p: Node2D, s: String, y: float, w: float, sz: float, col: Color, disp := false, fit := false) -> UIText:
	var t := UIText.new()
	t.style(disp, 1000 if disp else 800, sz, 0.2, col, UIK.ink_stroke(1.4, 1.6))
	t.align = 0.5
	t.wrap_w = w
	t.nowrap = fit
	t.line_h = sz * 1.16
	t.text = s
	if fit:
		while t.text_width() > w and t.size_px > 10.0: t.size_px -= 0.5
	t.size = Vector2(w, sz * 1.2)
	t.position = Vector2(-w * 0.5, y)
	p.add_child(t)
	return t

## artı/eksi kutuları: metin kutunun ortasına yerleşir, sığmazsa küçülür
func _card_text(nd: Node2D, b: Dictionary, col: Color) -> void:
	var k := CW / 116.0
	_label(nd, str(b.get("name", "")), _y_name() - 11.0 * k, CW - 16.0, 17.0 * k, Color.WHITE, true, true)
	for q in [["plus", _y_plus()], ["minus", _y_minus()]]:
		var t := _label(nd, _tr(str(b.get(q[0], ""))).replace(" · ", "\n"), 0.0, CW - 18.0, 12.5 * k, Color.WHITE)
		while (t.line_count() > 2 or _max_w(t) > CW - 18.0) and t.size_px > 9.5:
			t.size_px -= 0.5; t.line_h = t.size_px * 1.16
		t.position.y = float(q[1]) + 4.0 * k - t.line_h * t.line_count() * 0.5
func _max_w(t: UIText) -> float:
	var m := 0.0
	for s in t.lines(): m = maxf(m, t.text_width(s))
	return m
func _y_name() -> float: return -CH * 0.5 + CW * 1.24
func _y_plus() -> float: return -CH * 0.5 + CW * 1.24 + CH * 0.17
func _y_minus() -> float: return CH * 0.5 - CH * 0.115

static func _rr(R: Rect2, r: float, seg := 5) -> PackedVector2Array:
	var P := PackedVector2Array()
	for c in [[R.end.x - r, R.position.y + r, -PI / 2], [R.end.x - r, R.end.y - r, 0.0], [R.position.x + r, R.end.y - r, PI / 2], [R.position.x + r, R.position.y + r, PI]]:
		for i in seg + 1:
			var a: float = c[2] + PI / 2 * i / seg
			P.append(Vector2(c[0] + cos(a) * r, c[1] + sin(a) * r))
	return P
## dikey degrade dolgulu yuvarlak kutu
static func _grad(d: CanvasItem, R: Rect2, r: float, top: Color, bot: Color) -> void:
	var P := _rr(R, r)
	var K := PackedColorArray()
	for v in P: K.append(top.lerp(bot, clampf((v.y - R.position.y) / R.size.y, 0.0, 1.0)))
	d.draw_polygon(P, K)

func _draw_card(nd: Node2D, col: Color, tex: Texture2D) -> void:
	var R := Rect2(-CW * 0.5, -CH * 0.5, CW, CH)
	var hue := Color.from_hsv(col.h, col.s, minf(1.0, col.v * 1.1))
	ComicSkin.soft(nd, Vector2(0, 12), Vector2(CW * 0.86, CH * 0.62), Color(0, 0, 0, 0.75))
	# kalın gövde: mürekkep → altta koyu kalınlık → renkli eğimli çerçeve
	_grad(nd, Rect2(R.position + Vector2(-3, -3), R.size + Vector2(6, 11)), 17, ComicSkin.INK, ComicSkin.INK)
	_grad(nd, Rect2(R.position + Vector2(0, 5), R.size), 15, hue.darkened(0.55), hue.darkened(0.7))
	_grad(nd, R, 15, hue.lightened(0.42), hue.darkened(0.28))
	var I := R.grow(-4.5)
	_grad(nd, I.grow(1.2), 12, Color(0, 0, 0, 0.75), Color(0, 0, 0, 0.75))
	_grad(nd, I, 11, hue.darkened(0.72).lerp(ComicSkin.COAL, 0.3), Color("#0d0b12"))
	# resim: üst köşeleri yuvarlak, altı gövdeye eriyen pencere
	var A := Rect2(I.position, Vector2(I.size.x, CW * 1.22))
	if tex:
		var P := _rr(A, 11)
		var uv := PackedVector2Array()
		var kv := PackedColorArray()
		var ts := tex.get_size()
		var sc := maxf(A.size.x / ts.x, A.size.y / ts.y)
		for v in P:
			var q := v - A.get_center()
			uv.append(Vector2(0.5 + q.x / (ts.x * sc), 0.5 + q.y / (ts.y * sc)))
			kv.append(Color.WHITE)
		nd.draw_polygon(P, kv, uv, tex)
	var f := A.end.y - 34.0
	nd.draw_polygon(PackedVector2Array([Vector2(I.position.x, f), Vector2(I.end.x, f), Vector2(I.end.x, A.end.y + 1), Vector2(I.position.x, A.end.y + 1)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.05, 0.04, 0.07, 1), Color(0.05, 0.04, 0.07, 1)]))
	# isim levhası (karttan taşan)
	var N := Rect2(-CW * 0.5 - 3.0, _y_name() - CW * 0.13, CW + 6.0, CW * 0.26)
	_grad(nd, Rect2(N.position + Vector2(-2, -2), N.size + Vector2(4, 8)), 9, ComicSkin.INK, ComicSkin.INK)
	_grad(nd, Rect2(N.position + Vector2(0, 3), N.size), 8, hue.darkened(0.6), hue.darkened(0.6))
	_grad(nd, N, 8, hue.lightened(0.12), hue.darkened(0.25))
	_grad(nd, Rect2(N.position + Vector2(3, 2), Vector2(N.size.x - 6, N.size.y * 0.4)), 5, Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.08))
	# kazanç / bedel kutuları
	var h := CH * 0.185
	for q in [[_y_plus(), PLUS, true], [_y_minus(), MINUS, false]]:
		var c: Color = q[1]
		var none: bool = not q[2] and str(list[_idx(nd)].get("minus", "")) == "Bedel yok"
		if none: c = Color("#8d8a98")
		var B := Rect2(-CW * 0.5 + 9, float(q[0]) - h * 0.5, CW - 18, h)
		_grad(nd, B, 8, c.darkened(0.74), c.darkened(0.82))
		nd.draw_style_box(ComicSkin.sb_raw(Color(0, 0, 0, 0), 8, 1.5, Color(c, 0.55)), B)
		var m := Vector2(0, B.position.y)
		nd.draw_circle(m, 8.5, ComicSkin.INK, true, -1.0, true)
		nd.draw_circle(m, 7.0, c.darkened(0.12), true, -1.0, true)
		nd.draw_rect(Rect2(m.x - 4, m.y - 1.2, 8, 2.4), Color.WHITE)
		if q[2]: nd.draw_rect(Rect2(m.x - 1.2, m.y - 4, 2.4, 8), Color.WHITE)

func _idx(nd: Node2D) -> int:
	for C in _cards:
		if C.node == nd: return C.i
	return 0

func _draw_bg(SR: Rect2) -> void:
	_bg.draw_rect(SR, Color("#0b0911"))
	var tex := _tex
	var ts := tex.get_size()
	var k := maxf(SR.size.x / ts.x, SR.size.y / ts.y)
	var sz := ts * k
	var o := Vector2(SR.get_center().x - sz.x * 0.5, SR.position.y)
	_bg.draw_texture_rect(tex, Rect2(o, sz), false)
	_gem = o + sz * Vector2(0.5, 0.26)
	# kart bölgesi koyulaşır: gözler kartlarda
	var y0 := SR.position.y + SR.size.y * 0.30
	var y1 := SR.position.y + SR.size.y * 0.52
	var z := Color(0.03, 0.02, 0.05, 0.0); var d := Color(0.03, 0.02, 0.05, 0.62)
	_bg.draw_polygon(PackedVector2Array([Vector2(SR.position.x, y0), Vector2(SR.end.x, y0), Vector2(SR.end.x, y1), Vector2(SR.position.x, y1)]), PackedColorArray([z, z, d, d]))
	_bg.draw_rect(Rect2(SR.position.x, y1, SR.size.x, SR.end.y - y1), d)

func _draw_fx() -> void:
	var e := clampf(_t / 0.5, 0.0, 1.0)
	# kristal: dönen huzme + nabız
	var pk := clampf((_t - _pickAt) / 0.5, 0.0, 1.0) if _pickAt >= 0.0 else 0.0
	var burst := maxf(0.0, 1.0 - absf(_t - 0.22) / 0.3) + sin(pk * PI) * 0.8
	ComicSkin.beams(_fx, _gem, 170.0 + 90.0 * burst, Color(1.0, 0.72, 0.32, (0.13 + 0.25 * burst) * e), _t * 0.12, 11)
	ComicSkin.soft(_fx, _gem, Vector2(90, 110) * (1.0 + 0.08 * sin(_t * 2.6) + burst * 0.6), Color(1.0, 0.62, 0.24, 0.20 * e))
	# kart hâleleri
	for C in _cards:
		var nd: Node2D = C.node
		if nd.scale.x < 0.2: continue
		var a := 0.30 + 0.10 * sin(_t * 2.4 + C.i * 1.7)
		if _pickAt >= 0.0: a = (0.75 if C.i == _picked else 0.30 * (1.0 - pk * 2.0))
		if a <= 0.0: continue
		ComicSkin.soft(_fx, nd.position, Vector2(CW * 0.95, CH * 0.66) * nd.scale.x, Color(C.col, a))
		if C.i == _picked: ComicSkin.beams(_fx, nd.position, 330.0 * pk, Color(C.col, 0.38), _t * 0.35, 13)
	# yükselen ışık tozu
	for i in 22:
		var ph := fmod(_t * (0.05 + 0.04 * fmod(i * 0.37, 1.0)) + i * 0.137, 1.0)
		var p := Vector2(fmod(i * 97.3, _W) + sin(_t * 0.8 + i) * 10.0, _H * (1.03 - ph * 0.95))
		var s := 3.0 + 4.0 * fmod(i * 0.61, 1.0)
		ComicSkin.soft(_fx, p, Vector2(s, s), Color(1.0, 0.75, 0.42, 0.75 * sin(ph * PI)))

func _draw_top() -> void:
	ComicSkin.ribbon(_top, "rib_win", Transform2D(0, Vector2(0.80, 0.80), 0, Vector2(_W * 0.5, _H * 0.355)), _tr(str(opt.get("k", "SUNAK"))), _t - 0.1, 44)
	var a := clampf((_t - 0.45) / 0.3, 0.0, 1.0) * (1.0 if _pickAt < 0.0 else clampf(1.0 - (_t - _pickAt) * 5.0, 0.0, 1.0))
	var f := UIK.font(false, 800)
	var s := _tr("Bir armağan seç")
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var by := _H * 0.60 + CH * 0.5 + 44.0
	_top.draw_style_box(ComicSkin.sb_raw(Color(0.03, 0.02, 0.05, 0.72 * a), 14), Rect2(_W * 0.5 - w * 0.5 - 18, by - 19, w + 36, 28))
	_top.draw_string(f, Vector2(_W * 0.5 - w * 0.5, by), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.92, 0.78, a))
	# seçim: şok halkası
	if _pickAt >= 0.0:
		var k := clampf((_t - _pickAt - 0.12) / 0.45, 0.0, 1.0)
		if k > 0.0 and k < 1.0:
			_top.draw_arc(Vector2(_W * 0.5, _H * 0.56), 60.0 + 260.0 * k, 0, TAU, 56, Color(1, 0.95, 0.85, (1.0 - k) * 0.8), 9.0 * (1.0 - k) + 1.0, true)

func _tr(s: String) -> String: return I18n.t(s) if I18n.lang != "tr" else s

static func _back(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 + 2.4 * pow(u - 1.0, 3.0) + 1.4 * pow(u - 1.0, 2.0)

var _hp := -2.0
func _process(dt: float) -> void:
	if not visible: return
	_t += dt
	# geliştirici: humanpick=sn — ekran gerçekten açılır, sn sonra ilk seçenek seçilir
	if _hp == -2.0:
		_hp = -1.0
		for u in OS.get_cmdline_user_args():
			if u.begins_with("humanpick="): _hp = float(u.substr(10))
	if _hp >= 0.0 and _t >= _hp and not done: _pick(0)
	if _outAt < 0.0: modulate.a = clampf(_t / 0.2, 0.0, 1.0)
	_fx.queue_redraw()
	if _t < 2.0 or _pickAt >= 0.0 or fmod(_t, 3.0) < 1.6: _top.queue_redraw()
	for C in _cards:
		var nd: Node2D = C.node
		var home: Vector2 = C.home
		if _pickAt < 0.0:
			# kristalden fırlayış: yay çizerek yerine oturur
			var u := clampf((_t - 0.28 - C.i * 0.11) / 0.42, 0.0, 1.0)
			var k := _back(u)
			nd.position = _gem.lerp(home, k) + Vector2(0, -46.0 * sin(u * PI))
			if u >= 1.0: nd.position.y += sin(_t * 1.8 + C.i * 1.1) * 3.0
			var want := 0.94 if (_pressIdx == C.i and _press >= 0) else 1.0
			C.sq = lerpf(float(C.get("sq", 1.0)), want, minf(1.0, dt * 22.0))
			nd.scale = Vector2.ONE * k * C.sq
			nd.rotation = C.rot + (1.0 - u) * (1.3 if C.i % 2 else -1.3)
			nd.visible = u > 0.0
		else:
			var kp := clampf((_t - _pickAt) / 0.34, 0.0, 1.0)
			if C.i == _picked:
				var kb := _back(kp)
				nd.z_index = 1
				nd.position = home.lerp(Vector2(_W * 0.5, _H * 0.56), kb)
				nd.scale = Vector2.ONE * lerpf(1.0, 1.42, kb)
				nd.rotation = lerpf(C.rot, 0.0, kp)
			else:
				nd.modulate = Color(1.0 - kp * 0.7, 1.0 - kp * 0.75, 1.0 - kp * 0.7, 1.0 - kp)
				nd.position = home + Vector2(0, 90.0 * kp * kp)
				nd.scale = Vector2.ONE * (1.0 - 0.25 * kp)
	if _pickAt >= 0.0 and _outAt < 0.0 and _t - _pickAt >= 1.05:
		_outAt = _t
		g.ui.hud.visible = _hudVis
		g.audio.play(str(opt.get("endSnd", "start")))
		if cb.is_valid(): cb.call(list[_picked])
	if _outAt >= 0.0:
		modulate.a = 1.0 - clampf((_t - _outAt) / 0.25, 0.0, 1.0)
		if _t - _outAt >= 0.27:
			visible = false
			_clear()

func _pick(i: int) -> void:
	if done: return
	done = true
	_picked = i
	_pickAt = _t
	g.audio.play("bless")

func _card_at(pos: Vector2) -> int:
	for C in _cards:
		var lp: Vector2 = (C.node as Node2D).get_global_transform_with_canvas().affine_inverse() * pos
		if Rect2(-CW * 0.5, -CH * 0.5, CW, CH).grow(4.0).has_point(lp): return int(C.i)
	return -1

func _input(ev: InputEvent) -> void:
	if not visible or not (ev is InputEventScreenTouch or ev is InputEventScreenDrag): return
	get_viewport().set_input_as_handled()     # perde: dokunuş oyuna geçmez
	if done or _t < 0.7 or not (ev is InputEventScreenTouch): return
	var s := ev as InputEventScreenTouch
	if s.pressed:
		_press = s.index
		_pressIdx = _card_at(s.position)
	elif s.index == _press:
		_press = -1
		var i := _card_at(s.position)
		if i >= 0 and i == _pressIdx: _pick(i)
		_pressIdx = -1
