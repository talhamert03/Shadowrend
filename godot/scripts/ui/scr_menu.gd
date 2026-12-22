class_name ScrMenu
extends Scr
## ui.js ana menü kabuğu — gök + zerreler, üst çubuk (hesap seviyesi halkası, altın,
## gem, günlük rozeti, ayarlar), alt gezinme (kayan kor plaka), sayfa geçişleri
## (giren: %6 kaydırma + solma 460/360 ms; çıkan: −%4 · 0,985), SAVAŞ ana sayfası.

const ORDER := ["magaza", "cephane", "savas", "dunyalar", "kahraman", "etkinlik"]
const DOCK := ["magaza", "cephane", "savas", "kahraman", "etkinlik"]

var shell: Lyr
var pages := {}              # sayfa → Lyr
var page := ""
var _rendered := {}          # sayfa → son kurulduğu Store.rev
var prewarm: UIPrewarm
var _lru: Array = []          # en son açılan sayfa sonda (bellek sınırı için)

## kademeye göre bellekte tutulan sayfa sayısı (ana sayfa hariç): düşük 2 · orta 4 · yüksek hepsi
func page_cap() -> int:
	match Quality.tier:
		"low": return 4
		"mid": return 6
	return 9

## sınır aşıldıysa en uzun süredir açılmayan sayfayı (mevcut ve ana sayfa dışında) bırak
func _trim_pages() -> void:
	var built := pages.keys().filter(func(k): return k != "savas" and k != page)
	while built.size() > page_cap():
		var victim := ""
		for k in built:
			if not _lru.has(k):
				victim = k
				break
		if victim == "":
			for k in _lru:
				if built.has(k):
					victim = k
					break
		if victim == "": return
		_free_page(victim)
		built.erase(victim)

func _free_page(p: String) -> void:
	var n: Node = pages.get(p)
	if n == null: return
	for B in _btns.duplicate():
		if is_instance_valid(B.lyr) and n.is_ancestor_of(B.lyr): _btns.erase(B)
	for S in _scrolls.duplicate():
		if is_instance_valid(S.lyr) and n.is_ancestor_of(S.lyr): _scrolls.erase(S)
	_drag = null
	_fling.clear()
	pages.erase(p)
	_rendered.erase(p)
	_lru.erase(p)
	n.queue_free()
var _t := 0.0
var _slides: Array = []      # [{L, from, to, t0, out}]
var _xpMat: ShaderMaterial
var _ruby := 0.0
var _stone := 0.0
var _tw := {}                # düğüm anahtarı → [from, to, t0]
var home: Lyr
var _map: ArenaArt
var _mapN: Lyr.N
var _slotL: Array = [null, null, null, null]     # dolu yuva katmanı (cs_<tür>_<durum>)
var _slotKey: Array = ["", "", "", ""]
var _slotTick := 0.0

func _init(game) -> void:
	super(game)
	name = "Menu"
	auto_pop = false
	modal = false

func open(p := "savas") -> void:
	if shell == null: _build()
	visible = true
	for k in ["savas", "dunyalar", "etkinlik"]: _rendered.erase(k)      # savaştan dönüş: diğerleri verisi değiştiyse tazelenir
	set_page(p, true)
	if prewarm == null:
		prewarm = UIPrewarm.new(self)
		add_child(prewarm)
	prewarm.start()
	refresh_wallet(true)
	_top()
	if not Scr.boot_lock: home_in()

func close() -> void:
	visible = false

func _build() -> void:
	shell = Lyr.make("menu_savas", [".menu-page", "#daily-drawer"])
	add_child(shell)
	shell.stretch_h(Scr.dh_of(self))
	# hesap seviyesi XP halkası (conic) — yakalanan iz yerine gölgelendirici
	var lv := shell.find_id("#tb-level")
	if lv:
		for k in lv.kids:
			if String(k.d.key).ends_with("::before"):
				if k.img: k.img.visible = false
				_xpMat = UIK.shader_mat("res://shaders/ui/conic_ring.gdshader")
				var cr := ColorRect.new()
				cr.material = _xpMat
				cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var R: float = k.size.x * 0.5
				_xpMat.set_shader_parameter("r_out", R)
				_xpMat.set_shader_parameter("r_in", R * 1.41421 * 0.61)
				_xpMat.set_shader_parameter("pad", 2.0)
				_xpMat.set_shader_parameter("c0", Color("#d8a284"))
				_xpMat.set_shader_parameter("c1", Color("#d8a284"))
				_xpMat.set_shader_parameter("glow", Color(0, 0, 0, 0))
				cr.size = Vector2.ONE * (R + 2.0) * 2.0
				cr.position = k.size * 0.5 - cr.size * 0.5
				k.node.add_child(cr)
	ComicSkin.skin_shell(shell)
	if _xpMat:
		_xpMat.set_shader_parameter("c0", ComicSkin.YEL)
		_xpMat.set_shader_parameter("c1", Color("#e0a040"))
	var gear := shell.find_id("#btn-settings")
	var daily := shell.find_id("#tb-daily")
	# yakalamada günlük görevler ikonu dişliden 3 px aşağıdaydı: aynı ebeveynde dikey ortala
	if gear and daily and gear.node.get_parent() == daily.node.get_parent():
		daily.node.position.y = gear.node.position.y + (gear.size.y - daily.size.y) * 0.5
	btn(shell, gear, func(): g.audio.play("click"); g.ui.show_settings())
	btn(shell, daily, func(): g.audio.play("click"); g.ui.show_daily_drawer())
	btn(shell, lv, func(): g.audio.play("click"); g.ui.show_account_journey())
	_lvN = lv
	refresh_lv_dot()
	for c in shell.find_all(".tb-cur"):
		btn(shell, c, func(): g.audio.play("click"); set_page("magaza"))
	var tabs := shell.find_all(".dk-tab")
	# yakalama sırası z'ye göre (SAVAŞ öne alınmış olabilir) — soldan sağa diz
	tabs.sort_custom(func(a, b): return a.pos.x < b.pos.x)
	for i in mini(tabs.size(), DOCK.size()):
		var pg: String = DOCK[i]
		_tab_n[pg] = tabs[i]
		no_spring[tabs[i]] = true           # sekmenin kendi ezil-zıpla animasyonu var
		btn(shell, tabs[i], func(): _tap(pg), 0.94)

## sayfa gizli kurulur (UIPrewarm) — sekme ilk açılışta takılmasın
func prebuild(p: String) -> void:
	Prof.s("prebuild:" + p)
	var rk := UITex.rec_begin(p)
	var L := _page(p)
	if L == null:
		UITex.rec_end(rk)
		return
	_render_bg(p)
	UITex.rec_end(rk)
	Prof.t("prebuild:" + p)
	_mark(p)
	if p != page: L.visible = false

