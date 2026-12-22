class_name HeroesPage
extends Node2D
## ui.js renderChars — KAHRAMAN sayfası: 3 sütunlu kart ızgarası (CHARACTERS sırası).
## Kart durumu: gizemli (kart yok / kart var), sahip (ilerleme), geliştirilebilir, azami;
## seçili kahraman "SEÇİLİ" rozeti ve beyaz seçim halkası taşır (çerçeve hep nadirlik rengi). Kart sanatı yakalamada; çubuk
## yazısı/dolumu ve seviye burada yazılır. Dokununca kahraman detayı açılır.
## Yakalama: pg_kahraman (kabuk) · hc_<id>_<m0|mp|own|up|max>[_sel].

const COLS := 3
const GAP_X := 10.0
const GAP_Y := 14.0

var menu
var g
var shell: Lyr
var grid: Lyr.N
var _cards: Array = []
## sıralama: 0 varsayılan · 1 nadirlik (Efsanevi → Sıradan) · 2 nadirlik (Sıradan → Efsanevi)
var _sort := -1
var _sortBtn: Lyr = null
const SORT_LBL := ["SIRALA: VARSAYILAN", "SIRALA: NADİRLİK ▼", "SIRALA: NADİRLİK ▲"]

func _init(m) -> void:
	menu = m
	g = m.g
	name = "Heroes"

func render() -> void:
	if shell == null:
		# yakalamada ızgara taşmamıştı (kaydırma kutusu yok) → kök düğüm kaydırılabilir kurulur;
		# yükseklik aşağıda ızgaraya göre büyür (parmakla kaydırma)
		var J: Dictionary = Lyr.load_json("pg_kahraman").duplicate(true)
		var r0: Dictionary = J.nodes[0]
		if not (r0.get("scroll") is Dictionary):
			r0["scroll"] = {"h": float(r0.box[3]), "ch": float(r0.box[3]), "top": 0}
		shell = Lyr.new()
		shell.build(J, [".hc"])
		if ComicSkin.auto_on("pg_kahraman"): ComicSkin.auto(shell)
		add_child(shell)
		shell.stretch_h(Scr.dh_of(self))
		grid = shell.find("#char-grid")
		if shell.nodes[0].scroller: menu.scroll_area(shell, shell.nodes[0])
	for C in _cards:
		menu.unbtn(C)
		(C as Node).queue_free()
	_cards.clear()
	var host: Node2D = grid.host if grid else shell.nodes[0].host
	var colw := (grid.size.x - 8.0 - GAP_X * (COLS - 1)) / COLS if grid else 111.3
	var x0 := 4.0
	if _sort < 0:
		var sv = Store.get_item("kh_hsort2", "2")      # varsayılan: nadirlik, düşükten yükseğe
		_sort = clampi(int(str(sv)), 0, 2)
	# sıralama düğmesi (ızgaranın üstünde, sağda)
	if _sortBtn:
		menu.unbtn(_sortBtn)
		_sortBtn.queue_free()
	var bw := 168.0
	var gw: float = grid.size.x if grid else 360.0
	_sortBtn = _sort_pill(bw, 28.0)
	host.add_child(_sortBtn)
	_sortBtn.position = Vector2(gw - bw - 4.0, 4.0)
	menu.btn(_sortBtn, _sortBtn.nodes[0], func():
		g.audio.play("click")
		_sort = (_sort + 1) % 3
		Store.set_item("kh_hsort2", str(_sort))
		render(), 0.95)
	var y := 44.0
	var row_h := 0.0
	var i := 0
	# kartlar yerel çizim: Tripo modelinin toon pişirimi (assets/ui/art/hero3d/<id>.png) — kilitli
	# kahramanlar da kendi modeliyle (karartılmış + kilit) görünür; eski web silüetleri kullanılmaz
	var ch := 196.0
	var ids: Array = D.CHARACTERS.keys()
	if _sort > 0:
		var base := {}
		for k in ids.size(): base[ids[k]] = k
		var dsc := _sort == 1
		ids.sort_custom(func(a, b):
			var ra := int(D.CHARACTERS[a].get("rarity", 1))
			var rb := int(D.CHARACTERS[b].get("rarity", 1))
			if ra != rb: return ra > rb if dsc else ra < rb
			return base[a] < base[b])
	# seçili kahraman her zaman ilk sırada: listenin dibinde aranmaz
	var cur := String(g.meta.selectedChar)
	if ids.has(cur):
		ids.erase(cur)
		ids.push_front(cur)
	for id in ids:
		var C := _card(String(id), colw, ch)
		host.add_child(C)
		_cards.append(C)
		var col := i % COLS
		if col == 0 and i > 0:
			y += row_h + GAP_Y
			row_h = 0.0
		C.position = Vector2(x0 + col * (colw + GAP_X), y)
		row_h = maxf(row_h, ch)
		var cid := String(id)
		menu.btn(C, C.nodes[0], func(): g.audio.play("click"); g.ui.open_char_detail(cid), 0.96)
		i += 1
	# kaydırma boyu ızgaraya göre
	var S = shell.nodes[0].d.get("scroll")
	if S is Dictionary and grid:
		S.h = maxf(float(S.h), grid.pos.y + y + row_h + 120.0)

