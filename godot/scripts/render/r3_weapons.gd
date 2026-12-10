class_name R3Weapons
extends RefCounted
## render3d.js süzülen imza silahları (birebir): Ay Yayı · Kavlak Sapan · imza
## kılıcı (Seher/Kraliçe/Ayaz — yay-sönüm süzülme + savuruş koreografisi + iz +
## yankı + şok dalgası + hilal kesikler) · Kale Palası · Mavi Alev (+ sahte
## bloom/yalım/ışık lekesi) · Kaptan Topu · Şimşek Kırığı · Gök Kılıcı ·
## zincir yıldırım kavisleri · fırtına çağrısı. Modeller bake'te hizalandı.

const SWORD_SPECS := {
	"kilic": {"weapon": "kilic", "flameHex": ["#ff4a1e", "#ff6524", "#ff8a3c"], "coreHex": "#ffd28a",
		"trailInner": [1.00, 0.26, 0.30], "trailOuter": [1.00, 0.90, 0.74], "echoHex": "#c9a6ff", "shockHex": ["#dfeeff", "#ffc98a"], "waveHex": "#d8ecff", "trailFade": 9},
	"tackilic": {"weapon": "tackilic", "flameHex": ["#3f8cff", "#5fa8ff", "#9fd0ff"], "coreHex": "#dfefff",
		"trailInner": [0.44, 0.36, 1.00], "trailOuter": [0.66, 0.92, 1.00], "echoHex": "#a88cff", "shockHex": ["#cfe4ff", "#9a8cff"], "waveHex": "#8fd4ff", "trailFade": 12},
	"yemin": {"weapon": "yemin", "flameHex": ["#2fd0ff", "#7ae4ff", "#c6f4ff"], "coreHex": "#ffffff",
		"trailInner": [0.32, 0.86, 1.00], "trailOuter": [0.92, 1.00, 1.00], "echoHex": "#9fe4ff", "shockHex": ["#eafcff", "#6fc8ff"], "waveHex": "#a8eeff", "trailFade": 10},
	"kurek": {"weapon": "kurek", "flameHex": ["#8a6a4a", "#a8845a", "#c9a77a"], "coreHex": "#f0e2c4",
		"trailInner": [0.62, 0.46, 0.30], "trailOuter": [0.96, 0.88, 0.70], "echoHex": "#c9a77a", "shockHex": ["#f0e2c4", "#a8845a"], "waveHex": "#e8d4b0", "trailFade": 9},
	"balta": {"weapon": "balta", "flameHex": ["#c8463a", "#e0604a", "#f0a08a"], "coreHex": "#f4f6fa",
		"trailInner": [0.80, 0.86, 0.95], "trailOuter": [1.00, 0.42, 0.34], "echoHex": "#cfd8e6", "shockHex": ["#e8eef6", "#c8463a"], "waveHex": "#dfe6f0", "trailFade": 10},
	"ejderkilic": {"weapon": "ejderkilic", "flameHex": ["#ff3a10", "#ff6a1e", "#ffb24a"], "coreHex": "#fff0c0",
		"trailInner": [1.00, 0.30, 0.08], "trailOuter": [1.00, 0.78, 0.30], "echoHex": "#ff8a4a", "shockHex": ["#ffd08a", "#ff4a1e"], "waveHex": "#ff9a4a", "trailFade": 12},
	"mizrak": {"weapon": "mizrak", "thrust": true, "flameHex": ["#2fb8a8", "#5fe0c8", "#c8fff0"], "coreHex": "#f0fffa",
		"trailInner": [0.30, 0.95, 0.85], "trailOuter": [1.00, 0.82, 0.45], "echoHex": "#8ff0e0", "shockHex": ["#e0fff8", "#2fb8a8"], "waveHex": "#bff8ec", "trailFade": 10},
	"tirpan": {"weapon": "tirpan", "flameHex": ["#3aff8a", "#7aff9a", "#d8ffe0"], "coreHex": "#eaffef",
		"trailInner": [0.25, 1.00, 0.55], "trailOuter": [0.10, 0.30, 0.18], "echoHex": "#5aff9a", "shockHex": ["#d8ffe4", "#2fbf6a"], "waveHex": "#9affc0", "trailFade": 13},
	"satir": {"weapon": "satir", "flameHex": ["#ff2a3a", "#ff5a4a", "#ffb0a0"], "coreHex": "#fff0ea",
		"trailInner": [1.00, 0.18, 0.22], "trailOuter": [0.30, 0.04, 0.06], "echoHex": "#ff6a6a", "shockHex": ["#ffd0d0", "#c81a2a"], "waveHex": "#ff8a8a", "trailFade": 12},
	"cekic": {"weapon": "cekic", "flameHex": ["#ffb43a", "#ffd36a", "#fff0b0"], "coreHex": "#fff8e0",
		"trailInner": [1.00, 0.70, 0.22], "trailOuter": [0.70, 0.86, 1.00], "echoHex": "#9fd4ff", "shockHex": ["#fff4c8", "#7fb8ff"], "waveHex": "#ffe08a", "trailFade": 11},
}
const TRAIL_SEGS := 48
## prosedürel imza silahları (Meshy kredisi harcanmadan oyun içinde modellenir)
const PROC_WEAPONS := ["balta", "ejderkilic", "arbalet", "kadeh", "hilal", "mizrak", "tirpan", "bumerang", "gul", "kuzgun",
	"tuzak", "barut", "ip", "satir", "kuyu",
	"zincir", "iksir", "tarot", "kamci", "golge", "kemik", "ayaz", "totem", "yildiz", "siren"]

var r3
var S: Node3D
var cam: Basis
var _charWeapon := ""

func _init(r = null) -> void:
	r3 = r
	if r == null: return       # geliştirici araçları: yalnız model üreticileri
	S = r3.scene
	_build_bow()
	_build_sling()
	_build_blade()
	_build_flame()
	_build_cannon()
	_build_judgement()
	_build_shard()
	_build_arcs()

func _wscene(k: String) -> Node3D:
	if PROC_WEAPONS.has(k): return _build_proc(k)
	var m = r3.MODELS.weapons.get(k)
	if m == null: return null
	var ps: PackedScene = load("res://assets/models/" + str(m.file))
	if ps == null: return null
	var inst: Node3D = ps.instantiate()
	var xf = m.get("xf")
	if xf is Dictionary:
		# pişirilmemiş model (Meshy): ölçek/dönüş/öteleme sarmalayıcıda (kılıç düzeni: sap orijinde, +X)
		var holder := Node3D.new()
		holder.add_child(inst)
		inst.scale = Vector3.ONE * float(xf.get("s", 1.0))
		inst.rotation_degrees = Vector3(float(xf.get("rotX", 0)), float(xf.get("rotY", 0)), float(xf.get("rotZ", 0)))
		var p: Array = xf.get("pos", [0, 0, 0])
		inst.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		return holder
	return inst

func _add_mat(texp: String, col, opacity: float, cull_none := true, order := 0) -> ShaderMaterial:
	# Borderlands tarzı: dokunun çizgi roman karşılığı varsa konturlu malzeme
	if texp != "":
		var cm: ShaderMaterial = Shd.comic(texp, col if col != null else Color.WHITE, opacity, order)
		if cm: return cm
	var o := {"add": true, "zwrite": false, "opacity": opacity, "order": order}
	if cull_none: o.cull = "none"
	if texp != "":
		o.map = "raw"
		o.tex = r3.tex(texp)
	if col != null: o.color = col
	return Shd.basic(o)

func _quad_inst(texp: String, max_n: int, order: int) -> IMesh:
	var im := IMesh.new(Geo.plane(1, 1), _add_mat(texp, null, 1.0, true, order), max_n)
	S.add_child(im)
	im.commit(0)
	return im

func _bb(im: IMesh, i: int, x: float, y: float, z: float, sx: float, sy: float, spin: float, cr: float, cg: float, cb: float) -> void:
	im.set_bb(i, x, y, z, sx, sy, spin, cam)
	im.set_col(i, maxf(cr, 0), maxf(cg, 0), maxf(cb, 0))

static func _op(mi: MeshInstance3D, v: float) -> void:
	(mi.material_override as ShaderMaterial).set_shader_parameter("opacity", v)

static func _near_angle(a: float, ref: float) -> float:
	var d := a - ref
	while d > PI: d -= TAU
	while d < -PI: d += TAU
	return ref + d

## Karakter değişti: imza kılıcı rigini kur/sök (Seher ↔ Kraliçe ↔ Ayaz)
func on_character(_id: String, md) -> void:
	var fw: String = str(md.floatingWeapon) if md and md.get("floatingWeapon") != null else ""
	# elde tutulan silah (animasyon setli kahraman): süzülen görsel kurulmaz, bıçak ele bağlanır
	_handId = str(md.handWeapon) if md and md.get("handWeapon") != null else ""
	_handSet = md != null and md.has("anims") and HeroAnim.ATTACKS
	_keepFloat = md != null and bool(md.get("keepFloat", false))
	_handThrow = md != null and bool(md.get("handThrow", false))
	_handUpright = md != null and bool(md.get("handUpright", false))
	_handSc = 0.0
	_handOut = float(md.get("handOut", 0.0)) if md != null else 0.0
	_handRest = md.get("handRest", []) if md != null and md.get("handRest") is Array else []
	_restW = 1.0; _restLocal = Transform3D(); _restHas = false
	handR = null; handL = null; handSrc = null; _swHand = false
	_charWeapon = fw
	var newW: String = fw if SWORD_SPECS.has(fw) else ""
	var curW: String = _sw.weapon if _sw else ""
	if curW != newW or (_handSet and newW != ""):
		_dispose_sword()
		if newW != "": _build_sword(SWORD_SPECS[newW])
	var Wd = D.WEAPONS.get(fw) if fw != "" else null
	# animasyon setli kahramanda süzülen odak yok: silah elde ya da el boş (büyü elden çıkar)
	# keepFloat: büyü odağı (kuzgun putu, yıldız küresi…) kahramanın yanında süzülmeye devam eder; el yalnız hareket eder
	_float_rebuild(fw if Wd is Dictionary and Wd.get("floatVisual", false) and (not _handSet or _keepFloat) else "")
	_zb_setup(fw == "saat")

# ═══════════ KARE ═══════════

func update(g, dt: float) -> void:
	cam = r3.camera.global_transform.basis
	_update_bow(g, dt)
	_update_sling(g, dt)
	_update_sword(g, dt)
	_update_shard(g, dt)
	_update_blade(g, dt)
	_update_flame(g, dt)
	_update_cannon(g, dt)
	_update_float(g, dt)
	_update_hand(g, dt)
	_update_zblades(g, dt)
	_update_judgement(dt)
	_update_arcs(dt)

# ═══════════ ELDE SİLAH (animasyon setli kahramanlar — meta: heroes.<id>.anims) ═══════════
# Silah kemiğe (BoneAttachment3D) bağlı, el ile birlikte oynar. Meta:
#   handWeapon  elde görünen silah (hilal: iki elde hançer · imza kılıçları: alev/iz donanımıyla) — yoksa el boş
#   handSide    "R" | "L" | "both"   · handXf [x, y, z, rx°, ry°, rz°, ölçek] (kemik uzayı, oyun birimi)
#   srcBone     mermi/büyü çıkış kemiği (RightHand) · srcOff [x, y, z] avuç içi kayması
# Mermi çıkışı (weapons.floatPos / simsekPos) çıkış kemiğinin dünya konumudur.
var _handId := ""
var _handSet := false
var _keepFloat := false
var _handUpright := false     # handUpright: eşya avuçta dünya-dik tutulur (gül, kafatası, totem…) — el kemiğinin yönünden bağımsız
var _handSc := 0.0
var _handOut := 0.0            # handOut: eşya merkezi kalça ekseninden en az bu kadar (dünya birimi) dışarıda tutulur — bacağa/gövdeye girmez
var _handRest: Array = []      # handRest [dışa°, öne°, kaydırma, yön°]: saldırı yokken ağır silah dünya-dik (hafif dışa/öne eğik) taşınır,
var _restW := 1.0              # saldırıda kemiğe bağlı savrulur; arada yumuşak geçiş (kürek, tırpan, balta…)
var _restLocal := Transform3D()
var _restHas := false
var _handThrow := false        # atışta eldeki silah elden çıkar, kısa süre sonra yeniden belirir (bumerang, iksir…)
var _swHand := false
var handR: Node3D
var handL: Node3D
var handSrc: Node3D
var _handLast := -1
var _swSweep := 1.0
var _handHide := 0.0
var _handGrow := 1.0

func _bone_node(sk: Skeleton3D, bn: String) -> Node3D:
	if sk.find_bone(bn) < 0: return null
	var ba := BoneAttachment3D.new()
	ba.bone_name = bn
	sk.add_child(ba)
	var h := Node3D.new()
	ba.add_child(h)
	return h

## render3d iskelet hazır olunca çağırır
func attach_hand(sk: Skeleton3D, inv_scale: float, md) -> void:
	if sk == null or not _handSet: return
	var src := str(md.get("srcBone", "RightHand"))
	var so: Array = md.get("srcOff", [0, 4, 1])
	handSrc = _bone_node(sk, src)
	if handSrc: handSrc.position = Vector3(float(so[0]), float(so[1]), float(so[2])) * inv_scale
	_handLast = -1
	_handHide = 0.0
	_handGrow = 1.0
	if _handId == "": return
	var xf: Array = md.get("handXf", [0, 6, 1, 0, 0, 0, 1.0])
	var side := str(md.get("handSide", "both" if _handId == "hilal" else "R"))
	var sides: Array = [1, -1] if side == "both" else ([-1] if side == "L" else [1])
	for sd in sides:
		var h := _bone_node(sk, "RightHand" if sd == 1 else "LeftHand")
		if h == null: continue
		var sc := inv_scale * float(xf[6] if xf.size() > 6 else 1.0)
		var rot := Vector3(deg_to_rad(float(xf[3])), deg_to_rad(float(xf[4])) * sd, deg_to_rad(float(xf[5])) * sd)
		h.transform = Transform3D(Basis.from_euler(rot).scaled(Vector3.ONE * sc), Vector3(float(xf[0]) * sd, float(xf[1]), float(xf[2])) * inv_scale)
		if _handId == "hilal":
			h.add_child(_build_hand_crescent())
		elif _sw and _sw.weapon == _handId and swordSpinner and sd == sides[0]:
			# imza kılıcı: bıçak + alev halesi ele geçer; savuruş izi/dalga/şok halkası dünya uzayında kalır
			swordSpinner.get_parent().remove_child(swordSpinner)
			h.add_child(swordSpinner)
			swordSpinner.transform = Transform3D()
			_swHand = true
		else:
			var mid := str(md.get("handModel", _handId))
			var m: Node3D = _build_hand_item(mid)
			if m == null: continue
			if not PROC_WEAPONS.has(mid) and not HAND_ITEMS.has(mid) and mid != "prizma":
				Shd.convert_tree(m, {"rim": true, "metal": 0.22, "rough": 0.44, "emissive": Color("#120e0a"), "emissive_k": 1.0, "keep_emap": false})
			h.add_child(m)
		if sd == 1 or handR == null: handR = h
		else: handL = h

## avuçtaki eşyayı dünya-dik tut: konum el kemiğine bağlı kalır, yön yalnız kahramanın bakışıyla döner
func _upright(h: Node3D) -> void:
	if h.get_child_count() == 0: return
	var m: Node3D = h.get_child(0)
	if _handSc <= 0.0: _handSc = m.global_transform.basis.get_scale().x
	var sk := h.get_parent().get_parent() as Node3D
	var f: Vector3 = sk.global_transform.basis.z if sk else Vector3.BACK
	f.y = 0.0
	var yaw := atan2(f.x, f.z) if f.length_squared() > 1e-6 else 0.0
	var p := h.global_position
	var skel := sk as Skeleton3D
	if _handOut > 0.0 and skel:
		var hb := skel.find_bone("Hips")
		if hb >= 0:
			var hp: Vector3 = skel.global_transform * skel.get_bone_global_pose(hb).origin
			var v := Vector3(p.x - hp.x, 0.0, p.z - hp.z)
			var d := v.length()
			if d < _handOut:
				v = v / d if d > 0.01 else Vector3(f.z, 0.0, -f.x).normalized()
				p += v * (_handOut - d)
	m.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * _handSc), p)

## dinlenme duruşu: saldırı yokken silahın uzun ekseni (+X) el konumundan y yönüne (dikten dışa a°, öne b°;
## a>90 → baş aşağı) durur, saldırı başlayınca
## kemik dönüşüne kısa sürede geçer, bitince yavaşça dikleşir → sap gövdeye/bacağa girmez, yatay savrulmaz
func _rest_pose(h: Node3D, dt: float) -> void:
	if h.get_child_count() == 0: return
	var m: Node3D = h.get_child(0)
	if not _restHas:
		_restLocal = m.transform; _restHas = true
	m.transform = _restLocal
	var hs = r3.heroSet if r3 else null
	var atk: bool = hs != null and hs.throwT >= 0.0
	_restW = move_toward(_restW, 0.0 if atk else 1.0, dt / (0.12 if atk else 0.4))
	if _restW <= 0.001: return
	var sk := h.get_parent().get_parent() as Node3D
	var f: Vector3 = sk.global_transform.basis.z if sk else Vector3.BACK
	f.y = 0.0
	f = f.normalized() if f.length_squared() > 1e-6 else Vector3.BACK
	var bg := m.global_transform
	var sc := bg.basis.get_scale().x
	var hp := h.global_position
	var out := Vector3(f.z, 0.0, -f.x)
	var skel := sk as Skeleton3D
	if skel:
		var hb := skel.find_bone("Hips")
		if hb >= 0:
			var c: Vector3 = skel.global_transform * skel.get_bone_global_pose(hb).origin
			var v := Vector3(hp.x - c.x, 0.0, hp.z - c.z)
			v -= f * v.dot(f)
			if v.length_squared() > 1e-4: out = v.normalized()
	var a := deg_to_rad(float(_handRest[0])); var b := deg_to_rad(float(_handRest[1]))
	var y := (Vector3.UP * cos(a) * cos(b) + out * sin(a) + f * sin(b)).normalized()
	var z := f.rotated(y, deg_to_rad(float(_handRest[3]) if _handRest.size() > 3 else 0.0))
	z = (z - y * z.dot(y)).normalized()
	var B := Basis(y, z.cross(y), z)   # silah düzeni: sap orijinde, uzun eksen +X → y yönüne
	var rest := Transform3D(B.scaled(Vector3.ONE * sc), hp + y * float(_handRest[2]) * sc)
	var w := _restW * _restW * (3.0 - 2.0 * _restW)
	m.global_transform = bg.interpolate_with(rest, w)

## tek hilal hançer: kavisli bıçak (iç kavis ele dönük), ortasından çıkan kısa sap, sapın başında ay taşı
func _build_hand_crescent() -> Node3D:
	var root := Node3D.new()
	var steel := _pmat("#d8ccf2", "#4a2a8a", 0.7, 0.18, 0.85, Color(0.1, 0.05, 0.2))
	var edge := _pmat("#ffffff", "#b07aff", 1.6, 0.1, 0.6, Color(0.14, 0.06, 0.26), 1.0)
	var grip := _pmat("#2a1838", "#1a0a2a", 0.3, 0.6, 0.3, Color(0.05, 0.02, 0.08), 1.0)
	var moon := Shd.lit({"color": Color("#d8b8ff"), "emissive": Color("#8a4aff"), "emissive_k": 2.4, "roughness": 0.1, "rim": true})
	var c := PI * 0.5
	var outer := _arc_pts(Vector2.ZERO, 10.0, c - 1.95, c + 1.95, 20)
	var inner := _arc_pts(Vector2(0, -4.0), 8.4, c + 1.72, c - 1.72, 18)
	var cres := PackedVector2Array()
	cres.append_array(outer)
	cres.append_array(inner)
	_plate(root, cres, 1.3, steel, Transform3D(Basis(), Vector3(0, 0, 0)), 0.8, edge)
	Render3D.mesh_node(Geo.cylinder(0.85, 1.0, 6.5, 8), grip, root).position = Vector3(0, 1.0, 0)
	Render3D.mesh_node(Geo.icosahedron(1.6), moon, root).position = Vector3(0, 4.6, 0)
	return root

func _update_hand(g, dt: float) -> void:
	if not _handSet: return
	var W = g.weapons
	if W == null: return
	if handSrc and is_instance_valid(handSrc):
		var sp := handSrc.global_position
		if not _keepFloat: W.floatPos = Vector2(sp.x, sp.z)
		W.simsekPos = Vector2(sp.x, sp.z)
		W.handPos3 = sp
		# elde yay/sapan: ok-taş çıkışı elden, nişan en yakın hedefe
		if _handId == "yay" or _handId == "sapan":
			var tg = W.nearest
			var aim: float = atan2(tg.x - sp.x, tg.y - sp.z) if tg else atan2(cos(g.player.facing), sin(g.player.facing))
			if _handId == "yay":
				W.bowPos = Vector2(sp.x, sp.z); W.bowAim = aim
			else:
				W.slingPos = Vector2(sp.x, sp.z); W.slingAim = aim
	if handR == null or not is_instance_valid(handR): return
	if _swHand:
		if _handRest.size() >= 3: _rest_pose(handR, dt)
		return
	var show: bool = W.lvl(_handId) > 0
	if _handUpright and show: _upright(handR)
	elif _handRest.size() >= 3 and show: _rest_pose(handR, dt)
	handR.visible = show
	if handL and is_instance_valid(handL): handL.visible = show
	if not show or not (_handId == "hilal" or _handThrow): return
	# hilal: atış karesinde sağ eldeki bıçak elden çıkar, kısa süre sonra ay ışığıyla yeniden belirir
	var fc: int = W.floatFireCount if _handId == "hilal" else int(W.fireN.get(_handId, 0))
	if _handLast < 0: _handLast = fc
	if fc != _handLast:
		_handLast = fc
		_handHide = 0.2
		_handGrow = 0.0
	if _handHide > 0.0:
		_handHide -= dt
		handR.get_child(0).scale = Vector3.ONE * 0.001
	else:
		_handGrow = minf(1.0, _handGrow + dt / 0.16)
		var u := _handGrow
		var k := 1.0 + sin(u * PI) * 0.25 if u < 1.0 else 1.0
		handR.get_child(0).scale = Vector3.ONE * maxf(0.001, u * k)

