class_name HeroAnim
extends RefCounted
## Animasyon setli kahraman (meta: heroes.<id>.anims) — AnimationTree ile yumuşak geçişli
## durma ↔ koşu karışımı + saldırı katmanı:
##   • koşarken saldırı yalnız gövdenin üstüne (omurga, kollar, baş) bindirilir, bacaklar koşmaya devam eder
##   • dururken saldırı tüm bedenle oynar; yürümeye başlanırsa yumuşakça söner
## Klipler yerinde oynatılır: kalçanın yatay kayması atılır (dikey sekme kalır), saldırı kesitinde
## öne adım 'step' payıyla korunur.
## Eşleme (oynanış değişmez): silahın atış aralığı ölçülür, bir sonraki atış tahmin edilip hazırlık
## hareketi önceden başlar → klipteki vuruş/bırakma anı (release) tam atış karesine denk gelir.
## Tahmin tutmazsa (ilk atış, hız değişimi) klip bırakma anının hemen öncesinden oynatılır.
## Kafa dengeleyici: kliplerin yana yatık baş duruşu dünya dikeyine göre düzeltilir.

const UPPER := ["Spine", "Spine01", "Spine02", "neck", "Head", "head_end", "headfront",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "LeftHand_End",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand", "RightHand_End"]

var tree: AnimationTree
var sk: Skeleton3D
var moveB := 0.0             # 0 durma … 1 koşu (yumuşatılmış)
var throwT := -1.0           # saldırı başından beri geçen süre (−1: saldırı yok)
var throwLen := 0.5          # saldırının oyun süresi (sn)
var releaseT := 0.25         # bırakma anı (sn, saldırı başından)
var fullBody := false        # bu saldırı tüm bedenle mi
var aimTwist := 0.0          # (kaldırıldı: gövde burulmaz — yalnız ölçüm çıktısında)
## koşarken üst gövde saldırısı yalnız hedef bu koninin içindeyse oynar (rad, ±65°); hedef yanda/
## arkadaysa kahraman koşusunu bozmaz, mermi elden çıkar (Hades gibi: kol savrulmaz, gövde burulmaz)
const FULL_CLIPS := ["Right_Hand_Sword_Slash", "Charged_Slash", "Heavy_Hammer_Swing", "Reaping_Swing",
	"Charged_Upward_Slash", "Thrust_Slash", "Charged_Ground_Slam", "Skill_03"]
const MOVE_CONE := 1.13
var _rel := 0.0              # hedefin gövdeye göre açısı (son kare)
var atk: Array = []          # [{len, rel, rate, name}] — kesilmiş klip süreleri (klip saniyesi)
var cur := 0                 # sıradaki saldırı klibi
var lastAtk := {}            # en son başlayan saldırı (çizici savuruş yönünü buradan okur)
var _spine: Array = []       # burulma kemikleri [kemik, pay]
var _bt := 0.0
var _nu: Array = []          # üst gövde saldırı yuvaları (2)
var _nf: Array = []          # tam beden saldırı yuvaları (2)
var _slotU := 0
var _slotF := 0
# eşleme
var _since := 99.0           # son atıştan beri (sn)
var _interval := 0.0         # ölçülen atış aralığı (0: henüz yok)
var _pend := false           # tahminle başlatılmış, atışı bekleyen saldırı
var _pendT := 0.0
var _rate := 1.0             # oynayan saldırının hızı
# kafa
var _head := -1
var _armRef := {}            # cübbeli kahraman: kol kemiği → bekleme duruşundaki yerel dönüş (sınır referansı)
var _armMax := 0.0           # armMax (°): kol bu açıdan fazla açılmaz — cübbe/kol yeni ağırlıkları yana gerilmesin
var _bindB := {}             # kemik → derinin bağlama duruşundaki küresel yönelimi (dik, ileri bakan)
var _chest := -1
var _fwdS := Vector3.BACK
var _neck := -1
var _right := Vector3.RIGHT
var _upS := Vector3.UP
var headW := 0.85
var _armDown := 0.0          # armDown (°): saldırı dışında üst kol dikeyden en fazla bu kadar açılır (0: kapalı)

## false: Meshy saldırı klipleri oynatılmaz, silah elde tutulmaz — kahraman yalnız bekleme/koşu
## animasyonlarını kullanır, silahlar eskisi gibi yanında süzülür
const ATTACKS := false

func setup(inst: Node3D, ap: AnimationPlayer, skel: Skeleton3D, cfg: Dictionary, _fire_delay := 0.0) -> bool:
	sk = skel
	var src := func(n: String) -> Animation: return ap.get_animation(n) if ap.has_animation(n) else null
	var idle: Animation = src.call(str(cfg.get("idle", "")))
	var run: Animation = src.call(str(cfg.get("run", "")))
	var list: Array = cfg.get("attacks", [])
	if list.is_empty() and cfg.has("throw"): list = [cfg.throw]
	if idle == null or run == null or list.is_empty() or sk == null: return false
	var hips := sk.find_bone("Hips")
	var rest: Vector3 = sk.get_bone_rest(hips).origin if hips >= 0 else Vector3.ZERO
	# kalça konum izleri iskelet uzayında; dünya "yukarı"sı ve modelin ileri yönü o uzayda
	var rel: Transform3D = inst.global_transform.affine_inverse() * sk.global_transform
	var up := (rel.basis.inverse() * Vector3.UP).normalized()
	var fwd := (rel.basis.inverse() * Vector3(0, 0, 1)).normalized()
	_upS = up
	_right = up.cross(fwd).normalized()
	headW = float(cfg.get("headFix", 0.85))
	_armDown = deg_to_rad(float(cfg.get("armDown", 0.0)))
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _inplace(idle, 0.0, idle.length, rest, up, 0.0, true))
	# pelerinli/cübbeli kahramanlar: koşuda bacak açısı ve öne eğilme yumuşatılır
	# (etek/pelerin bacağa bağlı ağırlıklarla savrulup bozulmasın)
	var damp := {}
	var la := float(cfg.get("legAmp", 1.0))
	var sa := float(cfg.get("leanAmp", 1.0))
	# sönüm hedefi: bekleme klibinin ilk karesi (düğüm rest'i bazı GLB'lerde dik değil)
	var idleQ := func(bn: String, b: int) -> Quaternion:
		for ti in idle.get_track_count():
			if idle.track_get_type(ti) == Animation.TYPE_ROTATION_3D and str(idle.track_get_path(ti).get_concatenated_subnames()) == bn:
				return idle.rotation_track_interpolate(ti, 0.0)
		return sk.get_bone_rest(b).basis.get_rotation_quaternion()
	if la < 0.999:
		for bn in ["LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg", "LeftFoot", "RightFoot"]:
			var b := sk.find_bone(bn)
			if b >= 0: damp[bn] = [idleQ.call(bn, b), la]
	if sa < 0.999:
		# kalça da: koşudaki öne devrilme kalçadan gelir; etek/cüppe kalçaya bağlı olduğundan
		# kalça eğildikçe arkaya çarşaf gibi açılıyordu
		for bn in ["Hips", "Spine", "Spine01", "Spine02", "neck", "Head"]:
			var b := sk.find_bone(bn)
			if b >= 0: damp[bn] = [idleQ.call(bn, b), sa]
	# cübbeli kahramanlar: koşuda kol salınımı bekleme duruşuna yaklaştırılır — Meshy cübbeyi
	# ellere de bağlar; kollar geniş savrulunca etek kanat gibi açılıyordu
	var aa := float(cfg.get("armAmp", 1.0))
	if aa < 0.999:
		for ti in idle.get_track_count():
			if idle.track_get_type(ti) != Animation.TYPE_ROTATION_3D: continue
			var bn := str(idle.track_get_path(ti).get_concatenated_subnames())
			if bn.contains("Shoulder") or bn.ends_with("Arm") or bn.ends_with("Hand"):
				damp[bn] = [idle.rotation_track_interpolate(ti, 0.0), aa]
	lib.add_animation("run", _inplace(run, 0.0, run.length, rest, up, 0.0, true, -1.0, -1.0, damp))
	for i in list.size():
		var th: Dictionary = list[i]
		var a: Animation = src.call(str(th.get("clip", "")))
		if a == null: continue
		var a0 := float(th.get("from", 0.0))
		var a1 := float(th.get("to", a.length))
		# then [klip, baş, son]: ikinci klip ardına eklenir (ör. ok çekme + bırakma); release birleşik zamanda
		var thn: Array = th.get("then", [])
		if thn.size() == 3 and src.call(str(thn[0])) != null:
			a = _concat(a, a0, a1, src.call(str(thn[0])), float(thn[1]), float(thn[2]))
			a0 = 0.0
			a1 = a.length
		var nm := "a%d" % atk.size()
		var cut: Array = th.get("cut", [])
		var c0 := float(cut[0]) if cut.size() == 2 else a1
		var c1 := float(cut[1]) if cut.size() == 2 else a1
		lib.add_animation(nm, _inplace(a, a0, a1, rest, up, float(th.get("step", 0.4)), false, c0, c1))
		var relT := float(th.get("release", (a0 + a1) * 0.5))
		if relT > c1: relT -= c1 - c0
		atk.append({"name": nm, "len": a1 - a0 - (c1 - c0), "rel": relT - a0,
			"rate": float(th.get("rate", 1.0)), "sweep": float(th.get("sweep", 1.0)),
			"yaw": deg_to_rad(float(th.get("yaw", 0.0))),
			"full": bool(th.get("full", FULL_CLIPS.has(str(th.get("clip", "")))))})
	if atk.is_empty(): return false
	if ap.has_animation_library("hv"): ap.remove_animation_library("hv")
	ap.add_animation_library("hv", lib)
	ap.active = false
	# düğüm ağacı: idle/run → loco(Blend2) → osu0 → osu1 (üst gövde saldırısı) → osf0 → osf1 (tam beden) → çıkış
	# saldırı kolları: klip → seek (bırakma anına atlama) → hız → OneShot
	# her katmanda iki yuva sırayla kullanılır: önceki saldırı bitmeden yenisi başlarsa yeni klip
	# eskisinin üzerine yumuşakça biner (tek yuvada klip anında değişip kol tek karede savruluyordu)
	var bt := AnimationNodeBlendTree.new()
	var n_idle := AnimationNodeAnimation.new(); n_idle.animation = &"hv/idle"
	var n_run := AnimationNodeAnimation.new(); n_run.animation = &"hv/run"
	var ts_run := AnimationNodeTimeScale.new()
	var loco := AnimationNodeBlend2.new()
	loco.sync = false
	bt.add_node("idle", n_idle, Vector2(0, 0))
	bt.add_node("run", n_run, Vector2(0, 120))
	bt.add_node("ts_run", ts_run, Vector2(150, 120))
	bt.add_node("loco", loco, Vector2(300, 60))
	bt.connect_node("ts_run", 0, "run")
	bt.connect_node("loco", 0, "idle")
	bt.connect_node("loco", 1, "ts_run")
	# üst gövde süzgeci: saldırı klibindeki iz yollarından (kemik adına göre; parmaklar dahil)
	var tl: Animation = lib.get_animation("a0")
	var prev := "loco"
	for L in ["u", "f"]:
		for k in 2:
			var na := AnimationNodeAnimation.new(); na.animation = &"hv/a0"
			var os := AnimationNodeOneShot.new()
			if L == "u":
				os.filter_enabled = true
				os.fadein_time = 0.18; os.fadeout_time = 0.34
				for i in tl.get_track_count():
					var pth := tl.track_get_path(i)
					var bn := str(pth.get_concatenated_subnames())
					if UPPER.has(bn) or bn.begins_with("LeftHand") or bn.begins_with("RightHand"):
						os.set_filter_path(pth, true)
				_nu.append(na)
			else:
				os.fadein_time = 0.18; os.fadeout_time = 0.3
				_nf.append(na)
			os.fadein_curve = _ease(); os.fadeout_curve = _ease()
			var sfx := "%s%d" % [L, k]
			var y := 240 + (k + (2 if L == "f" else 0)) * 120
			bt.add_node("t" + sfx, na, Vector2(150, y))
			bt.add_node("sk_" + sfx, AnimationNodeTimeSeek.new(), Vector2(300, y))
			bt.add_node("ts_" + sfx, AnimationNodeTimeScale.new(), Vector2(450, y))
			bt.add_node("os" + sfx, os, Vector2(600 + 150 * (k + (2 if L == "f" else 0)), 60))
			bt.connect_node("sk_" + sfx, 0, "t" + sfx)
			bt.connect_node("ts_" + sfx, 0, "sk_" + sfx)
			bt.connect_node("os" + sfx, 0, prev)
			bt.connect_node("os" + sfx, 1, "ts_" + sfx)
			prev = "os" + sfx
	bt.connect_node("output", 0, prev)
	tree = AnimationTree.new()
	tree.tree_root = bt
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.get_parent().add_child(tree)
	tree.root_node = tree.get_path_to(ap.get_node(ap.root_node))
	tree.anim_player = tree.get_path_to(ap)
	tree.set("parameters/ts_run/scale", float(cfg.get("runRate", 1.0)))
	tree.set("parameters/loco/blend_amount", 0.0)
	tree.active = true
	tree.advance(0.0)
	for bn in [["Spine", 0.3], ["Spine01", 0.35], ["Spine02", 0.35]]:
		var b := sk.find_bone(bn[0])
		if b >= 0: _spine.append([b, bn[1]])
	_head = sk.find_bone("Head")
	_neck = sk.find_bone("neck")
	# dik baş referansı derinin bağlama (bind) duruşundan: Meshy GLB'lerinde düğüm rest'i bağlama
	# duruşuyla aynı değil (baş 60°'ye kadar eğik çıkabiliyor)
	var bind := {}
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var skn: Skin = (mi as MeshInstance3D).skin
		if skn == null: continue
		for i in skn.get_bind_count():
			var bb := skn.get_bind_bone(i)
			if bb < 0: bb = sk.find_bone(str(skn.get_bind_name(i)))
			if bb >= 0 and not bind.has(bb): bind[bb] = skn.get_bind_pose(i).affine_inverse().basis
		if not bind.is_empty(): break
	_chest = sk.find_bone("Spine02")
	if _chest < 0: _chest = sk.find_bone("Spine01")
	for b in [_head, _neck, _chest]:
		if b < 0: continue
		# referans: bekleme klibinin ilk karesindeki doğal duruş (klip baş/boynu dik ve ileri
		# bakar). Bağlama duruşu bazı GLB'lerde (yeniden bağlanan klipler) başı öne 60-90°
		# düşürüyordu → yüz yerine tepe görünüyordu. Bağlama yalnızca yedek.
		var ip := sk.get_bone_global_pose(b).basis.orthonormalized()
		_bindB[b] = ip if ip.determinant() > 0.5 else (bind.get(b, sk.get_bone_global_rest(b).basis) as Basis).orthonormalized()
	_fwdS = fwd
	_armMax = deg_to_rad(float(cfg.get("armMax", 50.0 if float(cfg.get("armAmp", 1.0)) < 0.999 else 0.0)))
	if _armMax > 0.0:
		var ia: Animation = lib.get_animation("idle")
		for ti in ia.get_track_count():
			if ia.track_get_type(ti) != Animation.TYPE_ROTATION_3D: continue
			var bn := str(ia.track_get_path(ti).get_concatenated_subnames())
			if bn in ["LeftArm", "RightArm", "LeftShoulder", "RightShoulder"]:
				var b := sk.find_bone(bn)
				if b >= 0: _armRef[b] = ia.rotation_track_interpolate(ti, 0.0)
	return true

