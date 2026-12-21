class_name ArenaArt
extends Node2D
## Dünya önizlemesi: çizgi roman tarzı UÇAN ADA çizimi (tools/islands/gen.py → assets/ui/arena/w<n>.png).
## Arkada karanlık bir gece: koyu gök, adanın ardında soluk ay halesi, uzakta iki kat dağ
## silueti, önünden süzülen kara bulutlar, seyrek titreşen yıldızlar ve yükselen korlar.
## Ağır katmanlar (gök, hale, dağlar, vinyet) bir kez çizilir; yalnız bulut/yıldız/kor katmanları
## 30 Hz'de yenilenir — FPS'e yük olmaz. Ada yavaşça süzülür; kilitliyse karanlık ve durgun.

var wd: Dictionary = {}
var box := Vector2(358, 279)
var art_h := 0.0          # arenanın kapladığı üst alan (0 → tüm kutu)
var locked := false
var _tex: Texture2D
var _sprite: Sprite2D
var _shadow: Node2D
var _mid: Node2D          # ada arkası hareketli katman (yıldız, bulut)
var _front: Node2D        # ada önü hareketli katman (korlar)
var _vig: Node2D          # ada önü sabit katman (vinyet)
var _y0 := 0.0
var _dsz := Vector2.ZERO
var _t := 0.0
var _ph := 0.0
var _acc := 0.0

var _stars: Array = []        # [pos, r, ph, hız]
var _clouds: Array = []       # [y, x0, ölçek, hız, puflar[[dx, dy, r]]]
var _embers: Array = []       # [pos, v, ph, r]
var _ridge0 := PackedVector2Array()
var _ridge1 := PackedVector2Array()

static func path_of(w: int) -> String:
	return "res://assets/ui/arena/w" + str(w) + ".png"

func setup(world: Dictionary, sz: Vector2, top_h := 0.0, is_locked := false) -> void:
	wd = world
	box = sz
	art_h = top_h
	locked = is_locked
	_ph = float(int(wd.get("id", 1))) * 1.7
	_tex = UITex.get_tex(path_of(int(wd.get("id", 1))))
	_seed_fx()
	_build()
	queue_redraw()

func set_clip(m: Material) -> void:
	material = m
	for c in [_shadow, _sprite, _mid, _front, _vig]:
		if c: (c as CanvasItem).use_parent_material = true

func _ah() -> float: return art_h if art_h > 0.0 else box.y

func _layer(cb: Callable) -> Node2D:
	var n := Node2D.new()
	n.use_parent_material = true
	n.draw.connect(func(): cb.call(n))
	add_child(n)
	return n

func _build() -> void:
	for c in get_children(): c.queue_free()
	_sprite = null
	if _tex == null: return
	var ah := _ah()
	var ts := Vector2(_tex.get_size())
	var s := minf(box.x * 0.9 / ts.x, ah * 0.9 / ts.y)
	_dsz = ts * s
	_y0 = ah * 0.5
	_mid = _layer(_draw_mid)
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
	_front = _layer(_draw_front)
	_vig = _layer(_draw_vig)

func _seed_fx() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(wd.get("id", 1)) * 977 + 13
	var ah := _ah()
	_stars.clear(); _clouds.clear(); _embers.clear()
	for i in 26:
		_stars.append([Vector2(rng.randf() * box.x, rng.randf() * ah * 0.55), rng.randf_range(0.5, 1.3), rng.randf() * TAU, rng.randf_range(0.6, 1.8)])
	for i in 4:
		var puffs := []
		for j in 6:
			puffs.append([rng.randf_range(-70, 70), rng.randf_range(-8, 8) + absf(j - 2.5) * 2.5, rng.randf_range(16, 30)])
		_clouds.append([ah * rng.randf_range(0.10, 0.42) if i < 2 else ah * rng.randf_range(0.70, 0.88),
			rng.randf() * box.x, rng.randf_range(0.8, 1.25), rng.randf_range(3.0, 7.0) * (1.0 if i % 2 == 0 else -1.0), puffs])
	for i in 10:
		_embers.append([Vector2(rng.randf() * box.x, rng.randf_range(ah * 0.3, ah)), Vector2(rng.randf_range(-4, 4), rng.randf_range(-14, -6)), rng.randf() * TAU, rng.randf_range(0.9, 1.7)])
	# dağ silüetleri: iki kat, kırık sırt hattı (orta değer yerleşimi)
	_ridge0 = _ridge(rng, ah * 0.66, 26.0, 9)
	_ridge1 = _ridge(rng, ah * 0.80, 20.0, 12)