# ═══════════ SÜZÜLEN ODAK (veriyle: WEAPONS.<id>.floatVisual — Ruh Feneri, Batak Asası) ═══════════
# Kahramanın omzu üstünde yay-sönümle süzülür, hafifçe sallanır; atışta geri teper, şişer ve
# kendi renginde parlar. Mermi çıkış noktası (weapons.floatPos) buradan yazılır.
var floatPivot: Node3D
var floatInner: Node3D
var floatGlow: IMesh
var _foId := ""
var _foCol := Color.WHITE
var _foX := 0.0; var _foY := 62.0; var _foZ := 0.0
var _foVX := 0.0; var _foVY := 0.0; var _foVZ := 0.0
var _foInit := false
var _foT := 0.0
var _foRecoil := 0.0
var _foYaw := 0.0
var _foLastFire := 0

func _float_rebuild(id: String) -> void:
	if id == _foId: return
	_foId = id
	if floatPivot:
		floatPivot.queue_free()
		floatPivot = null
	if floatGlow == null:
		floatGlow = _quad_inst("res://assets/fx/glow.png", 3, 3)
	floatGlow.commit(0)
	if id == "": return
	var proc := id == "kazan" or id == "prizma" or PROC_WEAPONS.has(id)
	var m := (_build_staff() if id == "kazan" else (_build_prism() if id == "prizma" else _build_proc(id))) if proc else _wscene(id)
	if m == null: return
	_foCol = Color(str(D.WEAPONS[id].get("color", "#ffffff")))
	if not proc:
		Shd.convert_tree(m, {"rim": true, "metal": 0.18, "rough": 0.5, "emissive": _foCol.darkened(0.6), "emissive_k": 1.0, "keep_emap": false, "outline": 1.4})
	floatInner = Render3D.node()
	floatInner.add_child(m)
	floatPivot = Render3D.node(S)
	floatPivot.add_child(floatInner)
	_foInit = false
	_foLastFire = 0

func _update_float(g, dt: float) -> void:
	if floatPivot == null:
		return
	var W = g.weapons
	var show: bool = W != null and W.lvl(_foId) > 0
	floatPivot.visible = show
	if not show:
		floatGlow.commit(0)
		return
	var p = g.player
	_foT += dt
	var side := -1.0 if p.faceLeft else 1.0
	var ax: float = p.x - side * 40.0
	var az: float = p.y + 18.0
	if _foId == "kazan":
		# cadı asası: kahramanın sol omzu arkasında sabit süzülür (yön değişince etrafında dönmez)
		ax = p.x - 34.0
		az = p.y - 14.0
	var ay := 66.0 + sin(_foT * 1.6) * 7.0
	if not _foInit:
		_foInit = true
		_foX = ax; _foZ = az; _foY = ay
	var sdt := minf(dt, 0.05)
	_foVX += ((ax - _foX) * 42.0 - _foVX * 9.0) * sdt
	_foVZ += ((az - _foZ) * 42.0 - _foVZ * 9.0) * sdt
	_foVY += ((ay - _foY) * 42.0 - _foVY * 9.0) * sdt
	_foX += _foVX * sdt; _foZ += _foVZ * sdt; _foY += _foVY * sdt
	floatPivot.position = Vector3(_foX, _foY, _foZ)
	W.floatPos = Vector2(_foX, _foZ)
	var fc: int = W.floatFireCount
	if fc != _foLastFire:
		_foLastFire = fc
		_foRecoil = 1.0
	_foRecoil = maxf(0.0, _foRecoil - dt * 4.0)
	# hedefe dönük; salınım + atışta geri tepme ve şişme
	var tgt = W.nearest
	if _foId == "hilal":
		# üç hilal göbek etrafında döner; atışta hızlanır (bıçak yelpazesi açılır)
		_foYaw += dt * (2.2 + _foRecoil * 12.0)
	elif _foId == "kadeh":
		var ob := floatInner.get_child(0).get_child(0).get_node_or_null("orbit") if floatInner.get_child_count() else null
		if ob: (ob as Node3D).rotation.y = _foT * 2.6
		if tgt: _foYaw = lerp_angle(_foYaw, atan2(tgt.x - _foX, tgt.y - _foZ), minf(1.0, dt * 6.0))
	elif _foId == "bumerang":
		# bumerang kendi çevresinde döner, atışta hızlanır
		_foYaw += dt * (3.0 + _foRecoil * 16.0)
	elif _foId in ["zincir", "iksir", "tarot", "kamci", "golge", "kemik", "ayaz", "totem", "yildiz", "siren"]:
		var nob := floatInner.get_child(0).get_node_or_null("orbit") if floatInner.get_child_count() else null
		if nob:
			var spd := {"zincir": 0.9, "iksir": 1.4, "tarot": 1.2, "kamci": 2.0, "golge": 2.6, "kemik": 0.0, "ayaz": 1.6, "totem": 0.5, "yildiz": 1.8, "siren": 0.7}
			(nob as Node3D).rotation.y = _foT * float(spd[_foId]) + _foRecoil * 1.2
			if _foId == "kemik" or _foId == "totem": (nob as Node3D).rotation.x = sin(_foT * 2.0) * 0.12
		if tgt: _foYaw = lerp_angle(_foYaw, atan2(tgt.x - _foX, tgt.y - _foZ), minf(1.0, dt * 6.0))
	elif _foId == "ip" or _foId == "tuzak":
		var pob := floatInner.get_child(0).get_node_or_null("orbit") if floatInner.get_child_count() else null
		if pob: (pob as Node3D).rotation = Vector3(sin(_foT * 2.1) * 0.25 + _foRecoil * 0.4, _foT * 0.6, sin(_foT * 1.7) * 0.2)
		if tgt: _foYaw = lerp_angle(_foYaw, atan2(tgt.x - _foX, tgt.y - _foZ), minf(1.0, dt * 6.0))
	elif _foId == "kuyu":
		var vob := floatInner.get_child(0).get_node_or_null("orbit") if floatInner.get_child_count() else null
		if vob: (vob as Node3D).rotation.y = _foT * (2.2 + _foRecoil * 6.0)
		if tgt: _foYaw = lerp_angle(_foYaw, atan2(tgt.x - _foX, tgt.y - _foZ), minf(1.0, dt * 6.0))
	elif _foId == "gul" or _foId == "kuzgun":
		var gob := floatInner.get_child(0).get_node_or_null("orbit") if floatInner.get_child_count() else null
		if gob: (gob as Node3D).rotation.y = _foT * (0.9 if _foId == "gul" else 2.4) + _foRecoil * 1.5
		if tgt: _foYaw = lerp_angle(_foYaw, atan2(tgt.x - _foX, tgt.y - _foZ), minf(1.0, dt * 6.0))
	elif _foId == "prizma":
		# kristal kendi ekseninde döner, atışta hızlanır; küçük kırıklar yörüngede
		_foYaw += dt * (1.1 + _foRecoil * 9.0)
		var orb := floatInner.get_child(0).get_node_or_null("orbit") if floatInner.get_child_count() else null
		if orb: orb.rotation.y = -_foT * 2.3
	elif tgt: _foYaw = lerp_angle(_foYaw, atan2(tgt.x - _foX, tgt.y - _foZ), minf(1.0, dt * 6.0))
	floatInner.rotation = Vector3(-_foRecoil * 0.35 if not (_foId in ["prizma", "hilal", "bumerang"]) else 0.0, _foYaw, sin(_foT * 2.2) * 0.12)
	floatInner.scale = Vector3.ONE * (1.0 + _foRecoil * 0.16)
	var k := 0.55 + 0.25 * sin(_foT * 3.1) + _foRecoil * 0.9
	var gy := _foY + (40.0 if _foId == "kazan" else 0.0)      # asada ışık kristalde
	_bb(floatGlow, 0, _foX, gy, _foZ, 46 + _foRecoil * 40, 46 + _foRecoil * 40, 0, _foCol.r * k, _foCol.g * k, _foCol.b * k)
	_bb(floatGlow, 1, _foX, gy, _foZ, 110, 110, 0, _foCol.r * 0.18, _foCol.g * 0.18, _foCol.b * 0.18)
	floatGlow.commit(2)

## CADI ASASI (Bataklık Cadısı): bükülmüş koyu ağaç gövde, uçta pençe kökler arasında parlayan zehir
## kristali, asılı küçük kemik kurukafa — prosedürel (kazanın yerine)
func _build_staff() -> Node3D:
	var root := Node3D.new()
	var wood := Shd.lit({"color": Color("#5a3d27"), "roughness": 0.9, "rim": true})
	wood.set_shader_parameter("rim_c", Vector3(0.55, 1.0, 0.45))
	if Quality.tier != "low": wood.next_pass = Shd.outline(null, Color(0.12, 0.08, 0.05), 1.3)
	var bone := Shd.lit({"color": Color("#e9dcc0"), "roughness": 0.7, "rim": true})
	var crys := Shd.lit({"color": Color("#d9ff9a"), "emissive": Color("#5fe022"), "emissive_k": 2.2, "roughness": 0.2, "rim": false})
	var parts: Array = []
	var xfs: Array = []
	# gövde: hafif kıvrımlı 7 parça, aşağıdan yukarı incelir
	var pts: Array = []
	for i in 8:
		pts.append(Vector3(sin(i * 0.9) * 1.8, -28.0 + i * 8.0, cos(i * 0.7) * 1.4))
	for i in 7:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		var r0 := 2.7 - i * 0.12
		parts.append(Geo.cylinder(r0 - 0.12, r0, d.length() + 0.6, 7))
		xfs.append(Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) * 0.5))
	# tepe: dört pençe kök kristali sarar
	var top: Vector3 = pts[7]
	for k in 4:
		var an := k * TAU / 4.0 + 0.4
		var o := Vector3(cos(an), 0, sin(an))
		var c0 := top + o * 2.0
		var c1 := top + o * 7.5 + Vector3(0, 6, 0)
		var c2 := top + o * 4.0 + Vector3(0, 15, 0)
		for seg in [[c0, c1, 1.5], [c1, c2, 1.0]]:
			var a: Vector3 = seg[0]
			var b: Vector3 = seg[1]
			var d := b - a
			parts.append(Geo.cylinder(float(seg[2]) * 0.55, float(seg[2]), d.length() + 0.4, 6))
			xfs.append(Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) * 0.5))
	var shaft := Render3D.mesh_node(Geo.merge(parts, xfs), wood, root)
	shaft.name = "shaft"
	var cr := Render3D.mesh_node(Geo.icosahedron(6.2), crys, root)
	cr.position = top + Vector3(0, 8.5, 0)
	cr.scale = Vector3(1, 1.25, 1)
	cr.name = "crystal"
	# asılı kurukafa (küçük) + ip
	var sk := Render3D.mesh_node(Geo.sphere(2.6, 10, 8), bone, root)
	sk.position = top + Vector3(3.6, -9.0, 1.0)
	sk.scale = Vector3(1, 0.9, 1.05)
	var cord := Render3D.mesh_node(Geo.cylinder(0.25, 0.25, 6.5, 4), Shd.lit({"color": Color("#2a1e14")}), root)
	cord.position = top + Vector3(3.2, -4.8, 0.8)
	var holder := Node3D.new()
	holder.add_child(root)
	root.position = Vector3(0, 6, 0)
	return holder

# ═══════════ PROSEDÜREL İMZA SİLAHLARI (yeni beş kahraman) ═══════════
func _pmat(col: String, emis: String, ek: float, rough: float, metal: float, ink: Color, olw := 1.3) -> ShaderMaterial:
	var m := Shd.lit({"color": Color(col), "emissive": Color(emis), "emissive_k": ek, "roughness": rough, "metalness": metal, "rim": true})
	if Quality.tier != "low": m.next_pass = Shd.outline(null, ink, olw)
	return m

static func _seg(a: Vector3, b: Vector3, r0: float, r1: float, n := 7) -> Array:
	var d := b - a
	return [Geo.cylinder(r1, r0, d.length(), n), Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) * 0.5)]

func _build_proc(k: String) -> Node3D:
	match k:
		"balta": return _build_axe()
		"mizrak": return _build_spear()
		"tuzak": return _build_trap()
		"barut": return _build_blunderbuss()
		"ip": return _build_marionette()
		"satir": return _build_cleaver()
		"kuyu": return _build_void_orb()
		"tirpan": return _build_scythe()
		"bumerang": return _build_boomerang()
		"gul": return _build_rose()
		"kuzgun": return _build_raven_idol()
		"ejderkilic": return _build_dragon_blade()
		"arbalet": return _build_crossbow()
		"kadeh": return _build_chalice()
		"hilal": return _build_crescents()
		"zincir": return _build_hook()
		"iksir": return _build_flask()
		"tarot": return _build_deck()
		"kamci": return _build_whip_coil()
		"golge": return _build_shadow_daggers()
		"kemik": return _build_skull()
		"ayaz": return _build_ice_crown()
		"totem": return _build_mini_totem()
		"yildiz": return _build_star_orb()
		"siren": return _build_conch()
	return null

# ═══════════ PROSEDÜREL İMZA SİLAHLARI (on yeni kahraman) — "orbit" çocuğu döner ═══════════

## ZİNCİR: ağır demir kanca + sarmal zincir halkaları
func _build_hook() -> Node3D:
	var root := Node3D.new()
	var iron := _pmat("#6a6460", "#2a1a10", 0.3, 0.35, 0.85, Color(0.05, 0.04, 0.03))
	var rust := _pmat("#8a5a3a", "#3a1a08", 0.4, 0.6, 0.5, Color(0.08, 0.04, 0.02))
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	# kanca: kalın gövde + kıvrık uç (torus yayı) + sivri uç
	Render3D.mesh_node(Geo.cylinder(1.6, 1.8, 14.0, 8), iron, orb).position = Vector3(0, 8, 0)
	Render3D.mesh_node(Geo.torus(5.5, 1.5, 7, 18, PI * 1.25), iron, orb).transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2) * Basis(Vector3(0, 0, 1), PI * 0.9), Vector3(-5.5, 1, 0))
	Render3D.mesh_node(Geo.cone(1.6, 5.0, 6), iron, orb).transform = Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3(-10.2, 4.0, 0))
	Render3D.mesh_node(Geo.torus(2.4, 0.7, 6, 12), rust, orb).position = Vector3(0, 16, 0)
	# zincir: halkalar kancanın üstünden yukarı doğru sarmal
	for i in 6:
		var l := Render3D.mesh_node(Geo.torus(1.9, 0.6, 5, 10), rust, orb)
		l.transform = Transform3D(Basis(Vector3(0, 1, 0), i * PI / 2.0) * Basis(Vector3(1, 0, 0), PI / 2), Vector3(sin(i * 0.8) * 2.0, 19.0 + i * 3.2, cos(i * 0.8) * 2.0))
	return root

## İKSİR: yuvarlak cam şişe, içinde kaynayan turuncu iksir, mantar tıpa, boyun sargısı
func _build_flask() -> Node3D:
	var root := Node3D.new()
	var glass := Shd.lit({"color": Color("#cfffe0"), "emissive": Color("#3aff6a"), "emissive_k": 0.6, "roughness": 0.05, "metalness": 0.1, "rim": true})
	var brew := Shd.lit({"color": Color("#ffb04a"), "emissive": Color("#ff6a10"), "emissive_k": 2.6, "roughness": 0.3, "rim": false})
	var cork := _pmat("#8a6a44", "#000000", 0.0, 0.9, 0.0, Color(0.1, 0.06, 0.03), 1.0)
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	Render3D.mesh_node(Geo.sphere(7.5, 16, 12), brew, orb).position = Vector3(0, 6, 0)
	var g := Render3D.mesh_node(Geo.sphere(8.6, 18, 12), glass, orb)
	g.position = Vector3(0, 6.5, 0)
	g.transparency = 0.55
	Render3D.mesh_node(Geo.cylinder(2.6, 3.0, 8.0, 10), glass, orb).position = Vector3(0, 17, 0)
	Render3D.mesh_node(Geo.cylinder(2.8, 2.4, 3.6, 10), cork, orb).position = Vector3(0, 22.5, 0)
	Render3D.mesh_node(Geo.torus(3.2, 0.6, 5, 12), cork, orb).position = Vector3(0, 14.5, 0)
	for i in 3:
		var b := Render3D.mesh_node(Geo.sphere(1.2, 6, 5), brew, orb)
		b.position = Vector3(cos(i * 2.1) * 4.0, 10.0 + i * 1.2, sin(i * 2.1) * 4.0)
	return root

## TAROT: havada yelpaze açılmış beş kart (her biri farklı renkte parlayan arma)
func _build_deck() -> Node3D:
	var root := Node3D.new()
	var paper := _pmat("#2a1440", "#5a2a8a", 0.5, 0.6, 0.1, Color(0.05, 0.02, 0.08), 1.0)
	var trim := _pmat("#e8c060", "#8a5a10", 0.8, 0.3, 0.8, Color(0.1, 0.06, 0.02), 0.8)
	var cols := ["#ff7a2a", "#7fd8ff", "#d8a0ff", "#ffd86a", "#ff5a9a"]
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	for i in 5:
		var card := Node3D.new()
		orb.add_child(card)
		card.transform = Transform3D(Basis(Vector3(0, 0, 1), (i - 2) * 0.32), Vector3((i - 2) * 3.0, 8.0 + absf(i - 2) * -0.8, -i * 0.6))
		Render3D.mesh_node(Geo.box(9.0, 14.0, 0.8), paper, card)
		Render3D.mesh_node(Geo.box(9.8, 14.8, 0.5), trim, card).position = Vector3(0, 0, -0.3)
		var sym := Shd.lit({"color": Color(cols[i]), "emissive": Color(cols[i]), "emissive_k": 2.4, "roughness": 0.2, "rim": false})
		Render3D.mesh_node(Geo.icosahedron(2.2), sym, card).position = Vector3(0, 0, 0.8)
	return root

## KAMÇI: sarılı dikenli kamçı (yatay halkalar) + gül kabza
func _build_whip_coil() -> Node3D:
	var root := Node3D.new()
	var leather := _pmat("#4a0a14", "#ff1a3a", 0.5, 0.6, 0.1, Color(0.08, 0.01, 0.02))
	var thorn := _pmat("#2a3a1a", "#5aff4a", 0.2, 0.5, 0.1, Color(0.03, 0.05, 0.02), 1.0)
	var rose := Shd.lit({"color": Color("#ff3a5a"), "emissive": Color("#ff0a2a"), "emissive_k": 1.8, "roughness": 0.4, "rim": true})
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	for i in 3:
		Render3D.mesh_node(Geo.torus(7.0 - i * 0.8, 0.9, 6, 24), leather, orb).transform = Transform3D(Basis(Vector3(1, 0, 0), 0.25 * (i - 1)), Vector3(0, 4.0 + i * 2.2, 0))
	for i in 10:
		var an := i * TAU / 10.0
		Render3D.mesh_node(Geo.cone(0.6, 2.2, 4), thorn, orb).transform = Transform3D(Basis(Vector3(0, 1, 0), -an) * Basis(Vector3(0, 0, 1), -PI / 2), Vector3(cos(an) * 7.6, 6.0, sin(an) * 7.6))
	Render3D.mesh_node(Geo.cylinder(1.4, 1.6, 10.0, 8), leather, orb).transform = Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3(5, 13, 0))
	Render3D.mesh_node(Geo.icosahedron(2.6), rose, orb).position = Vector3(7.6, 17.5, 0)
	return root

## GÖLGE: çapraz iki kavisli hançer + karanlık duman çekirdek
func _build_shadow_daggers() -> Node3D:
	var root := Node3D.new()
	var blade := _pmat("#1a1e28", "#2ad8ff", 0.9, 0.2, 0.8, Color(0.02, 0.03, 0.05), 1.0)
	var edge := Shd.lit({"color": Color("#b8f4ff"), "emissive": Color("#2ad8ff"), "emissive_k": 2.2, "roughness": 0.1, "rim": false})
	var core := Shd.basic({"color": Color("#04060a")})
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	Render3D.mesh_node(Geo.sphere(4.0, 12, 8), core, orb).position = Vector3(0, 8, 0)
	for s2 in [-1.0, 1.0]:
		var d := Node3D.new()
		orb.add_child(d)
		d.transform = Transform3D(Basis(Vector3(0, 1, 0), s2 * 0.6) * Basis(Vector3(0, 0, 1), s2 * 0.5), Vector3(0, 8, 0))
		var poly := PackedVector2Array([Vector2(0, -1.2), Vector2(9, -1.8), Vector2(18, -0.6), Vector2(22, 1.6), Vector2(17, 0.8), Vector2(9, 1.4), Vector2(0, 1.2)])
		Render3D.mesh_node(Geo.extrude(poly, 0.9), blade, d).position = Vector3(3, 0, 0)
		Render3D.mesh_node(Geo.cylinder(0.25, 0.25, 18.0, 4), edge, d).transform = Transform3D(Basis(Vector3(0, 0, 1), -PI / 2 + 0.04), Vector3(12, -1.2, 0.5))
		Render3D.mesh_node(Geo.cylinder(0.9, 1.0, 5.0, 6), blade, d).transform = Transform3D(Basis(Vector3(0, 0, 1), -PI / 2), Vector3(0.5, 0, 0))
	return root

