class_name TriBatch
extends RefCounted
## Çok sayıda düz renkli şekli (nokta, ışın, konfeti, kıvılcım) tek üçgen ağında toplar ve
## tek draw_mesh ile çizer. Uyumluluk çizicisinde her draw_colored_polygon / draw_circle ayrı
## bir çizim çağrısıdır; yüzlerce şekil mobilde kareyi böler. Sıra korunur: flush() çağrıldığı
## noktada çizilir (araya giren metin/doku çizimlerinden önce flush edin).

var V := PackedVector2Array()
var C := PackedColorArray()

func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	V.append(a); V.append(b); V.append(c)
	C.append(col); C.append(col); C.append(col)

## tek renkli hazır üçgen dizisi ekle (yerel kopyalama: köşe başı betik çağrısı yok)
func add(P: PackedVector2Array, col: Color) -> void:
	var K := PackedColorArray()
	K.resize(P.size()); K.fill(col)
	V.append_array(P); C.append_array(K)

## dışbükey ya da merkezden yıldız biçimli çokgen (ilk noktadan / verilen merkezden yelpaze)
func poly(P: PackedVector2Array, col: Color) -> void:
	var n := P.size() - 2
	if n < 1: return
	var T := PackedVector2Array()
	T.resize(n * 3)
	var p0 := P[0]
	for i in n:
		T[i * 3] = p0; T[i * 3 + 1] = P[i + 1]; T[i * 3 + 2] = P[i + 2]
	add(T, col)

func fan(c: Vector2, P: PackedVector2Array, col: Color) -> void:
	var n := P.size()
	var T := PackedVector2Array()
	T.resize(n * 3)
	for i in n:
		T[i * 3] = c; T[i * 3 + 1] = P[i]; T[i * 3 + 2] = P[(i + 1) % n]
	add(T, col)

## birim disk yelpazesi (segment başına bir kez kurulur); dönüşümle çarpılarak yerelde ölçeklenir
static var _FAN := {}
static func unit_fan(seg: int) -> PackedVector2Array:
	var F = _FAN.get(seg)
	if F == null:
		var U := Ultimate._unit(seg)
		F = PackedVector2Array()
		for i in seg:
			F.append(Vector2.ZERO); F.append(U[i]); F.append(U[i + 1])
		_FAN[seg] = F
	return F

func ellipse(c: Vector2, rx: float, ry: float, col: Color, seg: int) -> void:
	add(Transform2D(Vector2(rx, 0), Vector2(0, ry), c) * unit_fan(seg), col)

func circle(c: Vector2, r: float, col: Color, seg := 0) -> void:
	if seg <= 0: seg = clampi(int(r * 0.9), 6, 28)
	ellipse(c, r, r, col, seg)

## yumuşak hale/gölge: merkez rengi kenara doğru sönen elips (sy: dikey basıklık)
func radial(c: Vector2, r: float, cin: Color, cout: Color, sy := 1.0, seg := 36) -> void:
	V.append_array(Transform2D(Vector2(r, 0), Vector2(0, r * sy), c) * unit_fan(seg))
	var K := PackedColorArray()
	K.resize(seg * 3); K.fill(cout)
	for i in seg: K[i * 3] = cin
	C.append_array(K)

func rect(r: Rect2, col: Color, xf := Transform2D.IDENTITY) -> void:
	var a := xf * r.position
	var b := xf * Vector2(r.end.x, r.position.y)
	var c := xf * r.end
	var d := xf * Vector2(r.position.x, r.end.y)
	_tri(a, b, c, col)
	_tri(a, c, d, col)

## dikdörtgen çerçeve (w kalınlığında, içe doğru)
func frame(r: Rect2, col: Color, w: float, xf := Transform2D.IDENTITY) -> void:
	rect(Rect2(r.position, Vector2(r.size.x, w)), col, xf)
	rect(Rect2(Vector2(r.position.x, r.end.y - w), Vector2(r.size.x, w)), col, xf)
	rect(Rect2(Vector2(r.position.x, r.position.y + w), Vector2(w, r.size.y - w * 2.0)), col, xf)
	rect(Rect2(Vector2(r.end.x - w, r.position.y + w), Vector2(w, r.size.y - w * 2.0)), col, xf)

func is_empty() -> bool:
	return V.is_empty()

## ağı kur, ci üstünde çiz (ağ, çizen düğümde canlı tutulur — ComicSkin.draw_tris)
func flush(ci: CanvasItem) -> void:
	if V.size() >= 3: ComicSkin.draw_tris(ci, V, Color.WHITE, C)
	V = PackedVector2Array()
	C = PackedColorArray()
