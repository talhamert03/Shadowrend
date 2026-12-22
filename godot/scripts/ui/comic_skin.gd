class_name ComicSkin
extends RefCounted
## Borderlands çizgi roman KAPLAMASI: yakalanan (web) katmanların düzeni, metinleri ve dokunma
## alanları aynen kalır; seçilen kutuların görüntüsü (arka plan, gölge, ::before/::after)
## gizlenir ve yerine yerel çizim gelir — kalın mürekkep kontur, ofset mürekkep gölge, düz
## doygun renk, üst parıltı çizgisi, yarım ton, aksiyon ışınları. Metinler Bangers + mürekkep.
## Ana menü kabuğu (üst çubuk, alt menü, zemin) ve SAVAŞ sayfası burada boyanır.

const INK := Color(0.05, 0.03, 0.07)
const YEL := Color("#f6cf74")
const ORANGE := Color("#e0a040")
const PAPER := Color("#fbf1dc")
const NIGHT := Color("#121019")

# ── PALET: kömür zemin + altın metal + kızıl vurgu. Başka renk yalnız nadirlik ve mücevherde. ──
const COAL := Color("#2a2734")       # panel
const COAL2 := Color("#1d1b25")      # iç kutu
const GOLD := Color("#f0b23c")       # ana eylem (al, aç, satın al)
const CRIMSON := Color("#c4162b")    # savaş, seçili, tehlike
const STEEL := Color("#4b4759")      # ikincil eylem
const DIM := Color("#38343f")        # pasif
const TONES := {"gold": GOLD, "red": CRIMSON, "steel": STEEL, "dim": DIM, "coal": COAL}

# ═════════════ KİT (tools/ui/gen_kit.py atlası) ═════════════
const KIT := {"btn": Vector2i(0, 0), "btn_gloss": Vector2i(1, 0), "rim": Vector2i(2, 0), "glow": Vector2i(3, 0),
	"panel": Vector2i(0, 1), "panel_gloss": Vector2i(1, 1), "rim_thin": Vector2i(2, 1), "inset": Vector2i(3, 1)}
static var _kit: Texture2D
static func kit() -> Texture2D:
	if _kit == null: _kit = load("res://assets/ui/kit/kit.png")
	return _kit

## kit parçasını r kutusuna (görünen kenar) çiz; s = ölçek (1 → 14 px köşe)
## çağıranın kendi dönüşümü varsa (ölçekli çizim) nine()'dan önce xf'e yazılır, sonra sıfırlanır
static var xf := Transform2D.IDENTITY
static func nine(d: CanvasItem, id: String, r: Rect2, s := 1.0, tint := Color.WHITE) -> void:
	s = minf(s, minf(r.size.x, r.size.y) / 41.0)
	if s <= 0.01: return
	var g: Vector2i = KIT[id]
	var src := Rect2(g.x * 220.0, g.y * 232.0, 216.0, 228.0)
	var k := s / 3.0
	var q := Rect2((r.position - Vector2(8, 6) * s) / k, (r.size + Vector2(16, 20) * s) / k)
	d.draw_set_transform_matrix(xf * Transform2D(Vector2(k, 0), Vector2(0, k), Vector2.ZERO))
	RenderingServer.canvas_item_add_nine_patch(d.get_canvas_item(), q, src, kit().get_rid(), Vector2(84, 78), Vector2(84, 102),
		RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, tint)
	d.draw_set_transform_matrix(xf)

## yumuşak ışık diski / kıvılcım yıldızı
static func soft(d: CanvasItem, c: Vector2, r: Vector2, col: Color) -> void:
	d.draw_texture_rect_region(kit(), Rect2(c - r, r * 2.0), Rect2(0, 464, 128, 128), col)