func _sort_pill(w: float, h: float) -> Lyr:
	var L := Lyr.new()
	L.build({"nodes": [{"id": "0", "key": ".hsort", "box": [0, 0, w, h], "origin": [w * 0.5, h * 0.5]}]})
	var hn: Node2D = L.nodes[0].node
	var on := _sort > 0
	var bg := Node2D.new()
	hn.add_child(bg)
	bg.draw.connect(func():
		ComicSkin.nine(bg, "panel", Rect2(0, 0, w, h), h * 0.5 / 14.0, ComicSkin.COAL)
		ComicSkin.nine(bg, "rim_thin" if on else "panel_gloss", Rect2(0, 0, w, h), h * 0.5 / 14.0))
	var t := HeroesPage._lbl(false, 800, 9.5, 1.2, "#f0c77a" if on else "#d8d2dc", SORT_LBL[_sort], w)
	t.position = Vector2(0, h * 0.5 - 7.0)
	hn.add_child(t)
	return L

static func _rar(id: String) -> Dictionary:
	var r := int(D.CHARACTERS.get(id, {}).get("rarity", 1))
	var arr: Array = D.CHAR_RARITIES
	return arr[r] if r >= 0 and r < arr.size() and arr[r] != null else {"name": "", "color": "#b8c0cc"}