static func _ease() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0), 0, 0)
	c.add_point(Vector2(1, 1), 0, 0)
	return c

## kesit + yerinde: [a0, a1] aralığı 0'dan başlar; kalça konumu = dinlenme + dikey bileşen
## (+ isteğe bağlı öne adımın 'step' payı, kesitin başına göre)
## cut [c0, c1]: klibin ortasındaki bekleme (ör. uzatılmış kolun asılı kaldığı an) çıkarılır;
## iki uçtaki pozlar benzer seçilir → dikiş görünmez
static func _inplace(src: Animation, a0: float, a1: float, rest: Vector3, up: Vector3, step: float, loop: bool, c0 := -1.0, c1 := -1.0, damp := {}) -> Animation:
	var an := Animation.new()
	if c0 < 0.0 or c1 <= c0: c0 = a1; c1 = a1
	var gap := c1 - c0
	var L := maxf(0.05, a1 - a0 - gap)
	an.length = L
	an.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var hips_v0 = null
	for t in src.get_track_count():
		var ty := src.track_get_type(t)
		if ty != Animation.TYPE_POSITION_3D and ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_SCALE_3D: continue
		var pth := src.track_get_path(t)
		var bname := str(pth.get_concatenated_subnames())
		var is_hips: bool = bname == "Hips" and ty == Animation.TYPE_POSITION_3D
		var dmp: Array = damp.get(bname, []) if ty == Animation.TYPE_ROTATION_3D else []
		var nt := an.add_track(ty)
		an.track_set_path(nt, pth)
		an.track_set_interpolation_type(nt, src.track_get_interpolation_type(t))
		an.track_set_interpolation_loop_wrap(nt, loop)
		var times: Array = [0.0]
		for k in src.track_get_key_count(t):
			var sk_t := src.track_get_key_time(t, k)
			if sk_t > c0 and sk_t < c1: continue
			var kt := sk_t - a0 - (gap if sk_t >= c1 else 0.0)
			if kt > 0.0005 and kt < L - 0.0005: times.append(kt)
		if gap > 0.0 and c0 - a0 > 0.0005: times.append(c0 - a0)
		times.append(L)
		times.sort()
		for kt in times:
			var v
			var st: float = a0 + kt + (gap if a0 + kt > c0 + 0.0001 else 0.0)
			match ty:
				Animation.TYPE_POSITION_3D: v = src.position_track_interpolate(t, st)
				Animation.TYPE_ROTATION_3D:
					v = src.rotation_track_interpolate(t, st)
					if not dmp.is_empty(): v = (dmp[0] as Quaternion).slerp(v, float(dmp[1]))
				_: v = src.scale_track_interpolate(t, st)
			if is_hips:
				var p: Vector3 = v
				if hips_v0 == null: hips_v0 = p
				var d: Vector3 = p - rest
				var vert := up * d.dot(up)
				var fwd: Vector3 = p - (hips_v0 as Vector3)
				fwd -= up * fwd.dot(up)
				v = rest + vert + fwd * step
			an.track_insert_key(nt, kt, v)
	return an