## KEMİK: süzülen kurukafa, göz çukurlarında yeşil alev, altında omur zinciri
func _build_skull() -> Node3D:
	var root := Node3D.new()
	var bone := _pmat("#e8dcc0", "#3a5a2a", 0.2, 0.7, 0.0, Color(0.1, 0.08, 0.05))
	var fire := Shd.basic({"color": Color("#7dff8a"), "add": true, "zwrite": false})
	var dark := Shd.basic({"color": Color("#0a0a06")})
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	var sk := Render3D.mesh_node(Geo.sphere(6.5, 16, 12), bone, orb)
	sk.position = Vector3(0, 10, 0); sk.scale = Vector3(1, 0.95, 1.1)
	Render3D.mesh_node(Geo.box(8.0, 3.6, 7.0), bone, orb).position = Vector3(0, 4.6, 1.2)
	for sx in [-2.4, 2.4]:
		Render3D.mesh_node(Geo.sphere(1.7, 8, 6), dark, orb).position = Vector3(sx, 10.5, 5.6)
		Render3D.mesh_node(Geo.sphere(1.3, 8, 6), fire, orb).position = Vector3(sx, 10.5, 6.2)
	for i in 4:
		Render3D.mesh_node(Geo.cylinder(1.4 - i * 0.15, 1.6 - i * 0.15, 2.0, 7), bone, orb).position = Vector3(0, 1.0 - i * 3.0, -1.0)
	return root

## AYAZ: buz kristalinden taç halkası + ortada süzülen buz kalbi
func _build_ice_crown() -> Node3D:
	var root := Node3D.new()
	var ice := Shd.lit({"color": Color("#dff6ff"), "emissive": Color("#5ac8ff"), "emissive_k": 1.6, "roughness": 0.05, "metalness": 0.1, "rim": true})
	var heart := Shd.lit({"color": Color("#ffffff"), "emissive": Color("#8fe0ff"), "emissive_k": 3.0, "roughness": 0.0, "rim": false})
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	Render3D.mesh_node(Geo.torus(8.0, 0.8, 6, 30), ice, orb).position = Vector3(0, 6, 0)
	for i in 8:
		var an := i * TAU / 8.0
		var h := 7.0 if i % 2 == 0 else 4.5
		Render3D.mesh_node(Geo.cone(1.4, h, 5), ice, orb).position = Vector3(cos(an) * 8.0, 6.0 + h * 0.5, sin(an) * 8.0)
	var hc := Render3D.mesh_node(Geo.icosahedron(3.4), heart, orb)
	hc.position = Vector3(0, 10, 0); hc.scale = Vector3(0.8, 1.3, 0.8)
	return root

## TOTEM: küçük oyma totem direği (üç yüz katmanı + kanatlar), turkuaz gözler
func _build_mini_totem() -> Node3D:
	var root := Node3D.new()
	var wood := _pmat("#6a4a2a", "#1a2a24", 0.2, 0.85, 0.0, Color(0.08, 0.05, 0.02))
	var paint := _pmat("#2a8a7a", "#0a4a40", 0.6, 0.6, 0.0, Color(0.02, 0.06, 0.05), 1.0)
	var eye := Shd.basic({"color": Color("#4affd8"), "add": true, "zwrite": false})
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	for i in 3:
		Render3D.mesh_node(Geo.cylinder(3.6 - i * 0.3, 4.0 - i * 0.3, 6.0, 8), wood if i % 2 == 0 else paint, orb).position = Vector3(0, i * 6.2, 0)
		for sx in [-1.4, 1.4]:
			Render3D.mesh_node(Geo.sphere(0.8, 6, 5), eye, orb).position = Vector3(sx, i * 6.2 + 1.0, 3.6 - i * 0.3)
	var w := PackedVector2Array([Vector2(0, 0), Vector2(9, 3), Vector2(11, 7), Vector2(4, 4), Vector2(0, 3)])
	for sx in [-1.0, 1.0]:
		Render3D.mesh_node(Geo.extrude(w, 1.0), paint, orb).transform = Transform3D(Basis(Vector3(0, 1, 0), 0.0 if sx > 0 else PI), Vector3(sx * 3.0, 12.5, 0))
	Render3D.mesh_node(Geo.cone(2.6, 5.0, 6), paint, orb).position = Vector3(0, 19.5, 0)
	return root

## YILDIZ: altın gök küresi (armiller halkalar) ve ortasında beş köşeli parlayan yıldız
func _build_star_orb() -> Node3D:
	var root := Node3D.new()
	var gold := _pmat("#e8b84a", "#8a5a10", 0.8, 0.25, 0.85, Color(0.1, 0.06, 0.02), 1.0)
	var star := Shd.lit({"color": Color("#fff2b0"), "emissive": Color("#ffc83a"), "emissive_k": 3.2, "roughness": 0.1, "rim": false})
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	Render3D.mesh_node(Geo.torus(9.0, 0.6, 5, 32), gold, orb).transform = Transform3D(Basis(Vector3(1, 0, 0), 0.4), Vector3(0, 8, 0))
	Render3D.mesh_node(Geo.torus(9.0, 0.6, 5, 32), gold, orb).transform = Transform3D(Basis(Vector3(0, 0, 1), 1.1), Vector3(0, 8, 0))
	Render3D.mesh_node(Geo.torus(11.0, 0.35, 5, 32), gold, orb).position = Vector3(0, 8, 0)
	var sp := PackedVector2Array()
	for i in 10:
		var r := 6.0 if i % 2 == 0 else 2.6
		var a := -PI / 2 + i * PI / 5.0
		sp.append(Vector2(cos(a) * r, sin(a) * r))
	Render3D.mesh_node(Geo.extrude(sp, 2.2), star, root).position = Vector3(0, 8, 0)
	return root

## SİREN: sarmal deniz kabuğu (lathe) + inci, turkuaz parıltılı
func _build_conch() -> Node3D:
	var root := Node3D.new()
	var shell := _pmat("#ffe0d0", "#ff8ac0", 0.5, 0.35, 0.2, Color(0.12, 0.06, 0.06))
	var inner := Shd.lit({"color": Color("#ff9ad0"), "emissive": Color("#ff5aa0"), "emissive_k": 1.6, "roughness": 0.2, "rim": false})
	var pearl := Shd.lit({"color": Color("#ffffff"), "emissive": Color("#5affe0"), "emissive_k": 1.4, "roughness": 0.05, "metalness": 0.3, "rim": true})
	var orb := Node3D.new(); orb.name = "orbit"; root.add_child(orb)
	var prof := PackedVector2Array([Vector2(0, -8), Vector2(4.5, -6), Vector2(7.0, -1), Vector2(6.0, 4), Vector2(3.0, 8), Vector2(0.5, 12)])
	var c := Render3D.mesh_node(Geo.lathe(prof, 14), shell, orb)
	c.transform = Transform3D(Basis(Vector3(0, 0, 1), 0.9), Vector3(0, 8, 0))
	for i in 5:
		Render3D.mesh_node(Geo.cone(1.0, 3.0, 5), shell, orb).position = Vector3(cos(i * 1.3) * 5.0, 10.0 + i * 1.6, sin(i * 1.3) * 5.0)
	Render3D.mesh_node(Geo.sphere(3.4, 10, 8), inner, orb).position = Vector3(-4.0, 3.0, 0)
	Render3D.mesh_node(Geo.sphere(2.2, 12, 10), pearl, orb).position = Vector3(-5.5, 4.0, 2.0)
	return root

## silüet parçası: 2B profil → kalın parça; edge>0 ise biraz büyütülmüş ince bir kenar plakası (parlak
## çelik ağız) arkasına eklenir — çizgi roman konturuyla birlikte "dövme metal" okunur
func _plate(parent: Node3D, poly: PackedVector2Array, depth: float, mat: Material, xf: Transform3D, edge := 0.0, edge_mat: Material = null) -> void:
	Render3D.mesh_node(Geo.extrude(poly, depth), mat, parent).transform = xf
	if edge > 0.0 and edge_mat:
		var big := Geometry2D.offset_polygon(poly, edge)
		if big.size(): Render3D.mesh_node(Geo.extrude(big[0], depth * 0.45), edge_mat, parent).transform = xf

static func _arc_pts(c: Vector2, r: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out

## KUZEY BALTASI (Baltacı): sakallı çift ağızlı dövme demir baş (silüet), parlak bilenmiş ağız şeridi,
## perçinler, sargılı meşe sap, kurt kafası topuz — sap orijinde, +X; baş düzlemi yatay (üstten okunur)
func _build_axe() -> Node3D:
	var root := Node3D.new()
	var wood := _pmat("#6a4428", "#000000", 0.0, 0.8, 0.0, Color(0.12, 0.07, 0.04))
	var iron := _pmat("#8e98a6", "#1a2030", 0.35, 0.35, 0.8, Color(0.07, 0.08, 0.1))
	var edge := _pmat("#eef3fa", "#5a6a80", 0.6, 0.12, 0.95, Color(0.1, 0.11, 0.14), 1.0)
	var leather := _pmat("#3a2418", "#000000", 0.0, 0.9, 0.0, Color(0.08, 0.05, 0.03), 1.0)
	var brass := _pmat("#c9963a", "#3a2408", 0.4, 0.3, 0.8, Color(0.16, 0.09, 0.03), 1.0)
	var rx := Basis(Vector3(0, 0, 1), -PI / 2)
	var flat := Basis(Vector3(1, 0, 0), -PI / 2)      # XY silüet → XZ (yatay)
	Render3D.mesh_node(Geo.cylinder(2.0, 2.5, 76.0, 10), wood, root).transform = Transform3D(rx, Vector3(38, 0, 0))
	for i in 4:
		Render3D.mesh_node(Geo.cylinder(2.8, 2.8, 2.6, 10), leather, root).transform = Transform3D(rx, Vector3(5 + i * 5.0, 0, 0))
	Render3D.mesh_node(Geo.lathe(PackedVector2Array([Vector2(0, -5), Vector2(2.6, -4), Vector2(3.6, -1.5), Vector2(2.4, 1.5), Vector2(0, 2.5)]), 10), brass, root).transform = Transform3D(rx, Vector3(-2.0, 0, 0))
	# büyük ağız (sakallı, +Y) ve küçük karşı ağız (−Y)
	var big := PackedVector2Array([Vector2(56, 3), Vector2(53, 9), Vector2(47, 17), Vector2(44, 26), Vector2(49, 31), Vector2(58, 33),
		Vector2(68, 33), Vector2(77, 30), Vector2(80, 24), Vector2(77, 15), Vector2(72, 8), Vector2(70, 3)])
	var small := PackedVector2Array([Vector2(57, -3), Vector2(54, -9), Vector2(52, -16), Vector2(58, -19), Vector2(66, -19), Vector2(73, -16), Vector2(71, -9), Vector2(69, -3)])
	var sock := PackedVector2Array([Vector2(55, -4.5), Vector2(71, -4.5), Vector2(71, 4.5), Vector2(55, 4.5)])
	for poly in [big, small]:
		_plate(root, poly, 4.2, iron, Transform3D(flat, Vector3.ZERO), 1.6, edge)
	_plate(root, sock, 8.0, iron, Transform3D(flat, Vector3.ZERO))
	for pz in [Vector2(60, 0), Vector2(66, 0), Vector2(62, 20), Vector2(70, 22)]:
		Render3D.mesh_node(Geo.sphere(1.3, 8, 6), brass, root).position = Vector3(pz.x, 2.6, -pz.y)
	Render3D.mesh_node(Geo.cone(2.2, 8.0, 8), iron, root).transform = Transform3D(rx, Vector3(78.0, 0, 0))
	# oyunda fazla iri duruyordu: %20 küçük (bladeLen 72 → 58 ile iz/alev de eşleşir)
	var outer := Node3D.new()
	root.scale = Vector3.ONE * 0.8
	outer.add_child(root)
	return outer

## SINIR MIZRAĞI (Mızrakçı): sargılı ahşap sap, pirinç bilezikler, turkuaz kurdeleler, yaprak biçimli
## bronz uç (kabartma orta sırt + parlak kenar) — sap orijinde, +X; uç düzlemi yatay
func _build_spear() -> Node3D:
	var root := Node3D.new()
	var wood := _pmat("#6a4428", "#000000", 0.0, 0.8, 0.0, Color(0.12, 0.07, 0.04))
	var bronze := _pmat("#c88a3a", "#5a2a08", 0.45, 0.3, 0.85, Color(0.16, 0.08, 0.02))
	var edge := _pmat("#fff0c8", "#2fb8a8", 0.9, 0.12, 0.9, Color(0.1, 0.08, 0.04), 1.0)
	var teal := _pmat("#2fb8a8", "#0a4a44", 0.6, 0.6, 0.0, Color(0.03, 0.12, 0.11), 1.0)
	var leather := _pmat("#3a2418", "#000000", 0.0, 0.9, 0.0, Color(0.08, 0.05, 0.03), 1.0)
	var rx := Basis(Vector3(0, 0, 1), -PI / 2)
	var flat := Basis(Vector3(1, 0, 0), -PI / 2)
	Render3D.mesh_node(Geo.cylinder(1.5, 1.8, 74.0, 10), wood, root).transform = Transform3D(rx, Vector3(31, 0, 0))
	Render3D.mesh_node(Geo.cone(2.0, 5.0, 8), bronze, root).transform = Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(-7.5, 0, 0))
	for i in 5:
		Render3D.mesh_node(Geo.cylinder(2.1, 2.1, 1.8, 10), leather, root).transform = Transform3D(rx, Vector3(10 + i * 3.2, 0, 0))
	for xx in [62.0, 66.0]:
		Render3D.mesh_node(Geo.torus(2.0, 0.6, 5, 12), bronze, root).transform = Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(xx, 0, 0))
	# kurdeleler: uca yakın bağlanır, geriye ve aşağı dalgalanır
	for sd in [-1.0, 1.0]:
		var rb := PackedVector2Array()
		var rb2 := PackedVector2Array()
		for k in 9:
			var t := float(k) / 8.0
			var x := 64.0 - t * 22.0
			var y: float = sd * (2.0 + t * 7.0 + sin(t * 5.0) * 2.0)
			rb.append(Vector2(x, y + 1.3)); rb2.append(Vector2(x, y - 1.3))
		rb2.reverse(); rb.append_array(rb2)
		_plate(root, rb, 0.5, teal, Transform3D(flat, Vector3(0, -1.5 - absf(sd), 0)))
	# yaprak uç: geniş omuz → ince sivri
	var blade := PackedVector2Array([Vector2(68, 0), Vector2(71, 4.2), Vector2(78, 6.0), Vector2(86, 4.6), Vector2(94, 2.0), Vector2(100, 0),
		Vector2(94, -2.0), Vector2(86, -4.6), Vector2(78, -6.0), Vector2(71, -4.2)])
	_plate(root, blade, 2.0, bronze, Transform3D(flat, Vector3.ZERO), 1.2, edge)
	Render3D.mesh_node(Geo.cylinder(0.5, 1.1, 28.0, 6), edge, root).transform = Transform3D(rx, Vector3(84, 1.2, 0))
	# kanatçıklar (uç dibinde iki küçük çıkıntı)
	for sd in [-1.0, 1.0]:
		_plate(root, PackedVector2Array([Vector2(66, 0), Vector2(68, sd * 7.0), Vector2(70, sd * 6.0), Vector2(69, 0)]), 1.4, bronze, Transform3D(flat, Vector3.ZERO))
	return root

## RUH TIRPANI (Tırpancı): kemik bilezikli kara sap, geriye kıvrılan dev kara bıçak, akkor yeşil ruh
## kenarı ve kafatası bağlantı — sap orijinde, +X; bıçak düzlemi yatay
func _build_scythe() -> Node3D:
	var root := Node3D.new()
	var shaft := _pmat("#2a2226", "#000000", 0.0, 0.7, 0.2, Color(0.05, 0.04, 0.05))
	var bone := _pmat("#e6dcc4", "#2a2418", 0.2, 0.6, 0.0, Color(0.12, 0.1, 0.07), 1.0)
	var blade := _pmat("#2a3230", "#0a5a2a", 0.5, 0.25, 0.8, Color(0.03, 0.06, 0.04))
	var soul := Shd.lit({"color": Color("#c8ffd8"), "emissive": Color("#2aff7a"), "emissive_k": 2.6, "roughness": 0.2, "rim": true})
	var eyes := Shd.lit({"color": Color("#7aff9a"), "emissive": Color("#2aff7a"), "emissive_k": 3.0, "roughness": 0.3, "rim": false})
	var rx := Basis(Vector3(0, 0, 1), -PI / 2)
	var flat := Basis(Vector3(1, 0, 0), -PI / 2)
	# hafif kıvrık sap: üç parça
	for sg in [_seg(Vector3(-6, 0, 0), Vector3(22, 0, 1.5), 1.6, 1.7, 8), _seg(Vector3(22, 0, 1.5), Vector3(46, 0, 0.5), 1.7, 1.6, 8), _seg(Vector3(46, 0, 0.5), Vector3(66, 0, -1.0), 1.6, 1.5, 8)]:
		Render3D.mesh_node(sg[0], shaft, root).transform = sg[1]
	for xx in [8.0, 24.0, 40.0]:
		Render3D.mesh_node(Geo.torus(2.0, 0.7, 5, 12), bone, root).transform = Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(xx, 0, 0.6))
	# kafatası bağlantı
	Render3D.mesh_node(Geo.sphere(4.2, 12, 9), bone, root).position = Vector3(66, 0.5, -1.0)
	for sd in [-1.0, 1.0]:
		Render3D.mesh_node(Geo.sphere(1.0, 8, 6), eyes, root).position = Vector3(68.5, 2.4, -1.0 + sd * 1.6)
	# bıçak: sapın ucundan yana açılıp geriye kıvrılan hilal (dış kenar parlak ruh ateşi)
	var outer := PackedVector2Array(); var inner := PackedVector2Array()
	for k in 15:
		var t := float(k) / 14.0
		var an := lerpf(-0.15, 2.35, t)
		var r := 38.0 - t * 4.0
		outer.append(Vector2(44.0 + cos(an) * r * 0.62 + 18.0 * (1.0 - t), sin(an) * r))
		var w := 9.0 * (1.0 - pow(t, 1.4)) + 0.6
		inner.append(Vector2(44.0 + cos(an) * (r - w) * 0.62 + 18.0 * (1.0 - t), sin(an) * (r - w)))
	inner.reverse()
	var bl := outer.duplicate()
	bl.append_array(inner)
	_plate(root, bl, 1.6, blade, Transform3D(flat, Vector3(0, 0, -1.0)), 1.4, soul)
	return root

## ÇÖL BUMERANGI (Bumerangçı): kalın V gövde, pirinç kakmalı dirsek, akkor turuncu rün noktaları
## — süzülür ve kendi çevresinde döner
func _build_boomerang() -> Node3D:
	var root := Node3D.new()
	var wood := _pmat("#c88a4a", "#3a1a04", 0.25, 0.6, 0.0, Color(0.16, 0.08, 0.02))
	var brass := _pmat("#e8b85a", "#5a3008", 0.5, 0.25, 0.85, Color(0.18, 0.09, 0.02), 1.0)
	var rune := Shd.lit({"color": Color("#ffd08a"), "emissive": Color("#ff7a1a"), "emissive_k": 2.6, "roughness": 0.3, "rim": false})
	var flat := Basis(Vector3(1, 0, 0), -PI / 2)
	var bm := PackedVector2Array([Vector2(-22, -9), Vector2(-17.5, -14), Vector2(0, -4.0), Vector2(17.5, -14), Vector2(22, -9),
		Vector2(20.5, -4.5), Vector2(4.5, 8.5), Vector2(0, 10.0), Vector2(-4.5, 8.5), Vector2(-20.5, -4.5)])
	_plate(root, bm, 3.2, wood, Transform3D(flat, Vector3.ZERO))
	_plate(root, PackedVector2Array([Vector2(-4, 1), Vector2(0, -2.5), Vector2(4, 1), Vector2(0, 6.5)]), 3.8, brass, Transform3D(flat, Vector3.ZERO))
	for sd in [-1.0, 1.0]:
		for k in 3:
			var t := 0.3 + k * 0.22
			Render3D.mesh_node(Geo.sphere(1.1, 8, 6), rune, root).position = Vector3(sd * lerpf(3.0, 19.0, t), 1.8, -lerpf(4.0, -9.0, t))
	root.scale = Vector3.ONE * 0.8
	var outer := Node3D.new()
	outer.add_child(root)
	return outer

