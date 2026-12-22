class_name SkillFx
extends RefCounted
## KAHRAMAN + EŞYA YETENEĞİ EFEKTLERİ. Her yeteneğin kendi motifi vardır (güneş çarkı, örümcek ağı,
## saat kadranı, kemik dişler, buz kristalleri, alev tacı, düşen balta / kılıç / örs / yıldız …).
## Ortak iskelet: toplanma → beyaz sıcak vuruş → renkli şok halkası → motif → yerde sönen iz.
## Çizim Ultimate'ın ilkelleri ve tamponlarıyla yapılır: ek çizim çağrısı yok, 3B düğüm yok.

const SQ := Ultimate.SQ
const W1 := Color(1, 1, 1)

## yetenek kimliği / eşya kimliği → motif
const MOTIF := {
	"seher_m": "sun", "kralice_m": "night", "zehra_m": "toxic", "kukla_m": "web", "kemik_m": "bone", "ayaz_m": "ice",
	"gokalev_m": "fire", "demirhan_z": "fire", "ejder_m": "scale", "zaman_m": "clock",
	"e_ef_asa": "fire", "e_kadimzirh": "sun", "e_golgecizme": "night", "e_kanayin": "blood",
	"cellat_m": "axe", "e_ef_balta": "axe", "e_cellatel": "axe", "e_ef_kilic": "sword", "demirhan_m": "anvil",
	"korsan_m": "ball", "yildiz_m": "star", "simsek_m": "storm", "e_ruzgar": "storm",
	"prizma_m": "prism", "kanrahip_m": "drop", "gecedans_m": "crescent", "simsek_z": "spark", "kuzgun_z": "raven",
	"karadelik_z": "void", "yildiz_z": "star", "e_ef_hancer": "fang", "e_kizilay": "drop", "e_avcicizme": "arrow",
	"kuzgun_m": "feather", "totem_m": "spirit", "e_ef_yay": "storm",
	"siren_m": "water", "karadelik_m": "void", "e_hiclik": "void",
}

var game
var L: Array = []          # canlı efektler: {k, m, x, y, t, d, c, r, s, …}
var lo := false
var _off := OS.get_cmdline_user_args().has("noultfx")

func _init(g) -> void: game = g
func reset() -> void: L.clear()

static func motif(d: Dictionary) -> String:
	return str(MOTIF.get(str(d.get("id", d.get("gid", ""))), ""))

func add(k: String, m: String, x: float, y: float, dur: float, c: Color, r: float, extra := {}) -> void:
	if L.size() >= 22: L.remove_at(0)
	var e := {"k": k, "m": m, "x": x, "y": y, "t": 0.0, "d": dur, "c": c, "r": r, "s": randf() * 50.0}
	e.merge(extra, true)
	L.append(e)

func update(dt: float) -> void:
	for i in range(L.size() - 1, -1, -1):
		var e: Dictionary = L[i]
		e.t += dt
		if e.t >= e.d: L.remove_at(i)
		elif e.get("follow", false):
			e.x = game.player.x; e.y = game.player.y

func render(U: Ultimate) -> void:
	lo = Quality.tier == "low"
	for e in L:
		if not game.in_view(e.x, e.y, e.r + 180.0): continue
		match e.k:
			"nova": _nova(U, e)
			"strike": _strike(U, e)
			"geyser": _geyser(U, e)
			"chain": _chain(U, e)
			"pull": _pull(U, e)
			"implode": _implode(U, e)
			"haste": _haste(U, e)
			"heal": _heal(U, e)
			"hit": _hit(U, e)
			"cast": _cast(U, e)
			"boom": _boom(U, e)
	for s in game.skills.shots:
		if game.in_view(s.x, s.y, 80.0): _shot(U, s)

# ── yardımcılar ──
static func _ca(c: Color, a: float) -> Color: return Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))
static func _out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0)
static func _h(s: float, i: int) -> float: return fposmod(sin(s * 12.9898 + i * 78.233) * 43758.5453, 1.0)
static func _pl(c: Vector2, P: Array, rot := 0.0, k := 1.0) -> PackedVector2Array:
	return Transform2D(rot, Vector2(k, k), 0.0, c) * PackedVector2Array(P)
static func _dir(a: float) -> Vector2: return Vector2(cos(a), sin(a))

## mürekkep konturlu dik şekil + iç parlaklık
func _ink(U: Ultimate, P: PackedVector2Array, col: Color, a: float, ink := 3.0) -> void: U._ink_poly(P, col, a, ink)

## yerdeki yanık/iz (karışım)
func _scar(U: Ultimate, c: Vector2, r: float, col: Color, a: float, s: float) -> void:
	if a <= 0.01: return
	U._ell(U._GM, c, r, r, _ca(col, 0.42 * a), 30)
	U._ell(U._GM, c, r * 0.62, r * 0.62, _ca(col, 0.35 * a), 24)
	# çatlaklar
	for i in (5 if lo else 8):
		var an := s + i * TAU / 8.0 + _h(s, i) * 0.4
		var d := _dir(an)
		var n := Vector2(-d.y, d.x)
		var l := r * (0.75 + 0.5 * _h(s, i + 9))
		U._thick(U._GM, PackedVector2Array([c + d * r * 0.15, c + d * l * 0.5 + n * (6.0 * _h(s, i + 20) - 3.0) * 2.0, c + d * l]), 3.4, _ca(col.darkened(0.4), 0.7 * a), false)

## ortak şok: beyaz sıcak çekirdek + çift halka
func _shock(U: Ultimate, c: Vector2, t: float, R: float, col: Color, life := 0.55) -> void:
	var u := clampf(t / life, 0.0, 1.0)
	var f := 1.0 - u
	if f <= 0.01: return
	var e := _out(u)
	if t < 0.14: U._glow(c, R * 0.75, W1, (1.0 - t / 0.14), SQ, U._GA)
	U._glow(c, R * 1.25, col, 0.55 * f, SQ, U._GA)
	U._gring(c, R * (0.15 + 0.85 * e), R * 0.34 * f + 5.0, col, f, SQ, 44, 5.0 * f)
	var u2 := clampf((t - 0.09) / life, 0.0, 1.0)
	if u2 > 0.0: U._gring(c, R * 0.84 * _out(u2), R * 0.16 * (1.0 - u2) + 3.0, col.lightened(0.35), 0.7 * (1.0 - u2), SQ, 36, 1.5)

## dik ışık sütunu (toplamalı)
func _pillar(U: Ultimate, c: Vector2, w: float, h: float, col: Color, a: float) -> void:
	if a <= 0.01: return
	for q in [[1.0, 0.4], [0.5, 0.7], [0.2, 1.0]]:
		var hw: float = w * 0.5 * q[0]
		var cb := _ca(col if q[0] > 0.3 else W1, a * q[1])
		var ct := Color(col.r, col.g, col.b, 0.0)
		var a0 := c + Vector2(-hw, 0); var b0 := c + Vector2(hw, 0)
		var a1 := c + Vector2(-hw * 0.7, -h); var b1 := c + Vector2(hw * 0.7, -h)
		U._T.V.append_array(PackedVector2Array([a0, b0, b1, a0, b1, a1]))
		U._T.C.append_array(PackedColorArray([cb, cb, ct, cb, ct, ct]))