func _card(id: String, w: float, h: float) -> Lyr:
	var def: Dictionary = D.CHARACTERS.get(id, {})
	var owned: bool = g.owns_char(id)
	var cards: int = g.char_card_count(id)
	var need = g.cards_for_next(id)
	var sel: bool = owned and g.meta.selectedChar == id
	var up: bool = owned and g.can_upgrade_char(id)
	var rar := _rar(id)
	var rc := Color(String(rar.get("color", "#b8c0cc")))
	var L := Lyr.new()
	L.build({"nodes": [{"id": "0", "key": ".hc", "box": [0, 0, w, h], "origin": [w * 0.5, h * 0.5]}]})
	var hn: Node2D = L.nodes[0].node
	var bg := Node2D.new()
	hn.add_child(bg)
	bg.draw.connect(func():
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#1f1d28")
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 5
		bg.draw_style_box(sb, Rect2(0, 0, w, h))
		bg.draw_set_transform(Vector2.ZERO))
	# portre alanı: kartın yuvarlak köşeli şekline kırpılır (görsel taşmaz)
	var clip := Node2D.new()
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	hn.add_child(clip)
	clip.draw.connect(func():
		var m := StyleBoxFlat.new()
		m.bg_color = Color.WHITE
		m.set_corner_radius_all(14)
		clip.draw_style_box(m, Rect2(1, 1, w - 2, h - 2)))
	# nadirlik ışıması (başın arkası; maske düğümü kendisi çizilmez)
	var gl := Sprite2D.new()
	gl.texture = ClimbArt.glow_tex()
	gl.position = Vector2(w * 0.5, h * 0.30)
	gl.scale = Vector2(w * 1.4 / 128.0, h * 0.85 / 128.0)
	gl.modulate = Color(rc, 0.5 if owned else 0.3)
	clip.add_child(gl)
	# kart görseli: Clash Royale kartı gibi omuz-baş portresi (boyanmış konsept görselinden,
	# tools/bake/ui/hero_cards.py) — kartın üstünü alt plakaya kadar doldurur
	var tx := UITex.get_tex("res://assets/ui/art/herocard/" + id + ".png")
	if tx:
		var sp := Sprite2D.new()
		sp.texture = tx
		sp.centered = false
		var k := maxf(w / tx.get_width(), (h - 38.0) / tx.get_height())
		sp.scale = Vector2.ONE * k
		sp.position = Vector2((w - tx.get_width() * k) * 0.5, 0.0)
		if not owned: sp.modulate = Color(0.5, 0.48, 0.55) if cards == 0 else Color(0.74, 0.72, 0.8)
		clip.add_child(sp)
	# uzun ad (PRİZMA BÜYÜCÜSÜ, ZAMAN BEKÇİSİ…) karta sığmazsa iki satıra bölünür
	var nm := HeroesPage._lbl(true, 800, 11.5, 0.6, "#fff4e6" if owned else "#c9c0cf", str(def.get("name", id)), w)
	var two := false
	var full: String = nm.text
	if nm.text_width() > w - 12.0 and full.contains(" "):
		var cut := full.rfind(" ")
		nm.i18n = false
		nm.line_h = 13.0
		nm.text = full.substr(0, cut) + "\n" + full.substr(cut + 1)
		two = true
	var fr := Node2D.new()
	hn.add_child(fr)
	fr.draw.connect(func():
		# alt plaka (okunurluk): koyu gradyan
		var pl := StyleBoxFlat.new()
		pl.bg_color = Color(0.05, 0.035, 0.07, 0.86)
		pl.corner_radius_bottom_left = 13
		pl.corner_radius_bottom_right = 13
		var ph := (71.0 if two else 57.0) if (owned or cards > 0) else (72.0 if two else 58.0)
		fr.draw_style_box(pl, Rect2(1, h - ph - 1, w - 2, ph))
		# plaka resme yumuşak geçer (sert çizgi adın üstünden geçmesin)
		var g0 := Color(0.05, 0.035, 0.07, 0.0)
		var g1 := Color(0.05, 0.035, 0.07, 0.86)
		var gy := h - ph - 1.0
		fr.draw_polygon(PackedVector2Array([Vector2(1, gy - 34), Vector2(w - 1, gy - 34), Vector2(w - 1, gy), Vector2(1, gy)]), PackedColorArray([g0, g0, g1, g1]))
		# çerçeve: HER ZAMAN nadirlik rengi (seçili kart altın görünüp Efsanevi sanılmasın);
		# seçili kart: kalın nadirlik çerçevesi + dışında ince beyaz seçim halkası
		var bd := StyleBoxFlat.new()
		bd.bg_color = Color(0, 0, 0, 0)
		bd.set_corner_radius_all(14)
		bd.set_border_width_all(3 if sel else 2)
		bd.border_color = Color(rc, 1.0) if sel else Color(rc, 0.85 if owned else 0.5)
		fr.draw_style_box(bd, Rect2(0, 0, w, h))
		if sel:
			# SEÇİLİ: beyaz dış halka (altın DEĞİL — altın çerçeve Efsanevi sanılıyordu). Nadirlik rengi içeride kalır
			var ring := StyleBoxFlat.new()
			ring.draw_center = false
			ring.set_corner_radius_all(18)
			ring.set_border_width_all(3)
			ring.border_color = Color.WHITE
			ring.shadow_color = Color(1, 1, 1, 0.16)
			ring.shadow_size = 7
			fr.draw_style_box(ring, Rect2(-5, -5, w + 10, h + 10))
		# kart çubuğu (ekipman kartlarındaki gibi): mürekkep konturlu, içinde "sahip/gereken"
		if owned or cards > 0:
			var br := Rect2(8, h - 21, w - 16, 15)
			GearCard.bar(fr, br, 1.0 if need == null else clampf(float(cards) / maxf(1.0, float(need)), 0.0, 1.0)))
	# nadirlik parıltısı (Nadir ve üstü): çerçevede dolaşan ışık + hale + yıldızcıklar
	var rr := int(def.get("rarity", 1))
	GearCard.rarity_glow(hn, Vector2(w, h), 14.0, rc, clampi(rr - 1, 0, 3), not owned)
	nm.position = Vector2(0, h - (68 if two else 54))
	hn.add_child(nm)
	var sub := ""
	if not owned: sub = "KİLİTLİ" if cards > 0 else "SANDIKTAN ÇIKAR"
	else: sub = "SV " + str(g.char_level(id)) + (" · GELİŞTİR" if up else "")
	var sb2 := HeroesPage._lbl(false, 700, 8.5, 1.2, ("#f6cf74" if up else rc.lerp(Color.WHITE, 0.45).to_html()) if owned else "#9c94a3", sub, w)
	sb2.position = Vector2(0, h - (38 if owned or cards > 0 else 26))
	hn.add_child(sb2)
	if owned or cards > 0:
		var ct := UIText.new()
		ct.style(false, 1000, 11.5, 0.6, Color.WHITE, UIK.ink_stroke(1.2, 1.2))
		ct.align = 0.5
		ct.nowrap = true
		ct.wrap_w = w
		ct.size = Vector2(w, 16)
		ct.text = "MAKS" if need == null else str(cards) + "/" + str(int(need))
		ct.position = Vector2(0, h - 22)
		hn.add_child(ct)
	# nadirlik etiketi (sol üst)
	var rt := HeroesPage._lbl(false, 800, 7.5, 1.4, rc.lerp(Color.WHITE, 0.3).to_html(), str(rar.get("name", "")), w - 12)
	rt.align = 0.0
	rt.position = Vector2(9, 7)
	hn.add_child(rt)
	# kilit / seçili rozeti
	if not owned:
		var lk := UITex.get_tex("res://assets/ui/art/icon/lock.png")
		if lk:
			var ls := Sprite2D.new()
			ls.texture = lk
			ls.scale = Vector2.ONE * (15.0 / lk.get_width())
			ls.position = Vector2(w - 15, 15)
			ls.modulate = Color(1, 1, 1, 0.85)
			hn.add_child(ls)
	elif sel:
		var rb := Node2D.new()
		hn.add_child(rb)
		rb.draw.connect(func():
			# köşede kızıl onay düğmesi: menüdeki "seçili" rengiyle aynı dil
			var c := Vector2(w - 11, 11)
			rb.draw_circle(c + Vector2(0, 1.5), 15.5, Color(0, 0, 0, 0.45), true, -1.0, true)
			rb.draw_circle(c, 15.0, Color.WHITE, true, -1.0, true)
			rb.draw_circle(c, 12.2, ComicSkin.CRIMSON, true, -1.0, true)
			rb.draw_polyline(PackedVector2Array([c + Vector2(-5.2, 0.2), c + Vector2(-1.4, 4.2), c + Vector2(5.6, -4.0)]), Color.WHITE, 3.0, true))
		var st := Node2D.new()
		hn.add_child(st)
	return L