static func glint(d: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	d.draw_texture_rect_region(kit(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(132, 464, 128, 128), col)

## koyu / kızıl tonlarda parlaklık kısılır: beyaz kaplama rengi pembeye çalmasın
static func _gloss(c: Color) -> float:
	return clampf(0.42 + c.get_luminance() * 0.95, 0.42, 1.0)

## parlak düğme gövdesi
static func button(d: CanvasItem, r: Rect2, col: Color, rad := 14.0, gold_rim := false) -> void:
	var s := rad / 14.0
	var w := Color(1, 1, 1, col.a)
	nine(d, "btn", r, s, col)
	nine(d, "btn_gloss", r, s, Color(1, 1, 1, col.a * _gloss(col)))
	if gold_rim: nine(d, "rim", r, s, w)

## parıltı süpürmesi (düğme üstünde kayan eğik ışık)
static func sweep(d: CanvasItem, r: Rect2, t: float, period := 3.0, a := 0.32) -> void:
	var ks := fmod(t, period) / 0.65
	if ks >= 1.0: return
	var x := lerpf(r.position.x - 60, r.end.x + 10, ks)
	var y0 := r.position.y + 4.0
	var y1 := r.end.y - 8.0
	var lean := (y1 - y0) * 0.45
	var box := PackedVector2Array([Vector2(r.position.x + 5, y0), Vector2(r.end.x - 5, y0), Vector2(r.end.x - 5, y1), Vector2(r.position.x + 5, y1)])
	for w in [[0.0, 30.0], [38.0, 8.0]]:
		var q := PackedVector2Array([Vector2(x + w[0], y1), Vector2(x + w[0] + w[1], y1), Vector2(x + w[0] + w[1] + lean, y0), Vector2(x + w[0] + lean, y0)])
		for c in Geometry2D.intersect_polygons(q, box):
			if c.size() >= 3: d.draw_colored_polygon(c, Color(1, 1, 1, a))

# ── kurdele / yıldız / madalyon parçaları (tools/ui/gen_end.py) ──
const PART := {"rib_win": Rect2(0, 0, 370, 124), "rib_lose": Rect2(0, 126, 370, 124), "star": Rect2(0, 252, 104, 104),
	"star0": Rect2(106, 252, 104, 104), "ring_win": Rect2(372, 0, 186, 186), "ring_lose": Rect2(372, 188, 186, 186)}
static var _end: Texture2D
static func part(d: CanvasItem, id: String, c: Vector2, col := Color.WHITE) -> void:
	if _end == null: _end = load("res://assets/ui/kit/end.png")
	var r: Rect2 = PART[id]
	d.draw_texture_rect_region(_end, Rect2(c - r.size * 0.5, r.size), Rect2(r.position * 3.0, r.size * 3.0), col)

static func _back(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 + 2.9 * pow(u - 1.0, 3.0) + 1.9 * pow(u - 1.0, 2.0)

## yay biçimli kurdele + harf harf zıplayan başlık (base: kurdele merkezi; t: gelişinden beri geçen süre)
static func ribbon(d: CanvasItem, id: String, base: Transform2D, title: String, t: float, size := 46) -> void:
	var u := t / 0.38
	if u <= 0.0: return
	var k := _back(u)
	base = base * Transform2D(0, Vector2(lerpf(0.35, 1.0, k), lerpf(0.8, 1.0, k)), 0, Vector2.ZERO)
	d.draw_set_transform_matrix(base)
	part(d, id, Vector2.ZERO, Color(1, 1, 1, minf(1.0, u * 4.0)))
	var f := UIK.font(true, 1000)
	var fs := size
	while fs > 14 and f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 262.0: fs -= 1
	var n := title.length()
	var X := PackedFloat32Array([0.0])
	for i in n: X.append(f.get_string_size(title.substr(0, i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	for pass_i in 2:
		for i in n:
			var cu := (t - 0.16 - i * 0.035) / 0.32
			if cu <= 0.0: continue
			var cw := X[i + 1] - X[i]
			var cx := X[i] + cw * 0.5 - X[n] * 0.5
			# bekleyişte harflerden dalga geçer
			var wv := maxf(0.0, sin(t * 2.2 - i * 0.4) - 0.86) * 22.0 if cu > 1.0 else 0.0
			var ck := _back(cu)
			d.draw_set_transform_matrix(base * Transform2D(22.0 * cx / 34225.0, Vector2(ck, ck), 0, Vector2(cx, 11.0 * pow(cx / 185.0, 2.0) - 13.0 - wv)))
			var o := Vector2(-cw * 0.5, fs * 0.355)
			var ca := minf(1.0, cu * 4.0)
			if pass_i == 0: d.draw_string_outline(f, o + Vector2(0, 3), title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 11, Color(0.05, 0.02, 0.05, ca))
			else: d.draw_string(f, o, title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, ca))
	d.draw_set_transform_matrix(xf)

## dönen ışık huzmeleri: tek ağ, merkezde parlak kenarda sönük
static func beams(d: CanvasItem, c: Vector2, r: float, col: Color, rot: float, n := 13) -> void:
	if col.a <= 0.0: return
	var V := PackedVector2Array()
	var K := PackedColorArray()
	var z := Color(col, 0.0)
	for i in n:
		var a0 := rot + i * TAU / n
		var a1 := a0 + TAU / n * 0.5
		V.append_array(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r]))
		K.append_array(PackedColorArray([col, z, z]))
	draw_tris(d, V, col, K)

## kutu çizici: düğüm boyu değişince (esneme, yuva büyümesi) kendini yeniden çizer;
## anim = her kare (nabız, parıltı)
class Drawer extends Node2D:
	var n: Lyr.N
	var fn: Callable
	var anim := false
	var watch := false      # boyutu sonradan değişen kutu (dolum çubuğu): izlemeye devam
	var t := 0.0
	var _sz := Vector2(-1, -1)
	func _process(dt: float) -> void:
		t += dt
		if anim or n.size != _sz:
			_sz = n.size
			queue_redraw()
		# durağan kutu: ilk 1,5 sn (yerleşim/esneme) izlenir, sonra kare başı çağrı yok
		if not anim and not watch and t > 1.5: set_process(false)
	func _draw() -> void:
		fn.call(self, n.size)

## katmandaki tüm kaplama çizicilerini yeniden çiz (yerleşim sonradan değişince)
static func refresh(root: Node) -> void:
	for d in root.find_children("*", "Node2D", true, false):
		if d is Drawer:
			(d as Drawer).queue_redraw()
			(d as Drawer).set_process(true)
			if not (d as Drawer).anim: (d as Drawer).t = minf((d as Drawer).t, 1.0)

# ═════════════ yardımcılar ═════════════

static func _is_deco(k: Lyr.N) -> bool:
	var key := String(k.d.get("key", ""))
	return String(k.d.get("kind", "el")) != "el" or key.contains("v59-sh") or key.ends_with("-sh")

## kutunun kendi görüntüsünü ve süslerini (::before/::after, gölge kopyası) gizle
static func strip(L: Lyr, n: Lyr.N, deco := true) -> void:
	if n == null: return
	if n.node:
		var ab := n.node.get_node_or_null("abtn")
		if ab: ab.free()
	n.d["_skin"] = true
	if n.img: n.img.visible = false
	if deco:
		for k in n.kids:
			if _is_deco(k): hide(L, k)

## kalıcı gizle (durum geçişleri — to_state — geri açmasın)
static func hide(L: Lyr, k: Lyr.N) -> void:
	k.d["_skinhide"] = true
	L.set_hidden(k, true)

## kutunun ALTINA (çocuklarının arkasına) çizici ekle
static func under(n: Lyr.N, fn: Callable, anim := false) -> Drawer:
	var d := Drawer.new()
	d.n = n
	d.fn = fn
	d.anim = anim
	n.node.add_child(d)
	var idx := 0
	if n.img and n.img.get_parent() == n.node: idx = n.img.get_index() + 1
	n.node.move_child(d, idx)
	return d

## kutunun ÜSTÜNE (çocuklarının önüne) çizici ekle
static func over(n: Lyr.N, fn: Callable, anim := false) -> Drawer:
	var d := Drawer.new()
	d.n = n
	d.fn = fn
	d.anim = anim
	n.node.add_child(d)
	return d

## TEMA (koyu kırmızı vurgu, nötr koyu zemin): arayüz dolgu renkleri tek noktada eşlenir.
## altın/turuncu/sarı → kan kırmızısı · yeşil/turkuaz → nötr koyu · bordo/pembe zemin → nötr gri-mor.
## Mor (gem, nadirlik), parlak kırmızı (uyarı) ve mavi korunur. Dokular (kahraman, sandık, harita) etkilenmez.
const THEME_ON := true
static func tc(c: Color) -> Color:
	if not THEME_ON or c.a <= 0.001: return c
	var h := c.h
	var s := c.s
	var v := c.v
	if s < 0.08: return c
	if h > 0.02 and h < 0.17 and s > 0.35:
		# sarı / turuncu → tek altın tonu
		return Color.from_hsv(0.112, clampf(s, 0.55, 0.74), clampf(v * 0.95, 0.0, 0.95), c.a)
	if h >= 0.17 and h < 0.45 and s > 0.28 and v > 0.5:
		# canlı yeşil (onay) → altın
		return Color.from_hsv(0.112, 0.68, clampf(v * 1.1, 0.0, 0.92), c.a)
	if h >= 0.17 and h < 0.70 and s > 0.15 and (v < 0.62 or s < 0.5):
		# yeşil / turkuaz / mavi zemin → kömür
		return Color.from_hsv(0.72, 0.20, clampf(v * 0.58, 0.10, 0.36), c.a)
	if (h >= 0.86 or h <= 0.02) and v < 0.42:
		return Color.from_hsv(0.72, 0.22, clampf(v * 0.8, 0.09, 0.26), c.a)
	if h >= 0.70 and h < 0.86 and v < 0.45:
		return Color.from_hsv(0.72, 0.22, clampf(v * 0.9, 0.09, 0.26), c.a)
	return c

static func sb_raw(c: Color, r: float, bw := 0.0, bc := INK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(r))
	if bw > 0.0:
		s.set_border_width_all(int(bw))
		s.border_color = bc
	s.anti_aliasing = true
	return s

static func sb(c: Color, r: float, bw := 0.0, bc := INK) -> StyleBoxFlat:
	c = tc(c)
	bc = tc(bc)
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(r))
	if bw > 0.0:
		s.set_border_width_all(int(bw))
		s.border_color = bc
	s.anti_aliasing = true
	return s

## panel: koyu dolgu → derin kömür panel (ince ışıklı kenar); canlı dolgu → parlak düğme gövdesi
static func panel(d: CanvasItem, r: Rect2, fill: Color, rad := 12.0, bw := 4.0, _drop := Vector2(3, 5), hi := true) -> void:
	var c := tc(fill)
	if c.v > 0.42 and c.a > 0.5:
		button(d, r, c, rad)
		return
	nine(d, "panel", r, rad / 14.0, c)
	if hi or bw > 0.0: nine(d, "panel_gloss", r, rad / 14.0)

## dikdörtgene kırpılı aksiyon ışınları
static func rays(d: CanvasItem, r: Rect2, c: Vector2, col: Color, n := 16, wdt := 0.11, inset := 3.0) -> void:
	col = tc(col)
	col.a *= 0.45
	var box := PackedVector2Array([r.position + Vector2(inset, inset), Vector2(r.end.x - inset, r.position.y + inset), r.end - Vector2(inset, inset), Vector2(r.position.x + inset, r.end.y - inset)])
	var R := r.size.length() * 1.2
	var V := PackedVector2Array()
	for i in n:
		var a := i * TAU / n
		var tri := PackedVector2Array([c, c + Vector2(cos(a - wdt), sin(a - wdt)) * R, c + Vector2(cos(a + wdt), sin(a + wdt)) * R])
		for q in Geometry2D.intersect_polygons(tri, box):
			if q.size() >= 3: _fan(V, q)
	draw_tris(d, V, col)

## yarım ton deseni kaldırıldı (düz, temiz yüzey); çağrı yerleri bozulmasın diye boş durur
static func halftone(_d: CanvasItem, _r: Rect2, _col: Color, _step := 8.0, _rows := 6, _r0 := 2.4) -> void:
	pass

# ── toplu çizim: Uyumluluk çizicisinde her çokgen/daire AYRI çizim çağrısıdır (birleştirilmez);
# yüzlerce nokta/ışın tek bir üçgen ağında tek çağrıyla çizilir ──
static func _fan(V: PackedVector2Array, q: PackedVector2Array) -> void:
	for i in range(1, q.size() - 1):
		V.append(q[0]); V.append(q[i]); V.append(q[i + 1])

static func _disc(V: PackedVector2Array, c: Vector2, r: float, seg: int) -> void:
	var p0 := c + Vector2(r, 0)
	for i in seg:
		var a := (i + 1) * TAU / seg
		var p1 := c + Vector2(cos(a), sin(a)) * r
		V.append(c); V.append(p0); V.append(p1)
		p0 = p1

## üçgen listesi → tek draw_mesh (tek renk); cols verilirse köşe başı renk
static func draw_tris(d: CanvasItem, V: PackedVector2Array, col: Color, cols := PackedColorArray()) -> void:
	if V.size() < 3: return
	if cols.is_empty():
		cols.resize(V.size())
		cols.fill(col)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	d.draw_mesh(m, null)
	# çizim komutu yalnız RID tutar: ağ, çizen düğümde saklanmazsa hemen silinir ("mesh is null").
	# Aynı karedeki çizimler birikir; yeni bir karede yeniden çizilince eskiler bırakılır.
	var f := Engine.get_frames_drawn()
	if int(d.get_meta("_tris_f", -1)) != f:
		d.set_meta("_tris_f", f)
		d.set_meta("_tris", [])
	(d.get_meta("_tris") as Array).append(m)

## yakalanan metni çizgi roman yazısına çevir (Bangers + mürekkep kontur)
static func font(n: Lyr.N, mul := 1.1, col = null, stroke := 1.6, drop := 2.0) -> void:
	if n == null or n.txt == null: return
	var t := n.txt
	var c: Color = t.color if col == null else col
	t.style(false, 1000, t.size_px * mul, maxf(0.4, t.ls * 0.5), c, UIK.ink_stroke(stroke, drop) if stroke > 0.0 else "")
	if n.txt_shadow: n.txt_shadow.visible = false
	t.material = null

## alt ağaçtaki tüm metinler
static func fonts(n: Lyr.N, mul := 1.1, col = null, stroke := 1.6) -> void:
	if n == null: return
	font(n, mul, col, stroke)
	for k in n.kids: fonts(k, mul, col, stroke)

# ═════════════ GENEL KAPLAMA (tüm yakalanan sayfa / pencereler) ═════════════
# Lyr.make her katmanı buradan geçirir: başlık yazıları (Cinzel) → Bangers + mürekkep;
# büyük bölüm kutuları (section / üst düzey geniş kutular) → mürekkep konturlu çizgi roman paneli.
# HUD ve ana menü kabuğu (kendi özel kaplaması var) hariç.

const AUTO_SKIP := ["hd_", "logo_title", "ftue_", "pause_chip", "cer_", "menu_"]
const ART_TAGS := ["img", "svg", "canvas", "i", "picture", "video"]

static func auto_on(name: String) -> bool:
	for p in AUTO_SKIP:
		if name.begins_with(p): return false
	return true

static func auto(L: Lyr) -> void:
	for n in L.nodes:
		if n.txt and n.txt.font_display and not n.d.get("_skin_f", false):
			n.d["_skin_f"] = true
			# koyu yazı (açık düğme üstünde) konturlanmaz — okunurluk
			var dark: bool = n.txt.color.get_luminance() < 0.4
			font(n, 1.0, null, 0.0 if dark else 1.3, 1.4)
	for n in L.nodes: bar(L, n)
	# sönük küçük gövde yazıları okunur olsun
	for n in L.nodes:
		if n.txt == null or n.txt.font_display or n.d.get("_skin_f", false): continue
		var lu: float = n.txt.color.get_luminance()
		if lu > 0.3 and lu < 0.66: n.txt.color = n.txt.color.lerp(Color(0.86, 0.84, 0.90, n.txt.color.a), 0.6)
	for n in L.nodes:
		if n.d.get("_skin", false): continue
		if n.size.x > 0.0:
			var tone := tone_of(L, n)
			if tone != "":
				_auto_btn(L, n, tone)
				continue
		if n.img and _is_section(L, n): _section(L, n)

## yakalanan ilerleme çubukları → koyu oyuk + altın dolum (dolum genişliği değişince kendini yeniler)
const BARS := ["bpb-bar", "tq-bar", "wsel-progress", "vc-track", "chp-track", "cs-prog"]
static func bar(L: Lyr, n: Lyr.N) -> void:
	if n.d.get("_bar", false) or String(n.d.get("kind", "el")) != "el": return
	var hit := false
	for c in String(n.d.get("key", "")).split(".", false):
		if BARS.has(c): hit = true
	if not hit: return
	n.d["_bar"] = true
	strip(L, n)
	under(n, func(d: Node2D, sz: Vector2):
		d.draw_style_box(sb_raw(Color("#0b0a10"), sz.y * 0.5 + 1.0), Rect2(Vector2(-1, -1), sz + Vector2(2, 2))))
	for k in n.kids:
		if _is_deco(k): continue
		if String(k.d.get("key", "")).contains("ticks"): continue
		strip(L, k)
		var b := under(k, func(d: Node2D, sz: Vector2):
			if sz.x < 1.0: return
			d.draw_style_box(sb_raw(GOLD, sz.y * 0.5), Rect2(Vector2.ZERO, sz))
			d.draw_rect(Rect2(sz.y * 0.4, 0.4, maxf(0.0, sz.x - sz.y * 0.8), sz.y * 0.32), Color(1, 1, 1, 0.42)))
		b.watch = true

# ── yakalanan düğmeler → parlak düğme ──
# altın = al / aç / satın al · kızıl = seçili, başla, tehlike · çelik = ikincil · dim = yapılamaz
const BTN_TONE := {
	"btn-primary": "gold", "btn-revive": "gold", "btn-ghost": "steel", "btn-ad": "steel", "cu-btn": "gold", "cd-select": "gold",
	"cd-selected": "dim", "evs-claim": "gold", "qx-claim": "gold", "qx-take": "gold", "sl-go": "red", "reroll-btn": "steel",
	"fb-cta": "gold", "dl-buy": "gold", "vc-price": "gold", "sp-price": "gold", "ex-cost": "gold", "event-battle": "red",
	"set-link": "coal", "set-danger": "red", "set-seg-b": "coal", "set-tab": "coal", "kz-tab": "coal", "ev2-tab": "coal", "kzd-chip": "coal",
	"odds-link": "coal", "kz-power": "coal", "kz-swap": "steel", "kz-pop": "steel", "mk-buy": "gold", "dl-off": "tag", "vc-tag": "tag", "sp-tag": "tag", "kz-plus": "tag", "kzd-no": "tag", "journey-back": "steel",
	"bpb-cta": "gold", "wsel-flag": "tag", "wsel-enter": "steel", "set-x": "close", "cd-close": "close", "bp-close": "close", "qx-x": "close", "dd-x": "close"}
const KC_TONE := {"no": "dim", "info": "coal", "out": "steel", "eq": "gold"}

static func tone_of(L: Lyr, n: Lyr.N) -> String:
	if String(n.d.get("kind", "el")) != "el": return ""
	var key := String(n.d.get("key", ""))
	if not key.contains("."): return ""
	var cls := key.split(".", false)
	var tone := ""
	for c in cls:
		if BTN_TONE.has(c): tone = BTN_TONE[c]
	if cls.has("kc-act"):
		for c in cls:
			if KC_TONE.has(c): tone = KC_TONE[c]
	if tone == "" or tone == "close" or tone == "tag": return tone
	if cls.has("on"): return "red"
	if cls.has("cant") or cls.has("off") or cls.has("disabled") or cls.has("wait"): return "dim"
	if cls.has("ad"): return "steel"
	if tone == "gold":
		var pn: Lyr.N = L.by_id.get(str(n.d.get("parent")))
		if pn:
			var pk := String(pn.d.get("key", ""))
			if pk.contains(".broke") or pk.contains(".cant") or pk.contains(".waiting") or pk.contains(".done"): return "dim"
	return tone

static func _auto_btn(L: Lyr, n: Lyr.N, tone: String) -> void:
	for k in n.kids:
		if k.img and _is_deco(k): hide(L, k)
	n.d["_skin"] = true
	if n.img: n.img.visible = false
	var big: bool = n.size.y >= 44.0 and n.size.x >= 130.0
	if tone == "close":
		for k in n.kids: hide(L, k)
		if n.txt: n.txt.visible = false
		var x := under(n, func(d: Node2D, sz: Vector2): close_btn(d, Rect2(sz * 0.5 - Vector2(17, 17), Vector2(34, 35))))
		x.name = "abtn"
		return
	if tone == "tag":
		# küçük etiket: düz altın hap, koyu yazı
		var td := under(n, func(d: Node2D, sz: Vector2): nine(d, "panel", Rect2(Vector2.ZERO, sz), sz.y * 0.4 / 14.0, GOLD))
		td.name = "abtn"
		td.material = L.clip_mat(n) if n.co else null
		var TT: Array = []
		_collect_text(n, TT)
		for q: Lyr.N in TT:
			q.d["_skin_f"] = true
			var qm = q.txt.material if q.co else null
			font(q, 1.0, Color("#24170a"), 0.0)
			q.txt.material = qm
		n.d["_btnl"] = true
		btn_layout(L, n)
		return
	var col: Color = TONES[tone]
	var shine: bool = tone in ["gold", "red"] and big
	var dr := under(n, func(d: Drawer, sz: Vector2):
		var r := Rect2(Vector2.ZERO, sz)
		var rad := clampf(sz.y * 0.3, 7.0, 15.0)
		if tone == "coal":
			nine(d, "panel", r, rad / 14.0, COAL.lightened(0.05))
			nine(d, "panel_gloss", r, rad / 14.0)
		else: button(d, r, col, rad, shine and tone == "red")
		if shine: sweep(d, r, d.t + n.pos.y * 0.01, 3.4, 0.28), shine)
	dr.name = "abtn"
	dr.material = L.clip_mat(n) if n.co else null
	var T: Array = []
	_collect_text(n, T)
	var fg := Color.WHITE
	if tone == "dim": fg = Color(1, 1, 1, 0.5)
	elif tone == "coal": fg = Color("#cfc8d8")
	# yazı düğmenin boyuna göre büyür (sığmazsa btn_layout küçültür)
	var mx := 0.0
	for t: Lyr.N in T: mx = maxf(mx, t.txt.size_px)
	var up := 1.0
	if mx > 0.0 and n.txt and T.size() == 1: up = clampf(clampf(n.size.y * 0.40, 11.0, 21.0) / mx, 1.0, 1.55)
	elif mx > 0.0 and mx < 11.0: up = 1.18
	for t: Lyr.N in T:
		var small: bool = t.txt.size_px < 11.0
		var c := fg
		if small and T.size() > 1: c = Color(fg, fg.a * 0.85)
		t.d["_skin_f"] = true
		var m = t.txt.material if t.co else null
		font(t, up, c, 0.0 if tone == "dim" else (1.0 if small else 1.5), 1.6)
		t.txt.material = m
	# koyu tek renk simgeler (oynat oku vb.) koyu düğmede kaybolmasın
	if tone in ["steel", "coal", "red"]:
		for k in n.kids:
			if k.img is Sprite2D and String(k.d.get("tag", "")) == "svg" and k.size.x <= 22.0: k.img.material = _white()
	n.d["_btnl"] = true
	btn_layout(L, n)

static var _wm: ShaderMaterial
static func _white() -> ShaderMaterial:
	if _wm == null:
		_wm = ShaderMaterial.new()
		_wm.shader = load("res://shaders/ui/white.gdshader")
	return _wm

static func close_btn(d: CanvasItem, r: Rect2) -> void:
	button(d, r, CRIMSON, 11.0)
	var c := r.get_center() + Vector2(0, -1.5)
	for w in [[7.0, INK], [3.6, Color.WHITE]]:
		for sg in [-1.0, 1.0]:
			d.draw_line(c - Vector2(5.5, 5.5 * sg), c + Vector2(5.5, 5.5 * sg), w[1], w[0], true)

## düğme içeriği (simge + yazılar): satırlara ayır, sığdır, tam ortala
static func btn_layout(L: Lyr, n: Lyr.N) -> void:
	var items: Array = []
	_leaves(n, items)
	if items.is_empty(): return
	var b0 := L._abs_of(n)
	var rows: Array = []      # [cy, [öğeler], yükseklik]
	for it: Lyr.N in items:
		var a := L._abs_of(it)
		var x := a.x
		var w := it.size.x
		var h := it.size.y
		var cy := a.y + h * 0.5
		if it.txt:
			w = it.txt.text_width()
			h = it.txt.line_h if it.txt.line_h > 0 else it.txt.size_px
			h *= it.txt.line_count()
			x += it.txt.position.x
			cy = a.y + it.txt.position.y + h * 0.5
		var put := false
		for R in rows:
			if absf(R[0] - cy) < maxf(5.0, minf(R[2], h) * 0.45):
				R[1].append([it, x, w])
				R[2] = maxf(R[2], h)
				put = true
				break
		if not put: rows.append([cy, [[it, x, w]], h])
	rows.sort_custom(func(p, q): return p[0] < q[0])
	var top: float = rows[0][0] - rows[0][2] * 0.5
	var bot: float = rows[-1][0] + rows[-1][2] * 0.5
	var dy := b0.y + n.size.y * 0.5 - 1.5 - (top + bot) * 0.5
	var inner := n.size.x - 14.0
	for R in rows:
		var its: Array = R[1]
		its.sort_custom(func(p, q): return p[1] < q[1])
		var multi := false
		for e in its:
			if (e[0] as Lyr.N).txt and (e[0] as Lyr.N).txt.line_count() > 1: multi = true
		if multi: continue
		var gap := 6.0 if its.size() > 1 else 0.0
		var tw := 0.0
		var iw := 0.0
		for e in its:
			if (e[0] as Lyr.N).txt: tw += e[2]
			else: iw += e[2]
		iw += gap * (its.size() - 1)
		var k := clampf((inner - iw) / maxf(1.0, tw), 0.5, 1.0)
		var x := b0.x + (n.size.x - (tw * k + iw)) * 0.5
		for e in its:
			var it: Lyr.N = e[0]
			var a := L._abs_of(it)
			if it.txt:
				if k < 0.995: it.txt.size_px *= k
				var h := it.txt.line_h if it.txt.line_h > 0 else it.txt.size_px
				it.txt.align = 0.0
				it.txt.wrap_w = e[2] * k + 1.0
				it.txt.position = Vector2(x - a.x, R[0] + dy - h * 0.5 - a.y)
				x += e[2] * k + gap
			else:
				L.move(it, it.pos + Vector2(x - a.x, R[0] + dy - it.size.y * 0.5 - a.y))
				x += e[2] + gap

static func _leaves(n: Lyr.N, out: Array) -> void:
	if n.txt and not n.hidden and n.txt.text != "": out.append(n)
	for k in n.kids:
		if k.hidden or _is_deco(k): continue
		var tag := String(k.d.get("tag", ""))
		var key := String(k.d.get("key", ""))
		if k.txt == null and (tag == "svg" or tag == "img" or key.begins_with(".stone") or key.begins_with(".coin") or key.begins_with(".ruby")):
			if k.size.x >= 6.0 and k.size.x <= 40.0: out.append(k)
		else: _leaves(k, out)

static func _depth(L: Lyr, n: Lyr.N) -> int:
	var k := 0
	var p = n.d.get("parent")
	while p != null:
		var pn: Lyr.N = L.by_id.get(str(p))
		if pn == null: break
		k += 1
		p = pn.d.get("parent")
	return k

static func _is_section(L: Lyr, n: Lyr.N) -> bool:
	if String(n.d.get("kind", "el")) != "el": return false
	var tag := String(n.d.get("tag", ""))
	if ART_TAGS.has(tag): return false
	if n.size.x >= 380.0 and n.size.y >= 700.0: return false        # tam ekran zemin / perde
	if tag == "section": return true
	var key := String(n.d.get("key", ""))
	if key.contains(".free-banner") or key.contains(".deal-card"): return true
	return n.size.x >= 280.0 and n.size.y >= 64.0 and _depth(L, n) <= 3 and tag in ["div", "article", "aside", "header", "li", "form"]

static func _section(L: Lyr, n: Lyr.N) -> void:
	strip(L, n)
	under(n, func(d: Node2D, sz: Vector2): plate(d, Rect2(Vector2.ZERO, sz)))

## bölüm paneli: kömür zemin, üstte ortası parlak ince altın çizgi
static func plate(d: CanvasItem, r: Rect2, rad := 16.0) -> void:
	nine(d, "panel", r, rad / 14.0, COAL)
	nine(d, "panel_gloss", r, rad / 14.0)
	gold_line(d, Vector2(r.get_center().x, r.position.y + 1.2), minf(r.size.x * 0.5 - rad, 130.0))

## tam ekran sayfa zemini: kömür degrade + tepede sönük kızıl sıcaklık
static func backdrop(d: CanvasItem, r: Rect2) -> void:
	var top := Color("#211d2a")
	var bot := Color("#0a090e")
	d.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, bot, bot]))
	soft(d, Vector2(r.get_center().x, r.position.y + r.size.y * 0.24), Vector2(r.size.x * 0.9, r.size.y * 0.34), Color(0.62, 0.10, 0.16, 0.22))