## iki klip kesitini art arda tek klipte birleştirir (30 kare/sn örnekleme; iz kümesi ilk klipten)
static func _concat(a: Animation, a0: float, a1: float, b: Animation, b0: float, b1: float) -> Animation:
	var an := Animation.new()
	var la := a1 - a0
	an.length = la + (b1 - b0)
	var n := int(ceil(an.length * 30.0))
	for t in a.get_track_count():
		var ty := a.track_get_type(t)
		if ty != Animation.TYPE_POSITION_3D and ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_SCALE_3D: continue
		var pth := a.track_get_path(t)
		var tb := b.find_track(pth, ty)
		var nt := an.add_track(ty)
		an.track_set_path(nt, pth)
		for i in n + 1:
			var kt := minf(an.length, i / 30.0)
			var v
			var src_a := kt <= la or tb < 0
			var st := a0 + minf(kt, la) if src_a else b0 + (kt - la)
			var sa: Animation = a if src_a else b
			var ti := t if src_a else tb
			match ty:
				Animation.TYPE_POSITION_3D: v = sa.position_track_interpolate(ti, st)
				Animation.TYPE_ROTATION_3D: v = sa.rotation_track_interpolate(ti, st)
				_: v = sa.scale_track_interpolate(ti, st)
			an.track_insert_key(nt, kt, v)
	return an