func _ridge(rng: RandomNumberGenerator, base: float, amp: float, n: int) -> PackedVector2Array:
	var P := PackedVector2Array()
	P.append(Vector2(-10, box.y + 2))
	for i in n + 1:
		var x := -10.0 + (box.x + 20.0) * float(i) / float(n)
		P.append(Vector2(x, base - rng.randf_range(0.2, 1.0) * amp))
		if i < n: P.append(Vector2(x + (box.x + 20.0) / float(n) * 0.5, base - rng.randf_range(0.0, 0.45) * amp))
	P.append(Vector2(box.x + 10, box.y + 2))
	return P

func _wc() -> Color:
	return Color(str(wd.get("color", "#8a6cff")))

## sabit arka: koyu gök + ay halesi + dağlar (bir kez çizilir)
func _draw() -> void:
	if wd.is_empty(): return
	var col := _wc()
	var ah := _ah()
	var night := Color("#07060c")
	var top := night.lerp(col, 0.07)
	var hor := night.lerp(col, 0.30)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(box.x, 0), Vector2(box.x, ah * 0.62), Vector2(0, ah * 0.62)]),
		PackedColorArray([top, top, hor, hor]))
	draw_polygon(PackedVector2Array([Vector2(0, ah * 0.62), Vector2(box.x, ah * 0.62), box, Vector2(0, box.y)]),
		PackedColorArray([hor, hor, night, night]))
	var lk := 0.4 if locked else 1.0
	# adanın ardında soluk, soğuk ay halesi (dünya rengine hafif çekilmiş)
	var c := Vector2(box.x * 0.5, ah * 0.36)
	var moon := Color("#f4e6d0").lerp(col.lightened(0.4), 0.35)
	var B := TriBatch.new()
	B.radial(c, box.x * 0.58, Color(col.darkened(0.15), 0.17 * lk), Color(col, 0.0), 0.75)
	B.radial(c, box.x * 0.26, Color(moon, 0.20 * lk), Color(moon, 0.0), 0.55)
	B.radial(c, box.x * 0.11, Color(moon, 0.16 * lk), Color(moon, 0.0), 0.4)
	B.flush(self)
	# uzak dağlar (iki ton; arkadaki ufka karışır)
	draw_colored_polygon(_ridge0, night.lerp(col, 0.22).darkened(0.25))
	draw_colored_polygon(_ridge1, night.lerp(col, 0.10).darkened(0.35))
	# sırt hattında ince ay ışığı
	var rim := PackedVector2Array()
	for i in range(1, _ridge0.size() - 1): rim.append(_ridge0[i])
	draw_polyline(rim, Color(moon, 0.10 * lk), 1.0, true)