## sayfa başlık şeridi (y: alt kenar)
static func head_bar(d: CanvasItem, sr: Rect2, y: float) -> void:
	var a := Vector2(sr.position.x, sr.position.y)
	var b := Vector2(sr.end.x, y)
	d.draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([NIGHT, NIGHT, Color("#272330"), Color("#272330")]))
	d.draw_polygon(PackedVector2Array([Vector2(a.x, y), b, b + Vector2(0, 14), Vector2(a.x, y + 14)]), PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	gold_line(d, Vector2(sr.get_center().x, y), sr.size.x * 0.5)

## başlık süsü: yazının iki yanında altın çizgi + elmas
static func title_wings(d: CanvasItem, c: Vector2, half: float, reach := 46.0) -> void:
	for sg in [-1.0, 1.0]:
		var p := c + Vector2(sg * (half + 12.0), 0)
		d.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -4), p + Vector2(4, 0), p + Vector2(0, 4), p + Vector2(-4, 0)]), GOLD)

## (kaldırıldı) ince altın süs çizgisi — mobil oyunda çizgi değil kalın yüzey konuşur; çağrı yerleri dursun diye boş
static func gold_line(_d: CanvasItem, _c: Vector2, _half: float, _a := 0.95) -> void:
	pass

# ═════════════ ANA MENÜ KABUĞU ═════════════

