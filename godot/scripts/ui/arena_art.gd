class_name ArenaArt
extends Node2D
## Dünya önizlemesi: çizgi roman tarzı UÇAN ADA çizimi (tools/islands/gen.py → assets/ui/arena/w<n>.png).
## Arkada dünya renginde sade gece zemini ve adanın ardında yumuşak bir ışık; ada yavaşça süzülür,
## altındaki gölge nefes alır. Kilitliyse ada karanlık ve durgun.

var wd: Dictionary = {}
var box := Vector2(358, 279)
var art_h := 0.0          # arenanın kapladığı üst alan (0 → tüm kutu)
var locked := false
var _tex: Texture2D
var _sprite: Sprite2D
var _shadow: Node2D
var _y0 := 0.0
var _dsz := Vector2.ZERO
var _t := 0.0
var _ph := 0.0

static func path_of(w: int) -> String:
	return "res://assets/ui/arena/w" + str(w) + ".png"

func setup(world: Dictionary, sz: Vector2, top_h := 0.0, is_locked := false) -> void:
	wd = world
	box = sz
	art_h = top_h
	locked = is_locked
	_ph = float(int(wd.get("id", 1))) * 1.7
	_tex = UITex.get_tex(path_of(int(wd.get("id", 1))))
	_stars.clear()
	_build()
	queue_redraw()

func set_clip(m: Material) -> void:
	material = m
	for c in [_shadow, _sprite]:
		if c: (c as CanvasItem).use_parent_material = true

func _build() -> void:
	for c in get_children(): c.queue_free()
	_sprite = null
	_front = null
	if _tex == null: return
	var ah := art_h if art_h > 0.0 else box.y
	var ts := Vector2(_tex.get_size())
	var s := minf(box.x * 0.9 / ts.x, ah * 0.9 / ts.y)
	_dsz = ts * s
	_y0 = ah * 0.5
	_shadow = Node2D.new()
	_shadow.use_parent_material = true
	_shadow.position = Vector2(box.x * 0.5, _y0 + _dsz.y * 0.47)
	_shadow.draw.connect(func():
		var B := TriBatch.new()
		B.radial(Vector2.ZERO, _dsz.x * 0.34, Color(0, 0, 0, 0.42 if not locked else 0.25), Color(0, 0, 0, 0.0), 0.22)
		B.flush(_shadow))
	add_child(_shadow)
	_sprite = Sprite2D.new()
	_sprite.use_parent_material = true
	_sprite.texture = _tex
	_sprite.scale = Vector2.ONE * s
	_sprite.position = Vector2(box.x * 0.5, _y0)
	if locked: _sprite.modulate = Color(0.32, 0.3, 0.38)
	add_child(_sprite)

func _wc() -> Color:
	return Color(str(wd.get("color", "#8a6cff")))

var _stars: Array = []        # [pos, r, ph]
var _flies: Array = []        # [pos, v, ph, r]
var _fogs: Array = []         # [y, x0, w, h, sp, a]

func _seed_fx() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(wd.get("id", 1)) * 977
	_stars.clear(); _flies.clear(); _fogs.clear()
	var ah := art_h if art_h > 0.0 else box.y
	for i in 38:
		_stars.append([Vector2(rng.randf() * box.x, rng.randf() * ah * 0.75), rng.randf_range(0.6, 1.6), rng.randf() * TAU])
	for i in 14:
		_flies.append([Vector2(rng.randf() * box.x, rng.randf_range(ah * 0.25, ah)), Vector2(rng.randf_range(-6, 6), rng.randf_range(-16, -6)), rng.randf() * TAU, rng.randf_range(1.2, 2.4)])
	for i in 3:
		_fogs.append([ah * rng.randf_range(0.62, 0.92), rng.randf() * box.x, rng.randf_range(160, 260), rng.randf_range(16, 30), rng.randf_range(4, 9) * (1 if i % 2 else -1), rng.randf_range(0.05, 0.09)])