static func _lbl(disp: bool, wt: int, sz: float, ls: float, col, s: String, w: float) -> UIText:
	var t := UIText.new()
	t.style(disp, wt, sz, ls, col, "0 1px 3px rgba(0,0,0,0.9)")
	t.align = 0.5
	t.nowrap = true
	t.wrap_w = w
	t.text = s
	return t

func _key(id: String) -> String:
	var owned: bool = g.owns_char(id)
	var cards: int = g.char_card_count(id)
	var need = g.cards_for_next(id)
	var st := ""
	if not owned: st = "mp" if cards > 0 else "m0"
	elif need == null: st = "max"
	elif g.can_upgrade_char(id): st = "up"
	else: st = "own"
	var sel: bool = owned and g.meta.selectedChar == id
	return "hc_" + id + "_" + st + ("_sel" if sel else "")

func _texts(C: Lyr, id: String) -> void:
	var owned: bool = g.owns_char(id)
	var cards: int = g.char_card_count(id)
	var need = g.cards_for_next(id)
	var bar := C.find(".hc-bar")
	if bar:
		var b := C.find_exact("b")
		var fill: Lyr.N = null
		for k in bar.kids:
			if k.d.get("tag") == "i": fill = k
		if not owned and cards > 0:
			if b: C.set_text(b, str(cards) + "/" + str(int(need) if need != null else 2))
			UIK.set_fill(C, fill, bar.size.x, float(cards) / maxf(1.0, float(need if need != null else 2)))
		elif owned and need != null and not g.can_upgrade_char(id):
			if b: C.set_text(b, str(cards) + "/" + str(int(need)))
			UIK.set_fill(C, fill, bar.size.x, float(cards) / maxf(1.0, float(need)))
	var lv := C.find(".hc-lvl")
	if lv and owned: C.set_text(lv, str(g.char_level(id)))