static func skin_shell(L: Lyr) -> void:
	# zemin: kömür degrade + ortada sönük kızıl sıcaklık (durağan, tek çizim)
	var sky := L.find(".menu-sky")
	if sky:
		strip(L, sky)
		under(sky, func(d: Node2D, sz: Vector2):
			var top := Color("#1c1a24")
			var bot := Color("#0a090e")
			d.draw_polygon(PackedVector2Array([Vector2(-400, 0), Vector2(sz.x + 400, 0), Vector2(sz.x + 400, sz.y), Vector2(-400, sz.y)]),
				PackedColorArray([top, top, bot, bot]))
			soft(d, Vector2(sz.x * 0.5, sz.y * 0.36), Vector2(sz.x * 0.95, sz.y * 0.46), Color(0.62, 0.10, 0.16, 0.20))
			soft(d, Vector2(sz.x * 0.5, sz.y * 0.78), Vector2(sz.x * 0.8, sz.y * 0.2), Color(0.85, 0.5, 0.2, 0.07)))
	# üst çubuk
	var tb := L.find(".topbar")
	if tb:
		strip(L, tb)
		under(tb, func(d: Node2D, sz: Vector2):
			d.draw_rect(Rect2(-400, -200, sz.x + 800, sz.y + 200), NIGHT)
			halftone(d, Rect2(-400, 0, sz.x + 800, sz.y), Color(0, 0, 0, 0.25), 7.0, 6, 2.0)
			d.draw_polygon(PackedVector2Array([Vector2(-400, 0), Vector2(sz.x + 400, 0), Vector2(sz.x + 400, sz.y), Vector2(-400, sz.y)]),
				PackedColorArray([NIGHT, NIGHT, Color("#24202d"), Color("#24202d")]))
			d.draw_polygon(PackedVector2Array([Vector2(-400, sz.y), Vector2(sz.x + 400, sz.y), Vector2(sz.x + 400, sz.y + 12), Vector2(-400, sz.y + 12)]),
				PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
			gold_line(d, Vector2(sz.x * 0.5, sz.y), sz.x * 0.56))
	_skin_level(L)
	for c in L.find_all(".tb-cur"): _skin_cur(L, c)
	var dl := L.find_id("#tb-daily")
	if dl:
		strip(L, dl)
		under(dl, func(d: Node2D, sz: Vector2): button(d, Rect2(Vector2(1, 1), sz - Vector2(2, 1)), STEEL, 12))
	var dn := L.find_id("#tb-daily-n")
	if dn:
		strip(L, dn)
		under(dn, func(d: Node2D, sz: Vector2):
			var c := sz * 0.5
			d.draw_circle(c + Vector2(1, 2), sz.x * 0.62, INK)
			d.draw_circle(c, sz.x * 0.62, INK)
			d.draw_circle(c, sz.x * 0.62 - 2.5, Color("#e8322c")))
		font(dn, 1.25, Color.WHITE, 1.0, 1.0)
	var st := L.find_id("#btn-settings")
	if st:
		strip(L, st)
		under(st, func(d: Node2D, sz: Vector2): button(d, Rect2(Vector2(1, 1), sz - Vector2(2, 1)), STEEL, 12))
	_skin_dock(L)

static func _skin_level(L: Lyr) -> void:
	var lv := L.find_id("#tb-level")
	if lv == null: return
	for k in lv.kids:
		var key := String(k.d.key)
		if key.ends_with("::after") and k.img:
			k.d["_skin"] = true
			k.img.visible = false
	under(lv, func(d: Node2D, sz: Vector2):
		var c := sz * 0.5
		d.draw_circle(c + Vector2(2, 3), sz.x * 0.5 + 1, INK)
		d.draw_circle(c, sz.x * 0.5 + 1, INK)
		d.draw_circle(c, sz.x * 0.5 - 2, Color("#2a1838")))
	var star := L.find(".tbl-star")
	if star:
		strip(L, star)
		under(star, func(d: Node2D, sz: Vector2): ScrCeremony._star(d, sz * 0.5, sz.x * 0.62, sz.x * 0.44, 10, YEL, 2.0))
	var num := L.find_id("#tbl-num")
	if num: font(num, 1.25, INK, 0.0)

static func _skin_cur(L: Lyr, c: Lyr.N) -> void:
	strip(L, c)
	under(c, func(d: Node2D, sz: Vector2):
		var r := Rect2(Vector2(-4, 4), sz - Vector2(4, 8))
		nine(d, "inset", r, r.size.y * 0.5 / 14.0)
		nine(d, "panel_gloss", r, r.size.y * 0.5 / 14.0))
	var pl := L.find_in(c, ".tbc-plus")
	if pl:
		strip(L, pl)
		under(pl, func(d: Node2D, sz: Vector2):
			var cc := sz * 0.5
			var R := sz.x * 0.62
			button(d, Rect2(cc - Vector2(R, R), Vector2(R, R) * 2.0), GOLD, 7.0)
			d.draw_rect(Rect2(cc.x - 4.5, cc.y - 2.4, 9, 2.8), INK)
			d.draw_rect(Rect2(cc.x - 1.4, cc.y - 5.5, 2.8, 9), INK))
		for k in pl.kids: hide(L, k)
	for k in c.kids:
		if k.txt: font(k, 1.2, Color.WHITE, 1.6, 2.0)

static func _skin_dock(L: Lyr) -> void:
	var dock := L.find(".dock")
	if dock == null: return
	strip(L, dock)
	# alt menü: kömür degrade şerit, üstte sönen altın çizgi, ortada altın halkalı madalyon yuvası
	under(dock, func(d: Node2D, sz: Vector2):
		var W := sz.x
		var bot := sz.y + 300.0
		var c0 := Color("#2a2632")
		var c1 := Color("#0d0b12")
		d.draw_polygon(PackedVector2Array([Vector2(-400, -14), Vector2(W + 400, -14), Vector2(W + 400, 0), Vector2(-400, 0)]),
			PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55)]))
		d.draw_polygon(PackedVector2Array([Vector2(-400, 0), Vector2(W + 400, 0), Vector2(W + 400, sz.y), Vector2(-400, sz.y)]),
			PackedColorArray([c0, c0, c1, c1]))
		d.draw_rect(Rect2(-400, sz.y, W + 800, bot - sz.y), c1)
		gold_line(d, Vector2(W * 0.5, 0.6), W * 0.56)
		var mc := Vector2(W * 0.5, 12.0)
		d.draw_circle(mc, 39.0, INK, true, -1.0, true)
		d.draw_circle(mc, 37.0, Color("#241f2b"), true, -1.0, true)
		d.draw_arc(mc, 36.0, PI * 1.04, TAU * 0.98, 48, Color(1, 1, 1, 0.16), 2.0, true))
	var ind := L.find(".dk-ind")
	if ind: strip(L, ind)       # gösterge: yerine scr_menu'deki kayan altın hap
	for t in L.find_all(".dk-tab"):
		for k in t.kids:
			var key := String(k.d.key)
			if key.begins_with(".dk-lab"): font(k, 1.35, Color.WHITE, 1.4, 1.6)
			elif key.contains("::before") and k.img:
				k.d["_skin"] = true
				k.img.visible = false
	var md := L.find(".dk-medal")
	if md:
		strip(L, md)
		under(md, func(d: Node2D, sz: Vector2):
			var c := sz * 0.5
			medal(d, c, sz.x * 0.5))