## sayfanın GÖSTERDİĞİ verinin özeti. Altın/XP her değiştiğinde (sandık, ödül, savaş dönüşü) gizli
## sayfaların hepsi baştan kuruluyordu: ~70 kare boyunca 10–50 ms ek yük = menüde takılma.
## Özet aynıysa sayfa zaten günceldir, yeniden kurulmaz.
var _sigs := {}
func _sig(p: String) -> int:
	var a: Array = [I18n.lang, g.meta.selectedChar]
	match p:
		"cephane":
			a.append(g.char_gear_map())
			a.append(g.meta.get("owned"))
			for it in D.EQUIPMENT:
				a.append([g.owns_gear(it.id), g.gear_level(it.id), g.gear_card_count(it.id), g.gear_plus(it.id), g.can_upgrade_gear(it.id)])
		"kahraman":
			for id in D.CHARACTERS:
				a.append([g.owns_char(id), g.char_level(id), g.char_card_count(id), g.can_upgrade_char(id)])
		"magaza":
			var gold: float = g.read_rubies()
			var gems: float = g.read_stones()
			for o in Market.offers(g): a.append([o.slot, o.id, o.n, o.price, o.gem, o.got, gold >= float(o.price), gems >= float(o.gem)])
			var dl: Dictionary = (pages[p] as ShopPage).today_deal()
			a.append([dl.t, dl.price, dl.bought, gems >= float(dl.price)])
			a.append([ShopPage.first_buy_used(), ShopPage.gem_ad_used(), ShopPage.ad_chest_in() > 0.0, g.chests.free_ready_in() > 0.0])
			for t in ChestSystem.chests(): a.append(gems >= float(ChestSystem.chests()[t].get("stonePrice", 0)))
		_: a.append(Store.rev)
	return hash(a)

## veri sürümü değişti ama sayfanın kendi verisi aynı → güncel say
func _fresh(p: String) -> bool:
	if not pages.has(p) or not _rendered.has(p): return false
	if int(_rendered[p]) == Store.rev: return true
	if p == "savas" or p == "dunyalar" or p == "etkinlik": return false
	if _sigs.get(p) != _sig(p): return false
	_rendered[p] = Store.rev
	return true

func _mark(p: String) -> void:
	_rendered[p] = Store.rev
	if pages.has(p) and p in ["cephane", "kahraman", "magaza"]: _sigs[p] = _sig(p)

## boşta tazeleme: veri değişince (savaş dönüşü, sandık, satın alma) gizli sayfalar bayatlar ve
## eskiden sekmeye DOKUNULDUĞU anda baştan kurulurdu (mağaza ~60 ms+). Parmak 1 sn kalkıkken
## bayat gizli sayfalar sırayla (en fazla 0,6 sn'de bir) arka planda tazelenir.
func _idle_refresh(dt: float) -> void:
	if busy() or g.state != "menu":
		_idleT = 0.0
		return
	_idleT += dt
	if _idleT < 1.6: return
	for p in pages:
		if p == page or p == "savas" or p == "dunyalar": continue
		if _fresh(p): continue
		var L: Node = pages[p]
		if L == null or not is_instance_valid(L): continue
		Prof.s("idle:" + p)
		var rk := UITex.rec_begin(p)
		_render_bg(p)
		UITex.rec_end(rk)
		Prof.t("idle:" + p)
		_mark(p)
		_idleT = 0.4
		return

## kullanıcı etkileşimde mi (dokunuş, kaydırma, savurma, sayfa geçişi)
func busy() -> bool:
	# yükseltme töreni sürerken boşta kurulumlar bekler (törende kare düşmesin)
	if g.ui.upfx and g.ui.upfx.visible: return true
	return _press >= 0 or _drag != null or not _fling.is_empty() or not _slides.is_empty()

## v59 _navTap: dokunulan sekmeden halka yayılır, simge ezilip zıplar
var _tab_n := {}             # sayfa → alt menü sekme düğümü
var _hops := {}              # sekme düğümü → başlangıç
var _dglow: Sprite2D
## seçili sekmenin altında yumuşak altın ışık; sekme değişince o sekmeye doğru süzülür
func _dock_glow(_n: Lyr.N) -> void:
	pass      # yerini _dock_style aldı (kayan altın hap)

# ═════════════ alt menü (mobil oyun tarzı) ═════════════
# Yakalanmış şerit / sarı gösterge / SAVAŞ çıkıntısı gizlenir (_skin: durum geçişlerinde de gizli
# kalır); yerine koyu degrade şerit, ortada madalyon yuvası ve etkin sekmede kayan altın hap çizilir.
var _dbg: Node2D
var _dicons := {}

## alt menü simgeleri (kuşanım: çapraz kılıçlı kalkan · kahraman: tüylü miğfer)
static func _draw_dock_icon(n: Node2D, kind: String, sz: Vector2, on: bool) -> void:
	var c := sz * 0.5 + Vector2(0, 0.5)
	var ink := Color("#0c070e")
	var hi := Color("#ffb3ba") if on else Color("#e2dae6")
	var mid := Color("#d83a4a") if on else Color("#a99fb0")
	var lo := Color("#7a1420") if on else Color("#6c6474")
	if kind == "cephane":
		# çapraz kılıçlar (arkada)
		for sd in [-1.0, 1.0]:
			var a := Vector2(c.x - 11.0 * sd, c.y + 11.0)
			var b := Vector2(c.x + 9.0 * sd, c.y - 11.0)
			n.draw_line(a, b, ink, 4.6, true)
			n.draw_line(a, b, hi, 2.2, true)
			var gp := a.lerp(b, 0.22)
			var pd := (b - a).normalized().orthogonal() * 4.0
			n.draw_line(gp - pd, gp + pd, ink, 3.6, true)
			n.draw_line(gp - pd, gp + pd, lo, 1.8, true)
		# kalkan
		var sh := PackedVector2Array([c + Vector2(-8.5, -9), c + Vector2(8.5, -9), c + Vector2(8.5, 0), c + Vector2(0, 10), c + Vector2(-8.5, 0)])
		var sh2 := PackedVector2Array()
		for q in sh: sh2.append(c + (q - c) * 1.22)
		n.draw_colored_polygon(sh2, ink)
		n.draw_colored_polygon(sh, mid)
		n.draw_colored_polygon(PackedVector2Array([c + Vector2(-8.5, -9), c + Vector2(0, -9), c + Vector2(0, 10), c + Vector2(-8.5, 0)]), hi)
		# amblem: elmas
		var dc := c + Vector2(0, -1)
		n.draw_colored_polygon(PackedVector2Array([dc + Vector2(0, -5), dc + Vector2(4, 0), dc + Vector2(0, 5), dc + Vector2(-4, 0)]), lo)
		n.draw_colored_polygon(PackedVector2Array([dc + Vector2(0, -3), dc + Vector2(2.2, 0), dc + Vector2(0, 3), dc + Vector2(-2.2, 0)]), hi)
	else:
		# kukuletalı kahraman büstü: sivri kukuleta, karanlık yüz boşluğu, parlayan gözler, omuzlar
		var body := PackedVector2Array([c + Vector2(-11, 11), c + Vector2(-9, 4), c + Vector2(-5, 1), c + Vector2(5, 1), c + Vector2(9, 4), c + Vector2(11, 11)])
		var hood := PackedVector2Array([c + Vector2(-7.5, 3), c + Vector2(-8, -4), c + Vector2(-4, -10), c + Vector2(1, -13), c + Vector2(4, -10), c + Vector2(8, -4), c + Vector2(7.5, 3)])
		for poly in [body, hood]:
			var pp := PackedVector2Array()
			for q in poly: pp.append(c + (q - c) * 1.16)
			n.draw_colored_polygon(pp, ink)
		n.draw_colored_polygon(body, mid)
		n.draw_colored_polygon(PackedVector2Array([c + Vector2(-11, 11), c + Vector2(-9, 4), c + Vector2(-5, 1), c + Vector2(0, 1), c + Vector2(0, 11)]), hi)
		n.draw_colored_polygon(hood, mid)
		n.draw_colored_polygon(PackedVector2Array([c + Vector2(-7.5, 3), c + Vector2(-8, -4), c + Vector2(-4, -10), c + Vector2(1, -13), c + Vector2(0, 3)]), hi)
		# yüz boşluğu
		var face := PackedVector2Array([c + Vector2(-4.6, 2.5), c + Vector2(-4.8, -3), c + Vector2(-2, -6.5), c + Vector2(2, -6.5), c + Vector2(4.8, -3), c + Vector2(4.6, 2.5)])
		n.draw_colored_polygon(face, ink)
		var eye := Color("#7fe8ff") if on else Color("#d8d0e0")
		n.draw_circle(c + Vector2(-2.0, -2.2), 1.05, eye)
		n.draw_circle(c + Vector2(2.0, -2.2), 1.05, eye)
		# pelerin tokası
		n.draw_circle(c + Vector2(0, 4.5), 1.6, lo)