## etkin saldırının gövde yön kayması (radyan; ör. okçu yana döner) — saldırı yoksa 0
func atk_yaw() -> float:
	if throwT < 0.0 or lastAtk.is_empty(): return 0.0
	return float(lastAtk.get("yaw", 0.0))

static func atk_yaw_of(a: Dictionary) -> float:
	return float(a.get("yaw", 0.0))

## saldırı oynatma hızı: klip atış aralığına sığmalı (saldırı hızı arttıkça hızlanır)
func _rate_for(a: Dictionary) -> float:
	var r: float = a.rate
	if _interval > 0.0: r = maxf(r, a.len / maxf(0.12, _interval * 0.92))
	# üst sınır 2×: daha hızlı oynatılan savuruş tek karede tam tur gibi görünür; atış aralığı
	# klipten kısaysa ara atışlarda klip yeniden başlatılmaz (fire korumalı)
	return clampf(r, 0.5, 2.0)

## hazırlık süresi (oyun sn): klip başından vuruş anına
func windup() -> float:
	var a: Dictionary = atk[cur]
	return a.rel / _rate_for(a)

## saldırıyı başlat; skip_to ≥ 0 ise klip o klip-saniyesinden oynar
func _start(moving: bool, skip_to := -1.0) -> bool:
	if moving and absf(_rel + atk_yaw_of(atk[cur])) > MOVE_CONE: return false
	var a: Dictionary = atk[cur]
	lastAtk = a
	cur = (cur + 1) % atk.size()
	_rate = _rate_for(a)
	throwLen = a.len / _rate
	releaseT = a.rel / _rate
	# yalnız yakın dövüş klipleri tüm vücut (adım + ağırlık); büyü/atış klipleri üst gövdede oynar,
	# bacaklar bekleme duruşunda yere basık kalır (çömelme/bacak kaldırma tekrar tekrar görünmez)
	fullBody = not moving and bool(a.get("full", false))
	throwT = maxf(0.0, skip_to) / _rate
	var an := StringName("hv/" + str(a.name))
	var L := "f" if fullBody else "u"
	var k := 0
	if fullBody:
		_slotF = 1 - _slotF; k = _slotF
		(_nf[k] as AnimationNodeAnimation).animation = an
	else:
		_slotU = 1 - _slotU; k = _slotU
		(_nu[k] as AnimationNodeAnimation).animation = an
	var sfx := "%s%d" % [L, k]
	tree.set("parameters/ts_%s/scale" % sfx, _rate)
	tree.set("parameters/sk_%s/seek_request" % sfx, maxf(0.0, skip_to))
	tree.set("parameters/os%s/request" % sfx, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	# öteki yuva hâlâ oynuyorsa söner (yenisinin altında/üstünde çapraz geçiş)
	var o := "parameters/os%s%d" % [L, 1 - k]
	if tree.get(o + "/active"): tree.set(o + "/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	return true

## silah ateşlendi (oyun karesi). Tahmin tuttuysa hazırlık zaten oynuyor; tutmadıysa vuruş anından oynat.
func fire(moving: bool) -> void:
	if not ATTACKS: return
	var m := _since
	_since = 0.0
	if m < 6.0:
		if _interval <= 0.0: _interval = m
		elif m < _interval * 1.6: _interval = lerpf(_interval, m, 0.5)
	if _pend:
		_pend = false
		return
	# sık tetiklenen silah (aura/sürekli vuruş): oynayan klip bitmeden yeniden başlatma — yoksa
	# her vuruşta klip baştan alınır ve kahraman tek karede donar
	if throwT >= 0.0 and throwT < throwLen - 0.1: return
	var a: Dictionary = atk[cur]
	_start(moving, maxf(0.0, a.rel - 0.07 * _rate_for(a)))

func update(dt: float, moving: bool, aim_rel: float, has_target := true) -> void:
	_since += dt
	_rel = aim_rel
	if _pend:
		_pendT += dt
		if _pendT > releaseT + 0.4: _pend = false   # atış gelmedi (hedef kaçtı): klip kendiliğinden biter
	elif ATTACKS and has_target and _interval > 0.0 and (throwT < 0.0 or throwT > releaseT + 0.05):
		var lead := windup()
		if _since >= _interval - lead and _since < _interval + 0.3 and _start(moving):
			_pend = true
			_pendT = 0.0
	var tgt := 1.0 if moving else 0.0
	moveB = move_toward(moveB, tgt, dt / 0.16)
	var sm := moveB * moveB * (3.0 - 2.0 * moveB)
	tree.set("parameters/loco/blend_amount", sm)
	if throwT >= 0.0:
		throwT += dt
		# tam beden saldırı sırasında yürümeye başlandı → saldırı yumuşakça söner, bacaklar koşuya geçer
		if fullBody and moving and throwT < throwLen - 0.15:
			for k in 2: tree.set("parameters/osf%d/request" % k, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
			fullBody = false
		if throwT > throwLen + 0.25: throwT = -1.0
	tree.advance(dt)
	# dururken hafif nefes ve ağırlık aktarımı
	_bt += dt
	var still := (1.0 - moveB) * (0.0 if throwT >= 0.0 and fullBody else 1.0)
	if still > 0.01 and _spine.size():
		var br := sin(_bt * 1.9) * 0.022 * still
		var sw := sin(_bt * 0.8) * 0.03 * still
		for e in _spine:
			sk.set_bone_pose_rotation(e[0], sk.get_bone_pose_rotation(e[0]) * Quaternion(Vector3.RIGHT, br) * Quaternion(Vector3.UP, sw * e[1]))
	_clamp_arms()
	_arm_down()
	_face_forward(dt)
	_level_head()
	_upright_pose()
	if _dbg: _debug(dt, moving, aim_rel)
	if _pdbg: _pose_dbg(dt, moving)

# geliştirici: posedbg — duruş ölçümü (yana yatma, baş eğikliği, elin gövdeye girmesi)
static var _pdbg := OS.has_environment("POSEDBG")
var _pT := 0.0
func _bp(n: String) -> Vector3:
	var b := sk.find_bone(n)
	return sk.get_bone_global_pose(b).origin if b >= 0 else Vector3.INF
func _pose_dbg(dt: float, moving: bool) -> void:
	_pT += dt
	if fmod(_pT, 0.5) > dt: return
	var up := _upS
	var hp := _bp("Hips"); var nk := _bp("neck"); var c2 := _bp("Spine02"); var hd := _bp("Head"); var he := _bp("head_end")
	var lu := _bp("LeftUpLeg"); var ru := _bp("RightUpLeg")
	var hs := (ru - lu); hs -= up * hs.dot(up); var hw := hs.length() * 0.5; hs = hs.normalized()
	var side := _bp("RightArm") - _bp("LeftArm"); side -= up * side.dot(up); side = side.normalized()
	var tw := rad_to_deg(hs.signed_angle_to(side, up))
	var hy := rad_to_deg(_right.signed_angle_to(hs, up)); var cy := rad_to_deg(_right.signed_angle_to(side, up))
	var hf := _bp("headfront") - hd; hf -= up * hf.dot(up)
	var gy := rad_to_deg(up.cross(side).signed_angle_to(hf, up)) if hf.length_squared() > 1e-10 else 999.0
	var fw := up.cross(side)
	var tilt := func(a: Vector3, b: Vector3) -> Vector2:
		var d := (b - a).normalized()
		return Vector2(rad_to_deg(asin(clampf(d.dot(side), -1, 1))), rad_to_deg(asin(clampf(d.dot(fw), -1, 1))))
	var o := "POSE thr=%.2f ffw=%.2f t=%.1f mv=%d sp=%s ch=%s hd=%s hw=%.3f tw=%.0f hy=%.0f cy=%.0f gy=%.0f" % [throwT, _ffW, _pT, int(moving), str(tilt.call(hp, nk).round()), str(tilt.call(c2, nk).round()), str(tilt.call(hd, he).round()), hw, tw, hy, cy, gy]
	for sd in ["Left", "Right"]:
		for bn in ["Hand", "ForeArm"]:
			var p := _bp(sd + bn)
			var ax := nk - hp; var t := clampf((p - hp).dot(ax) / ax.length_squared(), 0.0, 1.0)
			var q := p - (hp + ax * t); q -= up * q.dot(up)
			o += " %s%s=%.2f" % [sd[0], bn[0], q.length() / maxf(hw, 1e-4)]
	for pr in [["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm"], ["RightForeArm", "RightHand"]]:
		o += " %s=%.0f" % [pr[0].substr(0, 1) + pr[0].substr(pr[0].length() - 3), rad_to_deg((_bp(pr[1]) - _bp(pr[0])).angle_to(-up))]
	print(o)

# geliştirici: animdbg — karede ani kemik dönüşlerini yazdırır (kol savrulması/kafa yatması avı)
static var _dbg := OS.get_cmdline_user_args().has("animdbg")
var _dprev := {}
var _dT := 0.0
func _debug(dt: float, moving: bool, aim_rel: float) -> void:
	_dT += dt
	var hips := sk.find_bone("Hips")
	var hb := sk.get_bone_global_pose(hips).basis.orthonormalized()
	var out := ""
	for bn in ["Spine02", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		var b := sk.find_bone(bn)
		if b < 0: continue
		var q := (hb.inverse() * sk.get_bone_global_pose(b).basis.orthonormalized()).get_rotation_quaternion()
		if _dprev.has(bn):
			var a := rad_to_deg((_dprev[bn] as Quaternion).angle_to(q))
			if a > 12.0: out += " %s=%.0f" % [bn, a]
		_dprev[bn] = q
	var roll := 0.0
	if _head >= 0:
		var rr: Vector3 = (sk.get_bone_global_pose(_head).basis.orthonormalized() * ((_bindB.get(_head, Basis()) as Basis).inverse() * _right)).normalized()
		roll = rad_to_deg(asin(clampf(rr.dot(_upS), -1, 1)))
	if out != "" or absf(roll) > 10.0:
		print("ADBG t=%.2f mv=%d rel=%.2f tw=%.2f thr=%.2f fb=%d roll=%.0f%s" % [_dT, int(moving), aim_rel, aimTwist, throwT, int(fullBody), roll, out])

## KAFA KİLİDİ: baş her karede dik tutulur ve göğsün baktığı yatay yöne bakar (bağlama
## duruşundaki dik baş, göğsün yönüne çevrilir). Klipteki yana yatma, öne düşme ve savrulma
## başa geçmez; boyun aradaki farkın yarısını taşır → kırık görünmez. headFix: kilit payı (0-1).
## KOL SINIRI (cübbeli kahramanlar): üst kol/omuz bekleme duruşundan armMax'tan fazla ayrılmaz.
## Meshy cübbenin yan panellerini kollara da bağlar; kol yana açıldıkça cübbe kanat gibi geriliyordu.
func _clamp_arms() -> void:
	if _armMax <= 0.0: return
	for b in _armRef:
		var ref: Quaternion = _armRef[b]
		var cur := sk.get_bone_pose_rotation(b)
		var ang := ref.angle_to(cur)
		var lim := _armMax * (0.5 if str(sk.get_bone_name(b)).ends_with("Shoulder") else 1.0)
		if ang > lim: sk.set_bone_pose_rotation(b, ref.slerp(cur, lim / ang))

func _level_head() -> void:
	if _head < 0 or headW <= 0.0 or not _bindB.has(_head): return
	var yaw := 0.0
	if _chest >= 0 and _bindB.has(_chest):
		var cb := sk.get_bone_global_pose(_chest).basis.orthonormalized()
		var f: Vector3 = cb * ((_bindB[_chest] as Basis).inverse() * _fwdS)
		f -= _upS * f.dot(_upS)
		if f.length_squared() > 0.01:
			f = f.normalized()
			var f0 := (_fwdS - _upS * _fwdS.dot(_upS)).normalized()
			yaw = atan2(f0.cross(f).dot(_upS), f0.dot(f))
	var R := Basis(_upS, yaw)
	if _neck >= 0 and _bindB.has(_neck): _lock(_neck, R * (_bindB[_neck] as Basis), headW * 0.5)
	_lock(_head, R * (_bindB[_head] as Basis), headW)

## DİKLEŞTİRİCİ: klipler (ve kilit referansı olan bekleme karesi) gövdeyi/başı yana yatık tutabiliyor.
## Omuz hattına göre yanal yatma ölçülür: gövde (Spine→neck) ±2° (koşu ±4°, tam beden saldırı ±12°),
## baş (Head→head_end) ±1,5° içine çekilir; baş öne/arkaya eğimi −4°…+10° aralığına sıkıştırılır.
## Düzeltme en kısa yay dönüşüyle kemiğin küresel yönelimine uygulanır → baş/göğüs yönü (yaw) korunur.
var _uB := {}
func _upright_pose() -> void:
	if _uB.is_empty(): return
	if _uB.Spine < 0 or _uB.neck < 0 or _uB.LeftArm < 0 or _uB.RightArm < 0: return
	var side := _gp(_uB.RightArm) - _gp(_uB.LeftArm)
	side -= _upS * side.dot(_upS)
	if side.length_squared() < 1e-8: return
	side = side.normalized()
	var fw := _upS.cross(side).normalized()
	var lat := 12.0 if throwT >= 0.0 and fullBody else lerpf(2.0, 4.0, moveB)
	_straighten(_uB.Spine, _gp(_uB.neck) - _gp(_uB.Spine), side, fw, lat, -90.0, 90.0)
	if _uB.Head >= 0:
		var hv: Vector3 = (_gp(_uB.head_end) - _gp(_uB.Head)) if _uB.head_end >= 0 else sk.get_bone_global_pose(_uB.Head).basis.orthonormalized().y
		# baş göğsün baktığı yöne bakar (klipteki yana bakış ±6°'ye iner)
		if _uB.headfront >= 0:
			var hy := fw.signed_angle_to(_hflat(_gp(_uB.headfront) - _gp(_uB.Head)), _upS)
			var lim := deg_to_rad(6.0 if throwT < 0.0 else 20.0)
			if absf(hy) > lim: _rot_up(_uB.Head, clampf(hy, -lim, lim) - hy)
		hv = (_gp(_uB.head_end) - _gp(_uB.Head)) if _uB.head_end >= 0 else sk.get_bone_global_pose(_uB.Head).basis.orthonormalized().y
		_straighten(_uB.Head, hv, side, fw, 1.5, -4.0, 10.0)

## YÖN HİZASI: bazı bekleme klipleri (dövüş duruşu) kalçayı 40-77°, göğsü 15-55° yana çevirir →
## karakter oyunda yan duruyordu. Her karede kalça ±10°, göğüs ±5° (koşuda ±10°) içine çekilir;
## kalça düzeltmesi tüm bedeni, omurga düzeltmesi yalnız üst gövdeyi döndürür. Saldırıda gövde
## burulması korunur (pay yumuşakça söner).
var _ffW := 1.0
func _face_forward(dt: float) -> void:
	if _uB.is_empty():
		for n in ["Hips", "Spine", "neck", "Head", "head_end", "headfront", "LeftArm", "RightArm", "LeftUpLeg", "RightUpLeg"]: _uB[n] = sk.find_bone(n)
	if _uB.Hips < 0 or _uB.Spine < 0 or _uB.LeftUpLeg < 0 or _uB.RightUpLeg < 0 or _uB.LeftArm < 0 or _uB.RightArm < 0: return
	_ffW = move_toward(_ffW, 0.0 if throwT >= 0.0 else 1.0, dt / 0.2)
	var ref := -_right
	var hy := _yaw_of(_gp(_uB.RightUpLeg) - _gp(_uB.LeftUpLeg), ref)
	var hl := deg_to_rad(lerpf(35.0, 10.0, _ffW))
	var th := (clampf(hy, -hl, hl) - hy)
	if absf(th) > 0.002: _rot_up(_uB.Hips, th)
	var cy := _yaw_of(_gp(_uB.RightArm) - _gp(_uB.LeftArm), ref)
	var lim := deg_to_rad(lerpf(5.0, 10.0, moveB))
	var tc := (clampf(cy, -lim, lim) - cy) * _ffW
	if absf(tc) > 0.002: _rot_up(_uB.Spine, tc)

## KOL İNDİRME: bazı GLB'lerde ortak bekleme klibi kolları A-duruşunda (45°+) açık bırakıyor;
## üst kol aşağı yönle armDown'dan büyük açı yapıyorsa en kısa yayla aşağı çekilir (saldırıda söner)
func _arm_down() -> void:
	if _armDown <= 0.0 or _ffW <= 0.01: return
	for pr in [["LeftArm", "LeftForeArm", 0.0], ["RightArm", "RightForeArm", 0.0], ["LeftForeArm", "LeftHand", 0.3], ["RightForeArm", "RightHand", 0.3]]:
		var a := sk.find_bone(pr[0]); var f := sk.find_bone(pr[1])
		if a < 0 or f < 0: continue
		var lim: float = _armDown + pr[2]
		var v := (_gp(f) - _gp(a)).normalized()
		var ang := v.angle_to(-_upS)
		if ang <= lim: continue
		var ax := v.cross(-_upS)
		if ax.length_squared() < 1e-8: continue
		var q := Quaternion(ax.normalized(), (ang - lim) * _ffW)
		var par := sk.get_bone_parent(a)
		var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
		var g := sk.get_bone_global_pose(a).basis.orthonormalized()
		sk.set_bone_pose_rotation(a, (pb.inverse() * (Basis(q) * g)).orthonormalized().get_rotation_quaternion())

func _hflat(v: Vector3) -> Vector3:
	return v - _upS * v.dot(_upS)

func _yaw_of(v: Vector3, ref: Vector3) -> float:
	v -= _upS * v.dot(_upS)
	if v.length_squared() < 1e-10: return 0.0
	return ref.signed_angle_to(v, _upS)

func _rot_up(b: int, ang: float) -> void:
	var par := sk.get_bone_parent(b)
	var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
	var g := sk.get_bone_global_pose(b).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (pb.inverse() * (Basis(_upS, ang) * g)).orthonormalized().get_rotation_quaternion())

func _gp(b: int) -> Vector3:
	return sk.get_bone_global_pose(b).origin

func _straighten(b: int, v: Vector3, side: Vector3, fw: Vector3, latMax: float, pMin: float, pMax: float) -> void:
	if v.length_squared() < 1e-10: return
	v = v.normalized()
	var a := asin(clampf(v.dot(side), -1.0, 1.0))
	var p := asin(clampf(v.dot(fw), -1.0, 1.0))
	var a2 := clampf(a, -deg_to_rad(latMax), deg_to_rad(latMax))
	var p2 := clampf(p, deg_to_rad(pMin), deg_to_rad(pMax))
	if absf(a2 - a) < 0.002 and absf(p2 - p) < 0.002: return
	var u := sqrt(maxf(0.0, 1.0 - sin(a2) * sin(a2) - sin(p2) * sin(p2)))
	var v2 := (side * sin(a2) + fw * sin(p2) + _upS * u).normalized()
	var q := Quaternion(v, v2)
	var par := sk.get_bone_parent(b)
	var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
	var g := sk.get_bone_global_pose(b).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (pb.inverse() * (Basis(q) * g)).orthonormalized().get_rotation_quaternion())

func _lock(b: int, want: Basis, w: float) -> void:
	var par := sk.get_bone_parent(b)
	var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
	var cur := sk.get_bone_pose_rotation(b)
	var tgt := (pb.inverse() * want).orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, cur.slerp(tgt, clampf(w, 0.0, 1.0)))