## ada arkası hareketli: titreşen yıldızlar + süzülen kara bulutlar
func _draw_mid(d: Node2D) -> void:
	var col := _wc()
	var lk := 0.35 if locked else 1.0
	for S in _stars:
		var tw := 0.5 + 0.5 * sin(_t * float(S[3]) + float(S[2]))
		tw = tw * tw
		var p: Vector2 = S[0]
		d.draw_circle(p, float(S[1]), Color(1, 0.96, 0.9, (0.15 + 0.6 * tw) * lk))
		if float(S[1]) > 1.1 and tw > 0.7:
			var k := (tw - 0.7) / 0.3 * 3.5
			d.draw_line(p - Vector2(k, 0), p + Vector2(k, 0), Color(1, 1, 1, 0.25 * tw * lk), 1.0)
			d.draw_line(p - Vector2(0, k), p + Vector2(0, k), Color(1, 1, 1, 0.25 * tw * lk), 1.0)
	# bulutlar opak çizilir (önceden gökle karıştırılmış renk): yarı saydam dairelerin
	# üst üste binip halka izi bırakması olmaz; üst kenarda ince ay ışığı
	var moon := Color("#f4e6d0").lerp(col.lightened(0.4), 0.35)
	for C in _clouds:
		var sc := float(C[2])
		var x := fposmod(float(C[1]) + _t * float(C[3]), box.x + 200.0) - 100.0
		var y := float(C[0])
		var sky := _sky_at(y, col)
		var body := sky.lerp(Color("#050409"), 0.5 if not locked else 0.3)
		var rim := sky.lerp(moon, 0.22 * lk)
		for P in C[4]:
			d.draw_circle(Vector2(x + float(P[0]) * sc, y + float(P[1]) * sc - 2.0), float(P[2]) * sc, rim, true, -1.0, true)
		for P in C[4]:
			d.draw_circle(Vector2(x + float(P[0]) * sc, y + float(P[1]) * sc), float(P[2]) * sc, body, true, -1.0, true)

func _sky_at(y: float, col: Color) -> Color:
	var night := Color("#07060c")
	var top := night.lerp(col, 0.07)
	var hor := night.lerp(col, 0.30)
	var ah := _ah()
	if y < ah * 0.62: return top.lerp(hor, clampf(y / (ah * 0.62), 0.0, 1.0))
	return hor.lerp(night, clampf((y - ah * 0.62) / maxf(1.0, box.y - ah * 0.62), 0.0, 1.0))

## ada önü hareketli: yükselen korlar (dünya renginde yumuşak hale)
func _draw_front(d: Node2D) -> void:
	if locked: return
	var col := _wc().lightened(0.5)
	for E in _embers:
		var p: Vector2 = E[0]
		var fl := 0.55 + 0.45 * sin(_t * 2.6 + float(E[2]))
		var fade := clampf((p.y - _ah() * 0.12) / (_ah() * 0.3), 0.0, 1.0)
		d.draw_circle(p, float(E[3]) * 3.0, Color(col, 0.07 * fl * fade))
		d.draw_circle(p, float(E[3]) * 0.75, Color(1, 0.9, 0.75, 0.8 * fl * fade))

## ada önü sabit: kenar karartması (kart derinliği) — bir kez çizilir
func _draw_vig(d: Node2D) -> void:
	var k1 := Color(0, 0, 0, 0.0)
	var e := 40.0
	var k0 := Color(0, 0, 0, 0.5)
	d.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(e, 0), Vector2(e, box.y), Vector2(0, box.y)]), PackedColorArray([k0, k1, k1, k0]))
	d.draw_polygon(PackedVector2Array([Vector2(box.x - e, 0), Vector2(box.x, 0), Vector2(box.x, box.y), Vector2(box.x - e, box.y)]), PackedColorArray([k1, k0, k0, k1]))
	d.draw_polygon(PackedVector2Array([Vector2(0, box.y - 70), Vector2(box.x, box.y - 70), box, Vector2(0, box.y)]), PackedColorArray([k1, k1, Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.6)]))
	d.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(box.x, 0), Vector2(box.x, 46), Vector2(0, 46)]), PackedColorArray([Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.45), k1, k1]))

func _process(dt: float) -> void:
	if _sprite == null or locked or not is_visible_in_tree(): return
	_t += dt
	var b := sin(_t * 1.3 + _ph)
	_sprite.position.y = _y0 + b * 5.0
	_shadow.scale = Vector2.ONE * (1.0 - b * 0.06)
	# yavaş katmanlar 30 Hz yeter
	_acc += dt
	if _acc < 1.0 / 30.0: return
	var st := _acc
	_acc = 0.0
	var ah := _ah()
	for E in _embers:
		var p: Vector2 = E[0]
		p += (E[1] as Vector2) * st + Vector2(sin(_t * 0.8 + float(E[2])) * 7.0 * st, 0)
		if p.y < ah * 0.1: p = Vector2(randf() * box.x, ah + 4.0)
		E[0] = p
	if _mid: _mid.queue_redraw()
	if _front: _front.queue_redraw()