## yumuşatılmış birim şekiller (bir kez kurulur; her kare yalnız dönüşümle çarpılır)
static var _SH := {}
static func _shape(id: String) -> PackedVector2Array:
	if _SH.has(id): return _SH[id]
	var P: Array
	match id:
		"flame": P = [Vector2(0, 0.06), Vector2(-0.36, 0.0), Vector2(-0.5, -0.2), Vector2(-0.34, -0.46), Vector2(-0.12, -0.72), Vector2(0.03, -1.0), Vector2(0.14, -0.70), Vector2(0.36, -0.44), Vector2(0.5, -0.18), Vector2(0.36, 0.0)]
		"petal": P = [Vector2(0.06, 0), Vector2(0.34, 0.15), Vector2(0.66, 0.16), Vector2(1.0, 0), Vector2(0.66, -0.16), Vector2(0.34, -0.15)]
		"drop": P = [Vector2(1.0, 0), Vector2(0.55, 0.62), Vector2(-0.2, 0.55), Vector2(-2.0, 0), Vector2(-0.2, -0.55), Vector2(0.55, -0.62)]
		"tusk": P = [Vector2(-0.5, 0.05), Vector2(-0.46, -0.3), Vector2(-0.18, -0.68), Vector2(0.34, -1.0), Vector2(0.24, -0.62), Vector2(0.42, -0.28), Vector2(0.5, 0.05)]
	var O := PackedVector2Array()
	var n := P.size()
	for i in n:
		var a: Vector2 = P[(i - 1 + n) % n]; var b: Vector2 = P[i]; var c: Vector2 = P[(i + 1) % n]; var d: Vector2 = P[(i + 2) % n]
		O.append(b)
		O.append(b.cubic_interpolate(c, a, d, 0.33))
		O.append(b.cubic_interpolate(c, a, d, 0.66))
	_SH[id] = O
	return O

## alev dili: dik damla (dış renk → turuncu → sıcak çekirdek), tepesi sallanır
func _tongue(U: Ultimate, b: Vector2, h: float, w: float, col: Color, a: float, sway: float) -> void:
	if a <= 0.02 or h < 2.0: return
	var F := _shape("flame")
	U._M.poly(Transform2D(Vector2(w * 1.12, 0), Vector2(-sway, h * 1.05), b) * F, _ca(col.darkened(0.45), 0.55 * a))
	U._M.poly(Transform2D(Vector2(w, 0), Vector2(-sway, h), b) * F, _ca(col, a))
	U._M.poly(Transform2D(Vector2(w * 0.66, 0), Vector2(-sway * 0.7, h * 0.68), b) * F, _ca(col.lerp(Color("#ffd84a"), 0.75), a))
	U._M.poly(Transform2D(Vector2(w * 0.34, 0), Vector2(-sway * 0.4, h * 0.38), b) * F, _ca(Color("#fffbe0"), a))

## kristal / diken: iki tonlu sivri dörtgen
func _spike(U: Ultimate, b: Vector2, d: Vector2, h: float, w: float, col: Color, a: float) -> void:
	if a <= 0.02 or h < 2.0: return
	var n := Vector2(-d.y, d.x)
	var tip := b + d * h
	var mid := b + d * h * 0.38
	_ink(U, PackedVector2Array([b - n * w * 0.34, mid - n * w * 0.5, tip, mid + n * w * 0.5, b + n * w * 0.34]), col, a, 2.2)
	U._M.poly(PackedVector2Array([b, mid - n * w * 0.5, tip]), _ca(col.lightened(0.55), a))