## KAN GÜLÜ (Gül Cadısı): katmanlı kızıl taç yapraklar, ortada akkor tomurcuk, dikenli sap ve iki yaprak
func _build_rose() -> Node3D:
	var root := Node3D.new()
	var petal := _pmat("#c8102e", "#6a0414", 0.8, 0.45, 0.0, Color(0.16, 0.02, 0.05), 1.1)
	var petal2 := _pmat("#ff3a5a", "#a00a2a", 1.2, 0.4, 0.0, Color(0.2, 0.03, 0.06), 1.0)
	var core := Shd.lit({"color": Color("#ffc0cc"), "emissive": Color("#ff2a5a"), "emissive_k": 2.8, "roughness": 0.2, "rim": true})
	var stem := _pmat("#2a5a2a", "#000000", 0.0, 0.7, 0.0, Color(0.03, 0.08, 0.03), 1.0)
	var thornm := _pmat("#4a1a10", "#000000", 0.0, 0.5, 0.0, Color(0.06, 0.02, 0.01), 0.8)
	var head := Node3D.new()
	head.name = "orbit"
	root.add_child(head)
	head.position = Vector3(0, 8, 0)
	# taç yaprakları: iki halka, açılı kıvrık levhalar
	var pet := PackedVector2Array([Vector2(0, 0), Vector2(3.5, 2.5), Vector2(5.0, 7.0), Vector2(3.4, 11.0), Vector2(0, 12.5), Vector2(-3.4, 11.0), Vector2(-5.0, 7.0), Vector2(-3.5, 2.5)])
	for ring in 2:
		var n := 6 if ring == 0 else 5
		for i in n:
			var an := i * TAU / n + ring * 0.5
			var tilt := 0.9 if ring == 0 else 0.45
			var b := Basis(Vector3(0, 1, 0), an) * Basis(Vector3(1, 0, 0), -tilt)
			var m := Render3D.mesh_node(Geo.extrude(pet, 1.0), petal if ring == 0 else petal2, head)
			m.transform = Transform3D(b, Vector3(0, ring * 1.5, 0)).scaled_local(Vector3.ONE * (1.0 - ring * 0.25))
	Render3D.mesh_node(Geo.sphere(3.2, 12, 9), core, head).position = Vector3(0, 4.0, 0)
	# sap ve dikenler
	var sg := _seg(Vector3(0, 7, 0), Vector3(1.5, -22, 0), 0.9, 1.1, 6)
	Render3D.mesh_node(sg[0], stem, root).transform = sg[1]
	for k in 4:
		var y := 2.0 - k * 6.0
		var sd := 1.0 if k % 2 else -1.0
		Render3D.mesh_node(Geo.cone(0.7, 2.6, 5), thornm, root).transform = Transform3D(Basis(Vector3(0, 0, 1), -sd * 1.2), Vector3(sd * 1.0, y, 0))
	var leaf := PackedVector2Array([Vector2(0, 0), Vector2(3, 2), Vector2(8, 2.2), Vector2(12, 0), Vector2(8, -2.2), Vector2(3, -2)])
	for sd in [-1.0, 1.0]:
		Render3D.mesh_node(Geo.extrude(leaf, 0.7), stem, root).transform = Transform3D(Basis(Vector3(0, 1, 0), (0.0 if sd > 0 else PI)) * Basis(Vector3(0, 0, 1), 0.5), Vector3(sd * 1.0, -8.0 - sd * 4.0, 0))
	return root

## KUZGUN TOTEMİ (Kuzgun Lordu): mor akkor kristal küre, altında gagalı kuzgun kafatası, yörüngede
## üç kara tüy ve gümüş halka — süzülür, tüyler döner
func _build_raven_idol() -> Node3D:
	var root := Node3D.new()
	var crystal := Shd.lit({"color": Color("#d8b8ff"), "emissive": Color("#8a3aff"), "emissive_k": 2.8, "roughness": 0.08, "metalness": 0.3, "rim": true})
	var bone := _pmat("#ded4c4", "#1a1424", 0.2, 0.6, 0.0, Color(0.1, 0.08, 0.12), 1.0)
	var feather := _pmat("#1a1424", "#4a1a8a", 0.6, 0.5, 0.2, Color(0.02, 0.01, 0.04), 1.0)
	var silver := _pmat("#c8c8d8", "#2a2a40", 0.3, 0.2, 0.9, Color(0.08, 0.08, 0.12), 1.0)
	var eye := Shd.lit({"color": Color("#e0a8ff"), "emissive": Color("#b46cff"), "emissive_k": 3.2, "roughness": 0.3, "rim": false})
	Render3D.mesh_node(Geo.icosahedron(6.5), crystal, root).position = Vector3(0, 10, 0)
	Render3D.mesh_node(Geo.torus(9.5, 0.7, 5, 24), silver, root).transform = Transform3D(Basis(Vector3(1, 0, 0), 0.35), Vector3(0, 10, 0))
	# kuzgun kafatası: yuvarlak kafa + uzun eğik gaga (ileri +Z)
	Render3D.mesh_node(Geo.sphere(4.0, 12, 9), bone, root).position = Vector3(0, -1.5, 0)
	var bk := Render3D.mesh_node(Geo.cone(1.9, 10.0, 6), bone, root)
	bk.transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2 + 0.35), Vector3(0, -3.0, 6.0))
	for sd in [-1.0, 1.0]:
		Render3D.mesh_node(Geo.sphere(1.1, 8, 6), eye, root).position = Vector3(sd * 2.0, -0.6, 3.0)
	var orbit := Node3D.new()
	orbit.name = "orbit"
	root.add_child(orbit)
	orbit.position = Vector3(0, 10, 0)
	var fp := PackedVector2Array([Vector2(0, -7), Vector2(1.6, -3), Vector2(2.0, 3), Vector2(1.0, 7), Vector2(0, 8), Vector2(-1.2, 5), Vector2(-1.6, -2)])
	for i in 3:
		var an := i * TAU / 3.0
		var m := Render3D.mesh_node(Geo.extrude(fp, 0.6), feather, orbit)
		m.transform = Transform3D(Basis(Vector3(0, 1, 0), an) * Basis(Vector3(0, 0, 1), 0.3), Vector3(cos(an) * 14.0, 0, sin(an) * 14.0))
	return root

## ele özel eşyalar (süzülen sürümleri elde orantısız duruyordu): orijin = avuç, +Y yukarı, +Z kahramanın önü
const HAND_ITEMS := ["tuzak_el", "tarot_el", "zincir_el", "bumerang_el", "kamci_el"]
func _build_hand_item(mid: String) -> Node3D:
	match mid:
		"tuzak_el": return _build_trap_hand()
		"tarot_el": return _build_tarot_hand()
		"zincir_el": return _build_chain_hand()
		"bumerang_el": return _build_boomerang_hand()
		"kamci_el": return _build_whip_hand()
		"kazan": return _build_staff()
		"prizma": return _build_prism()
	return _build_proc(mid) if PROC_WEAPONS.has(mid) else _wscene(mid)

## ELDE TAROT (Falcı): parmak uçlarında yelpaze açılmış üç kart — mor sırt, altın çerçeve, ortada
## parlayan göz/ay/yıldız simgesi; kartlar avuçtaki ortak köşeden açılır, yüzleri öne bakar
func _build_tarot_hand() -> Node3D:
	var root := Node3D.new()
	var face := _pmat("#2a1240", "#6a2aa0", 0.6, 0.55, 0.1, Color(0.06, 0.02, 0.09), 1.0)
	var gold := _pmat("#f0c860", "#8a5a10", 0.9, 0.28, 0.85, Color(0.12, 0.07, 0.02), 0.9)
	var cols := ["#7fd8ff", "#ffd86a", "#ff7ab8"]
	for i in 3:
		var card := Node3D.new()
		root.add_child(card)
		card.transform = Transform3D(Basis(Vector3(0, 0, 1), (1 - i) * 0.38), Vector3((i - 1) * 0.5, 0.0, i * 0.35))
		var body := Node3D.new(); card.add_child(body); body.position = Vector3(0, 4.6, 0)
		Render3D.mesh_node(Geo.box(5.4, 8.6, 0.35), gold, body)
		Render3D.mesh_node(Geo.box(4.6, 7.8, 0.45), face, body)
		var sym := Shd.lit({"color": Color(cols[i]), "emissive": Color(cols[i]), "emissive_k": 2.6, "roughness": 0.2, "rim": false})
		Render3D.mesh_node(Geo.torus(1.3, 0.28, 5, 14), gold, body).transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3(0, 0.4, 0.3))
		Render3D.mesh_node(Geo.icosahedron(0.85), sym, body).position = Vector3(0, 0.4, 0.45)
		for sd in [-1.0, 1.0]:
			Render3D.mesh_node(Geo.icosahedron(0.38), sym, body).position = Vector3(0, sd * 2.9, 0.4)
	return root

## ELDE ZİNCİR KANCASI (Zincirci): avuçtaki sargılı kabzadan sarkan dövme zincir ve ucunda ağır kanca —
## kanca kahramanın önüne kıvrılır (XY düzlemi değil YZ: bacağa ince profil)
func _build_chain_hand() -> Node3D:
	var root := Node3D.new()
	var iron := _pmat("#7a746e", "#2a1a10", 0.3, 0.34, 0.85, Color(0.05, 0.04, 0.03))
	var dark := _pmat("#3e3a38", "#0a0806", 0.1, 0.5, 0.7, Color(0.03, 0.03, 0.03), 1.0)
	var rust := _pmat("#8a5a3a", "#3a1a08", 0.4, 0.6, 0.5, Color(0.08, 0.04, 0.02), 1.0)
	var glow := Shd.lit({"color": Color("#ffb070"), "emissive": Color("#ff5a1a"), "emissive_k": 2.2, "roughness": 0.3, "rim": false})
	var side := Basis(Vector3(0, 0, 1), PI / 2)
	Render3D.mesh_node(Geo.cylinder(0.95, 0.95, 5.0, 8), rust, root).transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3.ZERO)
	for k in 6:
		var lk := Render3D.mesh_node(Geo.torus(1.25, 0.42, 5, 10), dark, root)
		lk.transform = Transform3D(Basis(Vector3(0, 1, 0), PI / 2 if k % 2 else 0.0) * side, Vector3(0, -2.0 - k * 2.05, 0))
	var c := Vector3(0, -14.5, 0)
	Render3D.mesh_node(Geo.torus(1.6, 0.6, 6, 12), iron, root).transform = Transform3D(side, c)
	Render3D.mesh_node(Geo.cylinder(1.1, 1.3, 7.0, 8), iron, root).position = c + Vector3(0, -4.6, 0)
	# kıvrık uç: alt uçtan öne ve yukarı dönen yay + sivri uç (YZ düzleminde)
	Render3D.mesh_node(Geo.torus(3.4, 1.1, 7, 16, PI * 1.1), iron, root).transform = Transform3D(Basis(Vector3(0, 1, 0), -PI / 2) * Basis(Vector3(1, 0, 0), PI / 2) * Basis(Vector3(0, 0, 1), PI), c + Vector3(0, -8.0, 3.4))
	Render3D.mesh_node(Geo.cone(1.15, 3.8, 6), iron, root).transform = Transform3D(Basis(Vector3(1, 0, 0), -0.35), c + Vector3(0, -5.4, 6.9))
	Render3D.mesh_node(Geo.sphere(0.8, 8, 6), glow, root).position = c + Vector3(0.9, -4.6, 0)
	return root

## ELDE KAMÇI (Kamçı Ustası): avuçta örgülü deri sap; kamçı elden sarkan üç gevşek halka
## (yan düzlemde, kameraya dönük) ve altında dikenli uç + gül — bacağa değil yana sarkar
func _build_whip_hand() -> Node3D:
	var root := Node3D.new()
	var leather := _pmat("#4a0a14", "#ff1a3a", 0.5, 0.6, 0.1, Color(0.08, 0.01, 0.02))
	var grip := _pmat("#2a1410", "#3a0a08", 0.2, 0.55, 0.2, Color(0.05, 0.02, 0.02), 1.0)
	var gold := _pmat("#c89a4a", "#5a3008", 0.4, 0.3, 0.85, Color(0.12, 0.07, 0.02), 1.0)
	var thorn := _pmat("#2a3a1a", "#5aff4a", 0.2, 0.5, 0.1, Color(0.03, 0.05, 0.02), 1.0)
	var rose := Shd.lit({"color": Color("#ff3a5a"), "emissive": Color("#ff0a2a"), "emissive_k": 1.8, "roughness": 0.4, "rim": true})
	# sap: avuçtan yukarı kısa, altında pirinç bilezik ve topuz
	Render3D.mesh_node(Geo.cylinder(0.85, 1.0, 6.0, 8), grip, root).position = Vector3(0, 1.0, 0)
	Render3D.mesh_node(Geo.sphere(1.3, 8, 6), gold, root).position = Vector3(0, 4.3, 0)
	Render3D.mesh_node(Geo.torus(1.05, 0.35, 5, 10), gold, root).position = Vector3(0, -2.0, 0)
	# halkalar: ekseni yanal (X) — halka düzlemi dikey ve ileri-geri; kamera tepeden elips görür
	var side := Basis(Vector3(0, 0, 1), PI / 2)
	for i in 3:
		var r := 4.6 - i * 0.5
		Render3D.mesh_node(Geo.torus(r, 0.55, 6, 22), leather, root).transform = Transform3D(Basis(Vector3(0, 1, 0), 0.22 * (i - 1)) * side, Vector3(0.5 * (i - 1), -2.4 - r, 0.4 * (i - 1)))
	# serbest uç: halkanın altından sarkan ince deri, dikenler ve gül
	Render3D.mesh_node(Geo.cylinder(0.45, 0.3, 7.0, 6), leather, root).transform = Transform3D(Basis(Vector3(1, 0, 0), 0.25), Vector3(0, -13.8, 0.9))
	for k in 4:
		var y := -11.5 - k * 1.6
		Render3D.mesh_node(Geo.cone(0.35, 1.3, 4), thorn, root).transform = Transform3D(Basis(Vector3(0, 1, 0), k * 1.7) * Basis(Vector3(0, 0, 1), -PI / 2), Vector3(0.4, y, 0.6 + (y + 11.5) * -0.25))
	Render3D.mesh_node(Geo.icosahedron(1.5), rose, root).position = Vector3(0, -17.6, 1.8)
	return root

## ELDE BUMERANG: bir ucundan tutulan, dik duran (kahramanın yanında aşağı sarkan) bumerang
func _build_boomerang_hand() -> Node3D:
	var b := _build_boomerang()
	var inner: Node3D = b.get_child(0)
	# yatay (XZ) duran bumerang avuçta yatık tutulur: arka kanat ucu avuçta, gövde öne uzanır, burnu hafif
	# kalkık → yukarıdan bakışta net "V" okunur, aşağı sarkıp üçüncü bacak gibi görünmez
	inner.transform = Transform3D(Basis(Vector3(1, 0, 0), -0.22) * Basis(Vector3.UP, -PI / 2).scaled(Vector3.ONE * 0.8), Vector3.ZERO)
	var tip := inner.transform * Vector3(-20.0, 0.0, 8.0)
	inner.position -= tip
	return b

## ELDE AYI KAPANI (Tuzakçı): avuçtaki kulp halkasından sarkan kısa zincir ve altında kapalı,
## kenarı kahramana dönük dişli kapan (YZ düzleminde; bacağa ince profil verir). Orijin = avuç.
func _build_trap_hand() -> Node3D:
	var root := Node3D.new()
	var iron := _pmat("#7a7a84", "#1a1a20", 0.25, 0.32, 0.85, Color(0.05, 0.05, 0.07))
	var dark := _pmat("#3a3a42", "#0a0a0e", 0.1, 0.5, 0.7, Color(0.03, 0.03, 0.04), 1.0)
	var rust := _pmat("#8a4a2a", "#2a0a04", 0.3, 0.6, 0.4, Color(0.1, 0.04, 0.02), 1.0)
	var glow := Shd.lit({"color": Color("#ffd08a"), "emissive": Color("#ff7a1a"), "emissive_k": 2.4, "roughness": 0.3, "rim": false})
	var side := Basis(Vector3(0, 0, 1), PI / 2)   # halka düzlemi YZ
	# kulp: avuç içinde yatay deri sargılı çubuk
	Render3D.mesh_node(Geo.cylinder(0.9, 0.9, 5.0, 8), rust, root).transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3.ZERO)
	# zincir: birbirine dik dönen halkalar
	for k in 3:
		var lk := Render3D.mesh_node(Geo.torus(1.3, 0.4, 5, 10), dark, root)
		lk.transform = Transform3D(Basis(Vector3(0, 1, 0), PI / 2 if k % 2 else 0.0) * side, Vector3(0, -2.2 - k * 2.2, 0))
	# kapan gövdesi
	var c := Vector3(0, -15.0, 0)
	Render3D.mesh_node(Geo.torus(7.5, 1.0, 6, 26), iron, root).transform = Transform3D(side, c)
	Render3D.mesh_node(Geo.box(1.6, 1.4, 15.6), iron, root).position = c
	for sd in [-1.0, 1.0]:
		# kapalı çene: yarım çember kenar + karşılıklı geçmeli dişler
		Render3D.mesh_node(Geo.torus(6.0, 0.7, 5, 14, PI), iron, root).transform = Transform3D(Basis(Vector3(1, 0, 0), 0.0 if sd > 0 else PI) * side, c)
		for i in 6:
			var z := -5.0 + i * 2.0 + (0.0 if sd > 0 else 1.0)
			Render3D.mesh_node(Geo.cone(0.75, 2.6, 4), iron, root).transform = Transform3D(Basis(Vector3(1, 0, 0), PI if sd > 0 else 0.0), c + Vector3(0, sd * 1.9, z))
	# yay kolları + perçinler
	for sd in [-1.0, 1.0]:
		Render3D.mesh_node(Geo.cylinder(0.6, 0.6, 7.0, 6), dark, root).transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2), c + Vector3(0, -8.2, sd * 3.5))
		Render3D.mesh_node(Geo.sphere(0.9, 8, 6), glow, root).position = c + Vector3(0.9, 0, sd * 7.5)
	Render3D.mesh_node(Geo.sphere(1.2, 8, 6), glow, root).position = c + Vector3(0, -7.6, 0)
	return root

## AYI KAPANI (Tuzakçı): yarı açık dişli demir çeneler, yaylı menteşe, zincir ve kazık; yanında
## asılı dikenli mayın — süzülür, hedefe döner
func _build_trap() -> Node3D:
	var root := Node3D.new()
	var iron := _pmat("#6a6a74", "#1a1a20", 0.3, 0.35, 0.8, Color(0.06, 0.06, 0.08))
	var rust := _pmat("#8a4a2a", "#2a0a04", 0.3, 0.6, 0.4, Color(0.1, 0.04, 0.02), 1.0)
	var glow := Shd.lit({"color": Color("#ffd08a"), "emissive": Color("#ff7a1a"), "emissive_k": 2.6, "roughness": 0.3, "rim": false})
	var flat := Basis(Vector3(1, 0, 0), -PI / 2)
	# taban halka + iki çene (yarım daire, dişli üst kenar)
	Render3D.mesh_node(Geo.torus(11.0, 1.2, 6, 28), iron, root)
	for sd in [-1.0, 1.0]:
		var jaw := PackedVector2Array()
		for k in 13:
			var an := PI * float(k) / 12.0
			var r := 11.0 + (2.6 if k % 2 == 1 else 0.0)
			jaw.append(Vector2(cos(an) * r, sin(an) * r))
		for k in range(12, -1, -1):
			var an := PI * float(k) / 12.0
			jaw.append(Vector2(cos(an) * 9.2, sin(an) * 9.2))
		var m := Render3D.mesh_node(Geo.extrude(jaw, 1.4), iron, root)
		m.transform = Transform3D(Basis(Vector3(0, 1, 0), (0.0 if sd > 0 else PI)) * Basis(Vector3(1, 0, 0), -0.55), Vector3.ZERO)
	Render3D.mesh_node(Geo.cylinder(1.6, 1.6, 6.0, 8), rust, root).transform = Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(0, 0, 0))
	# zincir halkaları + kazık
	for k in 4:
		var lk := Render3D.mesh_node(Geo.torus(1.6, 0.45, 5, 10), iron, root)
		lk.transform = Transform3D(Basis(Vector3(0, 0, 1), (PI / 2 if k % 2 else 0.0)), Vector3(0, -3.0 - k * 2.6, -9.0 - k * 1.2))
	Render3D.mesh_node(Geo.cone(1.2, 7.0, 6), rust, root).transform = Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(0, -15.0, -13.5))
	# altında asılı küçük mayın + akkor göz
	var mine := Node3D.new()
	mine.name = "orbit"
	root.add_child(mine)
	mine.position = Vector3(8, -8, 4)
	Render3D.mesh_node(Geo.cylinder(3.4, 4.0, 2.6, 10), iron, mine)
	for i in 6:
		var an := i * TAU / 6.0
		Render3D.mesh_node(Geo.cone(0.8, 2.8, 5), iron, mine).transform = Transform3D(Basis(Vector3(0, 1, 0), -an) * Basis(Vector3(0, 0, 1), -PI / 2), Vector3(cos(an) * 3.8, 0, sin(an) * 3.8))
	Render3D.mesh_node(Geo.sphere(1.1, 8, 6), glow, mine).position = Vector3(0, 1.8, 0)
	return root