## altın halkalı kızıl madalyon
static func medal(d: CanvasItem, c: Vector2, R: float, col := CRIMSON) -> void:
	soft(d, c + Vector2(0, R * 0.22), Vector2(R, R) * 1.35, Color(0, 0, 0, 0.7))
	d.draw_circle(c, R, INK, true, -1.0, true)
	d.draw_circle(c, R - 1.6, Color("#8a5a22"), true, -1.0, true)
	d.draw_circle(c + Vector2(0, -0.8), R - 2.2, Color("#ffd98a"), true, -1.0, true)
	d.draw_circle(c + Vector2(0, 0.4), R - 4.0, Color("#b87c30"), true, -1.0, true)
	d.draw_circle(c, R - 5.0, INK, true, -1.0, true)
	d.draw_circle(c, R - 6.2, col.darkened(0.35), true, -1.0, true)
	d.draw_circle(c + Vector2(0, -1.4), R - 7.6, col, true, -1.0, true)
	soft(d, c + Vector2(0, -R * 0.38), Vector2(R * 0.62, R * 0.38), Color(1, 1, 1, 0.42))

# ═════════════ SAVAŞ SAYFASI ═════════════

static func skin_home(L: Lyr) -> void:
	for n in L.nodes: bar(L, n)
	var chv := L.find(".mh-chev")
	if chv: hide(L, chv)
	_duo(L, L.find_id("#free-chest"), COAL)
	_duo(L, L.find_id("#victory-chest"), COAL, VIC_TIER)
	var hm := L.find_id("#home-map")
	if hm:
		strip(L, hm)
		for k in hm.kids:
			if String(k.d.key).begins_with(".map-sheen"): hide(L, k)
		under(hm, func(d: Node2D, sz: Vector2): panel(d, Rect2(Vector2.ZERO, sz), Color("#1a0f24"), 14, 0.0, Vector2(4, 6), false))
		over(hm, func(d: Node2D, sz: Vector2):
			nine(d, "rim_thin", Rect2(Vector2(-1, -1), sz + Vector2(2, 2)), 1.3))
	var pd := L.find_id("#map-pedestal")
	if pd:
		strip(L, pd)
		under(pd, func(d: Node2D, sz: Vector2):
			var r := Rect2(Vector2.ZERO, sz)
			plate(d, r, 14.0))
		var md := L.find(".chp-medal")
		if md:
			strip(L, md)
			under(md, func(d: Node2D, sz: Vector2):
				var c := sz * 0.5
				medal(d, c, sz.x * 0.56))
			fonts(md, 1.2, Color.WHITE, 1.4)
		var go := L.find(".chp-go")
		if go:
			strip(L, go)
			under(go, func(d: Node2D, sz: Vector2): button(d, Rect2(Vector2(1, 1), sz - Vector2(2, 2)), STEEL, 11))
			fonts(go, 1.0, Color.WHITE, 1.4)
		var body := L.find(".chp-body")
		if body: fonts(body, 1.0, null, 1.4)
	var ng := L.find_id("#next-goal")
	if ng:
		strip(L, ng)
		under(ng, func(d: Node2D, sz: Vector2):
			nine(d, "panel", Rect2(Vector2.ZERO, sz), sz.y * 0.5 / 14.0, COAL.lightened(0.04))
			nine(d, "rim_thin", Rect2(Vector2.ZERO, sz), sz.y * 0.5 / 14.0))
		var ngt := L.find_id("#next-goal-t")
		if ngt: font(ngt, 1.0, YEL, 1.0)
	_battle_btn(L)
	for e in L.find_all(".chest-slot.empty"):
		strip(L, e)
		under(e, func(d: Node2D, sz: Vector2):
			var r := Rect2(Vector2(2, 2), sz - Vector2(4, 4))
			nine(d, "inset", r, 0.9)
			_dash_rect(d, r.grow(-6), Color(1, 1, 1, 0.16), 1.6))
		var st := L.find_in(e, ".cs-state")
		if st: font(st, 1.15, Color(1, 1, 1, 0.6), 0.0)