var _dpill: Node2D
var _dpill_x := -1.0
var _dpill_tw: Tween
func _dock_style(p: String) -> void:
	var dock := shell.find(".dock")
	if dock == null: return
	if _dbg == null or not is_instance_valid(_dbg):
		for k in [dock] + shell.find_all(".dk-ind") + shell.find_all("::before") + shell.find_all(".dk-tab"):
			var kn: Lyr.N = k
			var key := String(kn.d.get("key", ""))
			if kn == dock or key.contains(".dk-ind") or key.begins_with(".dock") or key.contains("dk-battle"):
				if key.contains("::before") or kn == dock or key.contains(".dk-ind") or key.begins_with(".dk-tab"):
					kn.d["_skin"] = true
					if kn.img: kn.img.visible = false
		_dbg = Node2D.new()
		dock.node.add_child(_dbg)
		_dpill = Node2D.new()
		_dpill.draw.connect(func():
			var r := Rect2(-35, -1, 70, 60)
			for k in 3: _dpill.draw_style_box(ComicSkin.sb_raw(Color(0.85, 0.16, 0.22, 0.06 - k * 0.015), 16 + k * 3), r.grow(2.0 + k * 3.0))
			_dpill.draw_polygon(PackedVector2Array([r.position + Vector2(2, 2), Vector2(r.end.x - 2, r.position.y + 2), r.end - Vector2(2, 2), Vector2(r.position.x + 2, r.end.y - 2)]),
				PackedColorArray([Color("#4a1820"), Color("#4a1820"), Color("#1c0a0e"), Color("#1c0a0e")]))
			_dpill.draw_style_box(ComicSkin.sb_raw(Color(0, 0, 0, 0), 14, 1.4, Color("#d84a58", 0.9)), r)
			_dpill.draw_polygon(PackedVector2Array([r.position + Vector2(4, 3), Vector2(r.end.x - 4, r.position.y + 3), Vector2(r.end.x - 4, r.position.y + 20), r.position + Vector2(4, 20)]),
				PackedColorArray([Color(1, 0.6, 0.62, 0.14), Color(1, 0.6, 0.62, 0.14), Color(1, 0.6, 0.62, 0.0), Color(1, 0.6, 0.62, 0.0)])))
		dock.node.add_child(_dpill)
		# şeridin (kaplama) üstünde, sekme simgelerinin altında
		var first := 1 << 20
		for tn0 in shell.find_all(".dk-tab"):
			var tnode: Node = (tn0 as Lyr.N).node
			if tnode.get_parent() == dock.node: first = mini(first, tnode.get_index())
		if first < (1 << 20): dock.node.move_child(_dpill, first)
	# kuşanım + kahraman simgeleri: vektör çizim (yakalanmış resim yerine)
	for pg2: String in ["cephane", "kahraman"]:
		var tn2: Lyr.N = _tab_n.get(pg2)
		if tn2 == null: continue
		var ic2 := shell.find_in(tn2, ".dk-ico")
		if ic2 == null: continue
		if not _dicons.has(pg2):
			for k in ic2.kids:
				k.d["_skin"] = true
				if k.img: k.img.visible = false
			var dn := Node2D.new()
			var kind: String = pg2
			var nd: Lyr.N = ic2
			dn.draw.connect(func(): _draw_dock_icon(dn, kind, nd.size, bool(dn.get_meta("on", false))))
			ic2.node.add_child(dn)
			_dicons[pg2] = dn
		var dn2: Node2D = _dicons[pg2]
		dn2.set_meta("on", pg2 == p)
		dn2.queue_redraw()
	# etkin sekme: hap kayar; simge büyür + yükselir, yazı altın; diğerleri sönük
	for pg in _tab_n:
		var tn: Lyr.N = _tab_n[pg]
		var on: bool = pg == p
		var ico := shell.find_in(tn, ".dk-ico")
		var lab := shell.find_in(tn, ".dk-lab")
		if pg != "savas":
			if ico:
				ico.extra = Transform2D(0, Vector2.ONE * (1.12 if on else 0.94), 0, Vector2(0, -3.0 if on else 1.0))
				ico.op_mul = 1.0 if on else 0.62
				shell.set_dyn(ico)
			if lab:
				lab.op_mul = 1.0 if on else 0.5
				if lab.txt: lab.txt.color = Color("#ff7a86") if on else Color("#d8cfd6")
				shell.set_dyn(lab)
		else:
			var md := shell.find_in(tn, ".dk-medal")
			if md:
				md.extra = Transform2D(0, Vector2.ONE * (1.06 if on else 0.96), 0, Vector2.ZERO)
				shell.set_dyn(md)
			if lab:
				if lab.txt: lab.txt.color = Color("#ff7a86") if on else Color("#d8cfd6")
				lab.op_mul = 1.0 if on else 0.7
				shell.set_dyn(lab)
	var an: Lyr.N = _tab_n.get(p)
	if an == null: return
	var cx: float = an.pos.x + an.size.x * 0.5
	var on_b := p == "savas" or p == "dunyalar"
	_dpill.visible = true
	if _dpill_x < 0.0 or Settings.data.get("rm", false):
		_dpill.position = Vector2(cx, an.pos.y)
		_dpill.modulate.a = 0.0 if on_b else 1.0
	else:
		if _dpill_tw and _dpill_tw.is_valid(): _dpill_tw.kill()
		_dpill_tw = _dpill.create_tween().set_parallel(true)
		_dpill_tw.tween_property(_dpill, "position", Vector2(cx, an.pos.y), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_dpill_tw.tween_property(_dpill, "modulate:a", 0.0 if on_b else 1.0, 0.2)
	_dpill_x = cx

func _dock_fx(p: String) -> void:
	var n: Lyr.N = _tab_n.get(p)
	if n == null: return
	_dock_glow(n)
	if Settings.data.get("rm", false): return
	_hops[n] = _t
	var rip := Node2D.new()
	rip.z_index = 5
	rip.position = g.ui.uiroot.get_global_transform().affine_inverse() * (shell.get_global_transform() * shell.rect_of(n).get_center())
	g.ui.uiroot.add_child(rip)
	var t0 := Time.get_ticks_msec()
	rip.draw.connect(func():
		var k := clampf((Time.get_ticks_msec() - t0) / 620.0, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)
		var r := 30.0 * (0.3 + 1.2 * e)
		rip.draw_circle(Vector2.ZERO, r, Color(1.0, 0.84, 0.75, 0.22 * (1.0 - k)))
		rip.draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(1.0, 0.84, 0.75, 0.45 * (1.0 - k)), 1.5, true))
	var tw := rip.create_tween()
	tw.tween_method(func(_v): rip.queue_redraw(), 0.0, 1.0, 0.62)
	tw.tween_callback(rip.queue_free)