## GENİŞ AĞIZLI TÜFEK (Barutçu): borazan gibi açılan pirinç namlu, ceviz kundak, çakmaklı horoz,
## demir bilezikler — süzülür, hedefe nişan alır (+Z)
func _build_blunderbuss() -> Node3D:
	var root := Node3D.new()
	var brass := _pmat("#d8a24a", "#5a3008", 0.45, 0.25, 0.9, Color(0.18, 0.09, 0.02))
	var wood := _pmat("#6a3a1e", "#000000", 0.0, 0.7, 0.0, Color(0.1, 0.05, 0.02))
	var iron := _pmat("#4a4a52", "#101014", 0.2, 0.35, 0.85, Color(0.05, 0.05, 0.06), 1.0)
	var ember := Shd.lit({"color": Color("#ffd08a"), "emissive": Color("#ff6a1a"), "emissive_k": 2.4, "roughness": 0.3, "rim": false})
	var rz := Basis(Vector3(1, 0, 0), PI / 2)
	# namlu: tornalanmış, ağızda geniş çan
	var prof := PackedVector2Array([Vector2(0, -2), Vector2(2.2, -2), Vector2(2.4, 6), Vector2(2.6, 18), Vector2(3.4, 24), Vector2(5.2, 28), Vector2(6.4, 30), Vector2(5.6, 30.6), Vector2(4.2, 28.6), Vector2(0, 28.6)])
	Render3D.mesh_node(Geo.lathe(prof, 14), brass, root).transform = Transform3D(rz, Vector3(0, 2.0, 0))
	for z in [4.0, 12.0, 20.0]:
		Render3D.mesh_node(Geo.torus(2.6, 0.5, 5, 14), iron, root).transform = Transform3D(rz, Vector3(0, 2.0, z))
	# kundak (yan silüet, YZ düzleminde)
	var side := Basis(Vector3(0, 1, 0), PI / 2)
	var stock := PackedVector2Array([Vector2(-2, 1), Vector2(10, 0), Vector2(12, -2), Vector2(4, -3.5), Vector2(-14, -9), Vector2(-17, -6), Vector2(-15, -1)])
	var sm := Render3D.mesh_node(Geo.extrude(stock, 3.0), wood, root)
	sm.transform = Transform3D(side, Vector3(0, 1.0, 0))
	# horoz + ateş taşı + kor
	Render3D.mesh_node(Geo.box(1.0, 3.6, 1.6), iron, root).transform = Transform3D(Basis(Vector3(1, 0, 0), -0.5), Vector3(1.6, 4.6, 1.0))
	Render3D.mesh_node(Geo.sphere(0.9, 8, 6), ember, root).position = Vector3(1.6, 6.4, 0.2)
	root.scale = Vector3.ONE * 1.35
	var outer := Node3D.new()
	outer.add_child(root)
	return outer

## MAKARA HAÇI (Kukla Ustası): çapraz ahşap kontrol çubuğu, altın uçlar, parlayan ipler ve altında
## asılı küçük ürkütücü kukla — kukla ve ipler sallanır
func _build_marionette() -> Node3D:
	var root := Node3D.new()
	var wood := _pmat("#5a3a2a", "#000000", 0.0, 0.6, 0.0, Color(0.08, 0.05, 0.03))
	var gold := _pmat("#e2b04a", "#5a3008", 0.5, 0.25, 0.85, Color(0.18, 0.09, 0.02), 1.0)
	var porcelain := _pmat("#efe6ea", "#3a1a2a", 0.15, 0.4, 0.0, Color(0.12, 0.08, 0.1), 1.0)
	var dress := _pmat("#5a1a4a", "#2a0420", 0.4, 0.6, 0.0, Color(0.08, 0.02, 0.06), 1.0)
	var thread := Shd.lit({"color": Color("#ffc0f0"), "emissive": Color("#ff5ad0"), "emissive_k": 2.6, "roughness": 0.3, "rim": false})
	var rx := Basis(Vector3(0, 0, 1), PI / 2)
	Render3D.mesh_node(Geo.cylinder(1.0, 1.0, 26.0, 6), wood, root).transform = Transform3D(rx, Vector3(0, 14, 0))
	Render3D.mesh_node(Geo.cylinder(1.0, 1.0, 20.0, 6), wood, root).transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3(0, 14, 0))
	for e in [Vector3(13, 14, 0), Vector3(-13, 14, 0), Vector3(0, 14, 10), Vector3(0, 14, -10)]:
		Render3D.mesh_node(Geo.sphere(1.5, 8, 6), gold, root).position = e
	var pup := Node3D.new()
	pup.name = "orbit"
	root.add_child(pup)
	pup.position = Vector3(0, 14, 0)
	# ipler: haç uçlarından kukla eklemlerine
	var body_y := -16.0
	var joints := [Vector3(6, body_y + 2, 0), Vector3(-6, body_y + 2, 0), Vector3(0, body_y + 7, 4), Vector3(0, body_y + 7, -4)]
	var tops := [Vector3(13, 0, 0), Vector3(-13, 0, 0), Vector3(0, 0, 10), Vector3(0, 0, -10)]
	for i in 4:
		var sg := _seg(tops[i], joints[i], 0.22, 0.22, 4)
		Render3D.mesh_node(sg[0], thread, pup).transform = sg[1]
	# kukla: porselen kafa, elbise gövde, kollar
	Render3D.mesh_node(Geo.sphere(3.2, 12, 9), porcelain, pup).position = Vector3(0, body_y + 8.5, 0)
	Render3D.mesh_node(Geo.lathe(PackedVector2Array([Vector2(0, -6), Vector2(4.6, -6), Vector2(3.0, 0), Vector2(1.6, 4), Vector2(0, 5)]), 10), dress, pup).position = Vector3(0, body_y, 0)
	for sd in [-1.0, 1.0]:
		var ar := _seg(Vector3(sd * 1.6, body_y + 4, 0), Vector3(sd * 6, body_y + 2, 0), 0.7, 0.6, 5)
		Render3D.mesh_node(ar[0], porcelain, pup).transform = ar[1]
	return root

## İNFAZ SATIRI (Cellat): dev dikdörtgen satır, kan kırmızısı akkor ağız, delikli sırt, deri sargılı
## sap ve kemik topuz — sap orijinde, +X; bıçak düzlemi yatay
func _build_cleaver() -> Node3D:
	var root := Node3D.new()
	var steel := _pmat("#4a4c54", "#300406", 0.3, 0.3, 0.85, Color(0.05, 0.05, 0.06))
	var edge := _pmat("#ffd0c8", "#ff1a2a", 1.4, 0.15, 0.7, Color(0.18, 0.02, 0.03), 1.0)
	var leather := _pmat("#2a1a14", "#000000", 0.0, 0.9, 0.0, Color(0.05, 0.03, 0.02), 1.0)
	var bone := _pmat("#e6dcc4", "#2a2418", 0.15, 0.6, 0.0, Color(0.12, 0.1, 0.07), 1.0)
	var rx := Basis(Vector3(0, 0, 1), -PI / 2)
	var flat := Basis(Vector3(1, 0, 0), -PI / 2)
	Render3D.mesh_node(Geo.cylinder(2.0, 2.4, 22.0, 10), leather, root).transform = Transform3D(rx, Vector3(9, 0, 0))
	Render3D.mesh_node(Geo.sphere(3.0, 10, 8), bone, root).position = Vector3(-3, 0, 0)
	# bıçak: kökte dar boyun → geniş dikdörtgen gövde, ucu hafif kavisli
	var bl := PackedVector2Array([Vector2(19, -2.5), Vector2(24, -4), Vector2(26, -6), Vector2(70, -7.5), Vector2(76, -4), Vector2(78, 2),
		Vector2(76, 12), Vector2(70, 22), Vector2(28, 24), Vector2(24, 18), Vector2(20, 3)])
	_plate(root, bl, 2.4, steel, Transform3D(flat, Vector3.ZERO))
	# akkor ağız (alt kenar şeridi)
	var ed := PackedVector2Array([Vector2(28, 21), Vector2(70, 19), Vector2(76, 11), Vector2(77.5, 12.5), Vector2(71, 23.4), Vector2(28, 25)])
	_plate(root, ed, 1.6, edge, Transform3D(flat, Vector3(0, 0.2, 0)))
	# sırttaki delikler (kara diskler)
	for x in [36.0, 48.0, 60.0]:
		Render3D.mesh_node(Geo.cylinder(2.2, 2.2, 2.8, 10), leather, root).position = Vector3(x, 0, 1.0)
	return root

## BOŞLUK KÜRESİ (Kara Delik Cadısı): ışığı yutan kara çekirdek, dönen mor yığılma halkası ve
## yörüngede kara kristal kıymıklar
func _build_void_orb() -> Node3D:
	var root := Node3D.new()
	var core := Shd.basic({"color": Color("#05010a")})
	var ring := Shd.lit({"color": Color("#e0c8ff"), "emissive": Color("#9a4aff"), "emissive_k": 3.0, "roughness": 0.2, "rim": true})
	var shard := _pmat("#1a1028", "#5a2a9a", 0.8, 0.2, 0.6, Color(0.03, 0.01, 0.05), 1.0)
	Render3D.mesh_node(Geo.sphere(6.0, 18, 12), core, root).position = Vector3(0, 6, 0)
	var orb := Node3D.new()
	orb.name = "orbit"
	root.add_child(orb)
	orb.position = Vector3(0, 6, 0)
	Render3D.mesh_node(Geo.torus(9.0, 0.9, 6, 36), ring, orb).transform = Transform3D(Basis(Vector3(1, 0, 0), 0.3), Vector3.ZERO)
	Render3D.mesh_node(Geo.torus(12.5, 0.35, 5, 36), ring, orb).transform = Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3.ZERO)
	for i in 4:
		var an := i * TAU / 4.0
		var m := Render3D.mesh_node(Geo.cone(1.4, 6.0, 4), shard, orb)
		m.transform = Transform3D(Basis(Vector3(0, 1, 0), an) * Basis(Vector3(1, 0, 0), 0.4), Vector3(cos(an) * 16.0, sin(an * 2.0) * 2.0, sin(an) * 16.0))
	return root

## EJDER KILICI (Ejder Şövalyesi): alev dalgalı kenarlı geniş bıçak (silüet), ortasında akkor kor damarı,
## ejder kanadı balçak, sargılı kabza, yakut gözlü topuz — sap orijinde, +X; bıçak düzlemi yatay
func _build_dragon_blade() -> Node3D:
	var root := Node3D.new()
	var steel := _pmat("#3c3036", "#ff3a08", 0.3, 0.28, 0.75, Color(0.07, 0.02, 0.02))
	var edge := _pmat("#ffd8a0", "#ff6a1e", 1.4, 0.15, 0.6, Color(0.18, 0.05, 0.02), 1.0)
	var ember := Shd.lit({"color": Color("#ffcf6a"), "emissive": Color("#ff5a10"), "emissive_k": 3.0, "roughness": 0.4, "rim": false})
	var gold := _pmat("#d89a34", "#5a2a08", 0.6, 0.3, 0.75, Color(0.18, 0.08, 0.02), 1.0)
	var grip := _pmat("#2a1410", "#000000", 0.0, 0.9, 0.0, Color(0.06, 0.03, 0.02), 1.0)
	var gem := Shd.lit({"color": Color("#ff3a2a"), "emissive": Color("#ff1a0a"), "emissive_k": 2.4, "roughness": 0.1, "rim": true})
	var rx := Basis(Vector3(0, 0, 1), -PI / 2)
	var flat := Basis(Vector3(1, 0, 0), -PI / 2)
	Render3D.mesh_node(Geo.cylinder(1.7, 2.0, 15.0, 10), grip, root).transform = Transform3D(rx, Vector3(6, 0, 0))
	for i in 3:
		Render3D.mesh_node(Geo.torus(1.9, 0.45, 5, 10), gold, root).transform = Transform3D(Basis(Vector3(0, 1, 0), PI / 2), Vector3(1.5 + i * 4.5, 0, 0))
	Render3D.mesh_node(Geo.lathe(PackedVector2Array([Vector2(0, -6), Vector2(2.4, -5), Vector2(3.4, -2.5), Vector2(2.6, 0.5), Vector2(1.6, 1.5)]), 10), gold, root).transform = Transform3D(rx, Vector3(-1.0, 0, 0))
	Render3D.mesh_node(Geo.sphere(1.8, 10, 8), gem, root).position = Vector3(-6.6, 0, 0)
	# bıçak: kökten uca incelen, iki kenarı faz kaymalı alev dalgalı
	var top := PackedVector2Array(); var bot := PackedVector2Array()
	for k in 15:
		var x := 17.0 + k * 5.4
		var w := 7.2 * (1.0 - pow(float(k) / 15.0, 1.6)) + 0.8
		top.append(Vector2(x, w + sin(k * 1.3) * 1.1))
		bot.append(Vector2(x, -w - sin(k * 1.3 + 1.6) * 1.1))
	var blade := PackedVector2Array()
	blade.append_array(top)
	blade.append(Vector2(101.0, 0.0))
	bot.reverse()
	blade.append_array(bot)
	_plate(root, blade, 2.6, steel, Transform3D(flat, Vector3.ZERO), 1.3, edge)
	var vein := PackedVector2Array([Vector2(18, 1.1), Vector2(70, 0.6), Vector2(88, 0.0), Vector2(70, -0.6), Vector2(18, -1.1)])
	Render3D.mesh_node(Geo.extrude(vein, 3.4), ember, root).transform = Transform3D(flat, Vector3.ZERO)
	# balçak: iki geriye kıvrık, parmaklı ejder kanadı (silüet) + ortada yakut
	for sd in [-1.0, 1.0]:
		var wing := PackedVector2Array([Vector2(17, sd * 3), Vector2(19, sd * 9), Vector2(16, sd * 15), Vector2(10, sd * 20), Vector2(12, sd * 14),
			Vector2(7, sd * 16), Vector2(10, sd * 10), Vector2(5, sd * 10), Vector2(12, sd * 4)])
		_plate(root, wing, 3.0, gold, Transform3D(flat, Vector3.ZERO))
	Render3D.mesh_node(Geo.icosahedron(2.6), gem, root).position = Vector3(16.0, 1.6, 0)
	return root

## GÜMÜŞ ARBALET (Canavar Avcısı): ceviz kundak (üstten silüet), kavisli çelik yay kolları, gergin kiriş,
## pirinç tetik ve ön üzengi, yüklü gümüş cıvata — namlu +Z (hedefe bakar)
func _build_crossbow() -> Node3D:
	var root := Node3D.new()
	var wood := _pmat("#5a3620", "#000000", 0.0, 0.7, 0.0, Color(0.1, 0.06, 0.03))
	var steel := _pmat("#aeb8c6", "#1a2236", 0.3, 0.25, 0.85, Color(0.07, 0.08, 0.11))
	var brass := _pmat("#c9963a", "#3a2408", 0.4, 0.3, 0.8, Color(0.16, 0.09, 0.03), 1.0)
	var silver := Shd.lit({"color": Color("#f2f6ff"), "emissive": Color("#8fb0ff"), "emissive_k": 1.6, "roughness": 0.12, "metalness": 0.9, "rim": true})
	var str_m := Shd.lit({"color": Color("#e8dcc0"), "roughness": 0.9})
	var up := Basis(Vector3(1, 0, 0), PI / 2)          # XY silüet → XZ (y → +Z ileri)
	var stock := PackedVector2Array([Vector2(-3.2, -22), Vector2(3.2, -22), Vector2(4.2, -12), Vector2(2.6, -2), Vector2(2.6, 14), Vector2(1.8, 22),
		Vector2(-1.8, 22), Vector2(-2.6, 14), Vector2(-2.6, -2), Vector2(-4.2, -12)])
	_plate(root, stock, 5.0, wood, Transform3D(up, Vector3.ZERO))
	_plate(root, PackedVector2Array([Vector2(-1.2, -2), Vector2(1.2, -2), Vector2(1.2, 21), Vector2(-1.2, 21)]), 1.2, steel, Transform3D(up, Vector3(0, 3.0, 0)))
	# yay kolları: kökten öne-dışa çıkıp uçta geriye kıvrılır (recurve), kalınlık uca doğru incelir
	var limb := PackedVector2Array()
	var back := PackedVector2Array()
	for k in 13:
		var t := float(k) / 12.0
		var x := 2.0 + t * 24.0
		var y := 15.0 + sin(t * PI * 0.9) * 5.0 - t * t * 9.0
		var w := 2.2 * (1.0 - t * 0.6)
		limb.append(Vector2(x, y + w)); back.append(Vector2(x, y - w))
	back.reverse()
	limb.append_array(back)
	var mir := PackedVector2Array()
	for v in limb: mir.append(Vector2(-v.x, v.y))
	mir.reverse()
	_plate(root, limb, 2.2, steel, Transform3D(up, Vector3(0, 0.5, 0)))
	_plate(root, mir, 2.2, steel, Transform3D(up, Vector3(0, 0.5, 0)))
	# kiriş: kol uçlarından tetik yuvasına
	var tipL := Vector3(26.0, 0.5, 15.0 + sin(PI * 0.9) * 5.0 - 9.0)
	var nock := Vector3(0, 1.2, -2.0)
	for tp in [tipL, Vector3(-tipL.x, tipL.y, tipL.z)]:
		var sg := _seg(tp, nock, 0.3, 0.3, 4)
		Render3D.mesh_node(sg[0], str_m, root).transform = sg[1]
	Render3D.mesh_node(Geo.torus(4.0, 0.8, 5, 12, PI), brass, root).transform = Transform3D(Basis(Vector3(0, 1, 0), PI / 2), Vector3(0, 0, 22.5))
	Render3D.mesh_node(Geo.box(2.0, 5.0, 2.0), brass, root).position = Vector3(0, -3.8, -6.0)
	# yüklü cıvata: gümüş şaft, elmas uç, üç kanatçık
	var rz := Basis(Vector3(1, 0, 0), PI / 2)
	Render3D.mesh_node(Geo.cylinder(0.65, 0.65, 26.0, 6), silver, root).transform = Transform3D(rz, Vector3(0, 3.4, 9.0))
	Render3D.mesh_node(Geo.cone(1.8, 6.0, 4), silver, root).transform = Transform3D(rz, Vector3(0, 3.4, 25.0))
	for k in 3:
		var fl := PackedVector2Array([Vector2(0, 0), Vector2(3.2, -1.5), Vector2(3.2, -5.0), Vector2(0, -3.6)])
		_plate(root, fl, 0.4, str_m, Transform3D(Basis(Vector3(0, 0, 1), k * TAU / 3.0) * up, Vector3(0, 3.4, -1.5)))
	return root

## KAN KADEHİ (Kan Rahibi): tornalanmış altın ayin kadehi (ayak, düğümlü sap, kabartma halkalı çanak),
## yakut taşlar, ağzına dek ışıyan kan, üstünde süzülen damla ve yörüngede kan damlacıkları
func _build_chalice() -> Node3D:
	var root := Node3D.new()
	var gold := _pmat("#e2a840", "#4a2406", 0.5, 0.22, 0.85, Color(0.18, 0.08, 0.02), 1.1)
	var dark := _pmat("#5a1a10", "#000000", 0.0, 0.4, 0.6, Color(0.1, 0.02, 0.01), 1.0)
	var blood := Shd.lit({"color": Color("#ff2a3a"), "emissive": Color("#b00818"), "emissive_k": 2.6, "roughness": 0.08, "rim": true})
	var ruby := Shd.lit({"color": Color("#ff3a4a"), "emissive": Color("#a0081a"), "emissive_k": 1.8, "roughness": 0.1, "rim": true})
	var prof := PackedVector2Array([Vector2(0, -6), Vector2(7.5, -6), Vector2(7.8, -4.8), Vector2(5.0, -3.6), Vector2(2.0, -1.5),
		Vector2(1.5, 1.5), Vector2(3.2, 3.0), Vector2(3.2, 4.4), Vector2(1.5, 5.6), Vector2(1.6, 8.0), Vector2(4.5, 9.4),
		Vector2(7.8, 11.5), Vector2(9.4, 15.0), Vector2(9.8, 18.4), Vector2(10.6, 19.0), Vector2(10.4, 19.8), Vector2(9.0, 19.6)])
	Render3D.mesh_node(Geo.lathe(prof, 22), gold, root)
	Render3D.mesh_node(Geo.torus(9.6, 0.7, 5, 22), dark, root).transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3(0, 14.0, 0))
	Render3D.mesh_node(Geo.cylinder(9.0, 9.0, 0.6, 22), blood, root).position = Vector3(0, 18.8, 0)
	for k in 6:
		var an := k * TAU / 6.0
		var r := Render3D.mesh_node(Geo.icosahedron(1.25), ruby, root)
		r.position = Vector3(cos(an) * 9.5, 14.0, sin(an) * 9.5)
	var drop := Render3D.mesh_node(Geo.lathe(PackedVector2Array([Vector2(0, 0), Vector2(1.8, 0.8), Vector2(2.4, 2.4), Vector2(1.6, 4.2), Vector2(0, 6.0)]), 12), blood, root)
	drop.position = Vector3(0, 24.0, 0)
	var orbit := Node3D.new()
	orbit.name = "orbit"
	root.add_child(orbit)
	for k in 3:
		var an := k * TAU / 3.0
		Render3D.mesh_node(Geo.sphere(1.1, 8, 6), blood, orbit).position = Vector3(cos(an) * 14.0, 20.0 + k * 1.5, sin(an) * 14.0)
	var holder := Node3D.new()
	holder.add_child(root)
	root.position = Vector3(0, -8, 0)
	return holder