static func _dash_rect(d: CanvasItem, r: Rect2, c: Color, w: float) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var L := a.distance_to(b)
		var dir := (b - a) / L
		var s := 6.0
		while s < L - 6.0:
			d.draw_line(a + dir * s, a + dir * minf(s + 7.0, L - 6.0), c, w)
			s += 12.0

const VIC_TIER := 4   # zafer sandığı = kan sandığı (IV. kademe)
static func _duo(L: Lyr, n: Lyr.N, col: Color, tier := 1) -> void:
	if n == null: return
	strip(L, n)
	var hot := String(n.d.get("key", "")).contains("ready-now")
	under(n, func(d: Drawer, sz: Vector2):
		var r := Rect2(Vector2(1, 1), sz - Vector2(2, 6))
		if hot:
			var k := 0.5 + 0.5 * sin(d.t * 3.2)
			nine(d, "glow", r.grow(1.0), 1.0, Color(GOLD, 0.25 + 0.4 * k))
		nine(d, "panel", r, 1.0, col)
		nine(d, "panel_gloss", r, 1.0)
		if hot: nine(d, "rim_thin", r, 1.0)
		soft(d, Vector2(37, sz.y * 0.48), Vector2(44, 40), Color(1.0, 0.72, 0.32, 0.30 if hot else 0.16))
		if hot: sweep(d, r, d.t, 3.2, 0.12), hot)
	for k in n.kids:
		if String(k.d.key).begins_with(".duo-t"): fonts(k, 1.0, Color.WHITE, 1.5)
		# sandık görseli yuvasını doldursun: merkezinden büyür, rozetle aynı merkezde
		elif String(k.d.key).contains("duo-glyph"):
			# durağan görsel yerine canlı sandık simgesi: net, yuvayı doldurur, yerinde hafifçe hareket eder
			if k.img: k.img.visible = false
			if k.host and k.host.get_node_or_null("ci") == null:
				var ci := ChestIcon.make(tier, minf(k.size.x, k.size.y) * 1.42)
				ci.name = "ci"
				ci.position = k.size * 0.5 + Vector2(0, -2.0)
				k.host.add_child(ci)