var _tapWait := false
func _tap(p: String) -> void:
	g.audio.play("click")
	_dock_fx(p)
	if p != "savas" and not FileAccess.file_exists(Lyr.BASE + "pg_" + p + ".json"):
		g.ui.toast("YAKINDA")
		return
	# sayfa ilk kez kurulacaksa dokuları önce arka planda gelsin (kurulum karesi çözme yapmasın)
	if not _fresh(p):
		if _tapWait: return
		_tapWait = true
		await UITex.await_ready(self, UITex.manifest(p) if p != "dunyalar" else UITex.manifest(p).filter(func(q): return not str(q).contains("/climb/")), 0.4)
		_tapWait = false
	set_page(p)

func set_page(p: String, instant := false) -> void:
	if not DOCK.has(p) and p != "dunyalar": p = "savas"
	var prev := page
	var L := _activate(p)
	if L == null: return
	if instant or prev == "" or prev == p or not pages.has(prev):
		_slides.clear()
		for k in pages: (pages[k] as Node2D).visible = k == p
		_reset_page(L)
		return
	if p == "savas": home_in(0.12)
	var fw := ORDER.find(p) > ORDER.find(prev)
	_slide_pair(pages[prev], L, fw, 0.0)
	_stagger(L)

## Supercell sayfa girişi: içerik blokları yukarıdan aşağı sırayla, hafif aşağıdan ve küçükten
## taşarak yerine oturur (45 ms ara, 340 ms ease-out-back). Yalnız sayfanın kaydırma alanı.
var _stg: Array = []          # [{L, n, t0}]
func _stagger(page_n: Node2D) -> void:
	if Settings.data.get("rm", false): return
	var lyrs: Array = []
	if page_n is Lyr: lyrs.append(page_n)
	lyrs.append_array(page_n.find_children("*", "Lyr", true, false))
	for L in lyrs:
		var sc: Lyr.N = null
		for n in (L as Lyr).nodes:
			if n.scroller:
				sc = n
				break
		if sc == null: continue
		var kids: Array = sc.kids.filter(func(k): return not k.hidden)
		kids.sort_custom(func(a, b): return a.pos.y < b.pos.y)
		var i := 0
		for k in kids.slice(0, 10):
			_stg.append({"L": L, "n": k, "t0": _t + 0.06 + i * 0.045})
			k.op_mul = 0.0
			k.extra = Transform2D(0, Vector2.ONE * 0.95, 0, Vector2(0, 18))
			(L as Lyr).set_dyn(k)
			i += 1
		return

## ana sayfa girişi: ekran sırayla kurulur — sandık şeritleri yanlardan, harita kartı büyüyerek,
## bölüm şeridi ve SAVAŞ yayla, yuvalar tek tek alttan (toplam ~0,9 sn; dokunuşu engellemez)
var _hin: Array = []          # [{L, n, t0, d, from, sc, back}]
var hin_t0 := -99.0
func home_in(delay := 0.0) -> void:
	if home == null or Settings.data.get("rm", false) or page != "savas": return
	for H in _hin: _hin_set(H, 1.0)
	_hin.clear()
	hin_t0 = _t + delay
	var add := func(L: Lyr, n: Lyr.N, at: float, from: Vector2, sc := 1.0, d := 0.42, back := 1.5) -> void:
		if n == null or n.hidden: return
		_hin.append({"L": L, "n": n, "t0": hin_t0 + at, "d": d, "from": from, "sc": sc, "back": back})
	add.call(home, home.find_id("#free-chest"), 0.0, Vector2(-70, 0))
	add.call(home, home.find_id("#victory-chest"), 0.05, Vector2(70, 0))
	add.call(home, home.find_id("#home-map"), 0.07, Vector2(0, 26), 0.92, 0.46)
	add.call(home, home.find_id("#map-pedestal"), 0.18, Vector2(0, 34), 0.94)
	add.call(home, home.find_id("#next-goal"), 0.25, Vector2(0, 16), 0.7, 0.34)
	add.call(home, home.find(".battle-dock"), 0.3, Vector2(0, 40), 0.72, 0.5, 2.6)
	var E := home.find_all(".chest-slot.empty")
	for i in 4:
		var at := 0.38 + i * 0.07
		if _slotL[i]: add.call(_slotL[i], (_slotL[i] as Lyr).nodes[0], at, Vector2(0, 56), 0.8, 0.44, 2.4)
		elif i < E.size(): add.call(home, E[i], at, Vector2(0, 56), 0.8, 0.44, 2.4)
	for H in _hin: _hin_set(H, 0.0)

func _hin_set(H: Dictionary, k: float) -> void:
	if not is_instance_valid(H.L): return
	var n: Lyr.N = H.n
	if k >= 1.0:
		n.op_mul = 1.0
		n.extra = Transform2D.IDENTITY
	else:
		var q := k - 1.0
		var c1: float = H.back
		var e := 1.0 + (c1 + 1.0) * q * q * q + c1 * q * q
		var sc := lerpf(float(H.sc), 1.0, e)
		n.op_mul = clampf(k * 2.6, 0.0, 1.0)
		n.extra = Transform2D(0, Vector2(sc, sc), 0, (H.from as Vector2) * (1.0 - e))
	(H.L as Lyr).set_dyn(n)

## sayfa durumunu etkinleştir: alt menü vurgusu, sayfa adı, (gerekirse) kurulum
func _activate(p: String) -> Node2D:
	_lru.erase(p)
	_lru.append(p)
	page = p
	var dock := shell.find(".dock")
	if dock and FileAccess.file_exists(Lyr.BASE + "menu_" + p + ".json"): shell.to_state("menu_" + p, dock)
	_dock_style(p)
	Prof.s("page:" + p)
	var rk := UITex.rec_begin(p)
	var L := _page(p)
	Prof.t("page:" + p)
	if L == null:
		UITex.rec_end(rk)
		return null
	_trim_pages()
	# veri değişmediyse sayfa yeniden kurulmaz (geçiş anında); savaş sayfasının sayaçları saniyede bir akar
	if not _fresh(p):
		Prof.s("render:" + p)
		_render(p)
		Prof.t("render:" + p)
		_mark(p)
	UITex.rec_end(rk)
	return L

func _reset_page(L: Node2D) -> void:
	L.modulate.a = 1.0
	L.position.x = 0
	L.scale = Vector2.ONE

## iki sayfa birlikte kayar: yeni sayfa yandan gelir, eski öbür yana gider (tam genişlik,
## 0,34 sn, ease-out). off: parmakla kaydırılmış mevcut kayma (px) — geçiş oradan sürer.
func _slide_pair(old: Node2D, L: Node2D, fw: bool, off: float) -> void:
	var W := UIK.ui_size(get_viewport()).x
	var sgn := 1.0 if fw else -1.0
	_slides.clear()
	for k in pages:
		var n: Node2D = pages[k]
		if n != old and n != L: n.visible = false
	L.visible = true
	old.visible = true
	var lf: float = L.position.x if absf(off) > 0.0 else W * sgn
	_slides.append({"L": L, "from": lf, "to": 0.0, "a0": L.modulate.a if absf(off) > 0.0 else 0.4, "a1": 1.0, "t0": _t, "dur": 0.34, "out": false})
	_slides.append({"L": old, "from": old.position.x, "to": -W * sgn, "a0": old.modulate.a, "a1": 0.4, "t0": _t, "dur": 0.34, "out": true})