## HİLAL BIÇAKLARI (Gece Dansçısı): göbekte mor ay taşı (kafes içinde), çevresinde üç sivri boynuzlu hilal
## bıçak (silüet: iki çember farkı) — parlak ağız şeritli; döner
func _build_crescents() -> Node3D:
	var root := Node3D.new()
	var steel := _pmat("#d8ccf2", "#4a2a8a", 0.7, 0.18, 0.85, Color(0.1, 0.05, 0.2))
	var edge := _pmat("#ffffff", "#b07aff", 1.6, 0.1, 0.6, Color(0.14, 0.06, 0.26), 1.0)
	var moon := Shd.lit({"color": Color("#d8b8ff"), "emissive": Color("#8a4aff"), "emissive_k": 2.4, "roughness": 0.1, "rim": true})
	var silver := _pmat("#e6e8f0", "#2a2a40", 0.3, 0.2, 0.9, Color(0.1, 0.1, 0.14), 1.0)
	Render3D.mesh_node(Geo.icosahedron(3.2), moon, root)
	Render3D.mesh_node(Geo.torus(4.6, 0.5, 5, 16), silver, root).transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3.ZERO)
	# hilal: dış çember yayı + içe kaymış iç çember yayı → iki sivri boynuz
	var outer := _arc_pts(Vector2.ZERO, 11.0, -2.2, 2.2, 18)
	var inner := _arc_pts(Vector2(4.2, 0), 8.6, 1.95, -1.95, 16)
	var cres := PackedVector2Array()
	cres.append_array(outer)
	cres.append_array(inner)
	var flat := Basis(Vector3(1, 0, 0), -PI / 2)
	for k in 3:
		var an := k * TAU / 3.0
		var holder := Node3D.new()
		root.add_child(holder)
		holder.transform = Transform3D(Basis(Vector3(0, 1, 0), an), Vector3(cos(an) * 13.0, 0, -sin(an) * 13.0))
		_plate(holder, cres, 1.6, steel, Transform3D(flat * Basis(Vector3(0, 0, 1), PI), Vector3.ZERO), 0.9, edge)
	return root

## PRİZMA KRİSTALİ (Prizma Büyücüsü): altıgen çift piramit ışık kristali, belinde altın bilezik,
## çevresinde dönen üç renkli küçük kırık — prosedürel
func _build_prism() -> Node3D:
	var root := Node3D.new()
	var crys := Shd.lit({"color": Color("#f1e8ff"), "emissive": Color("#8f52ff"), "emissive_k": 1.35, "roughness": 0.12, "metalness": 0.1, "rim": true})
	crys.set_shader_parameter("rim_c", Vector3(0.85, 0.7, 1.0))
	crys.set_shader_parameter("rim_s", 0.9)
	if Quality.tier != "low": crys.next_pass = Shd.outline(null, Color(0.16, 0.08, 0.3), 1.3)
	var gold := Shd.lit({"color": Color("#ffd27a"), "emissive": Color("#7a4a10"), "emissive_k": 0.8, "roughness": 0.35, "metalness": 0.6, "rim": true})
	var top := Geo.cone(8.0, 17.0, 6)
	var bot := Geo.cone(8.0, 10.0, 6)
	var body := Geo.merge([top, bot], [Transform3D(Basis(), Vector3(0, 8.5, 0)), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -5.0, 0))])
	var cr := Render3D.mesh_node(body, crys, root)
	cr.name = "crystal"
	var band := Render3D.mesh_node(Geo.torus(8.3, 1.2, 6, 24), gold, root)
	band.rotation.x = PI * 0.5
	var orbit := Node3D.new()
	orbit.name = "orbit"
	root.add_child(orbit)
	var cols := [Color("#ff8aa8"), Color("#7ad8ff"), Color("#ffe07a")]
	for k in 3:
		var sm := Shd.lit({"color": cols[k].lightened(0.4), "emissive": cols[k], "emissive_k": 1.8, "roughness": 0.2, "rim": false})
		var sh := Geo.merge([Geo.cone(2.4, 5.0, 4), Geo.cone(2.4, 3.0, 4)], [Transform3D(Basis(), Vector3(0, 2.5, 0)), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -1.5, 0))])
		var n := Render3D.mesh_node(sh, sm, orbit)
		var an := k * TAU / 3.0
		n.position = Vector3(cos(an) * 15.0, sin(k * 2.1) * 4.0, sin(an) * 15.0)
		n.rotation = Vector3(0.3, an, 0.4)
	var holder := Node3D.new()
	holder.add_child(root)
	root.position = Vector3(0, 10, 0)
	root.scale = Vector3.ONE * 1.65
	return holder

# ═══════════ ZAMAN BIÇAKLARI (Zaman Bekçisi): saat ibresi bıçaklar — konum/yön weapons.blades'ten ═══════════
var zbBlade: IMesh
var zbGear: IMesh
var zbGlow: IMesh
var _zbOn := false

func _zb_setup(on: bool) -> void:
	if on == _zbOn: return
	_zbOn = on
	if not on:
		for im in [zbBlade, zbGear, zbGlow]:
			if im: im.commit(0)
		return
	if zbBlade == null:
		# ibre: yassı elmas gövde (yukarı +Y), alt uçta kısa sivri kuyruk
		var steel := Shd.lit({"color": Color("#ece6da"), "emissive": Color("#6a4a1a"), "emissive_k": 0.55, "roughness": 0.25, "metalness": 0.7, "rim": true})
		steel.set_shader_parameter("rim_c", Vector3(1.0, 0.8, 0.45))
		if Quality.tier != "low": steel.next_pass = Shd.outline(null, Color(0.18, 0.08, 0.04), 1.2)
		var up := Geo.cone(4.6, 30.0, 4)
		var dn := Geo.cone(4.6, 8.0, 4)
		var flat := Basis().scaled(Vector3(1.0, 1.0, 0.26))
		var bm := Geo.merge([up, dn], [Transform3D(flat, Vector3(0, 19.0, 0)), Transform3D(flat * Basis(Vector3.RIGHT, PI), Vector3(0, 0.0, 0))])
		zbBlade = IMesh.new(bm, steel, 10)
		S.add_child(zbBlade)
		# dişli halka + göbek (altın)
		var gold := Shd.lit({"color": Color("#e8b85a"), "emissive": Color("#5a300c"), "emissive_k": 0.6, "roughness": 0.3, "metalness": 0.65, "rim": true})
		if Quality.tier != "low": gold.next_pass = Shd.outline(null, Color(0.2, 0.1, 0.03), 1.0)
		var parts: Array = [Geo.torus(5.4, 1.3, 6, 18)]
		var xfs: Array = [Transform3D(Basis(), Vector3(0, 4.0, 0))]
		for k in 8:
			var an := k * TAU / 8.0
			parts.append(Geo.box(2.2, 2.2, 2.0))
			xfs.append(Transform3D(Basis(Vector3.FORWARD, an), Vector3(cos(an) * 7.0, 4.0 + sin(an) * 7.0, 0)))
		parts.append(Geo.sphere(2.2, 8, 6))
		xfs.append(Transform3D(Basis(), Vector3(0, 4.0, 0)))
		zbGear = IMesh.new(Geo.merge(parts, xfs), gold, 10)
		S.add_child(zbGear)
		zbGlow = _quad_inst("res://assets/fx/glow.png", 10, 3)

## bıçak ekseni (+Y) dir yönüne; roll: kendi ekseni etrafında dönüş
static func _axis_basis(dir: Vector3, roll: float, sc: float) -> Basis:
	var y := dir.normalized()
	var ref := Vector3.UP if absf(y.y) < 0.95 else Vector3.FORWARD
	var x := ref.cross(y).normalized()
	var z := x.cross(y)
	var b := Basis(x, y, z) * Basis(Vector3.UP, roll)
	return b.scaled(Vector3.ONE * sc)

func _update_zblades(g, _dt: float) -> void:
	if not _zbOn or zbBlade == null: return
	var W = g.weapons
	if W == null or not W.slots.has("saat"):
		zbBlade.commit(0); zbGear.commit(0); zbGlow.commit(0)
		return
	var n := 0
	var t: float = g.time
	for lst in [W.blades, W.bladeFly]:
		for B in lst:
			if n >= 10: break
			var st: int = B.st
			if st == WeaponManager.BL_GONE: continue
			var sc: float = B.sc if st == WeaponManager.BL_SPAWN else 1.0
			if sc <= 0.01: continue
			var pos := Vector3(B.x, B.h, B.y)
			var ca := cos(float(B.ang)); var sa := sin(float(B.ang))
			var dir: Vector3
			var roll: float
			if st == WeaponManager.BL_FLY:
				dir = Vector3(ca, -0.04, sa)
				roll = float(B.spin) * 9.0
			elif st == WeaponManager.BL_SLIDE:
				# kayma: ucu hafif aşağı eğilir, kendi ekseninde yarım tur
				var u := minf(1.0, float(B.t) / 0.12)
				dir = Vector3(ca, 0.1 - 0.2 * u, sa)
				roll = u * PI
			else:
				# süzülürken yatay, ucu nişan yönünde; hafif salınım
				dir = Vector3(ca, 0.06 + sin(t * 2.2 + float(B.slot)) * 0.04, sa)
				roll = PI * 0.5 + float(B.spin)
			var big: bool = B.big
			var bs := (1.3 if big else 1.05) * sc
			var bb := _axis_basis(dir, roll, bs)
			# kabza (dişli) bıçağın arkasında: model +Y'de uç, orijinde dişli
			var pp := pos - dir.normalized() * 14.0 * bs
			zbBlade.set_mat(n, bb, pp)
			zbGear.set_mat(n, bb, pp)
			var k := 0.2 + 0.06 * sin(t * 4.0 + n) + (0.22 if st == WeaponManager.BL_FLY else 0.0)
			var gc := Color(1.0, 0.55, 0.2) if big else Color(1.0, 0.78, 0.38)
			_bb(zbGlow, n, pos.x, pos.y, pos.z, 26 * bs, 20 * bs, 0, gc.r * k, gc.g * k, gc.b * k)
			n += 1
	zbBlade.commit(n); zbGear.commit(n); zbGlow.commit(n)

# ═══════════ AY YAYI ═══════════
var bowRig: Node3D
var bowInner: Node3D
var bowNock: MeshInstance3D
var _bowOrbit := randf() * TAU
var _bowRecoil := 0.0
var _lastBowFire := 0
var _bowYaw := 0.0

func _build_bow() -> void:
	var bow := _wscene("yay")
	if bow == null: return
	Shd.convert_tree(bow, {"rim": false})
	bowInner = Render3D.node()
	bowInner.add_child(bow)
	bowInner.rotation.y = PI / 2
	bowNock = Render3D.mesh_node(Geo.sphere(3.0, 10, 10), _add_mat("", Color("#9fe8ff"), 0.92, false), bowInner)
	bowNock.visible = false
	bowRig = Render3D.node(S)
	bowRig.add_child(bowInner)
	bowRig.visible = false

func _update_bow(g, dt: float) -> void:
	if bowRig == null: return
	var W = g.weapons
	var show: bool = W != null and W.lvl("yay") > 0 and not (_handSet and _handId == "yay")
	bowRig.visible = show
	if not show:
		bowNock.visible = false
		return
	var p = g.player
	_bowOrbit += dt
	var bx: float = p.x + 46 + sin(_bowOrbit * 0.9) * 4
	var bz: float = p.y + 12
	var by := 40 + sin(_bowOrbit * 1.6) * 5
	bowRig.position = Vector3(bx, by, bz)
	var n = W.nearest
	var aim: float = atan2(n.x - bx, n.y - bz) if n else atan2(cos(p.facing), sin(p.facing))
	var d := aim - _bowYaw
	while d > PI: d -= TAU
	while d < -PI: d += TAU
	_bowYaw += d * minf(1, dt * 12)
	bowRig.rotation.y = _bowYaw
	var fc: int = W.bowFireCount
	if fc != _lastBowFire:
		_lastBowFire = fc
		_bowRecoil = 1.0
	if _bowRecoil > 0: _bowRecoil = maxf(0, _bowRecoil - dt * 7)
	var draw: float = clampf(W.bowDraw, 0, 1)
	var kick := _bowRecoil * _bowRecoil
	bowInner.position.z = draw * 3 - kick * 7
	bowInner.rotation.z = sin(g.time * 3) * 0.05 - kick * 0.22
	bowInner.scale.x = 1 - draw * 0.12
	var ns := 0.35 + draw * 1.15 if draw > 0.03 else 0.0
	bowNock.visible = ns > 0
	if ns > 0:
		bowNock.scale = Vector3(ns, ns, ns)
		var ft: int = int(W.W.yay.get("flame", 0)) if W.W.has("yay") else 0
		(bowNock.material_override as ShaderMaterial).set_shader_parameter("color", Color("#ff7a3c") if ft >= 2 else (Color("#ffb24d") if ft == 1 else Color("#9fe8ff")))
	W.bowPos.x = bx; W.bowPos.y = bz
	W.bowAim = _bowYaw

# ═══════════ KAVLAK SAPAN ═══════════
var slingRig: Node3D
var slingInner: Node3D
var slingSpin: Node3D
var slingStone: MeshInstance3D
var _slingBob := randf() * TAU
var _slingRecoil := 0.0
var _lastSlingFire := 0
var _slingYaw := 0.0
var _slStoneHide := 0.0
var _slingInit := false

func _build_sling() -> void:
	var sl := _wscene("sapan")
	if sl == null: return
	Shd.convert_tree(sl, {"rim": false})
	slingSpin = Render3D.node()
	slingSpin.add_child(sl)
	slingStone = Render3D.mesh_node(Geo.icosahedron(3.4), Shd.lit({"color": Color("#9a9284"), "roughness": 0.86, "metalness": 0.04, "rim": false}), slingSpin)
	slingStone.position.x = 19
	slingInner = Render3D.node()
	slingInner.add_child(slingSpin)
	slingInner.rotation.y = PI / 2
	slingRig = Render3D.node(S)
	slingRig.add_child(slingInner)
	slingRig.visible = false

func _update_sling(g, dt: float) -> void:
	if slingRig == null: return
	var W = g.weapons
	var show: bool = _charWeapon == "sapan" and W != null and W.lvl("sapan") > 0 and not (_handSet and _handId == "sapan")
	slingRig.visible = show
	if not show:
		_slingInit = false
		return
	var p = g.player
	_slingBob += dt
	var bx: float = p.x + 44 + sin(_slingBob * 0.9) * 4
	var bz: float = p.y + 12
	var by := 40 + sin(_slingBob * 1.5) * 5
	slingRig.position = Vector3(bx, by, bz)
	var n = W.nearest
	var aim: float = atan2(n.x - bx, n.y - bz) if n else atan2(cos(p.facing), sin(p.facing))
	if not _slingInit:
		_slingYaw = aim
		_slingInit = true
	var d := aim - _slingYaw
	while d > PI: d -= TAU
	while d < -PI: d += TAU
	_slingYaw += d * minf(1, dt * 12)
	slingRig.rotation.y = _slingYaw
	var fc: int = W.slingFireCount
	if fc != _lastSlingFire:
		_lastSlingFire = fc
		_slingRecoil = 1.0
		_slStoneHide = 0.16
	if _slingRecoil > 0: _slingRecoil = maxf(0, _slingRecoil - dt * 5.2)
	if _slStoneHide > 0: _slStoneHide -= dt
	var wind: float = clampf(W.slingWind, 0, 1)
	var kick := _slingRecoil * _slingRecoil
	# atışta sapan göğe dönmesin (eski +2,30 rad ≈ 130° ters takla): hedefe bakar, küçük bir
	# geri tepme + ileri fırlatma vuruşuyla oynar
	slingSpin.rotation.z = -0.12 - 0.22 * wind * wind + kick * 0.32
	slingInner.position.z = wind * 2 - kick * 9
	slingInner.rotation.x = -kick * 0.30
	var ss := 1 + wind * 0.06 - kick * 0.10
	slingSpin.scale = Vector3(ss, ss, ss)
	slingStone.visible = _slStoneHide <= 0
	W.slingPos.x = bx + sin(_slingYaw) * 26
	W.slingPos.y = bz + cos(_slingYaw) * 26
	W.slingAim = _slingYaw

# ═══════════ İMZA KILICI ═══════════
var _sw = null                 # aktif SWORD_SPECS kaydı
var swordPivot: Node3D
var swordInner: Node3D
var swordSpinner: Node3D
var swordFlame: Node3D
var swordFlameCore: MeshInstance3D
var swordTrail: MeshInstance3D
var _trailMeshes := {}
var _trailCols := PackedColorArray()
var _trailBaseR := 0.0
var swordEcho: MeshInstance3D
var swordEchoGroup: Node3D
var _echoMeshes := {}
var shockRings: Array = []
var waveGroups: Array = []
var waveMeshes: Array = []
var _swordOrbit := 0.0
var _lastSwordSwingId := 0
var _swordSwingT := 1.0
var _swordYaw := 0.0
var _swSwept := 0.0
var _swordReach := 6.0
var _swordRoll := 0.0
var _swordKind := "normal"
var _swordDur := 0.34
var _echoT := 1.0
var _echoDir := 0.0
var _swX := 0.0; var _swY := 58.0; var _swZ := 0.0
var _swVX := 0.0; var _swVY := 0.0; var _swVZ := 0.0
var _swInit := false
var _shockT := 1.0
var _swStartYaw := 0.0
var _swWindup := 0.0
var _swTo := 0.0
var _swRollFrom := 0.0
var _swRollTo := 0.0
var _thrDir := 0.0               # mızrak saplama yönü
var _bladeLen := 74.0

func _trail_mesh(segs: int) -> ArrayMesh:
	if not _trailMeshes.has(segs):
		_trailMeshes[segs] = Geo.ring(_trailBaseR * 0.74, _trailBaseR, TRAIL_SEGS, 1, 0, TAU, _trailCols, segs)
	return _trailMeshes[segs]

func _echo_mesh(segs: int) -> ArrayMesh:
	if not _echoMeshes.has(segs):
		_echoMeshes[segs] = Geo.ring(26, 110, TRAIL_SEGS, 1, 0, TAU, PackedColorArray(), segs)
	return _echoMeshes[segs]

func _build_sword(spec: Dictionary) -> void:
	_sw = spec
	_swordOrbit = randf() * TAU
	_lastSwordSwingId = 0; _swordSwingT = 1.0; _swordYaw = 0.0; _swSwept = 0.0
	_swordRoll = 0.0; _swordKind = "normal"; _swordDur = 0.34; _echoT = 1.0
	_swInit = false; _shockT = 1.0
	var sword := _wscene(spec.weapon)
	if sword == null: return
	# metal 0,22 · pürüz 0,44 · öz-ışık 0x120e0a (renkleri soldurmasın)
	if not PROC_WEAPONS.has(spec.weapon):
		Shd.convert_tree(sword, {"rim": false, "metal": 0.22, "rough": 0.44, "emissive": Color("#120e0a"), "emissive_k": 1.0, "keep_emap": false})
	_bladeLen = float(r3.MODELS.weapons[spec.weapon].get("bladeLen", 74)) if r3.MODELS.weapons.has(spec.weapon) else 74.0
	var L := _bladeLen
	swordSpinner = Render3D.node()
	swordSpinner.add_child(sword)
	# KIZIL ALEV: iki çapraz düzlem, tüylenmiş alfa
	swordFlame = Render3D.node(swordSpinner)
	for i in 2:
		var f := Render3D.mesh_node(Geo.plane(L * 1.22, L * 0.5), _add_mat("res://assets/fx/soft_blob.png", Color(spec.flameHex[0]), 0.0), swordFlame)
		f.position = Vector3(L * 0.5, 0, 0)
		f.rotation.x = i * PI / 2
	swordFlameCore = Render3D.mesh_node(Geo.plane(L * 1.0, L * 0.2), _add_mat("res://assets/fx/soft_blob.png", Color(spec.coreHex), 0.0), swordSpinner)
	swordFlameCore.position = Vector3(L * 0.5, 0, 0)
	swordInner = Render3D.node()
	swordInner.add_child(swordSpinner)
	swordInner.position = Vector3(_swordReach, 0, 0)
	swordPivot = Render3D.node(S)
	swordPivot.add_child(swordInner)
	# SAVURMA İZİ: ince hilal, köşe renkli gradyan (kuyrukta söner)
	_trailBaseR = _swordReach + L * 0.98
	_trailMeshes = {}
	var RS := TRAIL_SEGS + 1
	_trailCols = PackedColorArray()
	_trailCols.resize(RS * 2)
	var FADE: float = spec.trailFade
	var tIn: Array = spec.trailInner
	var tOut: Array = spec.trailOuter
	for i in TRAIL_SEGS + 1:
		var f := pow(maxf(0.0, 1 - i / FADE), 2.1)
		_trailCols[i] = Color(tIn[0] * f, tIn[1] * f, tIn[2] * f)
		_trailCols[RS + i] = Color(tOut[0] * f, tOut[1] * f, tOut[2] * f)
	var trm := Shd.basic({"map": "raw", "tex": r3.tex("res://assets/fx/slash.png"), "add": true, "zwrite": false, "cull": "none", "opacity": 1.0})
	swordTrail = Render3D.mesh_node(_trail_mesh(TRAIL_SEGS), trm, swordPivot)
	swordTrail.rotation.x = -PI / 2
	swordTrail.visible = false
	swordPivot.visible = false
	# HAYALET İZ (Ruh Yankısı)
	_echoMeshes = {}
	swordEchoGroup = Render3D.node(S)
	swordEcho = Render3D.mesh_node(_echo_mesh(TRAIL_SEGS), _add_mat("", Color(spec.echoHex), 0.0), swordEchoGroup)
	swordEcho.rotation.x = -PI / 2
	swordEchoGroup.visible = false
	# GİRDAP ŞOK DALGASI: iki katman, farklı hız
	shockRings = []
	for i in 2:
		var m := Render3D.mesh_node(Geo.plane(1, 1), _add_mat("res://assets/fx/shock.png", Color(spec.shockHex[i]), 0.0), S)
		m.rotation.x = -PI / 2
		m.visible = false
		shockRings.append(m)
	# AY KESİĞİ: 16 yuva, paylaşılan konik hilal geometrisi
	var WTS := 22
	var cnt := (WTS + 1) * 2
	var wc := PackedColorArray()
	wc.resize(cnt)
	for j in 2:
		var lum := 0.42 if j == 0 else 1.0
		for i in WTS + 1:
			var taper := pow(sin((float(i) / WTS) * PI), 0.55)
			var v := lum * taper
			wc[j * (WTS + 1) + i] = Color(v, v, v)
	var waveGeo := Geo.ring(28, 46, WTS, 1, -0.72, 1.44, wc)
	waveGroups = []; waveMeshes = []
	for i in 16:
		var grp := Render3D.node(S)
		var wm := Render3D.mesh_node(waveGeo, _add_mat("res://assets/fx/slash.png", Color(spec.waveHex), 0.0), grp)
		wm.rotation.x = -PI / 2
		grp.visible = false
		waveGroups.append(grp)
		waveMeshes.append(wm)