## SAVAŞ düğmesi: iki tonlu sarı-turuncu, kalın mürekkep, nabız atan dış halka + parıltı süpürmesi
static func _battle_btn(L: Lyr) -> void:
	var b := L.find_id("#btn-start")
	if b == null: return
	strip(L, b)
	for k in b.kids:
		if String(k.d.key).begins_with(".bb-shine"): hide(L, k)
	under(b, func(d: Drawer, sz: Vector2):
		var r := Rect2(Vector2(2, 0), sz - Vector2(4, 4))
		# kalın, basılası gövde: altın yüz + koyu turuncu etek; arkada nefes alan sıcak ışık
		var k := 0.5 + 0.5 * sin(d.t * 2.6)
		soft(d, sz * 0.5, Vector2(sz.x * 0.62, sz.y * (0.95 + 0.08 * k)), Color(1.0, 0.55, 0.12, 0.26 + 0.14 * k))
		nine(d, "btn", r, 1.55, Color("#ffb21f"))
		soft(d, r.position + Vector2(r.size.x * 0.5, r.size.y * 0.74), Vector2(r.size.x * 0.46, r.size.y * 0.30), Color(1.0, 0.36, 0.02, 0.42))
		soft(d, r.position + Vector2(r.size.x * 0.5, r.size.y * 0.16), Vector2(r.size.x * 0.46, r.size.y * 0.26), Color(1.0, 0.97, 0.55, 0.55))
		nine(d, "btn_gloss", r, 1.55, Color(1, 1, 1, 0.9))
		sweep(d, r.grow(-5), d.t, 2.8, 0.38), true)
	var tx := L.find(".bb-text")
	if tx:
		var kids: Array = []
		_collect_text(tx, kids)
		for i in kids.size():
			var t: Lyr.N = kids[i]
			if i == 0: font(t, 1.36, Color.WHITE, 3.2, 3.6)
			else: font(t, 1.08, Color("#fff6d8"), 1.8, 1.4)
	var bl := L.find(".bb-blades")
	if bl:
		under(bl, func(d: Node2D, sz: Vector2):
			var c := sz * 0.5
			d.draw_circle(c + Vector2(0, 2.0), sz.x * 0.60, Color(1.0, 0.86, 0.42, 0.75), true, -1.0, true)
			d.draw_circle(c, sz.x * 0.60, Color("#8a3208"), true, -1.0, true)
			d.draw_circle(c + Vector2(0, 1.5), sz.x * 0.56, Color("#b5480e"), true, -1.0, true))