func _draw() -> void:
	if wd.is_empty(): return
	if _stars.is_empty(): _seed_fx()
	var col := _wc()
	var top := col.darkened(0.78)
	var mid := col.darkened(0.6)
	var bot := Color("#0b0712")
	var ah := art_h if art_h > 0.0 else box.y
	# gece göğü: üç duraklı dikey geçiş
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(box.x, 0), Vector2(box.x, ah * 0.55), Vector2(0, ah * 0.55)]),
		PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, ah * 0.55), Vector2(box.x, ah * 0.55), box, Vector2(0, box.y)]),
		PackedColorArray([mid, mid, bot, bot]))
	var lk := 0.35 if locked else 1.0
	# yıldızlar (parlayıp söner)
	for S in _stars:
		var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(_t * 1.7 + float(S[2])))
		draw_circle(S[0], float(S[1]), Color(1, 0.96, 0.9, 0.55 * tw * lk))
	# adanın ardında dönen ışık hüzmeleri
	var c := Vector2(box.x * 0.5, ah * 0.42)
	if not locked:
		var R := box.x * 0.75
		var rot := _t * 0.12
		for i in 12:
			var a0 := rot + i * TAU / 12.0
			var a1 := a0 + TAU / 12.0 * 0.42
			draw_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * R, c + Vector2(cos(a1), sin(a1)) * R]),
				PackedColorArray([Color(col.lightened(0.35), 0.22), Color(col, 0.0), Color(col, 0.0)]))
	# yumuşak dünya ışığı
	var B := TriBatch.new()
	B.radial(c, box.x * 0.62, Color(col, 0.38 * lk), Color(col, 0.0), 0.7)
	B.radial(c, box.x * 0.26, Color(col.lightened(0.45), 0.22 * lk), Color(col, 0.0), 0.6)
	B.flush(self)
	# sürüklenen sis şeritleri
	for F in _fogs:
		var x := fposmod(float(F[1]) + _t * float(F[4]), box.x + float(F[2])) - float(F[2]) * 0.5
		var B2 := TriBatch.new()
		B2.radial(Vector2(x, float(F[0])), float(F[2]) * 0.5, Color(col.lightened(0.5), float(F[5]) * lk), Color(col, 0.0), 0.3)
		B2.flush(self)

## ön plan: ateş böcekleri / korlar + kenar karartması (adanın üstünde)
func _draw_front(d: Node2D) -> void:
	var col := _wc().lightened(0.55)
	var ah := art_h if art_h > 0.0 else box.y
	if not locked:
		for F in _flies:
			var p: Vector2 = F[0]
			var fl := 0.5 + 0.5 * sin(_t * 3.0 + float(F[2]))
			d.draw_circle(p, float(F[3]) * 2.6, Color(col, 0.10 * fl))
			d.draw_circle(p, float(F[3]) * 0.8, Color(1, 0.95, 0.8, 0.75 * fl))
	# vinyet: kenarlar ve alt koyulaşır, kart derinlik kazanır
	var e := 34.0
	var k0 := Color(0, 0, 0, 0.45)
	var k1 := Color(0, 0, 0, 0.0)
	d.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(e, 0), Vector2(e, box.y), Vector2(0, box.y)]), PackedColorArray([k0, k1, k1, k0]))
	d.draw_polygon(PackedVector2Array([Vector2(box.x - e, 0), Vector2(box.x, 0), Vector2(box.x, box.y), Vector2(box.x - e, box.y)]), PackedColorArray([k1, k0, k0, k1]))
	d.draw_polygon(PackedVector2Array([Vector2(0, box.y - 60), Vector2(box.x, box.y - 60), box, Vector2(0, box.y)]), PackedColorArray([k1, k1, Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5)]))
	d.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(box.x, 0), Vector2(box.x, 40), Vector2(0, 40)]), PackedColorArray([Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.35), k1, k1]))

var _front: Node2D

func _process(dt: float) -> void:
	if _sprite == null or not is_visible_in_tree(): return
	_t += dt
	if _front == null:
		_front = Node2D.new()
		_front.use_parent_material = true
		_front.draw.connect(func(): _draw_front(_front))
		add_child(_front)
	if locked: return             # kilitli: tek sefer çizilir, kare başı maliyet yok
	var ah := art_h if art_h > 0.0 else box.y
	for F in _flies:
		var p: Vector2 = F[0]
		p += (F[1] as Vector2) * dt + Vector2(sin(_t * 0.9 + float(F[2])) * 8.0 * dt, 0)
		if p.y < ah * 0.1: p = Vector2(randf() * box.x, ah)
		F[0] = p
	queue_redraw()
	_front.queue_redraw()
	var b := sin(_t * 1.3 + _ph)
	_sprite.position.y = _y0 + b * 5.0
	_shadow.scale = Vector2.ONE * (1.0 - b * 0.06)