# ═══════════ ÇEVRE PATLAMASI ═══════════
func _nova(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var t: float = E.t
	var d: float = E.d
	var R: float = E.r
	var col: Color = E.c
	var s: float = E.s
	var f := clampf((d - t) / (d * 0.45), 0.0, 1.0)     # son bölümde söner
	var e := _out(t / 0.34)
	_scar(U, c, R * 0.95 * e, col.darkened(0.82), f * 0.9, s)
	_shock(U, c, t, R, col)
	match E.m:
		"sun":
			# dönen güneş çarkı: uzun-kısa ışık mızrakları + rün çemberi
			U._rune_circle(c, R * 0.66 * e, col, t * 1.6, f)
			for i in 12:
				var dd := _dir(i * TAU / 12.0 + t * 0.7)
				var n := Vector2(-dd.y, dd.x)
				var l := R * (1.06 if i % 2 == 0 else 0.82) * e
				var w := (12.0 if i % 2 == 0 else 7.0) * f
				U._GA._tri(c + dd * R * 0.2 + n * w, c + dd * R * 0.2 - n * w, c + dd * l, _ca(col, 0.75 * f))
				U._GA._tri(c + dd * R * 0.2 + n * w * 0.35, c + dd * R * 0.2 - n * w * 0.35, c + dd * l * 0.92, _ca(W1, 0.8 * f))
			_pillar(U, c, 46.0, 190.0, col, 0.55 * clampf(1.0 - t / 0.5, 0.0, 1.0))
		"night":
			# iç içe dönen kara hilaller, mor ateş kenarı
			U._ell(U._GM, c, R * 0.8 * e, R * 0.8 * e, Color(0.05, 0.02, 0.10, 0.55 * f), 30)
			for i in 6:
				var a0 := s + i * TAU / 6.0 + t * 4.2 * (1.0 - t / d * 0.6)
				U._blade(U._GM, c, R * (0.5 + 0.42 * e), a0, 0.95, 34.0 * f, Color(0.09, 0.03, 0.17, 0.95 * f), SQ, 12)
				U._blade(U._GA, c, R * (0.55 + 0.42 * e), a0 + 0.10, 0.85, 14.0 * f, _ca(col, f), SQ, 12)
				U._blade(U._GA, c, R * (0.57 + 0.42 * e), a0 + 0.16, 0.72, 4.0 * f, _ca(W1, 0.9 * f), SQ, 10)
			for i in 5:
				var dd := _dir(s + i * TAU / 5.0 - t * 1.2)
				U._crescent(U._T, c + dd * R * 0.62 * e + Vector2(0, -18.0 - 40.0 * t), 11.0 * f, t * 6.0 + i, _ca(col.lightened(0.3), f))
		"toxic":
			# kabaran zehir bulutu + patlayan kabarcıklar
			for i in (9 if lo else 14):
				var an := s + i * 2.399
				var rr := R * (0.25 + 0.72 * _h(s, i)) * e
				var q := c + _dir(an) * rr + Vector2(0, -8.0 - 26.0 * t * _h(s, i + 5))
				var pr := (20.0 + 17.0 * _h(s, i + 3)) * (0.5 + 0.7 * e)
				U._M.radial(q, pr * 1.5, _ca(col.darkened(0.45), 0.85 * f), Color(col.r * 0.4, col.g * 0.4, col.b * 0.4, 0.0), 0.8, 16)
				U._M.radial(q + Vector2(-pr * 0.2, -pr * 0.3), pr * 0.95, _ca(col.lightened(0.15), 0.7 * f), Color(col.r, col.g, col.b, 0.0), 0.8, 14)
			for i in 9:
				var bu := fposmod(t * 1.7 + _h(s, i + 40), 1.0)
				var q := c + _dir(i * 2.1 + s) * R * 0.75 * _h(s, i + 50) + Vector2(0, -bu * 34.0)
				U._ring(U._T, q, 3.0 + 7.0 * bu, 2.0, _ca(col.lightened(0.4), (1.0 - bu) * f), 1.0, 12)
		"web":
			# ağ: ışınsal ipler + sarkık halkalar; gerilip oturur
			var g := e * (1.0 + 0.06 * sin(t * 26.0) * exp(-t * 5.0))
			var N := 10
			for i in N:
				U._thick(U._GA, PackedVector2Array([c, c + _dir(i * TAU / N + s) * R * g]), 3.4, _ca(col, 0.9 * f), false)
			for k in 4:
				var rr := R * g * (0.26 + 0.24 * k)
				var P := PackedVector2Array()
				for i in N + 1:
					P.append(c + _dir(i * TAU / N + s) * rr)
					if i < N: P.append(c + _dir((i + 0.5) * TAU / N + s) * rr * 0.86)
				U._thick(U._GA, P, 7.0, _ca(col, 0.28 * f), false)
				U._thick(U._GA, P, 2.2, _ca(col.lightened(0.6), 0.95 * f), false)
			for i in N: U._sparkle(U._GA, c + _dir(i * TAU / N + s) * R * g, 9.0 * f, _ca(W1, f), t * 3.0)
		"bone":
			# topraktan dışa fışkıran kemik dişler (iki sıra)
			for row in 2:
				var n := 9 if row == 0 else 13
				for i in n:
					var an := i * TAU / n + row * 0.2 + s
					var dd := _dir(an)
					var u := clampf((t - 0.05 - row * 0.09) / 0.16, 0.0, 1.0)
					var k := Ultimate._back(u) * f
					if u <= 0.0: continue
					var hh := (46.0 + 18.0 * _h(s, i)) * k
					var X := Transform2D(Vector2(17.0 * (1.0 if dd.x >= 0.0 else -1.0), 0), Vector2(-dd.x * 12.0, hh), c + dd * R * (0.5 + 0.36 * row))
					var B := X * _shape("tusk")
					_ink(U, B, col, minf(1.0, f * 2.0), 2.4)
					U._M.poly(Transform2D(X.x * 0.42, X.y * 0.86, X.origin - X.x * 0.12) * _shape("tusk"), _ca(Color("#fffdf2"), minf(1.0, f * 2.0)))
		"ice":
			U._ell(U._GM, c, R * e, R * e, Color(0.62, 0.88, 1.0, 0.34 * f), 36)
			# altı kollu kar tanesi
			for i in 6:
				var dd := _dir(i * TAU / 6.0 + s)
				var n := Vector2(-dd.y, dd.x)
				U._thick(U._GA, PackedVector2Array([c, c + dd * R * 0.92 * e]), 5.0, _ca(col.lightened(0.4), 0.85 * f), false)
				for k in 3:
					var q := c + dd * R * (0.34 + 0.2 * k) * e
					var l := R * (0.2 - 0.035 * k) * e
					U._thick(U._GA, PackedVector2Array([q + (dd + n).normalized() * l, q, q + (dd - n).normalized() * l]), 3.6, _ca(col.lightened(0.5), 0.8 * f), false)
			for i in (8 if lo else 12):
				var dd := _dir(i * TAU / 12.0 + 0.26 + s)
				var u := clampf((t - 0.08 - 0.10 * _h(s, i)) / 0.15, 0.0, 1.0)
				_spike(U, c + dd * R * (0.66 + 0.25 * _h(s, i + 7)), (dd * 0.42 + Vector2(0, -0.9)).normalized(), (30.0 + 26.0 * _h(s, i + 3)) * Ultimate._back(u), 16.0, col, u * f)
		"fire", "scale":
			if E.m == "scale":
				# ejder pulu: iki sıra yarım ay pul, dıştan içe kapanır
				for row in 2:
					for i in 14:
						var an := (i + row * 0.5) * TAU / 14.0
						U._blade(U._GA, c + _dir(an) * R * (0.44 + 0.2 * row) * e, 17.0, an - 1.2, 2.4, 7.0, _ca(col.lightened(0.25), 0.9 * f), SQ, 7)
			U._gring(c, R * 0.82 * e, 34.0, Color("#ff5a10"), 0.75 * f, SQ, 40, 0.0)
			var n := 14 if lo else 22
			for i in n:
				var an := i * TAU / n + s
				var q := c + _dir(an) * R * 0.86 * e
				var fl := 0.72 + 0.28 * sin(t * 24.0 + i * 2.3)
				var hh := R * 0.62 * (0.7 + 0.6 * _h(s, i)) * fl * minf(1.0, t / 0.12) * f
				_tongue(U, q, hh, 25.0, col, minf(1.0, f * 1.6), sin(t * 9.0 + i) * 6.0)
			U._glow(c + Vector2(0, -20), R * 1.1, Color("#ff7a20"), 0.35 * f, 1.0)
		"clock":
			# saat kadranı: 12 çentik, hızla dönüp duran akrep-yelkovan
			var rr := R * 0.9 * e
			U._gring(c, rr, 9.0, col, f, SQ, 48, 2.0)
			U._gring(c, rr * 0.80, 4.0, col, 0.7 * f, SQ, 44, 1.0)
			for i in 12:
				var dd := _dir(i * TAU / 12.0)
				U._thick(U._GA, PackedVector2Array([c + dd * rr * (0.82 if i % 3 else 0.74), c + dd * rr * 0.96]), 9.0 if i % 3 == 0 else 4.5, _ca(col.lightened(0.4), f), false)
			var stop := _out(t / (d * 0.62))
			for q in [[stop * 11.0 - 1.2, 0.72, 10.0], [stop * 3.2 + 0.6, 0.48, 14.0]]:
				var dd := _dir(q[0])
				var n := Vector2(-dd.y, dd.x)
				var tip: Vector2 = c + dd * rr * q[1]
				U._GA._tri(c + n * q[2] * 0.5, c - n * q[2] * 0.5, tip, _ca(col.lightened(0.5), f))
				U._GA._tri(c + n * q[2] * 0.5, c - n * q[2] * 0.5, c - dd * rr * 0.16, _ca(col, f))
			U._disc(U._GA, c, 9.0, W1, f, 0.0, SQ)
		"blood":
			# kan tacı: dışa sıçrayan damlalar + içe akan sarmal
			U._ell(U._GM, c, R * 0.72 * e, R * 0.72 * e, Color(0.34, 0.0, 0.04, 0.55 * f), 30)
			for i in 3: U._trail(c, R * (0.4 + 0.18 * i) * e, s + i * 2.1 - t * 5.0, 2.0, 12.0, col, f)
			for i in 14:
				var dd := _dir(i * TAU / 14.0 + s)
				var hop := sin(minf(1.0, t / 0.5) * PI) * (34.0 + 22.0 * _h(s, i))
				var q := c + dd * R * (0.3 + 0.62 * _out(t / 0.5)) + Vector2(0, -hop)
				var kk := 7.0 + 4.0 * _h(s, i + 2)
				var va := atan2(cos(minf(1.0, t / 0.5) * PI) * -1.3 + dd.y, dd.x)
				_ink(U, Transform2D(va, Vector2(kk, kk), 0.0, q) * _shape("drop"), col, f, 2.2)
				U._disc(U._M, q + _dir(va) * kk * 0.3 + Vector2(-1.4, -2.0), 2.2, Color("#ffd0d4"), f, 0.0)
		_:
			for i in 12:
				var dd := _dir(i * TAU / 12.0 + s)
				U._streak(c + dd * R * (0.3 + 0.8 * e), dd, 40.0 * f, 6.0 * f, col, f)

# ═══════════ GÖKTEN İNEN DARBE ═══════════
## t < fall: hedef mührü + düşen cisim; sonrası: çarpma
func _strike(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var t: float = E.t
	var R: float = E.r
	var col: Color = E.c
	var s: float = E.s
	var fall: float = E.fall
	var u := clampf(t / fall, 0.0, 1.0)
	var m: String = E.m
	if t < fall:
		# mühür: daralan çift halka + dönen nişan üçgenleri
		var a := minf(1.0, u * 4.0)
		U._ell(U._GM, c, R * (0.4 + 0.6 * u), R * (0.4 + 0.6 * u), Color(0, 0, 0, 0.38 * a), 28)
		U._gring(c, R * (1.7 - 0.72 * u), 9.0, col, a, SQ, 40, 1.8)
		for i in 4:
			var dd := _dir(i * TAU / 4.0 + t * 5.0)
			var n := Vector2(-dd.y, dd.x)
			var q := c + dd * R * (1.45 - 0.6 * u)
			U._GA._tri(q + n * 11.0, q - n * 11.0, q - dd * 22.0, _ca(col.lightened(0.3), a))
		if m == "storm":
			U._glow(c + Vector2(0, -260), 90.0, col, 0.7 * u, 1.0)
			return
		var e := u * u * u
		_falling(U, m, c + Vector2(0, -430.0 * (1.0 - e)), col, 1.0, t, true)
		return
	var post := t - fall
	var f := clampf((E.d - t) / 0.4, 0.0, 1.0)
	_scar(U, c, R * 0.85 * _out(post / 0.12), col.darkened(0.85), f, s)
	_shock(U, c, post, R * 1.25, col, 0.5)
	# taş parçaları fışkırır
	for i in (6 if lo else 10):
		var dd := _dir(i * TAU / 10.0 + s)
		var pu := minf(1.0, post / 0.55)
		var q := c + dd * R * (0.25 + 0.95 * _out(pu)) + Vector2(0, -sin(pu * PI) * (46.0 + 34.0 * _h(s, i)))
		var k := (5.0 + 4.0 * _h(s, i + 4)) * (1.0 - pu * 0.6)
		if pu < 1.0: _ink(U, _pl(q, [Vector2(-1, -0.7), Vector2(0.5, -1), Vector2(1, 0.3), Vector2(-0.2, 1)], post * 9.0 + i, k), Color("#5b5566").lerp(col, 0.25), 1.0, 2.0)
	if m == "storm":
		# kalın, dallı yıldırım: 45 ms'de bir yeniden çatallanır
		if post < 0.34:
			var a := 1.0 - post / 0.34
			var sd: float = s + floor(post / 0.045) * 7.0
			_jag(U, c + Vector2(40.0 * _h(sd, 1) - 20.0, -430), c, 15.0, col, a, sd, 34.0)
			for i in 2:
				var q := c + Vector2(0, -130.0 - 90.0 * i)
				_jag(U, q, q + Vector2((70.0 + 40.0 * _h(sd, i)) * (1 - 2 * i), 76), 6.0, col, 0.8 * a, sd + i, 16.0)
		_pillar(U, c, 70.0, 420.0, col, 0.5 * clampf(1.0 - post / 0.3, 0.0, 1.0))
		for i in 6:
			var an := s + i * TAU / 6.0
			_jag(U, c, c + _dir(an) * R * 1.05, 4.0, col, f * (0.5 + 0.5 * _h(s + floor(post * 22.0), i)), s + i + floor(post * 22.0), 12.0)
	else:
		_pillar(U, c, 62.0, 300.0, col, 0.85 * clampf(1.0 - post / 0.34, 0.0, 1.0))
		if m == "ball":
			for i in 11: _tongue(U, c + _dir(i * TAU / 11.0 + s) * R * 0.5 * _out(post / 0.15), 58.0 * f * (0.6 + 0.4 * sin(t * 21.0 + i * 2.0)), 24.0, col, f, sin(t * 8.0 + i) * 6.0)
		elif m == "star":
			for i in 5:
				var dd := _dir(-PI / 2 + i * TAU / 5.0 + post)
				var n := Vector2(-dd.y, dd.x) * 13.0 * f
				U._GA._tri(c + n, c - n, c + dd * R * 1.35 * _out(post / 0.2), _ca(col, 0.9 * f))
		if m != "ball" and m != "star":
			# silah saplı kalır, titrer, ışığa dönüşerek söner
			var rat := sin(post * 60.0) * 0.06 * exp(-post * 9.0)
			_falling(U, m, c, col, f, t, false, rat)

## düşen cisim; b: taban (yere değen uç) noktası
func _falling(U: Ultimate, m: String, b: Vector2, col: Color, a: float, t: float, air: bool, rot := 0.0) -> void:
	if a <= 0.01: return
	if air:
		# hız izi
		for q in [[30.0, 0.30], [13.0, 0.7]]:
			var hw: float = q[0]
			var cb := _ca(col if hw > 20.0 else W1, q[1]); var ct := Color(col.r, col.g, col.b, 0.0)
			var top := -44.0 if m in ["ball", "star", "anvil"] else -128.0      # iz cismin arkasından başlar
			U._T.V.append_array(PackedVector2Array([b + Vector2(-hw, top), b + Vector2(hw, top), b + Vector2(0, top - 230.0)]))
			U._T.C.append_array(PackedColorArray([cb, cb, ct]))
	var X := Transform2D(rot, Vector2.ONE, 0.0, b)
	U._glow(b + Vector2(0, -46), 78.0, col, 0.6 * a, 1.0)
	match m:
		"sword":
			_ink(U, X * PackedVector2Array([Vector2(0, 6), Vector2(-13, -20), Vector2(-11, -104), Vector2(11, -104), Vector2(13, -20)]), Color("#ffe9ad"), a, 3.5)
			U._M.poly(X * PackedVector2Array([Vector2(0, 6), Vector2(-13, -20), Vector2(-11, -104), Vector2(0, -104)]), _ca(Color("#fffbea"), a))
			U._M.poly(X * PackedVector2Array([Vector2(-2, -18), Vector2(-2, -98), Vector2(2, -98), Vector2(2, -18)]), _ca(col.darkened(0.15), a))
			_ink(U, X * PackedVector2Array([Vector2(-34, -100), Vector2(-28, -112), Vector2(28, -112), Vector2(34, -100), Vector2(0, -106)]), Color("#d9932a"), a, 3.0)
			_ink(U, X * PackedVector2Array([Vector2(-4, -112), Vector2(-4, -138), Vector2(4, -138), Vector2(4, -112)]), Color("#6b2f1c"), a, 3.0)
			U._disc(U._M, X * Vector2(0, -143), 7.0, Color("#ffd34d"), a, 3.0)
		"axe":
			_ink(U, X * PackedVector2Array([Vector2(-5, -18), Vector2(-5, -142), Vector2(5, -142), Vector2(5, -18)]), Color("#5a3322"), a, 3.0)
			for sg in [-1.0, 1.0]:
				var P := PackedVector2Array([Vector2(0, -52), Vector2(22 * sg, -58), Vector2(46 * sg, -76), Vector2(58 * sg, -58), Vector2(62 * sg, -34), Vector2(56 * sg, -10), Vector2(42 * sg, 8), Vector2(24 * sg, -12), Vector2(0, -20)])
				_ink(U, X * P, Color("#8d93a6"), a, 3.5)
				U._M.poly(X * PackedVector2Array([Vector2(46 * sg, -34), Vector2(44 * sg, -72), Vector2(58 * sg, -58), Vector2(62 * sg, -34), Vector2(56 * sg, -10), Vector2(42 * sg, 4)]), _ca(Color("#eef2ff"), a))
			U._disc(U._M, X * Vector2(0, -36), 9.0, col, a, 3.0)
		"anvil": U._anvil_shape(b + Vector2(0, -26), 1.35, a, 0.65)
		"ball":
			U._disc(U._M, b + Vector2(0, -16), 19.0, Color("#33353f"), a, 3.5)
			U._disc(U._M, b + Vector2(-6, -23), 6.0, Color("#a9b0c4"), a, 0.0)
			U._glow(b + Vector2(0, -8), 40.0, Color("#ff7a20"), 0.8 * a, 1.0)
		"star":
			var P := Ultimate._star_pts(b + Vector2(0, -22), 30.0, 13.0, 5, t * 6.0, 1.0)
			_ink(U, P, col, a, 3.5)
			U._M.fan(b + Vector2(0, -22), Ultimate._star_pts(b + Vector2(0, -22), 19.0, 8.0, 5, t * 6.0, 1.0), _ca(Color("#fffbe4"), a))

## zikzak şimşek: kalın renk + beyaz çekirdek
func _jag(U: Ultimate, a: Vector2, b: Vector2, w: float, col: Color, al: float, s: float, amp: float) -> void:
	if al <= 0.02: return
	var d := b - a
	var ln := d.length()
	if ln < 2.0: return
	var n := Vector2(-d.y, d.x) / ln
	var k := clampi(int(ln / 34.0), 3, 11)
	var P := PackedVector2Array([a])
	for i in range(1, k): P.append(a + d * (float(i) / k) + n * (_h(s, i) * 2.0 - 1.0) * amp)
	P.append(b)
	U._thick(U._T, P, w * 2.6, _ca(col, 0.28 * al), false)
	U._thick(U._T, P, w, _ca(col, 0.9 * al), false)
	U._thick(U._T, P, w * 0.42, _ca(W1, al), false)

# ═══════════ ALEV FIŞKIRMASI ═══════════
func _geyser(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var t: float = E.t - float(E.fall)
	var R: float = E.r
	var col: Color = E.c
	if t < 0.0:
		var k := 1.0 + t / maxf(0.01, float(E.fall))
		U._gring(c, R * (1.3 - 0.5 * k), 8.0, col, k, SQ, 28, 1.5)
		U._glow(c, R, col, 0.7 * k, SQ, U._GA)
		return
	var f := clampf((float(E.d) - float(E.t)) / 0.3, 0.0, 1.0)
	_scar(U, c, R, Color(0.08, 0.03, 0.02), f, E.s)
	_shock(U, c, t, R * 1.2, col, 0.45)
	var up := _out(t / 0.12)
	for i in 7:
		var x := (i - 3) * R * 0.24
		var h := (R * 2.3 - absf(i - 3.0) * R * 0.48) * up * f * (0.82 + 0.18 * sin(t * 26.0 + i * 1.9))
		_tongue(U, c + Vector2(x, 8.0 - absf(i - 3.0) * 4.0), h, R * 0.55, col, f, sin(t * 11.0 + i) * 9.0)
	_pillar(U, c, R * 1.2, R * 4.0, col, 0.45 * clampf(1.0 - t / 0.3, 0.0, 1.0))

# ═══════════ SIÇRAYAN ŞİMŞEK ═══════════
func _chain(U: Ultimate, E: Dictionary) -> void:
	var P: PackedVector2Array = E.pts
	var t: float = E.t
	var col: Color = E.c
	for i in P.size() - 1:
		var lt := t - i * 0.045
		if lt < 0.0: break
		var a := clampf(1.0 - lt / 0.42, 0.0, 1.0)
		if a <= 0.0: continue
		var sd: float = E.s + i * 13.0 + floor(t / 0.05) * 5.0
		var p0 := P[i]; var p1 := P[i + 1]
		if E.m == "feather":
			# kara kanat: eğri gölge şeridi + savrulan tüyler
			var d := p1 - p0
			var n := Vector2(-d.y, d.x) * (0.22 if i % 2 == 0 else -0.22)
			var Q := PackedVector2Array()
			for k in 9:
				var v := k / 8.0
				Q.append(p0 + d * v + n * sin(v * PI))
			U._thick(U._M, Q, 20.0 * a, Color(0.07, 0.03, 0.13, 0.9 * a), false)
			U._thick(U._T, Q, 16.0 * a, _ca(col, 0.5 * a), false)
			U._thick(U._T, Q, 5.0 * a, _ca(col.lightened(0.6), a), false)
			for k in 4:
				var v := (k + 0.5) / 4.0
				var q := p0 + d * v + n * sin(v * PI) + _dir(E.s + k * 2.0) * 34.0 * _out(lt / 0.4) + Vector2(0, 26.0 * lt)
				_feather(U, q, 15.0, lt * 5.0 + k * 1.7, col, a)
		else:
			_jag(U, p0, p1, 9.0, col, a, sd, 20.0)
			_jag(U, p0, p1, 4.0, col.lightened(0.3), 0.8 * a, sd + 3.0, 32.0)
		# düğüm: beyaz parlama + kısa çatallar
		U._glow(p1, 44.0, col, a, 1.0)
		U._gring(p1 + Vector2(0, 10), 12.0 + 38.0 * _out(lt / 0.35), 12.0 * a + 2.0, col, a, SQ, 26, 2.0 * a)
		if E.m == "spirit":
			# ruh maskesi: iki göz + ağız ışığı yükselir
			var q := p1 + Vector2(0, -26.0 - 46.0 * lt)
			U._disc(U._M, q, 12.0, col.darkened(0.35), 0.75 * a, 2.5)
			for sg in [-1.0, 1.0]: U._ell(U._T, q + Vector2(4.6 * sg, -1.5), 2.8, 3.8, _ca(W1, a), 10)
			U._ell(U._T, q + Vector2(0, 5.5), 2.4, 3.0, _ca(W1, a), 10)

func _feather(U: Ultimate, q: Vector2, k: float, rot: float, col: Color, a: float) -> void:
	_ink(U, _pl(q, [Vector2(-1.1, 0), Vector2(-0.3, -0.36), Vector2(0.7, -0.26), Vector2(1.2, 0), Vector2(0.6, 0.28), Vector2(-0.4, 0.3)], rot, k), Color("#1b1030"), a, 1.6)
	U._thick(U._T, _pl(q, [Vector2(-1.1, 0), Vector2(1.1, 0)], rot, k), 2.0, _ca(col, a), false)

# ═══════════ ÇEKİM ═══════════
func _pull(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var t: float = E.t
	var d: float = E.d
	var R: float = E.r
	var col: Color = E.c
	var a := minf(1.0, t / 0.15) * clampf((d - t) / 0.12, 0.0, 1.0)
	var u: float = t / d
	var water: bool = E.m == "water"
	U._ell(U._GM, c, R * 0.95, R * 0.95, _ca(col.darkened(0.78), 0.5 * a), 36)
	# sarmal kollar (içe doğru incelir ve hızlanır)
	var arms := 4 if lo else 6
	for i in arms:
		var P := PackedVector2Array()
		for k in 12:
			var v := k / 11.0
			P.append(c + _dir(i * TAU / arms + v * 3.4 + t * (3.0 + 7.0 * u)) * R * (0.98 - 0.86 * v))
		for k in P.size() - 1:
			var w := sin(PI * clampf((k + 0.35) / 11.4, 0.0, 1.0)) * (1.15 - 0.6 * k / 11.0)
			var sg := PackedVector2Array([P[k], P[k + 1]])
			U._thick(U._GA, sg, 24.0 * w + 1.0, _ca(col, 0.42 * a), false)
			U._thick(U._GA, sg, 7.0 * w + 0.6, _ca(col.lightened(0.6), 0.85 * a), false)
	# içe çekilen kıvılcımlar
	for i in (8 if lo else 14):
		var v := fposmod(t * 1.9 + _h(E.s, i), 1.0)
		var an := i * 2.399 + v * 2.2
		var q := c + _dir(an) * R * (1.05 - v)
		U._streak(q + Vector2(0, -10), -_dir(an + 0.5), 26.0 * v + 6.0, 4.0, col.lightened(0.3), a * v)
	# çekirdek
	var cr := (20.0 + 12.0 * u) * a
	if water:
		U._disc(U._GM, c, cr * 1.5, Color("#04283a"), 0.95 * a, 0.0, SQ)
		for i in 3: U._gring(c, cr * (1.5 + 0.7 * i) + 3.0 * sin(t * 9.0 + i), 6.0, Color(0.85, 1, 1), 0.7 * a, SQ, 30, 1.2)
	else:
		var b := c + Vector2(0, -24)
		U._glow(b, cr * 3.2, col, a, 1.0)
		U._gring(b, cr * 1.55, 11.0, col.lightened(0.4), a, 0.34, 34, 2.4)
		U._disc(U._M, b, cr, Color("#07020d"), a, 0.0)
		U._ring(U._T, b, cr + 1.5, 3.0, _ca(col.lightened(0.65), a), 1.0, 28)

func _implode(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var t: float = E.t
	var R: float = E.r
	var col: Color = E.c
	var f: float = 1.0 - t / E.d
	_scar(U, c, R * 0.7, col.darkened(0.85), f, E.s)
	_shock(U, c, t, R, col, E.d)
	_pillar(U, c, 58.0, 240.0, col, 0.8 * clampf(1.0 - t / 0.25, 0.0, 1.0))
	for i in 12:
		var dd := _dir(i * TAU / 12.0 + E.s)
		U._streak(c + dd * R * (0.2 + 0.95 * _out(t / E.d)) + Vector2(0, -12), dd, 52.0 * f, 6.0 * f + 1.0, col, f)

# ═══════════ HIZLANMA / ŞİFA ═══════════
func _haste(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var t: float = E.t
	var col: Color = E.c
	var a := minf(1.0, t / 0.2) * clampf((float(E.d) - t) / 0.4, 0.0, 1.0)
	if t < 0.6: _shock(U, c, t, 90.0, col, 0.6)
	for i in 3: U._trail(c, 40.0 + 7.0 * i, t * (9.0 - 2.0 * i) + i * 2.1, 1.7, 8.0, col, a)
	U._gring(c, 34.0, 5.0, col, 0.7 * a, SQ, 30, 1.2)
	# ayaktan yükselen ok başları
	for i in 4:
		var v := fposmod(t * 1.8 + i * 0.25, 1.0)
		var q := c + Vector2((i - 1.5) * 17.0, 8.0 - 74.0 * v)
		var P := PackedVector2Array([q + Vector2(-8, 6), q, q + Vector2(8, 6)])
		U._thick(U._T, P, 5.0, _ca(col, sin(v * PI) * a), false)
		U._thick(U._T, P, 1.8, _ca(W1, sin(v * PI) * a), false)

func _heal(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var t: float = E.t
	var col: Color = E.c
	var f := clampf((float(E.d) - t) / 0.5, 0.0, 1.0)
	var e := Ultimate._back(clampf(t / 0.4, 0.0, 1.0))
	_shock(U, c, t, 92.0, col, 0.6)
	# açılan nilüfer: iki kat taç yaprağı
	for row in 2:
		for i in 8:
			var dd := _dir(i * TAU / 8.0 + row * 0.39 + t * 0.4)
			var n := Vector2(-dd.y, dd.x)
			var l := (70.0 - 24.0 * row) * e
			U._GA.poly(Transform2D(dd * l, n * l * 1.5, c) * _shape("petal"), _ca(col.lightened(0.2 * row), (0.42 + 0.2 * row) * f))
			U._thick(U._GA, PackedVector2Array([c + dd * l * 0.2, c + dd * l * 0.8]), 2.4, _ca(W1, 0.7 * f), false)
	_pillar(U, c, 74.0, 170.0, col, 0.4 * f)
	for i in 7:
		var v := fposmod(t * 0.9 + _h(E.s, i), 1.0)
		var q := c + Vector2((_h(E.s, i + 9) - 0.5) * 74.0, 6.0 - 96.0 * v)
		var k := 6.0 * sin(v * PI)
		U._thick(U._T, PackedVector2Array([q + Vector2(-k, 0), q + Vector2(k, 0)]), k * 0.75, _ca(col.lightened(0.55), f), false)
		U._thick(U._T, PackedVector2Array([q + Vector2(0, -k), q + Vector2(0, k)]), k * 0.75, _ca(col.lightened(0.55), f), false)

# ═══════════ DÖKÜM + İSABET ═══════════
## döküm anı: ayakta açılan mühür, içe toplanan ışık çizgileri, kısa sütun
func _cast(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var u: float = E.t / E.d
	var f := 1.0 - u
	var col: Color = E.c
	var R: float = E.r
	U._glow(c, R * 1.2, col, 0.55 * f, SQ, U._GA)
	U._gring(c, R * (0.55 + 0.45 * _out(u * 1.6)), 9.0 * f + 2.0, col, f, SQ, 36, 2.0 * f)
	for i in 3: U._blade(U._GA, c, R * 0.74, E.s + i * TAU / 3.0 + u * 5.0, 1.3, 10.0 * f, _ca(col.lightened(0.35), f), SQ, 9)
	_pillar(U, c, 44.0 * f + 10.0, 150.0, col, 0.5 * f * minf(1.0, u * 8.0))
	for i in 8:
		var v := fposmod(u * 1.6 + i * 0.125, 1.0)
		var q := c + Vector2((_h(E.s, i) - 0.5) * R * 1.1, 4.0 - 105.0 * v)
		U._streak(q, Vector2(0, -1), 24.0, 3.4, col.lightened(0.2), sin(v * PI) * f)

func _hit(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var u: float = E.t / E.d
	var f := 1.0 - u
	var col: Color = E.c
	var R: float = E.r
	U._glow(c, R * 1.3, W1 if u < 0.25 else col, f, 1.0, U._T)
	U._gring(c + Vector2(0, 10), R * (0.4 + 0.9 * _out(u)), 11.0 * f + 2.0, col, f, SQ, 26, 2.0 * f)
	# isabet yönüne uzun dört köşeli yıldız
	for i in 4:
		var dd := _dir(float(E.get("a", 0.0)) + i * TAU / 4.0)
		var n := Vector2(-dd.y, dd.x) * 5.5 * f
		U._T._tri(c + n, c - n, c + dd * R * (1.7 if i % 2 == 0 else 0.95) * _out(u * 2.5), _ca(col.lightened(0.4), f))
	for i in 6:
		var dd := _dir(E.s + i * TAU / 6.0)
		U._streak(c + dd * R * (0.3 + 1.2 * _out(u)), dd, 18.0 * f, 3.6 * f, col, f)

# ═══════════ SÜPER GÜÇ: ATEŞLEME TÖRENİ + ZEMİN MÜHRÜ ═══════════
## Her süperin altına binen ortak katman: zemin kararır (ışık öne çıkar), ışık kahramana toplanıp
## patlar, dev sütun yükselir, ayakta süperin türüne göre çokgenli mühür döner, sonda kapanış dalgası.
const SEAL := {"moon": 3, "bolt": 5, "meteor": 3, "cannon": 4, "stone": 4, "slash": 4, "spike": 6, "vortex": 3, "slam": 4,
	"grave": 5, "ward": 8, "poison": 6, "mirror": 6, "timestop": 6, "anvil": 4, "totem": 5, "cards": 4}
func ult(U: Ultimate) -> void:
	if U.fx <= 0.0 or _off: return
	var p = game.player
	var c := Vector2(p.x, p.y)
	var o := Vector2(U.ox, U.oy)
	var t: float = U.t
	var hot := Color(String(U.id.col))
	var col := Color(String(U.id.c2))
	var k: String = U.id.k
	var out := minf(1.0, U.fx / 0.4)
	var a := minf(1.0, t / 0.18) * out
	var s := float(k.length()) * 1.7
	# zemin kararması
	U._GM.radial(c, 500.0, _ca(col.darkened(0.9), 0.62 * a), Color(0, 0, 0, 0), SQ, 40)
	# toplanma: çevreden kahramana akan ışık
	if t < 0.2:
		var g := t / 0.2
		for i in 16:
			var dd := _dir(i * TAU / 16.0 + _h(s, i) * 0.3)
			U._streak(c + dd * lerpf(330.0, 30.0, g * g) + Vector2(0, -14), -dd, 90.0 * g, 7.0, col.lerp(hot, 0.5), g)
		U._glow(c, 120.0 * g, hot, g, SQ, U._GA)
	var b := t - 0.16
	if b >= 0.0 and b < 0.8:
		_shock(U, o, b, 250.0, col, 0.7)
		if b > 0.08: _shock(U, o, b - 0.08, 150.0, hot, 0.5)
		var pf := clampf(1.0 - b / 0.55, 0.0, 1.0)
		_pillar(U, o, 170.0 * (0.4 + 0.6 * pf), 620.0, col, 0.85 * pf)
		_pillar(U, o, 60.0 * pf, 620.0, W1, 0.9 * pf)
		for i in 14:
			var dd := _dir(i * TAU / 14.0 + s)
			U._streak(o + dd * (40.0 + 300.0 * _out(b / 0.6)) + Vector2(0, -10), dd, 90.0 * (1.0 - b / 0.8), 7.0 * (1.0 - b / 0.8) + 1.0, hot if i % 2 else col, 1.0 - b / 0.8)
	# dönen mühür
	var e := Ultimate._back(clampf((t - 0.14) / 0.35, 0.0, 1.0))
	if e > 0.01:
		var R := 92.0 * e
		var n: int = SEAL.get(k, 5)
		U._gring(c, R, 10.0, col, 0.95 * out, SQ, 44, 2.0)
		U._gring(c, R * 0.86, 4.0, hot, 0.7 * out, SQ, 40, 1.0)
		for q in 2:
			var P := PackedVector2Array()
			for i in n + 1: P.append(c + _dir(i * TAU / n + t * (0.9 if q == 0 else -0.9) + q * PI / n) * R * 0.84)
			U._thick(U._GA, P, 9.0, _ca(col, 0.35 * out), false)
			U._thick(U._GA, P, 2.6, _ca(hot, 0.95 * out), false)
		for i in 12:
			var dd := _dir(i * TAU / 12.0 - t * 0.6)
			U._thick(U._GA, PackedVector2Array([c + dd * R * 1.06, c + dd * R * (1.24 if i % 3 == 0 else 1.14)]), 5.0 if i % 3 == 0 else 3.0, _ca(hot, 0.85 * out), false)
		for i in (7 if lo else 11):
			var v := fposmod(t * 0.9 + _h(s, i), 1.0)
			var q := c + _dir(i * 2.4) * R * (0.6 + 0.5 * _h(s, i + 9)) + Vector2(0, -130.0 * v)
			U._streak(q, Vector2(0, -1), 26.0, 4.0, col.lerp(hot, 0.4), sin(v * PI) * out)
	# kapanış dalgası
	if U.fx < 0.4 and t > 0.8:
		var z := 1.0 - U.fx / 0.4
		U._gring(c, 60.0 + 260.0 * _out(z), 40.0 * (1.0 - z) + 3.0, col, 1.0 - z, SQ, 44, 3.0 * (1.0 - z))

## süperin ağır darbeleri (göktaşı, gülle, yıldırım, örs): yarık + şok + sütun + taş
func boom(x: float, y: float, r: float, c1: String, c2: String) -> void:
	add("boom", "", x, y, 0.6, Color(c2), r, {"h": Color(c1)})
func _boom(U: Ultimate, E: Dictionary) -> void:
	var c := Vector2(E.x, E.y)
	var t: float = E.t
	var f: float = 1.0 - t / E.d
	_scar(U, c, E.r * 0.8, (E.c as Color).darkened(0.85), f, E.s)
	_shock(U, c, t, float(E.r) * 1.15, E.c, 0.42)
	_pillar(U, c, 54.0, 230.0, E.h, 0.75 * clampf(1.0 - t / 0.22, 0.0, 1.0))
	for i in (4 if lo else 7):
		var dd := _dir(i * TAU / 7.0 + E.s)
		var pu := t / float(E.d)
		var q := c + dd * float(E.r) * (0.2 + 0.95 * _out(pu)) + Vector2(0, -sin(pu * PI) * (50.0 + 36.0 * _h(E.s, i)))
		_ink(U, _pl(q, [Vector2(-1, -0.7), Vector2(0.5, -1), Vector2(1, 0.3), Vector2(-0.2, 1)], t * 10.0 + i, (5.0 + 4.0 * _h(E.s, i + 4)) * f), Color("#5b5566").lerp(E.c, 0.3), 1.0, 2.0)

# ═══════════ UÇAN MERMİ ═══════════
const RAINBOW := ["#ff5a7a", "#ffb03a", "#fff06a", "#5affa0", "#5ab8ff", "#c07aff"]
func _shot(U: Ultimate, s: Dictionary) -> void:
	var col: Color = s.col
	var m: String = s.m
	var H: PackedVector2Array = s.h
	var q := Vector2(s.x, s.y)
	var a := atan2(float(s.vy), float(s.vx))
	if m == "prism": col = Color(RAINBOW[int(s.i) % 6])
	# incelen kuyruk şeridi
	var n := H.size()
	for i in n:
		var p1: Vector2 = H[i + 1] if i + 1 < n else q - _dir(a) * 8.0
		var w := float(i + 1) / n
		var P := PackedVector2Array([H[i], p1])
		U._thick(U._T, P, 20.0 * w, _ca(col, 0.34 * w), false)
		U._thick(U._T, P, 6.0 * w, _ca(col.lightened(0.55), 0.9 * w), false)
	U._glow(q, 42.0, col, 0.8, 1.0)
	U._glow(q + Vector2(0, 30), 26.0, col, 0.4, SQ, U._GA)
	var t: float = s.t
	match m:
		"crescent":
			U._crescent(U._M, q, 23.0, t * 17.0, Ultimate.INK)
			U._crescent(U._T, q, 19.5, t * 17.0, col.lightened(0.55))
		"drop":
			_ink(U, Transform2D(a, Vector2(13, 13), 0.0, q) * _shape("drop"), col, 1.0, 2.6)
			U._disc(U._M, q + _dir(a) * 4.0 + Vector2(-2, -3.5), 3.4, Color("#ffe0e4"), 1.0, 0.0)
		"raven":
			# kanat çırpan karga
			var fl := sin(t * 26.0) * 0.75
			var X := Transform2D(a, Vector2(1.55, 1.55), 0.0, q)
			for sg in [-1.0, 1.0]:
				_ink(U, X * PackedVector2Array([Vector2(5, 0), Vector2(-1, sg * (11.0 + 7.0 * fl)), Vector2(-13, sg * (19.0 + 11.0 * fl)), Vector2(-9, sg * 7.0), Vector2(-7, 0)]), Color("#221538"), 1.0, 2.0)
			_ink(U, X * PackedVector2Array([Vector2(15, 0), Vector2(7, 4.5), Vector2(-9, 3.2), Vector2(-18, 5), Vector2(-14, 0), Vector2(-18, -5), Vector2(-9, -3.2), Vector2(7, -4.5)]), Color("#150b26"), 1.0, 2.0)
			U._disc(U._T, X * Vector2(8, -1.4), 2.2, col.lightened(0.5), 1.0, 0.0)
		"void":
			U._disc(U._M, q, 13.0, Color("#08020f"), 1.0, 0.0)
			U._ring(U._T, q, 14.5, 3.5, _ca(col.lightened(0.5), 1.0), 1.0, 20)
			U._gring(q, 25.0, 8.0, col, 0.9, 0.36, 22, 1.4)
		"star":
			U._M.fan(q, Ultimate._star_pts(q, 22.0, 10.5, 5, t * 9.0, 1.0), Ultimate.INK)
			U._M.fan(q, Ultimate._star_pts(q, 18.0, 8.2, 5, t * 9.0, 1.0), col.lightened(0.35))
		"fang", "arrow", "prism":
			var k := 19.0 if m != "arrow" else 22.0
			var B: Array = [Vector2(1.6, 0), Vector2(-0.2, 0.55), Vector2(-1.1, 0.3), Vector2(-0.7, 0), Vector2(-1.1, -0.3), Vector2(-0.2, -0.55)]
			if m == "fang": B = [Vector2(1.7, 0.2), Vector2(0.4, 0.62), Vector2(-1.0, 0.5), Vector2(-0.7, -0.35), Vector2(0.3, -0.3)]
			_ink(U, _pl(q, B, a, k), col.lightened(0.15), 1.0, 2.4)
			U._M.poly(_pl(q, [B[0], B[1], Vector2(-0.4, 0.05)], a, k), _ca(col.lightened(0.7), 1.0))
		_:
			var sd: float = floor(t / 0.04)
			for i in 3: _jag(U, q, q + _dir(i * 2.1 + sd) * 30.0, 4.0, col, 0.9, sd + i, 6.0)
			U._disc(U._T, q, 9.0, W1, 1.0, 0.0)