func _dispose_sword() -> void:
	for n in [swordPivot, swordEchoGroup]:
		if n: n.queue_free()
	for m in shockRings: m.queue_free()
	for gq in waveGroups: gq.queue_free()
	swordPivot = null; swordInner = null; swordSpinner = null
	swordTrail = null; swordFlame = null; swordFlameCore = null
	swordEcho = null; swordEchoGroup = null
	shockRings = []; waveGroups = []; waveMeshes = []
	_sw = null

static func _sm(x: float) -> float: return x * x * (3 - 2 * x)

func _update_sword(g, dt: float) -> void:
	if swordPivot == null: return
	var W = g.weapons
	var wid: String = _sw.weapon
	var show: bool = _charWeapon == wid and W != null and W.lvl(wid) > 0
	swordPivot.visible = show
	if not show:
		swordTrail.visible = false
		swordEchoGroup.visible = false
		swordFlame.visible = false
		swordFlameCore.visible = false
		for m in shockRings: m.visible = false
		for gq in waveGroups: gq.visible = false
		_swInit = false
		return
	var p = g.player
	_swordOrbit += dt
	var o := _swordOrbit
	# SÜZÜLME: yay-sönüm takip
	var ax: float = p.x + 50
	var az: float = p.y + 22
	var ay := 58 + sin(o * 1.15) * 7
	if not _swInit:
		_swInit = true
		_swX = ax; _swZ = az; _swY = ay
		_swVX = 0; _swVZ = 0; _swVY = 0
	var sdt := 0.05 if dt > 0.05 else dt
	var K := 46.0
	var Dd := 9.5
	_swVX += ((ax - _swX) * K - _swVX * Dd) * sdt
	_swVZ += ((az - _swZ) * K - _swVZ * Dd) * sdt
	_swVY += ((ay - _swY) * K - _swVY * Dd) * sdt
	_swX += _swVX * sdt; _swZ += _swVZ * sdt; _swY += _swVY * sdt
	var ddx: float = _swX - p.x
	var ddz: float = _swZ - p.y
	var dd := sqrt(ddx * ddx + ddz * ddz)
	if dd < 34:
		if dd > 0.001:
			var k := 34 / dd
			_swX = p.x + ddx * k; _swZ = p.y + ddz * k
		else:
			_swX = p.x + 34
	var fx := _swX
	var fz := _swZ
	var fy := _swY
	var lag := clampf((_swVX * cos(-_swordYaw) + _swVZ * sin(-_swordYaw)) * -0.0016, -0.34, 0.34)
	var n = W.nearest
	var aimDir: float = atan2(n.y - p.y, n.x - p.x) if n else p.facing
	var restYaw := -aimDir
	var orbitK := 0.0
	# yeni savuruş? koreografi seç
	var swingId: int = W.swingId
	if swingId != _lastSwordSwingId:
		_lastSwordSwingId = swingId
		var kind: String = W.swingKind if W.swingKind else "normal"
		var dir: float = W.swingDir
		if kind == "echo":
			_echoT = 0.0
			_echoDir = dir
		else:
			_swordKind = kind
			_swordSwingT = 0.0
			_swSwept = 0.0
			_swordDur = 0.46 if kind == "spin" else (0.28 if kind == "twin" else 0.34)
			if kind == "spin": _shockT = 0.0
			var tgtYaw := -dir
			_swStartYaw = _swordYaw
			if kind == "spin":
				_swWindup = _near_angle(tgtYaw + 0.5, _swordYaw)
				_swTo = _swWindup - TAU
			else:
				var half := 1.0 if kind == "twin" else 1.15
				# elde kılıç: iz, oynayan klibin savuruş yönünde (sağdan sola / ters el)
				var sw := 1.0
				if _swHand and r3.heroSet and kind == "normal": sw = float(r3.heroSet.lastAtk.get("sweep", 1.0))
				_swSweep = sw
				_swWindup = _near_angle(tgtYaw + (half + 0.30) * sw, _swordYaw)
				_swTo = _swWindup - (2 * half + 0.30) * sw
			_swRollFrom = _swordRoll
			_swRollTo = _swRollFrom + (PI * 4 if kind == "spin" else TAU)
			_thrDir = dir
			if _sw.get("thrust", false) and kind != "spin": _swRollTo = _swRollFrom
	var pitch := 0.12
	var roll := 0.0
	var spinning := _swordKind == "spin"
	if _swordSwingT < 1:
		_swordSwingT = minf(1.0, _swordSwingT + dt / _swordDur)
		var t := _swordSwingT
		var W1 := 0.24
		var W2 := 0.58
		if t < W1:
			var u := _sm(t / W1)
			_swordYaw = _swStartYaw + (_swWindup - _swStartYaw) * u
			pitch = 0.12 + 0.30 * u
			orbitK = u
			_swordRoll = _swRollFrom + (_swRollTo - _swRollFrom) * u * 0.15
		elif t < W2:
			var u := _sm((t - W1) / (W2 - W1))
			_swordYaw = _swWindup + (_swTo - _swWindup) * u
			pitch = 0.42 - 0.56 * u
			roll = -0.20
			orbitK = 1.0
			_swordRoll = _swRollFrom + (_swRollTo - _swRollFrom) * (0.15 + 0.8 * u)
		else:
			var u := _sm((t - W2) / (1 - W2))
			var back := _near_angle(restYaw, _swTo)
			_swordYaw = _swTo + (back - _swTo) * u
			pitch = -0.14 + 0.26 * u
			roll = -0.20 * (1 - u)
			orbitK = 1 - u
			_swordRoll = _swRollFrom + (_swRollTo - _swRollFrom) * (0.95 + 0.05 * u)
		if t < W2: _swSwept = absf(_swWindup - _swordYaw)
		var a := minf(TAU, _swSwept)
		var sN := (t - 0.20) / 0.55
		if a > 0.05 and sN > 0 and sN < 1:
			var segs := maxi(1, mini(TRAIL_SEGS, int(ceil(a / (TAU / TRAIL_SEGS)))))
			swordTrail.mesh = _trail_mesh(segs)
			var sr: float = W.swingRange if W.swingRange else _trailBaseR
			var rk := maxf(0.7, sr / _trailBaseR)
			swordTrail.scale = Vector3(rk, rk * _swSweep, 1)
			_op(swordTrail, sin(sN * PI) * (0.62 if spinning else 0.5))
			swordTrail.visible = true
		else:
			swordTrail.visible = false
	else:
		var tgt := _near_angle(restYaw, _swordYaw)
		var err := tgt - _swordYaw
		if absf(err) > 1.0: _swordYaw = tgt
		else: _swordYaw += err * minf(1, dt * 16)
		pitch = 0.10 + sin(o * 1.4) * 0.07 + lag
		roll = 0.0
		_swordRoll += (0 - fmod(_swordRoll, TAU)) * minf(1, dt * 9)
		if absf(_swordRoll) < 0.004: _swordRoll = 0
		swordTrail.visible = false
	# MIZRAK: savuruş yerine geri çekme → ileri saplama → yavaş dönüş (yay izi yok; vfx çizgi izi)
	if _sw.get("thrust", false) and not spinning and _swordSwingT < 1:
		var tt := _swordSwingT
		var ext := 0.0
		if tt < 0.2: ext = -16.0 * _sm(tt / 0.2)
		elif tt < 0.42: ext = -16.0 + 96.0 * _sm((tt - 0.2) / 0.22)
		else: ext = 80.0 * (1.0 - _sm((tt - 0.42) / 0.58))
		_swordYaw = -_thrDir
		pitch = 0.05
		roll = 0.0
		orbitK = 1.0
		swordTrail.visible = false
		swordInner.position.x = _swordReach + ext
	elif swordInner.position.x != _swordReach:
		swordInner.position.x = _swordReach
	var ppx: float = fx + (p.x - fx) * orbitK
	var ppz: float = fz + (p.y - fz) * orbitK
	var ppy := fy - orbitK * 5
	if _swHand:
		# kılıç elde: kemikle oynar; savuruş izi kahramanın çevresinde, vuruş yönünde çizilir
		swordPivot.position = Vector3(p.x, 46, p.y)
		swordPivot.rotation.y = _swordYaw
	else:
		swordPivot.position = Vector3(ppx, ppy, ppz)
		swordPivot.rotation.y = _swordYaw
		swordInner.rotation = Vector3(roll, 0, pitch)
		swordSpinner.rotation.x = _swordRoll
	var heat := sin(_swordSwingT * PI) if _swordSwingT < 1 else 0.0
	# BIÇAK HALESİ: imza kartı sayısıyla güçlenir
	var wk = W.W.get(wid)
	if wk:
		var tier: int = JS.i(wk.get("spin", 0)) + JS.i(wk.get("twin", 0)) + JS.i(wk.get("wave", 0)) + JS.i(wk.get("echo", 0)) + JS.i(wk.get("fan", 0))
		if tier > 0:
			var flick := 0.62 + 0.24 * sin(o * 11.3) + 0.14 * sin(o * 27.7)
			var base := minf(0.85, 0.22 + tier * 0.14) * flick + heat * 0.5
			var fh: Array = _sw.flameHex
			var hex: String = fh[2] if tier >= 4 else (fh[1] if tier >= 2 else fh[0])
			for i in swordFlame.get_child_count():
				var ch: MeshInstance3D = swordFlame.get_child(i)
				_op(ch, base * (1.0 if i == 0 else 0.72))
				(ch.material_override as ShaderMaterial).set_shader_parameter("color", Color(hex))
				ch.scale = Vector3(1, 0.85 + 0.3 * sin(o * (8 + i * 5) + i), 1)
			swordFlame.visible = true
			swordFlame.rotation.x = sin(o * 2.6) * 0.22
			swordFlameCore.visible = true
			_op(swordFlameCore, minf(0.95, base * 1.25))
		else:
			swordFlame.visible = false
			swordFlameCore.visible = false
	# RUH YANKISI
	if _echoT < 1:
		_echoT = minf(1.0, _echoT + dt / 0.36)
		var t := _echoT
		var a := maxf(0.06, 2.3 * _sm(minf(1.0, t / 0.7)))
		var segs := maxi(1, mini(TRAIL_SEGS, int(ceil(a / (TAU / TRAIL_SEGS)))))
		swordEcho.mesh = _echo_mesh(segs)
		swordEcho.rotation = Vector3(-PI / 2, 0, -a / 2)
		var k: float = ((W.swingRange if W.swingRange else 110.0) * 0.98) / 110.0
		swordEcho.scale = Vector3(k, k, 1)
		swordEchoGroup.position = Vector3(p.x, 46, p.y)
		swordEchoGroup.rotation.y = -_echoDir
		_op(swordEcho, sin(t * PI) * 0.55)
		swordEchoGroup.visible = true
	else:
		swordEchoGroup.visible = false
	# GİRDAP ŞOK DALGASI
	if _shockT < 1:
		_shockT = minf(1.0, _shockT + dt / 0.5)
		var t := _shockT
		var R: float = (W.swingRange if W.swingRange else 150.0) * 1.3
		for i in shockRings.size():
			var m: MeshInstance3D = shockRings[i]
			var sp := 1.0 if i == 0 else 1.55
			var e := minf(1.0, t * sp)
			var r := R * (0.22 + 1.05 * (1 - (1 - e) * (1 - e)))
			m.position = Vector3(p.x, 22 + i * 3, p.y)
			m.scale = Vector3(r, r, 1)
			_op(m, sin(minf(1.0, e) * PI) * (0.8 if i == 0 else 0.5))
			m.visible = e < 1
	elif shockRings.size() and shockRings[0].visible:
		for m in shockRings: m.visible = false
	# AY KESİĞİ: hilal dalgalar
	var waves: Array = W.waves
	for i in waveGroups.size():
		var grp: Node3D = waveGroups[i]
		var m: MeshInstance3D = waveMeshes[i]
		var w = waves[i] if i < waves.size() else null
		if w == null or w.life <= 0:
			grp.visible = false
			continue
		var k: float = w.life / w.max
		grp.position = Vector3(w.x, 30, w.y)
		grp.rotation.y = -w.dir
		var grow: float = (w.r / 44.0) * (1 + (1 - k) * 0.30)
		m.scale = Vector3(grow, grow, 1)
		_op(m, 0.92 * minf(1.0, k * 1.7))
		grp.visible = true

# ═══════════ KALE PALASI ═══════════
var bladePivot: Node3D
var _bladeLastSwingId := 0
var _bladeSwingT := 1.0
var _bladeInit := false
var _blX := 0.0; var _blY := 58.0; var _blZ := 0.0
var _blVX := 0.0; var _blVY := 0.0; var _blVZ := 0.0
var _blYaw = null

func _build_blade() -> void:
	var blade := _wscene("pala")
	if blade == null: return
	Shd.convert_tree(blade, {"rim": false})
	var inner := Render3D.node()
	inner.add_child(blade)
	inner.position = Vector3(6, 0, 0)
	bladePivot = Render3D.node(S)
	bladePivot.add_child(inner)
	bladePivot.visible = false

func _update_blade(g, dt: float) -> void:
	if bladePivot == null: return
	var W = g.weapons
	var show: bool = _charWeapon == "pala" and W != null and W.lvl("pala") > 0 and not (_handSet and _handId == "pala")
	bladePivot.visible = show
	if not show:
		_bladeInit = false
		return
	var p = g.player
	var ax: float = p.x + 50
	var az: float = p.y + 22
	var ay := 58 + sin(g.time * 1.15) * 7
	if not _bladeInit:
		_bladeInit = true
		_blX = ax; _blZ = az; _blY = ay
		_blVX = 0; _blVZ = 0; _blVY = 0
	var sdt := minf(dt, 0.05)
	var K := 46.0
	var Dd := 9.5
	_blVX += ((ax - _blX) * K - _blVX * Dd) * sdt
	_blVZ += ((az - _blZ) * K - _blVZ * Dd) * sdt
	_blVY += ((ay - _blY) * K - _blVY * Dd) * sdt
	_blX += _blVX * sdt; _blZ += _blVZ * sdt; _blY += _blVY * sdt
	var ddx: float = _blX - p.x
	var ddz: float = _blZ - p.y
	var dd := sqrt(ddx * ddx + ddz * ddz)
	if dd < 34:
		var k := 34 / dd if dd > 0.001 else 1.0
		_blX = p.x + ddx * k; _blZ = p.y + ddz * k
	bladePivot.position = Vector3(_blX, _blY, _blZ)
	var n = W.nearest
	var aimDir: float = atan2(n.y - p.y, n.x - p.x) if n else p.facing
	if W.swingId != _bladeLastSwingId:
		_bladeLastSwingId = W.swingId
		_bladeSwingT = 0.0
	var dur := maxf(0.05, W.swingDur if W.swingDur else 0.18)
	_bladeSwingT = minf(1.0, _bladeSwingT + dt / dur)
	var t := _bladeSwingT
	var sm := t * t * (3 - 2 * t)
	var kick := TAU if W.swingKind == "spin" else PI * 0.62
	var sweep := (1 - sm) * kick
	var want := -aimDir
	if _blYaw == null: _blYaw = want
	var d: float = want - _blYaw
	while d > PI: d -= TAU
	while d < -PI: d += TAU
	_blYaw += d * minf(1, dt * 9)
	bladePivot.rotation = Vector3(-0.30 + sin(g.time * 1.4) * 0.04, _blYaw - sweep, 0.1)

# ═══════════ MAVİ ALEV ═══════════
const FLAME_H := 42.0
var flamePivot: Node3D
var flameFlicker: Node3D
var _flameMats: Array = []
var flameGlow: IMesh
var flameTongues: IMesh
var flameSpill: MeshInstance3D
var _flInit := false
var _flX := 0.0; var _flY := 58.0; var _flZ := 0.0
var _flVX := 0.0; var _flVY := 0.0; var _flVZ := 0.0
var _flYaw := 0.0
var _flCharge := 0.0
var _lastFlameFire := 0
const TONGUE_PH := [0.00, 0.37, 0.62, 0.14, 0.83, 0.49, 0.26]

func _build_flame() -> void:
	flameGlow = _quad_inst("res://assets/fx/glow.png", 4, 3)
	flameTongues = _quad_inst("res://assets/fx/flame_sprite.png", 7, 4)
	flameSpill = Render3D.mesh_node(Geo.plane(FLAME_H * 4.2, FLAME_H * 4.2), _add_mat("res://assets/fx/glow.png", Color("#2f7fe0"), 0.0, false), S)
	flameSpill.rotation.x = -PI / 2
	flameSpill.position.y = 1.6
	flameSpill.visible = false
	var flame := _wscene("alev")
	if flame == null: return
	# ALEV KENDİ IŞIĞINI YAYAR: doku = emissiveMap, şiddet 2,4 (kare başına sürülür)
	_flameMats = Shd.convert_tree(flame, {"rim": false, "metal": 0.0, "rough": 0.45, "lift": 1.0, "emissive_k": 2.4})
	flameFlicker = Render3D.node()
	flameFlicker.add_child(flame)
	var inner := Render3D.node()
	flameFlicker.position.y = -FLAME_H * 0.45
	inner.add_child(flameFlicker)
	inner.position = Vector3(6, 0, 0)
	flamePivot = Render3D.node(S)
	flamePivot.add_child(inner)
	flamePivot.visible = false

func _update_flame(g, dt: float) -> void:
	if flamePivot == null: return
	var W = g.weapons
	var show: bool = _charWeapon == "alev" and W != null and W.lvl("alev") > 0
	# animasyon setli kahraman: süzülen alev yok — alev elden çıkar
	if show and _handSet and W.handPos3 != Vector3.ZERO:
		W.flamePos = Vector2(W.handPos3.x, W.handPos3.z)
		show = false
	flamePivot.visible = show
	if not show:
		_flInit = false
		flameGlow.commit(0); flameTongues.commit(0)
		flameSpill.visible = false
		return
	var p = g.player
	var ax: float = p.x + 50
	var az: float = p.y + 22
	var ay := 54 + sin(g.time * 1.25) * 7
	if not _flInit:
		_flInit = true
		_flX = ax; _flZ = az; _flY = ay
		_flVX = 0; _flVZ = 0; _flVY = 0
	var sdt := 0.05 if dt > 0.05 else dt
	var K := 44.0
	var Dd := 9.0
	_flVX += ((ax - _flX) * K - _flVX * Dd) * sdt
	_flVZ += ((az - _flZ) * K - _flVZ * Dd) * sdt
	_flVY += ((ay - _flY) * K - _flVY * Dd) * sdt
	_flX += _flVX * sdt; _flZ += _flVZ * sdt; _flY += _flVY * sdt
	var ddx: float = _flX - p.x
	var ddz: float = _flZ - p.y
	var dd := sqrt(ddx * ddx + ddz * ddz)
	if dd < 34:
		var k := 34 / dd if dd > 0.001 else 1.0
		_flX = p.x + ddx * k; _flZ = p.y + ddz * k
	flamePivot.position = Vector3(_flX, _flY, _flZ)
	var fwx := cos(_flYaw)
	var fwz := -sin(_flYaw)
	var mx := _flX + fwx * 18
	var mz := _flZ + fwz * 18
	var my := _flY - 10
	W.flamePos.x = mx; W.flamePos.y = mz
	var n = W.nearest
	var aimDir: float = atan2(n.y - p.y, n.x - p.x) if n else p.facing
	var d := -aimDir - _flYaw
	while d > PI: d -= TAU
	while d < -PI: d += TAU
	_flYaw += d * minf(1, dt * 8)
	flamePivot.rotation.y = _flYaw
	var fc: int = W.flameFireCount
	if fc != _lastFlameFire:
		_lastFlameFire = fc
		_flCharge = 1.0
	if _flCharge > 0: _flCharge = maxf(0, _flCharge - dt * 3.4)
	var ch := _flCharge
	var t: float = g.time
	var wob := sin(t * 13.0) * 0.06 + sin(t * 7.3 + 1.7) * 0.04
	var sy := 1 + wob * 1.6 + ch * 0.30
	var sxz := 1 - wob * 0.9 + ch * 0.12
	flameFlicker.scale = Vector3(sxz, sy, sxz)
	flameFlicker.rotation.z = -0.10 - ch * 0.42 + sin(t * 5.1) * 0.05
	var inten := 2.20 + ch * 1.30 + wob * 2.6
	for m in _flameMats: m.set_shader_parameter("emissive_k", inten)
	var H := FLAME_H
	var f1 := 0.70 + 0.20 * sin(t * 12.4) + 0.10 * sin(t * 29.1)
	var f2 := 0.64 + 0.24 * sin(t * 7.9 + 1.1)
	var f3 := 0.56 + 0.18 * sin(t * 4.6 + 2.3)
	var cy := _flY + 2
	_bb(flameGlow, 0, _flX, cy, _flZ, H * 0.80, H * 1.05, 0, (0.38 + ch * 0.42) * f1, (0.62 + ch * 0.24) * f1, 0.86 * f1)
	_bb(flameGlow, 1, _flX, cy, _flZ, H * 1.70, H * 2.00, 0, (0.10 + ch * 0.18) * f2, (0.34 + ch * 0.15) * f2, 0.78 * f2)
	_bb(flameGlow, 2, _flX, cy, _flZ, H * 3.10, H * 3.35, 0, 0.045 * f3, 0.145 * f3, 0.38 * f3)
	var mf := ch * ch
	var ms := 22 + ch * 34
	_bb(flameGlow, 3, mx, my + 4, mz, ms, ms, 0, mf, mf * 0.94, mf * 0.82)
	flameGlow.commit(4)
	var cap := 4 if Quality.stress > 0.6 else 7
	for i in cap:
		var u := fmod(t * 1.45 + TONGUE_PH[i], 1.0)
		var sway := sin(t * 5.3 + i * 2.1) * (4 + u * 10)
		var w := H * (0.40 - u * 0.20) * (1 + sin(t * 17 + i * 3.7) * 0.12)
		var hh := H * (0.74 - u * 0.30)
		var a := (1 - u) * (0.50 + ch * 0.45) * (u / 0.14 if u < 0.14 else 1.0)
		_bb(flameTongues, i, _flX + sway * 0.45 + fwx * 5, _flY - H * 0.26 + u * H * 1.10, _flZ + sway * 0.45 + fwz * 5,
			w, hh, sin(t * 3.1 + i) * 0.14, a * 0.52, a * 0.84, a)
	flameTongues.commit(cap)
	flameSpill.visible = true
	flameSpill.position = Vector3(_flX, 1.6, _flZ)
	_op(flameSpill, (0.11 + wob * 0.45 + ch * 0.10) * 0.45)      # çizgi roman: zemin parıltısı hafif