static func _collect_text(n: Lyr.N, out: Array) -> void:
	if n.txt: out.append(n)
	for k in n.kids: _collect_text(k, out)

## dolu sandık yuvası (cs_* katmanı): sandık renginde panel, hazırsa sarı nabız
static func skin_slot(S: Lyr, t: String, st: String) -> void:
	var root: Lyr.N = S.nodes[0]
	for n in S.nodes: bar(S, n)
	strip(S, root)
	var C: Dictionary = ChestSystem.chests().get(t, {})
	var col := JS.col(C.get("color", "#8a6a4a"))
	var ready := st == "ready"
	under(root, func(d: Drawer, sz: Vector2):
		var r := Rect2(Vector2(2, 2), sz - Vector2(4, 6))
		if ready:
			var k := 0.5 + 0.5 * sin(d.t * 4.0)
			nine(d, "glow", r.grow(1.0 + k * 2.0), 1.0, Color(GOLD, 0.35 + 0.5 * k))
		nine(d, "panel", r, 1.0, COAL)
		nine(d, "panel_gloss", r, 1.0)
		soft(d, Vector2(sz.x * 0.5, sz.y * 0.42), Vector2(sz.x * 0.5, sz.y * 0.42), Color(col.lightened(0.15), 0.42 if ready else 0.26))
		if ready: nine(d, "rim_thin", r, 1.0)
		# alt göz yalnız sayaç işleyen yuvada (süre çubuğu + hızlandır); kilitlide küçük asma kilit
		if st == "unlocking": nine(d, "inset", Rect2(r.position.x + 5, r.end.y - 25, r.size.x - 10, 20), 0.6)
		elif st == "locked":
			var lk := UITex.get_tex("res://assets/ui/art/icon/lock.png")
			if lk: d.draw_texture_rect(lk, Rect2(sz.x * 0.5 - 6.5, r.end.y - 23, 13, 13), false, Color(1, 1, 1, 0.55)), ready)
	for k in root.kids:
		var key := String(k.d.key)
		if key.begins_with(".cs-glow") or key.begins_with(".cs-rays"): hide(S, k)
		elif key.begins_with(".cs-state"):
			if k.img:
				k.d["_skin"] = true
				k.img.visible = false
				under(k, func(d: Node2D, sz: Vector2): button(d, Rect2(Vector2(-4, -1), sz + Vector2(8, 3)), GOLD, 8))
				font(k, 1.0, Color.WHITE, 1.3)
			else:
				font(k, 1.2, Color.WHITE, 1.4, 1.5)
		elif key.begins_with(".cs-skip"):
			strip(S, k)
			under(k, func(d: Node2D, sz: Vector2): button(d, Rect2(Vector2.ZERO, sz), GOLD, sz.y * 0.4))
			font(k, 1.1, Color.WHITE, 1.2, 1.2)