## gösterge, sayfa parmakla kaydırılırken komşu sekmeye doğru kayar (SAVAŞ'ta solar)
func _pill_follow(from_p: String, to_p: String, f: float, spring := false) -> void:
	if _dpill == null or not is_instance_valid(_dpill): return
	var a: Lyr.N = _tab_n.get("savas" if from_p == "dunyalar" else from_p)
	if a == null: return
	var ax: float = a.pos.x + a.size.x * 0.5
	var b: Lyr.N = _tab_n.get(to_p) if to_p != "" else null
	var bx: float = (b.pos.x + b.size.x * 0.5) if b else ax
	var ff := clampf(f * 1.25, 0.0, 1.0)
	var x := lerpf(ax, bx, ff)
	var al := 1.0
	if from_p == "savas" or from_p == "dunyalar": al = ff if b else 0.0
	elif to_p == "savas": al = 1.0 - ff
	_dpill.visible = al > 0.01
	_dpill.modulate.a = al
	if spring:
		if _dpill_tw and _dpill_tw.is_valid(): _dpill_tw.kill()
		_dpill_tw = _dpill.create_tween().set_parallel(true)
		_dpill_tw.tween_property(_dpill, "position:x", ax, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_dpill_tw.tween_property(_dpill, "modulate:a", 0.0 if (from_p == "savas" or from_p == "dunyalar") else 1.0, 0.2)
	else:
		if _dpill_tw and _dpill_tw.is_valid(): _dpill_tw.kill()
		_dpill.position.x = x

## ── parmakla sayfa kaydırma (alt menü sırasında komşu sekme) ──
var _sw_n: Node2D = null       # önizlenen komşu sayfa
var _sw_p := ""

func _dock_index() -> int:
	return DOCK.find("savas" if page == "dunyalar" else page)

func _swipe_move(dx: float) -> void:
	if _slides.size(): return
	var cur: Node2D = pages.get(page)
	if cur == null: return
	var W := UIK.ui_size(get_viewport()).x
	var idx := _dock_index() + (1 if dx < 0 else -1)
	var np: String = DOCK[idx] if idx >= 0 and idx < DOCK.size() else ""
	if np != _sw_p:
		if _sw_n and _sw_n != cur: _sw_n.visible = false
		_sw_p = np
		_sw_n = pages.get(np) if np != "" and FileAccess.file_exists(Lyr.BASE + "pg_" + np + ".json") else null
	var k := 1.0 if _sw_n else 0.35          # komşu yoksa lastik direnç
	_pill_follow(page, np if _sw_n else "", absf(dx) / W)
	cur.position.x = dx * k
	cur.modulate.a = 1.0 - minf(0.5, absf(dx) / W * 0.6)
	if _sw_n:
		_sw_n.visible = true
		_sw_n.position.x = cur.position.x + (W if dx < 0 else -W)
		_sw_n.modulate.a = 0.5 + minf(0.5, absf(dx) / W)

func _swipe_end(dx: float, vel: float) -> void:
	var cur: Node2D = pages.get(page)
	if cur == null: return
	var W := UIK.ui_size(get_viewport()).x
	var go := _sw_p != "" and (absf(dx) > W * 0.22 or (absf(vel) > 650.0 and absf(dx) > 30.0 and signf(vel) == signf(dx)))
	var target := _sw_p
	_sw_p = ""
	var nb := _sw_n
	_sw_n = null
	if go and target != "":
		g.audio.play("tab")
		var L := _activate(target)
		if L == null: return
		if nb == null: L.position.x = W * (1.0 if dx < 0 else -1.0)
		_slide_pair(cur, L, dx < 0, 1.0)
	else:
		# geri yaylan
		_pill_follow(page, "", 0.0, true)
		_slides.clear()
		_slides.append({"L": cur, "from": cur.position.x, "to": 0.0, "a0": cur.modulate.a, "a1": 1.0, "t0": _t, "dur": 0.26, "out": false})
		if nb:
			_slides.append({"L": nb, "from": nb.position.x, "to": W * signf(nb.position.x), "a0": nb.modulate.a, "a1": 0.4, "t0": _t, "dur": 0.26, "out": true})

func _page(p: String) -> Node2D:
	if pages.has(p): return pages[p]
	if not FileAccess.file_exists(Lyr.BASE + "pg_" + p + ".json"): return null
	if p == "cephane":
		var Ap := ArmoryPage.new(self)
		_page_host().add_child(Ap)
		pages[p] = Ap
		return Ap
	if p == "kahraman":
		var Hp := HeroesPage.new(self)
		_page_host().add_child(Hp)
		pages[p] = Hp
		return Hp
	if p == "etkinlik":
		var Ep := EventsPage.new(self)
		_page_host().add_child(Ep)
		pages[p] = Ep
		return Ep
	if p == "magaza":
		var Sp := ShopPage.new(self)
		_page_host().add_child(Sp)
		pages[p] = Sp
		return Sp
	if p == "dunyalar":
		var J := JourneyPage.new(self)
		_page_host().add_child(J)
		pages[p] = J
		return J
	var L := Lyr.make("pg_" + p, ["#map-canvas-3d"] if p == "savas" else [])
	# sayfa, kabuğun .page-viewport düğümüne asılır: gök/zerrelerin üstünde, alt gezinmenin altında
	_page_host().add_child(L)
	L.position = Vector2.ZERO
	L.stretch_h(Scr.dh_of(self))
	pages[p] = L
	if p == "savas": _bind_home(L)
	return L

## sayfa görünüm alanı: kaydırılan içerik üst çubuğa/alt gezinmeye taşmasın (scissor kırpma)
var _pclip: Control
func _page_host() -> Node:
	if _pclip: return _pclip
	var vp := shell.find(".page-viewport")
	_pclip = Control.new()
	_pclip.name = "pageclip"
	_pclip.clip_contents = true
	_pclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if vp:
		_pclip.size = vp.size
		vp.host.add_child(_pclip)
	else:
		_pclip.size = UIK.ui_size(get_viewport())
		add_child(_pclip)
	return _pclip

var _idleT := 0.0
func _process(dt: float) -> void:
	if not visible: return
	_t += dt
	_idle_refresh(dt)
	if page == "savas": _anim_slots()
	for H in _hin.duplicate():
		var kh0 := (_t - float(H.t0)) / float(H.d)
		if kh0 >= 0.0: _hin_set(H, kh0)
		if kh0 >= 1.0: _hin.erase(H)
	for S in _slides.duplicate():
		var L: Node2D = S.L
		var k := minf(1.0, (_t - float(S.t0)) / float(S.dur))
		var e := 1.0 - pow(1.0 - k, 3.0)
		L.position.x = lerpf(float(S.from), float(S.to), e)
		L.modulate.a = lerpf(float(S.a0), float(S.a1), e)
		if k >= 1.0:
			_slides.erase(S)
			if S.out:
				L.visible = false
				_reset_page(L)
	for S2 in _stg.duplicate():
		if not is_instance_valid(S2.L):
			_stg.erase(S2)
			continue
		var L2: Lyr = S2.L
		var N3: Lyr.N = S2.n
		var ks := (_t - float(S2.t0)) / 0.34
		if ks < 0.0: continue
		if ks >= 1.0:
			N3.op_mul = 1.0
			N3.extra = Transform2D.IDENTITY
			_stg.erase(S2)
		else:
			var q := ks - 1.0
			var eb := 1.0 + 2.4 * q * q * q + 1.4 * q * q
			N3.op_mul = minf(1.0, ks * 2.2)
			N3.extra = Transform2D(0, Vector2.ONE * lerpf(0.95, 1.0, eb), 0, Vector2(0, 18.0 * (1.0 - eb)))
		L2.set_dyn(N3)
	# kaydırma alanı: sayfa görünüm alanı (üst çubuk ile alt menü arası)
	if _pclip: swipe_rect = _pclip.get_global_rect()
	# yuva sayaçları (web updateChestCountdowns: 1 sn)
	_slotTick += dt
	if _slotTick >= 1.0 and page == "savas" and home:
		_slotTick = 0.0
		if g.chests.tick(): render_slots()
		else: _slot_texts()
		_free_text()
	# sekme zıplaması (dk-hop 420 ms): ezil → uzan → otur
	for hn in _hops.keys():
		var kh := (_t - float(_hops[hn])) / 0.42
		var H: Lyr.N = hn
		if kh >= 1.0:
			_hops.erase(hn)
			H.extra = Transform2D.IDENTITY
		else:
			var sx := 1.0
			var sy := 1.0
			if kh < 0.25:
				var u := kh / 0.25
				sx = lerpf(1.0, 1.12, u); sy = lerpf(1.0, 0.86, u)
			elif kh < 0.6:
				var u2 := (kh - 0.25) / 0.35
				sx = lerpf(1.12, 0.95, u2); sy = lerpf(0.86, 1.08, u2)
			else:
				var u3 := (kh - 0.6) / 0.4
				sx = lerpf(0.95, 1.0, u3); sy = lerpf(1.08, 1.0, u3)
			H.extra = Transform2D(0, Vector2(sx, sy), 0, Vector2(0, -4.0 * sin(clampf(kh / 0.6, 0, 1) * PI)))
		shell.set_dyn(H)
	# cüzdan zıplaması (v74Bump 360 ms: 1 → 1,1 → 1)
	for bn in _bumps.keys():
		var kb := (_t - float(_bumps[bn])) / 0.36
		var N2: Lyr.N = bn
		if kb >= 1.0:
			_bumps.erase(bn)
			N2.extra = Transform2D.IDENTITY
		else:
			var sc := 1.0 + 0.1 * (kb / 0.35 if kb < 0.35 else 1.0 - (kb - 0.35) / 0.65)
			N2.extra = Transform2D(0, Vector2.ONE * sc, 0, Vector2.ZERO)
		shell.set_dyn(N2)
	# sayaç geçişleri (420 ms kübik)
	for key in _tw.keys():
		var T: Array = _tw[key]
		var k2 := minf(1.0, (_t - float(T[2])) / 0.42)
		var v := lerpf(float(T[0]), float(T[1]), 1.0 - pow(1.0 - k2, 3))
		var n := shell.find_id(key)
		if n: shell.set_text(n, str(int(round(v))))
		if k2 >= 1.0: _tw.erase(key)

# ═══════════ ÜST ÇUBUK ═══════════

## seviye rozetinde bekleyen ödül noktası
var _lvN = null
var _lvDot: Node2D
func refresh_lv_dot() -> void:
	if _lvN == null: return
	var on: bool = g.aj_pending().size() > 0
	if on and _lvDot == null:
		_lvDot = Node2D.new()
		_lvDot.position = Vector2(_lvN.size.x - 6, 6)
		_lvDot.z_index = 6
		var t0 := Time.get_ticks_msec()
		_lvDot.draw.connect(func():
			var tt := (Time.get_ticks_msec() - t0) / 1000.0
			var k := 1.0 + 0.18 * absf(sin(tt * 4.5))
			_lvDot.draw_set_transform(Vector2(0, -2.0 * absf(sin(tt * 4.5))), 0.0, Vector2(k, k))
			_lvDot.draw_circle(Vector2.ZERO, 12, Color(1, 0.82, 0.2, 0.2))
			_lvDot.draw_circle(Vector2(1, 2), 7.5, Color(0, 0, 0, 0.5))
			_lvDot.draw_circle(Vector2.ZERO, 7.5, Color("#f6cf74"))
			_lvDot.draw_arc(Vector2.ZERO, 7.5, 0, TAU, 24, Color("#3a2200"), 1.5, true)
			_lvDot.draw_circle(Vector2(-2.2, -2.2), 2.0, Color(1, 1, 1, 0.8)))
		_lvN.node.add_child(_lvDot)
		shell.set_dyn(_lvN)
		var tw := _lvDot.create_tween().set_loops()
		tw.tween_callback(func(): if is_instance_valid(_lvDot) and _lvDot.is_visible_in_tree(): _lvDot.queue_redraw()).set_delay(0.033)
	elif not on and _lvDot:
		_lvDot.queue_free()
		_lvDot = null

func refresh_wallet(instant := false) -> void:
	if shell == null: return
	var r: float = g.read_rubies()
	var s: float = g.read_stones()
	for pair in [["#menu-ruby-val", r, _ruby], ["#menu-stone-val", s, _stone]]:
		if _flying.get(pair[0], false): continue      # uçuş sayacı parça parça artırıyor
		if instant or Settings.data.get("rm", false): shell.set_text(shell.find_id(pair[0]), str(int(pair[1])))
		elif pair[1] != pair[2]: _tw[pair[0]] = [pair[2], pair[1], _t]
	_ruby = r
	_stone = s

# ── para uçuşu (ui.js rewardFrom / flyCurrency) ──
var _flying := {}            # sayaç kimliği → uçuş sürüyor
var _bumps := {}             # .tb-cur düğümü → başlangıç (zıplama 360 ms)

## ödül veren düğme: artış olan cüzdana kaynaktan uçuş, yoksa sayarak tazeleme.
## Ödül VERİLDİKTEN sonra, kaynak düğüm yeniden kurulmadan ÖNCE çağrılır.
func reward_from(L: Lyr, n: Lyr.N) -> void:
	var up_r: bool = g.read_rubies() > _ruby
	var up_s: bool = g.read_stones() > _stone
	var ok := L != null and n != null and is_instance_valid(L) and L.is_visible_in_tree() and visible
	if ok and up_r: fly_currency(L, n, "ruby")
	if ok and up_s: fly_currency(L, n, "stone")
	refresh_wallet()      # uçmayan sayaç (ör. bozdurmada azalan gem) sayarak tazelenir

func _uiroot_pos(L: Lyr, n: Lyr.N) -> Vector2:
	var root: Node2D = g.ui.uiroot
	var gp: Vector2 = L.get_global_transform() * L.rect_of(n).get_center()
	return root.get_global_transform().affine_inverse() * gp

func fly_currency(L: Lyr, n: Lyr.N, kind: String, on_done := Callable()) -> void:
	var key := "#menu-ruby-val" if kind == "ruby" else "#menu-stone-val"
	var val := shell.find_id(key)
	var ic := shell.find("." + kind)
	if val == null or ic == null or Settings.data.get("rm", false) or _flying.get(key, false):
		refresh_wallet()
		if on_done.is_valid(): on_done.call()
		return
	var cur: Lyr.N = shell.by_id.get(str(val.d.parent))
	var target: float = g.read_rubies() if kind == "ruby" else g.read_stones()
	var base: float = _ruby if kind == "ruby" else _stone
	_tw.erase(key)
	shell.set_text(val, str(int(base)))
	_flying[key] = true
	if kind == "ruby": _ruby = target
	else: _stone = target
	var F := FxFly.new()
	F.z_index = 50
	F.col = Color(1.0, 0.82, 0.48) if kind == "ruby" else Color(0.78, 0.61, 1.0)
	F.src = _uiroot_pos(L, n)
	F.dst = _uiroot_pos(shell, ic)
	# net, konturlu para sprite'ı (cüzdan ikonunun kopyası kırpma malzemesiyle silik çıkıyordu)
	F.tex = load("res://assets/fx/currency/" + ("coin" if kind == "ruby" else "gem") + ".png")
	F.on_arrive = func(i: int, total: int):
		shell.set_text(val, str(int(round(base + (target - base) * float(i) / total))))
		if cur: _bumps[cur] = _t
		if i == 1: g.audio.play("walletin")
	F.on_done = func():
		_flying.erase(key)
		refresh_wallet(true)
		if on_done.is_valid(): on_done.call()
	g.ui.uiroot.add_child(F)
	F.start()

func _top() -> void:
	var alv: int = g.account_level()
	var ap: Dictionary = g.account_progress()
	shell.set_text(shell.find_id("#tbl-num"), str(alv))
	if _xpMat: _xpMat.set_shader_parameter("p", minf(100.0, float(ap.cur) / maxf(1.0, float(ap.need)) * 100.0))
	# günlük rozeti: bekleyen iş sayısı
	var n := 0
	var d = g.dailies
	if d:
		d.touch()
		if d.pending(): n += 1
	for t in range(1, g.bp_tier() + 1):
		if g.bp_can_claim(t, "free") or g.bp_can_claim(t, "premium"):
			n += 1
			break
	var nb := shell.find_id("#tb-daily-n")
	if nb:
		shell.set_hidden(nb, n == 0)
		shell.set_text(nb, str(n))

# ═══════════ SAVAŞ SAYFASI ═══════════

func home_target() -> Dictionary:
	var pick = g.ui.stored_pick() if g.ui.has_method("stored_pick") else null
	if pick is Dictionary: return {"w": int(pick.w), "m": int(pick.m)}
	var w := 0
	var lw = Store.get_item("kh_lastWorld")
	if lw != null: w = int(lw)
	if w < 1 or w > D.WORLDS.size() or not D.worldUnlocked(g.progress, w): return D.nextMission(g.progress)
	return {"w": w, "m": mini(D.MISSIONS_PER_WORLD, int(g.progress.get(w, 0)) + 1)}

func _bind_home(L: Lyr) -> void:
	home = L
	ComicSkin.skin_home(L)
	btn(L, L.find_id("#btn-start"), func():
		g.audio.play("cta")
		var nm := home_target()
		g.start_run(int(nm.w), int(nm.m)), 0.97)
	btn(L, L.find_id("#home-map"), func(): g.audio.play("click"); _open_worlds(), 0.985)
	# bölüm şeridi: doğrudan oynanan dünyanın bölüm seçimi
	btn(L, L.find_id("#map-pedestal"), func(): g.audio.play("click"); _open_chapters(), 0.985)
	btn(L, L.find_id("#free-chest"), func(): _free_chest())
	btn(L, L.find_id("#victory-chest"), func(): _victory_chest())
	# yuvalar: boş yuva düğümü düğme değildir (web: div); dolu yuva kendi katmanıyla
	# gök tırmanışı önizlemesi (#map-canvas-3d'nin yerine, .map-float içinde)
	_mapN = L.find(".map-float")
	if _mapN:
		_map = ArenaArt.new()      # CR arena kartı gibi: oyunun kendi 3B dioraması
		_map.set_clip(L.clip_mat(_mapN))
		_mapN.node.add_child(_map)

func _open_worlds() -> void:
	if pages.has("dunyalar"): (pages["dunyalar"] as JourneyPage).ensure_worlds()
	await _tap("dunyalar")
	if pages.has("dunyalar"): (pages["dunyalar"] as JourneyPage).ensure_worlds()

func _open_chapters() -> void:
	var w := int(home_target().w)
	await _tap("dunyalar")
	if page == "dunyalar" and pages.has("dunyalar"):
		(pages["dunyalar"] as JourneyPage).render_chapters(w)
		(pages["dunyalar"] as JourneyPage).from_home = true

## arka plan (gizli sayfa) kurulumu: ağır sayfalar karelere yayılır
func _render_bg(p: String) -> void:
	if p == "magaza" and p != page: (pages[p] as ShopPage).render_staged()
	else: _render(p)

func _render(p: String) -> void:
	if p == "savas": _render_home()
	elif p == "dunyalar": (pages[p] as JourneyPage).open_worlds()
	elif p == "kahraman": (pages[p] as HeroesPage).render()
	elif p == "cephane": (pages[p] as ArmoryPage).render()
	elif p == "magaza": (pages[p] as ShopPage).render()
	elif p == "etkinlik": (pages[p] as EventsPage).render()

func _fill(L: Lyr, id: String, frac: float) -> void:
	var n := L.find_id(id)
	if n == null: return
	var par: Lyr.N = L.by_id.get(str(n.d.parent))
	var full: float = (par.size.x - n.pos.x * 2.0) if par else n.size.x
	L.fit_width(n, maxf(0.001, full * clampf(frac, 0, 1)), false)

var _mapKey: Array = []
func _render_home() -> void:
	var L := home
	if L == null: return
	var nm := home_target()
	var wd: Dictionary = D.WORLDS[int(nm.w) - 1]
	var cleared := int(g.progress.get(int(nm.w), 0))
	# harita çizimi yalnız dünya/ilerleme/boyut değişince yeniden kurulur (her ana sayfa dönüşünde değil)
	var mk := [int(nm.w), cleared, _mapN.size if _map else Vector2.ZERO]
	if _map and mk != _mapKey:
		_mapKey = mk
		_map.setup(wd, _mapN.size)
	L.set_text(L.find_id("#map-world-no"), str(nm.w))
	L.set_text(L.find_id("#map-world-name"), str(wd.name))
	_fill(L, "#map-world-fill", float(cleared) / D.MISSIONS_PER_WORLD)
	L.set_text(L.find_id("#map-world-count"), str(cleared) + "/" + str(D.MISSIONS_PER_WORLD))
	L.set_text(L.find_id("#map-mission-no"), str(nm.m))
	var def: Dictionary = D.missionDef(int(nm.w), int(nm.m))
	L.set_text(L.find_id("#battle-mission"), "GÖREV " + str(nm.m) + " · " + str(def.get("objective", "")))
	# sıradaki hedef satırı
	var G = Journey.next_goal(g)
	var ng := L.find_id("#next-goal")
	if ng:
		L.set_hidden(ng, G == null)
		if G != null: L.set_text(L.find_id("#next-goal-t"), str(G.txt))
	# ücretsiz / zafer sandığı
	_free_text()
	var vc: int = g.chests.vic_count()
	var vn: int = g.chests.vicNeed
	L.set_text(L.find_id("#victory-chest-state"), str(mini(vc, vn)) + "/" + str(vn))
	_fill(L, "#vc-fill", minf(1.0, float(vc) / maxf(1, vn)))
	render_slots()
	_top()

func _free_text() -> void:
	var fin: float = g.chests.free_ready_in()
	var fs := home.find_id("#free-chest-state")
	if fs: home.set_text(fs, "HAZIR — AÇ!" if fin <= 0 else ChestSystem.fmt_dur(fin))

func _free_chest() -> void:
	if g.chests.free_ready_in() > 0:
		g.audio.play("error")
		g.ui.toast("HENÜZ HAZIR DEĞİL")
		return
	if g.chests.claim_free():
		g.audio.play("claim")
		g.ui.chest_ceremony("ahsap", -1, func(): refresh_wallet(); render_slots(); _render_home())

func _victory_chest() -> void:
	if g.chests.vic_count() < g.chests.vicNeed:
		g.audio.play("error")
		g.ui.toast("HER " + str(g.chests.vicNeed) + " ZAFERDE BİR AÇILIR")
		return
	g.audio.play("claim")
	g.chests.claim_victory()
	g.ui.chest_ceremony("kan", -1, func(): refresh_wallet(); render_slots(); _render_home())

# ═══════════ SANDIK YUVALARI (renderChestRow) ═══════════

## Dolu yuva katmanları; satır en uzun yuvaya göre büyür ve yukarı doğru açılır
## (web: harita çerçevesi aynı miktar kısalır, SAVAŞ/kaide yukarı kayar).
func render_slots() -> void:
	var L := home
	if L == null: return
	var row := L.find_id("#chest-row")
	var empties := L.find_all(".chest-slot.empty")
	if row == null or empties.size() < 4: return
	g.chests.tick()
	var row_h0: float = row.d.get("_h0", row.size.y)
	var rowH := row_h0
	for i in 4:
		var c = g.chests.slots[i]
		var key := "" if c == null else "cs_" + str(c.t) + "_" + str(c.st)
		if key != _slotKey[i]:
			if _slotL[i]:
				unbtn(_slotL[i])
				(_slotL[i] as Lyr).queue_free()
				_slotL[i] = null
			_slotKey[i] = key
			if key != "" and FileAccess.file_exists(Lyr.BASE + key + ".json"):
				var S := Lyr.make(key)
				row.host.add_child(S)
				_slotL[i] = S
				ComicSkin.skin_slot(S, str(c.t), str(c.st))
				var idx := i
				btn(S, S.nodes[0], func(): _slot_tap(idx), 0.95)
				# ilerleme dolumu: yakalamadaki satır içi scaleX betikten
				var pc := S.find(".cs-prog")
				if pc:
					for k in pc.kids:
						if String(k.d.get("kind", "el")) == "el": k.base_tf = []
		L.set_hidden(empties[i], _slotL[i] != null)
		if _slotL[i]: rowH = maxf(rowH, (_slotL[i] as Lyr).nodes[0].d.get("_h0", (_slotL[i] as Lyr).nodes[0].size.y))
	L.stretch_h(Scr.dh_of(self))
	# satır yukarı doğru büyür: harita çerçevesi aynı miktar kısalır, aradakiler yukarı kayar (web ölçümü)
	var dhr := rowH - row_h0 + 20.0     # +20: ortadaki madalyon yuvaların süre yazısını örtmesin
	if dhr > 0.01:
		var ms := L.find(".map-stage")
		if ms: L.resize_h(ms, ms.size.y - dhr)
		var hm := L.find_id("#home-map")
		if hm: L.resize_h(hm, hm.size.y - dhr)
		var pd := L.find_id("#map-pedestal")
		if pd: L.move(pd, pd.pos - Vector2(0, dhr))
		for q in [L.find_id("#next-goal"), L.find(".battle-dock"), row]:
			if q: L.move(q, q.pos - Vector2(0, dhr))
	for i in 4:
		var E: Lyr.N = empties[i]
		if _slotL[i]:
			var S: Lyr = _slotL[i]
			S.position = E.pos
			S.resize_h(S.nodes[0], rowH)
		else:
			L.resize_h(E, rowH)
	if _map:
		var hw := int(home_target().w)
		var hc := int(g.progress.get(hw, 0))
		var mk := [hw, hc, _mapN.size]
		if mk != _mapKey:
			_mapKey = mk
			_map.setup(D.WORLDS[hw - 1], _mapN.size)
	_slot_texts()
	ComicSkin.refresh(L)

func _slot_texts() -> void:
	var now := Clock.now()
	for i in 4:
		var S: Lyr = _slotL[i]
		var c = g.chests.slots[i]
		if S == null or c == null: continue
		if c.st == "locked":
			var st := S.find(".cs-state")
			if st: S.set_text(st, ChestSystem.fmt_dur(g.chests.lock_ms(i)))
		elif c.st == "unlocking":
			var tm := S.find(".cs-state.timer")
			if tm: S.set_text(tm, ChestSystem.fmt_dur(float(c.at) - now))
			var tot: float = float(ChestSystem.chests()[c.t].time) * 1000.0
			var pr := 1.0 if tot <= 0 else clampf(1.0 - (float(c.at) - now) / tot, 0.0, 1.0)
			var pc := S.find(".cs-prog")
			if pc:
				for k in pc.kids:
					if String(k.d.get("kind", "el")) == "el":
						k.extra = Transform2D(0, Vector2(maxf(0.0001, pr), 1.0), 0, Vector2.ZERO)
						S.set_dyn(k)
			var sk := S.find(".cs-skip")
			if sk and sk.txt:
				var nv := str(int(g.chests.skip_cost_for(i)))
				if sk.txt.text != nv:
					var ow := sk.txt.text_width()
					S.set_text(sk, nv)
					S.fit_width(sk, sk.size.x + sk.txt.text_width() - ow)

var _slotHop := [-1.0, -1.0, -1.0, -1.0]
var _slotBusy := false
func _slot_tap(i: int) -> void:
	var c = g.chests.slots[i]
	if c == null or _slotBusy: return
	g.audio.play("click")
	# sandık önce yuvasından zıplar, sonra pencere / tören açılır
	_slotHop[i] = _t
	_slotBusy = true
	get_tree().create_timer(0.26).timeout.connect(func():
		_slotBusy = false
		g.chests.tick()
		var c2 = g.chests.slots[i]
		if c2 == null or not visible: return
		if c2.st == "ready":
			g.audio.play("panel")
			g.ui.chest_ceremony(str(c2.t), i, func(): refresh_wallet(); render_slots())
			return
		g.ui.chest_inspect(i))

## yuvadaki sandıklar canlı: nefes alır, hazır olan sabırsızca hoplar; dokununca yukarı fırlar
func _anim_slots() -> void:
	for i in 4:
		var S = _slotL[i]
		if S == null or not is_instance_valid(S): continue
		var n: Lyr.N = (S as Lyr).find(".chest-svg")
		if n == null: continue
		var c = g.chests.slots[i]
		var ph := _t * 2.4 + i * 1.7
		var y := -sin(ph) * 1.4
		var sx := 1.0 + 0.02 * sin(ph * 2.0)
		var sy := 1.0 - 0.02 * sin(ph * 2.0)
		var rot := 0.0
		if c and c.st == "ready":
			var hp := pow(maxf(0.0, sin(_t * 3.4 + i)), 5.0)
			y -= hp * 9.0
			rot = 0.06 * sin(_t * 13.0) * hp
		var h0: float = _slotHop[i]
		if h0 >= 0.0:
			var k := (_t - h0) / 0.42
			if k >= 1.0: _slotHop[i] = -1.0
			else:
				y -= sin(k * PI) * 30.0
				sy *= 1.0 + 0.22 * sin(k * PI)
				sx *= 1.0 - 0.12 * sin(k * PI)
				rot += 0.10 * sin(k * TAU)
		var c0: Vector2 = n.size * 0.5
		n.extra = Transform2D(rot, Vector2(sx, sy), 0, Vector2(0, y) + c0 - (Transform2D(rot, Vector2(sx, sy), 0, Vector2.ZERO) * c0))
		(S as Lyr).set_dyn(n)