# ═══════════ KAPTAN TOPU ═══════════
var cannonPivot: Node3D
var cannonInner: Node3D
var cannonSpinner: Node3D
var cannonMuzzle: Node3D
var cannonFlash: Node3D
var _caInit := false
var _caX := 0.0; var _caY := 54.0; var _caZ := 0.0
var _caVX := 0.0; var _caVY := 0.0; var _caVZ := 0.0
var _caYaw := 0.0
var _caKick := 0.0
var _lastCannonFire := 0
var _lastBroadside := 0

func _build_cannon() -> void:
	var gun := _wscene("topatar")
	if gun == null: return
	Shd.convert_tree(gun, {"rim": false})
	var LEN := 46.0
	var barrelLen := float(r3.MODELS.weapons.topatar.get("barrelLen", 46))
	cannonSpinner = Render3D.node()
	cannonSpinner.add_child(gun)
	cannonMuzzle = Render3D.node(cannonSpinner)
	cannonMuzzle.position = Vector3(barrelLen * 1.02, 0, 0)
	cannonFlash = Render3D.node(cannonMuzzle)
	for i in 2:
		var m := Render3D.mesh_node(Geo.plane(LEN * 0.85, LEN * 0.6), _add_mat("res://assets/fx/soft_blob.png", Color("#fff0c0") if i == 0 else Color("#ff8a3c"), 0.0), cannonFlash)
		m.position = Vector3(LEN * 0.26, 0, 0)
		m.rotation.x = i * PI / 2
	cannonFlash.visible = false
	cannonInner = Render3D.node()
	cannonInner.add_child(cannonSpinner)
	cannonInner.position = Vector3(6, 0, 0)
	cannonPivot = Render3D.node(S)
	cannonPivot.add_child(cannonInner)
	cannonPivot.visible = false

func _update_cannon(g, dt: float) -> void:
	if cannonPivot == null: return
	var W = g.weapons
	var show: bool = _charWeapon == "topatar" and W != null and W.lvl("topatar") > 0
	# animasyon setli kahraman: süzülen top yok — gülle eldeki tüfekten çıkar
	if show and _handSet and W.handPos3 != Vector3.ZERO:
		W.cannonPos = Vector2(W.handPos3.x, W.handPos3.z)
		var nn = W.nearest
		if nn: W.cannonAim = -atan2(nn.y - W.handPos3.z, nn.x - W.handPos3.x)
		show = false
	cannonPivot.visible = show
	if not show:
		_caInit = false
		cannonFlash.visible = false
		return
	var p = g.player
	var ax: float = p.x + 50
	var az: float = p.y + 22
	var ay := 54 + sin(g.time * 1.05) * 6
	if not _caInit:
		_caInit = true
		_caX = ax; _caZ = az; _caY = ay
		_caVX = 0; _caVZ = 0; _caVY = 0
	var sdt := 0.05 if dt > 0.05 else dt
	var K := 40.0
	var Dd := 8.6
	_caVX += ((ax - _caX) * K - _caVX * Dd) * sdt
	_caVZ += ((az - _caZ) * K - _caVZ * Dd) * sdt
	_caVY += ((ay - _caY) * K - _caVY * Dd) * sdt
	_caX += _caVX * sdt; _caZ += _caVZ * sdt; _caY += _caVY * sdt
	var ddx: float = _caX - p.x
	var ddz: float = _caZ - p.y
	var dd := sqrt(ddx * ddx + ddz * ddz)
	if dd < 34:
		var k := 34 / dd if dd > 0.001 else 1.0
		_caX = p.x + ddx * k; _caZ = p.y + ddz * k
	cannonPivot.position = Vector3(_caX, _caY, _caZ)
	var n = W.nearest
	var aimDir: float = atan2(n.y - _caZ, n.x - _caX) if n else p.facing
	var d := -aimDir - _caYaw
	while d > PI: d -= TAU
	while d < -PI: d += TAU
	_caYaw += d * minf(1, dt * 9)
	cannonPivot.rotation.y = _caYaw
	var fc: int = W.cannonFireCount
	if fc != _lastCannonFire:
		_lastCannonFire = fc
		var bs: int = W.cannonBroadside
		var big := bs != _lastBroadside
		if big: _lastBroadside = bs
		_caKick = 1.8 if big else 1.0
	if _caKick > 0: _caKick = maxf(0, _caKick - dt * 6.5)
	var kick := _caKick
	cannonSpinner.position.x = -kick * 7
	cannonInner.rotation = Vector3(sin(g.time * 1.2) * 0.05, 0, 0.06 + kick * 0.40 + sin(g.time * 1.6) * 0.04)
	var on := kick > 0.42
	cannonFlash.visible = on
	if on:
		var a := minf(1.0, (kick - 0.42) * 2.2 + 0.3)
		var s := 0.7 + kick * 0.55
		for i in cannonFlash.get_child_count():
			var ch: MeshInstance3D = cannonFlash.get_child(i)
			_op(ch, (0.95 if i == 0 else 0.6) * a)
			ch.scale = Vector3(s, s, 1)
		cannonFlash.rotation.x = g.time * 9
	# NAMLU UCUNUN GERÇEK DÜNYA KONUMU → weapons.fireGun buradan ateşler
	var mp := cannonMuzzle.global_position
	W.cannonPos.x = mp.x; W.cannonPos.y = mp.z
	W.cannonAim = _caYaw

# ═══════════ GÖK KILICI (Gece Kraliçesi) ═══════════
var judgeGroup: Node3D
var _judgeCore: Array = []
var _judgeGlow: Array = []
var judgeRings: Array = []
var _judgeT := 1.0
var _judgeX := 0.0
var _judgeZ := 0.0

func _build_judgement() -> void:
	judgeGroup = Render3D.node(S)
	var mk := func(w: float, h: float, hex: String) -> MeshInstance3D:
		var m := Render3D.mesh_node(Geo.plane(w, h), _add_mat("res://assets/fx/beam.png", Color(hex), 0.0), null)
		m.position.y = h / 2
		return m
	_judgeCore = [mk.call(22, 400, "#eaf6ff"), mk.call(22, 400, "#eaf6ff")]
	_judgeGlow = [mk.call(78, 400, "#7f9cff"), mk.call(78, 400, "#7f9cff")]
	_judgeCore[1].rotation.y = PI / 2
	_judgeGlow[1].rotation.y = PI / 2
	for i in 2: judgeGroup.add_child(_judgeGlow[i])
	for i in 2: judgeGroup.add_child(_judgeCore[i])
	judgeGroup.visible = false
	for i in 2:
		var m := Render3D.mesh_node(Geo.plane(1, 1), _add_mat("res://assets/fx/shock.png", Color("#dfeeff") if i == 0 else Color("#9a8cff"), 0.0), S)
		m.rotation.x = -PI / 2
		m.visible = false
		judgeRings.append(m)

func spawn_judgement(x: float, y: float) -> void:
	_judgeX = x; _judgeZ = y
	_judgeT = 0.0

func _update_judgement(dt: float) -> void:
	if _judgeT >= 1:
		if judgeGroup.visible:
			judgeGroup.visible = false
			judgeRings[0].visible = false
			judgeRings[1].visible = false
		return
	_judgeT = minf(1.0, _judgeT + dt / 0.62)
	var t := _judgeT
	judgeGroup.position = Vector3(_judgeX, 0, _judgeZ)
	judgeGroup.visible = true
	var drop := minf(1.0, t / 0.22)
	var fade := 1.0 if t < 0.22 else maxf(0, 1 - (t - 0.22) / 0.78)
	var stretch := 0.25 + 0.75 * (drop * drop * (3 - 2 * drop))
	for i in 2:
		var c: MeshInstance3D = _judgeCore[i]
		var gl: MeshInstance3D = _judgeGlow[i]
		c.scale = Vector3(0.8 + 0.4 * fade, stretch, 1)
		gl.scale = Vector3(1 + 0.5 * (1 - fade), stretch, 1)
		_op(c, 0.95 * fade)
		_op(gl, 0.45 * fade * fade)
	for i in 2:
		var m: MeshInstance3D = judgeRings[i]
		var sp := 1.5 if i == 0 else 2.4
		var e := minf(1.0, t * sp)
		var r := 240 * (0.16 + 0.9 * (1 - (1 - e) * (1 - e)))
		m.position = Vector3(_judgeX, 20 + i * 3, _judgeZ)
		m.scale = Vector3(r, r, 1)
		_op(m, sin(minf(1.0, e) * PI) * (0.85 if i == 0 else 0.5))
		m.visible = e < 1

# ═══════════ ŞİMŞEK KIRIĞI ═══════════
var shardPivot: Node3D
var shardInner: Node3D
var shardSpinner: Node3D
var shardGlow: IMesh
var shardArcs: IMesh
var shardSpill: MeshInstance3D
var _shArcs: Array = []
var _shBlink := 1.0
var _shBlinkT := 0.0
var _shOrbit := randf() * TAU
var _shX := 0.0; var _shY := 58.0; var _shZ := 0.0
var _shVX := 0.0; var _shVY := 0.0; var _shVZ := 0.0
var _shInit := false
var _shYaw := 0.0
var _lastSimsekFire := 0
var _shCharge := 0.0

func _build_shard() -> void:
	shardGlow = _quad_inst("res://assets/fx/glow.png", 4, 3)
	shardArcs = _quad_inst("res://assets/fx/bolt_2.png", 6, 4)
	for i in 6: _shArcs.append({"t": -1.0, "max": 0.08, "ang": 0.0, "rad": 14.0, "len": 34.0, "tilt": 0.0})
	shardSpill = Render3D.mesh_node(Geo.plane(150, 150), _add_mat("res://assets/fx/glow.png", Color("#4aa6ff"), 0.0, false), S)
	shardSpill.rotation.x = -PI / 2
	shardSpill.position.y = 1.6
	shardSpill.visible = false
	var shard := _wscene("simsek")
	if shard == null: return
	Shd.convert_tree(shard, {"rim": false, "metal": 0.2, "rough": 0.35, "emissive": Color("#2a4a6e"), "emissive_k": 1.2, "keep_emap": false})
	shardSpinner = Render3D.node()
	shardSpinner.add_child(shard)
	shardInner = Render3D.node()
	shardInner.add_child(shardSpinner)
	shardPivot = Render3D.node(S)
	shardPivot.add_child(shardInner)
	shardPivot.visible = false

func _update_shard(g, dt: float) -> void:
	if shardPivot == null: return
	var W = g.weapons
	var show: bool = _charWeapon == "simsek" and W != null and W.lvl("simsek") > 0
	# animasyon setli kahraman: süzülen kristal yok — şimşek elden çıkar (simsekPos eli izler)
	if show and _handSet: show = false
	shardPivot.visible = show
	if not show:
		shardGlow.commit(0); shardArcs.commit(0)
		shardSpill.visible = false
		return
	var p = g.player
	_shOrbit += dt
	var o := _shOrbit
	var ax: float = p.x + 48
	var az: float = p.y + 20
	var ay := 60 + sin(o * 1.3) * 8
	if not _shInit:
		_shInit = true
		_shX = ax; _shZ = az; _shY = ay
	var sdt := 0.05 if dt > 0.05 else dt
	var K := 50.0
	var Dd := 10.0
	_shVX += ((ax - _shX) * K - _shVX * Dd) * sdt
	_shVZ += ((az - _shZ) * K - _shVZ * Dd) * sdt
	_shVY += ((ay - _shY) * K - _shVY * Dd) * sdt
	_shX += _shVX * sdt; _shZ += _shVZ * sdt; _shY += _shVY * sdt
	# animasyon setli Fırtına Kızı: kristal yok, şimşek avucunda çatırdar (çıkış = el)
	var hand := _handSet and handSrc != null and is_instance_valid(handSrc)
	var hk := 1.0
	if hand:
		var hp := handSrc.global_position
		_shX = hp.x; _shY = hp.y; _shZ = hp.z
		_shVX = 0; _shVY = 0; _shVZ = 0
		hk = 0.5
	shardInner.visible = not hand
	shardPivot.position = Vector3(_shX, _shY, _shZ)
	_shYaw += dt * 1.4
	shardInner.rotation.y = _shYaw
	shardSpinner.rotation.z = sin(o * 2.1) * 0.18
	W.simsekPos.x = _shX; W.simsekPos.y = _shZ
	var fc: int = W.simsekFireCount
	var burst := false
	if fc != _lastSimsekFire:
		_lastSimsekFire = fc
		_shCharge = 1.0
		burst = true
	if _shCharge > 0: _shCharge = maxf(0, _shCharge - dt * 3.2)
	var ch := _shCharge
	_shBlinkT -= dt
	if _shBlinkT <= 0:
		_shBlinkT = 0.04 + randf() * 0.05
		_shBlink = 0.66 + randf() * 0.52
	var bl := _shBlink
	var cy := _shY
	_bb(shardGlow, 0, _shX, cy, _shZ, 27 * hk, 27 * hk, 0, (0.40 + ch * 0.38) * bl, (0.62 + ch * 0.22) * bl, 0.86 * bl)
	_bb(shardGlow, 1, _shX, cy, _shZ, 62 * hk, 62 * hk, 0, (0.10 + ch * 0.18) * bl, (0.30 + ch * 0.18) * bl, 0.70 * bl)
	_bb(shardGlow, 2, _shX, cy, _shZ, 124 * hk, 124 * hk, 0, 0.04 * bl, 0.13 * bl, 0.34 * bl)
	var mf := ch * ch
	_bb(shardGlow, 3, _shX, cy, _shZ, (48 + ch * 66) * hk, (48 + ch * 66) * hk, 0, mf * 0.55, mf * 0.72, mf * 0.90)
	shardGlow.commit(4)
	var cap := 3 if Quality.stress > 0.6 else _shArcs.size()
	var ac := 0
	for i in cap:
		var s: Dictionary = _shArcs[i]
		s.t -= dt
		if burst:
			s.ang = randf() * 6.2831
			s.len = 30 + randf() * 26
			s.rad = 12 + randf() * 20
			s.tilt = s.ang + (1.5708 if randf() < 0.5 else 0.0) + (randf() - 0.5) * 1.0
			s.max = 0.09 + randf() * 0.06
			s.t = s.max
		elif s.t <= -0.02:
			s.ang = randf() * 6.2831
			s.len = 15 + randf() * 22
			s.rad = 9 + randf() * 17
			s.tilt = s.ang + (1.5708 if randf() < 0.5 else 0.0) + (randf() - 0.5) * 1.0
			s.max = 0.05 + randf() * 0.08
			s.t = s.max + randf() * 0.14
		if s.t <= 0 or s.t > s.max: continue
		var k: float = s.t / s.max
		_bb(shardArcs, ac, _shX + cos(s.ang) * s.rad * hk, _shY + sin(s.ang) * s.rad * 0.9 * hk, _shZ, s.len * hk, s.len * 0.34 * hk, s.tilt, k * 0.48, k * 0.68, k * 0.86)
		ac += 1
	shardArcs.commit(ac)
	if burst:
		var n := mini(7, maxi(2, Quality.budget("particles") >> 6))
		for i in n:
			var a := randf() * 6.2831
			var sp := 70 + randf() * 120
			g.pools.particles.take().setup(_shX, _shZ, cos(a) * sp, sin(a) * sp * 0.7, 0.26, 2.2, "#ffffff" if i % 3 == 0 else "#9fdcff", 0.94, -30, true)
	shardSpill.visible = true
	shardSpill.position = Vector3(_shX, 1.6, _shZ)
	_op(shardSpill, (0.07 + bl * 0.05 + ch * 0.14) * 0.45)

# ═══════════ ZİNCİR YILDIRIM KAVİSİ + FIRTINA ═══════════
var boltArcs: Array = []
var _boltArcTexs: Array = []
var _boltArcNext := 0
var stormBolt: Node3D
var _stormMeshes: Array = []
var stormRings: Array = []
var _stormT := 1.0
var _stormX := 0.0
var _stormY := 0.0

func _build_arcs() -> void:
	_boltArcTexs = [r3.tex("res://assets/fx/comic/bolt_1.png"), r3.tex("res://assets/fx/comic/bolt_2.png"), r3.tex("res://assets/fx/comic/bolt_3.png")]
	for i in 10:
		var mat: ShaderMaterial = Shd.comic("res://assets/fx/bolt_%d.png" % (i % 3 + 1), Color("#9fdcff"), 0.0, 5)
		var mesh := Render3D.mesh_node(Geo.plane(1, 1), mat, S)
		mesh.visible = false
		boltArcs.append({"mesh": mesh, "life": 0.0, "max": 0.22, "x1": 0.0, "y1": 0.0, "x2": 0.0, "y2": 0.0})
	stormBolt = Render3D.node(S)
	var sp1 := Render3D.mesh_node(Geo.plane(20, 340), _add_mat("", Color("#dff3ff"), 0.0), stormBolt)
	var sp2 := Render3D.mesh_node(Geo.plane(20, 340), _add_mat("", Color("#dff3ff"), 0.0), stormBolt)
	sp2.rotation.y = PI / 2
	sp1.position.y = 150; sp2.position.y = 150
	_stormMeshes = [sp1, sp2]
	stormBolt.visible = false
	for i in 2:
		var m := Render3D.mesh_node(Geo.plane(1, 1), _add_mat("res://assets/fx/shock.png", Color("#dfeeff") if i == 0 else Color("#9fd0ff"), 0.0), S)
		m.rotation.x = -PI / 2
		m.visible = false
		stormRings.append(m)

func spawn_lightning_arc(x1: float, y1: float, x2: float, y2: float) -> void:
	var slot: Dictionary = boltArcs[_boltArcNext]
	_boltArcNext = (_boltArcNext + 1) % boltArcs.size()
	slot.x1 = x1; slot.y1 = y1; slot.x2 = x2; slot.y2 = y2; slot.life = slot.max
	(slot.mesh.material_override as ShaderMaterial).set_shader_parameter("map", _boltArcTexs[randi() % _boltArcTexs.size()])

func spawn_storm_strike(x: float, y: float) -> void:
	_stormX = x; _stormY = y; _stormT = 0.0

func _update_arcs(dt: float) -> void:
	for a in boltArcs:
		var mesh: MeshInstance3D = a.mesh
		if a.life <= 0:
			if mesh.visible: mesh.visible = false
			continue
		a.life -= dt
		var k: float = maxf(0.0, a.life / a.max)
		var dx: float = a.x2 - a.x1
		var dy: float = a.y2 - a.y1
		var dist := maxf(1.0, sqrt(dx * dx + dy * dy))
		mesh.position = Vector3((a.x1 + a.x2) / 2, 40 + sin(k * 30) * 3, (a.y1 + a.y2) / 2)
		mesh.rotation = Vector3(0, atan2(-dy, dx), 0)
		mesh.scale = Vector3(dist, 26, 1)
		_op(mesh, minf(1.0, k * 4) * 0.95)
		mesh.visible = true
	if _stormT < 1:
		_stormT = minf(1.0, _stormT + dt / 0.4)
		var t := _stormT
		var flick := 1.0 if t < 0.5 else (0.4 + sin(t * 60) * 0.3)
		stormBolt.position = Vector3(_stormX, 0, _stormY)
		for m in _stormMeshes: _op(m, (1 - t) * 0.9 * maxf(0, flick))
		stormBolt.visible = true
		for i in stormRings.size():
			var m: MeshInstance3D = stormRings[i]
			var sp := 1.0 if i == 0 else 1.5
			var e := minf(1.0, t * sp)
			var rr := 140 * (0.2 + 1.1 * (1 - (1 - e) * (1 - e)))
			m.position = Vector3(_stormX, 22 + i * 3, _stormY)
			m.scale = Vector3(rr, rr, 1)
			_op(m, sin(minf(1.0, e) * PI) * (0.85 if i == 0 else 0.5))
			m.visible = e < 1
	elif stormBolt.visible:
		stormBolt.visible = false
		for m in stormRings: m.visible = false
