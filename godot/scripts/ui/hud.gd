class_name HUD
extends Control
## ui.js SAVAŞ HUD'u — #hud (XP · SEVİYE/DALGA/SÜRE/MATERYAL · rekor farkı ·
## güç rozetleri · boss çubuğu · KATLİAM rozeti · olay pankartları · süper
## düğmesi · duraklat), #banner, hasar/tehlike vinyetleri, yönlü hasar yayı,
## boss anı plakası, kabus perdesi, düşüş filtresi ve #ui-toast.
## Ölçüler/renkler web'in HESAPLANMIŞ stillerinden (tools/bake/ui, tema
## geçersiz kılmaları dahil); CSS animasyonları aynı anahtar kare + zamanlama
## eğrileriyle (UIK.kf / UIK.bez) gerçek zamanda oynar (oyun duraksa da sürer).

const SHD := "res://shaders/ui/"
const C_DIM := Color("#8b8494")
const C_SILVER := Color("#d6dce8")      # temada --gold
const C_BLOOD := Color("#ff3b4e")
const RAR_RM := ["#8b90a3", "#8b90a3", "#6aa8ff", "#b27aff", "#f0c77a"]
const CB_TIER := ["ZİNCİR", "KIYIM", "KATLİAM", "KIZIL HASAT"]
const CB_COL := ["#cfd6e2", "#d8a284", "#ff9a5a", "#ff3b4e"]
const BM := {
	"intro": {"k": "BOSS UYANIYOR", "l": "ÖFKE %60 · SON ÇIRPINIŞ %30 · ARALARDA ZAYIF AN", "ms": 2600},
	"phase1": {"k": "FAZ II", "l": "ZAYIF AN — HASAR ×1,5", "ms": 1700},
	"phase2": {"k": "SON FAZ", "l": "ZAYIF AN — HASAR ×1,5", "ms": 1700},
	"down": {"k": "DEVRİLDİ", "l": "", "ms": 1500},
	"fall": {"k": "YENİLGİ", "l": "", "ms": 1000},
	"rise": {"k": "RUH GERİ DÖNDÜ", "l": "2,5 SN DOKUNULMAZ", "ms": 1600},
}
## bolt: <path d="M13 2 L5 13 h5 l-1 9 8-11 h-5 z"/> (24 birim)
const BOLT := [Vector2(13, 2), Vector2(5, 13), Vector2(10, 13), Vector2(9, 22), Vector2(17, 11), Vector2(12, 11)]

class Draw extends Control:
	var fn: Callable
	func _init(f: Callable = Callable()) -> void:
		fn = f
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if fn.is_valid(): fn.call(self)

var g
var W := 390.0
var H := 844.0
var sa := PackedFloat32Array([0, 0, 0, 0])   # sat, sar, sab, sal
var _t := 0.0
var shown := false

# katmanlar
var dyingRect: ColorRect
var nmVeil: ColorRect
var vigDanger: ColorRect
var vigHurt: ColorRect
var hurtArc: TextureRect
var root: Control            # #hud
var banner: Control
var bm: Control
var toastBox: Draw

# XP
var xpBg: NinePatchRect
var xpClip: Control
var xpFill: NinePatchRect
var xpHold: Control
var xpGlint: Draw
var _xpFrom := 0.0
var _xpTo := 0.0
var _xpAt := -9.0
# metinler
var lbLevel: UIText
var vLevel: UIText
var lbMoney: UIText
var vMoney: UIText
var tWave: UIText
var tTimer: UIText
var ghost: Draw
var ghostTxt: UIText
var _gd = null
var _timerDanger := false
# rozetler
var puRow: Draw
var _puKey := ""
var _pu: Array = []          # [{g, txt, col, ending, w}]
var _puAt := -9.0
# boss
var bossBox: Control
var bossName: UIText
var bossTrack: NinePatchRect
var bossClip: Control
var bossFill: NinePatchRect
var bossHold: Control
var bossBar: Control          # koyu oluk + kızıl dolgu; arkadan gecikmeli açık iz gelir
var _bTrail := 1.0
var _bDrawn := Vector2(-1, -1)
var _bossOn := false
var _bFrom := 1.0
var _bTo := 1.0
var _bAt := -9.0
# katliam
var cb: Control
var cbBg: ColorRect
var cbSmall: UIText
var cbB: UIText
var cbBar: Draw
var _cbLive := false
var _cbOnAt := -9.0
var _cbShown := 0
var _cbBumpAt := -9.0
var _cbTierShown := -1
var _cbClassTier := 0
var _cbTierAt := -9.0
var _cbFrac := 0.0
var _cbAlpha := 0.0
var _cbX := -24.0
var _cbXFrom := -24.0
var _cbAFrom := 0.0
# süper
var ult: Control
var ultRing: ColorRect
var ultCore: ColorRect
var ultIcon: Draw
var ultLab: UIText
var skBar: Draw
var _skTex := {}
var ringMat: ShaderMaterial
var coreMat: ShaderMaterial
var _ultPc := -1
var _ultSt := -1
var _ultRar := -1
var _ultCol := Color("#ffd2bb")
var _ultPress := -1
var _ultPressK := 0.0
var _ultNopeAt := -9.0
# duraklat
var pauseImg: TextureRect
var comic: Draw              # Borderlands tarzı plakalar (mürekkep konturlu, yarım ton)
var _gem_tex: Texture2D
var lvTag: UIText
const INK := Color(0.05, 0.03, 0.07)
var _pausePress := -1
# pankart
var bnMain: UIText
var bnSub: UIText
var _bnAt := -99.0
var _bnSub := false
# vinyet zamanları
var _hurtOn := false
var _hurtAt := -9.0
var _hurtA := 0.0
var _dangerOn := false
var _dangerAt := 0.0
var _arcAt := -9.0
# boss anı
var bmVeil: ColorRect
var bmVeilMat: ShaderMaterial
var bmPlate: Control
var bmBg: ColorRect
var bmLines: Draw
var bmK: UIText
var bmN: UIText
var bmL: UIText
var _bmKind := ""
var _bmAt := -99.0
var _bmUntil := -99.0
var bmOn := false
# olay pankartları / süper flaşları
var _evs: Array = []         # [{node, at}]
var _evTop := 120.0
var _flashes: Array = []     # [{node, at}]
# toast
var _toast := ""
var _toastAt := -99.0
var _toastUntil := -99.0
var _toastW := 0.0
var _toastTxt: UIText
# düşüş
var _dying := false
var _dyK := 0.0
var _dyFrom := 0.0
var _dyAt := -9.0

func _init(game) -> void:
	g = game
	name = "HUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

func _rect(mat: ShaderMaterial, parent: Node) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.material = mat
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

func _radial(parent: Node, c0: Color, s0: float, c1: Color, s1 := 1.0, center := Vector2(0.5, 0.5), rad := Vector2(0.70710678, 0.70710678)) -> ColorRect:
	var m := UIK.shader_mat(SHD + "radial.gdshader")
	var r := _rect(m, parent)
	_set_radial(m, c0, s0, c1, s1, center, rad)
	return r

func _set_radial(m: ShaderMaterial, c0: Color, s0: float, c1: Color, s1 := 1.0, center := Vector2(0.5, 0.5), rad := Vector2(0.70710678, 0.70710678)) -> void:
	m.set_shader_parameter("c0", c0)
	m.set_shader_parameter("s0", s0)
	m.set_shader_parameter("c1", c1)
	m.set_shader_parameter("s1", s1)
	m.set_shader_parameter("center", center)
	m.set_shader_parameter("rad", rad)

func _panel(parent: Node, radius: float, stops: Array, s1: float, s2: float, bl := 0.0, bcol := Color(0, 0, 0, 0), inset := Color(0, 0, 0, 0)) -> ColorRect:
	var m := UIK.shader_mat(SHD + "panel.gdshader")
	var r := _rect(m, parent)
	m.set_shader_parameter("radius", radius)
	for i in 4: m.set_shader_parameter("g" + str(i), stops[i])
	m.set_shader_parameter("s1", s1)
	m.set_shader_parameter("s2", s2)
	m.set_shader_parameter("bl", bl)
	m.set_shader_parameter("bcol", bcol)
	m.set_shader_parameter("inset_col", inset)
	return r

func _panel_size(r: ColorRect, sz: Vector2) -> void:
	r.size = sz
	(r.material as ShaderMaterial).set_shader_parameter("size", sz)

func _txt(parent: Node) -> UIText:
	var l := UIText.new()
	parent.add_child(l)
	return l

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# yakalamalar 3× çözünürlükte ve 1/3 ölçekle çizilir → mipmap'li süzme (titreşimsiz küçültme)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# ── düşüş filtresi (oyun katmanlarının üstü, HUD'un altı) ──
	var dm := UIK.shader_mat(SHD + "dying.gdshader")
	dyingRect = _rect(dm, self)
	dyingRect.visible = false
	# ── vinyetler (z 5) ──
	vigDanger = _radial(self, Color(0, 0, 0, 0), 0.62, Color(150 / 255.0, 12 / 255.0, 28 / 255.0, 0.62))
	vigDanger.visible = false
	vigHurt = _radial(self, Color(0, 0, 0, 0), 0.55, Color(1, 59 / 255.0, 78 / 255.0, 0.55))
	vigHurt.visible = false
	hurtArc = TextureRect.new()
	hurtArc.texture = UIK.tex("hud_hurt_arc")
	hurtArc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hurtArc.stretch_mode = TextureRect.STRETCH_SCALE
	hurtArc.size = Vector2(300, 150)
	hurtArc.pivot_offset = Vector2(150, 75)
	hurtArc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurtArc.visible = false
	add_child(hurtArc)
	# ── #hud (z 10) ──
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	add_child(root)
	# geliştirici: clean=1 — mağaza görseli çekiminde savaş göstergeleri görünmez (afişler kalır)
	if OS.get_cmdline_user_args().has("clean=1"): root.modulate = Color(1, 1, 1, 0)
	# kabus perdesi (html.nm-run #hud::after, z −1)
	nmVeil = _radial(root, Color(0, 0, 0, 0), 0.55, Color(90 / 255.0, 6 / 255.0, 20 / 255.0, 0.42), 1.0, Vector2(0.5, 0.45), Vector2(1.3, 1.0))
	nmVeil.visible = false
	comic = Draw.new(_draw_comic)
	root.add_child(comic)
	lvTag = UIText.new()
	lvTag.style(false, 1000, 11, 0.2, "#24170a", "")
	lvTag.anchor_x = 0.5
	lvTag.text = "SV"
	root.add_child(lvTag)
	_build_xp()
	_build_row()
	_build_pu()
	_build_boss()
	_build_cb()
	_build_ult()
	pauseImg = UIK.img(root, "hud_pause")
	pauseImg.visible = false
	_build_banner()
	_build_bm()
	toastBox = Draw.new(_draw_toast)
	add_child(toastBox)
	_toastTxt = _txt(toastBox).style(false, 700, 11, 1.32, C_SILVER, "", 14)
	_toastTxt.anchor_x = 0.5
	toastBox.visible = false
	_layout()

# ═══════════ KURULUM ═══════════

func _build_xp() -> void:
	xpBg = UIK.nine(root, "hud_xpbar", 8 + 5)
	xpBg.visible = false
	xpClip = Control.new()
	xpClip.clip_contents = true
	xpClip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(xpClip)
	# scaleX kökü kutunun sol kenarı (transform-origin 0 50%) → ayrı tutucu
	xpHold = Control.new()
	xpHold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xpClip.add_child(xpHold)
	xpFill = UIK.nine(xpHold, "hud_xpfill_full", 12 + 4)
	xpFill.visible = false
	xpGlint = Draw.new(_draw_glint)
	xpClip.add_child(xpGlint)
	xpClip.visible = false      # eski ince çubuk + parıltı: yerini _draw_comic'teki ruh özü çubuğu aldı

func _build_row() -> void:
	var lb: Array = UIK.meta("hud_cell_l").get("texts", [])
	lbLevel = UIK.text_from(root, lb[0] if lb.size() else {}, "SEVİYE")
	lbLevel.line_h = 9.45
	vLevel = _txt(root).style(false, 1000, 22, 0.5, "#fff4dc", "0 2px 3px rgba(0,0,0,0.9)", 22)
	vLevel.anchor_x = 0.5
	vLevel.text = "1"
	lbMoney = _txt(root).style(false, 800, 8, 1.6, "#b9a8d6", "", 9.45)
	lbMoney.text = "MATERYAL"
	lbMoney.anchor_x = 1.0
	vMoney = _txt(root).style(false, 1000, 24, 1.0, "#ffffff", UIK.ink_stroke(2.0, 2.0), 24)
	vMoney.anchor_x = 1.0
	vMoney.text = "0"
	vMoney.visible = false   # savaş içi materyal sayacı kaldırıldı (kafa karıştırıyordu)
	tWave = _txt(root).style(true, 900, 14.5, 0.5, "#f4eef6", UIK.ink_stroke(1.0, 1.2), 18)
	tWave.anchor_x = 0.0
	ghost = Draw.new(_draw_ghost)
	root.add_child(ghost)
	ghostTxt = _txt(ghost).style(false, 700, 10, 0.6, "#ff8a94", "", 10)
	ghost.visible = false
	tTimer = _txt(root).style(true, 900, 14.5, 0.5, "#ffd76a", UIK.ink_stroke(1.0, 1.2), 18)
	tTimer.anchor_x = 1.0

func _build_pu() -> void:
	puRow = Draw.new(_draw_pu)
	root.add_child(puRow)

func _build_boss() -> void:
	bossBox = Control.new()
	bossBox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bossBox.visible = false
	root.add_child(bossBox)
	bossName = _txt(bossBox).style(true, 1000, 16, 1.4, Color("#fff4e4"), UIK.ink_stroke(1.8, 2.2), 20)
	bossName.anchor_x = 0.5
	bossTrack = UIK.nine(bossBox, "hud_bosstrack", 8 + 6)
	bossClip = Control.new()
	bossClip.clip_contents = true
	bossClip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bossBox.add_child(bossClip)
	bossHold = Control.new()
	bossHold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bossClip.add_child(bossHold)
	bossFill = UIK.nine(bossHold, "hud_bossfill_full", 14 + 2)
	bossTrack.visible = false
	bossClip.visible = false
	bossBar = Control.new()
	bossBar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bossBar.draw.connect(_draw_boss_bar)
	bossBox.add_child(bossBar)
	bossBox.move_child(bossBar, 0)

func _build_cb() -> void:
	cb = Control.new()
	cb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cb.visible = false
	root.add_child(cb)
	var a := Color(11 / 255.0, 9 / 255.0, 16 / 255.0, 0.82)
	var b := Color(11 / 255.0, 9 / 255.0, 16 / 255.0, 0.2)
	cbBg = _panel(cb, 10, [a, a, b, b], 0.0, 1.0, 3, Color(CB_COL[0]))
	cbSmall = _txt(cb).style(false, 800, 9, 1.8, CB_COL[0], "", 9)
	cbB = _txt(cb).style(true, 800, 22, 0, Color.WHITE, "rgba(0, 0, 0, 0.7) 0px 2px 0px", 22)
	cbBar = Draw.new(_draw_cb_bar)
	cb.add_child(cbBar)

func _build_ult() -> void:
	ult = Control.new()
	ult.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ult.size = Vector2(74, 74)
	root.add_child(ult)
	ringMat = UIK.shader_mat(SHD + "ult_ring.gdshader")
	ultRing = _rect(ringMat, ult)
	ultRing.position = Vector2(-12, -12)
	ultRing.size = Vector2(98, 98)
	coreMat = UIK.shader_mat(SHD + "ult_core.gdshader")
	ultCore = _rect(coreMat, ult)
	ultCore.position = Vector2(37 - 47, 37 - 47)
	ultCore.size = Vector2(94, 94)
	ultCore.pivot_offset = Vector2(47, 47)
	ultIcon = Draw.new(_draw_bolt)
	ultIcon.size = Vector2(62, 62)
	ultIcon.position = Vector2(6, 6)
	ultIcon.pivot_offset = Vector2(31, 31)
	ult.add_child(ultIcon)
	ultLab = _txt(ult).style(false, 800, 9, 1.8, Color(207 / 255.0, 214 / 255.0, 226 / 255.0, 0.6), "", 12)
	ultLab.anchor_x = 0.5
	ultLab.position = Vector2(37, 76)
	ultLab.text = "SÜPER"
	# nadir kahraman yetenekleri: süper düğmesinin solunda küçük yuvarlak ikonlar (bekleme dilimiyle)
	skBar = Draw.new(_draw_skills)
	skBar.size = Vector2(150, 74)
	root.add_child(skBar)

func _build_banner() -> void:
	banner = Control.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.visible = false
	add_child(banner)
	bnMain = _txt(banner).style(true, 800, 39, 4.68, "#f0eae4", "rgba(255, 59, 78, 0.5) 0px 0px 30px, rgba(0, 0, 0, 0.9) 0px 4px 12px", 53)
	bnMain.anchor_x = 0.5
	bnSub = _txt(banner).style(false, 700, 13, 3.9, C_BLOOD, "rgba(255, 59, 78, 0.6) 0px 0px 14px", 17)
	bnSub.anchor_x = 0.5

func _build_bm() -> void:
	bm = Control.new()
	bm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bm.visible = false
	add_child(bm)
	bmVeilMat = UIK.shader_mat(SHD + "radial.gdshader")
	bmVeil = _rect(bmVeilMat, bm)
	bmPlate = Control.new()
	bmPlate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bm.add_child(bmPlate)
	var t := Color(0, 0, 0, 0)
	var d := Color(12 / 255.0, 8 / 255.0, 10 / 255.0, 0.86)
	bmBg = _panel(bmPlate, 0, [t, d, d, t], 0.18, 0.82)
	bmLines = Draw.new(_draw_bm_lines)
	bmPlate.add_child(bmLines)
	bmK = _txt(bmPlate).style(false, 900, 10, 3.4, "#ff8a7a", "", 13)
	bmK.anchor_x = 0.5
	bmN = _txt(bmPlate).style(true, 800, 27.3, 1.64, "#f4ece6", "rgba(255, 59, 78, 0.45) 0px 0px 18px, rgb(0, 0, 0) 0px 2px 0px", 37)
	bmN.anchor_x = 0.5
	bmL = _txt(bmPlate).style(false, 800, 9, 1.26, "#f0c7a6", "", 12)
	bmL.anchor_x = 0.5

# ═══════════ YERLEŞİM ═══════════

## #hud akış yüksekliği (olay pankartı %30/%40 ve KATLİAM rozeti %36 buna göre)
var _hudH := 65.0
var _rowH := 37.0
const TOP := 8.0            # güvenli alanın altı
const PLATE_W := 172.0      # dalga kartı
const PLATE_H := 42.0
var _wTot := 0              # görevdeki dalga sayısı (0: sonsuz)
var _wAt := -9.0            # dalga değişim anı (düğüm sıçraması)
var _wDur := 30.0
func _plate_rect() -> Rect2:
	# rozet solda, duraklat sağda: kart ikisinin arasındaki boşluğun ortasında durur
	var L := 12.0 + sa[3] + 56.0
	var R := W - sa[1] - 10.0 - 42.0
	return Rect2((L + R) * 0.5 - PLATE_W * 0.5, sa[0] + TOP + 19.0, PLATE_W, PLATE_H)
func _pause_pos() -> Vector2: return Vector2(W - sa[1] - 10 - 42, sa[0] + TOP + 24.0)
var _puY := 65.0
var _bossY := 75.0

func _layout() -> void:
	var r := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(390, 844)
	W = r.x; H = r.y
	sa = UIK.safe(get_viewport()) if is_inside_tree() else sa
	size = r
	var sat := sa[0]; var sar := sa[1]; var sab := sa[2]; var sal := sa[3]
	for c in [dyingRect, vigDanger, vigHurt, nmVeil, bmVeil]:
		c.position = Vector2.ZERO
		c.size = r
	root.size = r
	var L := 12 + sal
	var R := W - 12 - sar
	var cw := R - L
	# XP çubuğu
	UIK.place_nine(xpBg, "hud_xpbar", L, sat + 6, cw)
	xpClip.position = Vector2(L + 1, sat + 7)
	xpClip.size = Vector2(cw - 2, 5)
	var fm := UIK.meta("hud_xpfill_full")
	xpFill.position = Vector2(fm.get("ox", -12), fm.get("oy", -7))
	xpFill.size = Vector2((cw - 2 + 24) * 3, xpFill.texture.get_size().y)
	xpGlint.size = xpClip.size
	# satır: orta sütun en uzunu; hücreler dikey ortalı
	var rowY := sat + 20
	_rowH = 49.0 if ghost.visible else 37.0
	var cellY := rowY + (_rowH - 29.375) * 0.5
	lbLevel.position = Vector2(L, cellY)
	vLevel.position = Vector2(L, cellY + 9.4375)
	lbMoney.position = Vector2(R, cellY)
	vMoney.position = Vector2(R, cellY + 9.4375)
	var pr := _plate_rect()
	var cx := pr.get_center().x
	tWave.position = Vector2(pr.position.x + 13, pr.position.y + 4)
	tTimer.position = Vector2(pr.end.x - 13, pr.position.y + 4)
	var gy := 0.0
	if ghost.visible:
		ghost.position = Vector2(cx - ghost.size.x * 0.5, pr.end.y + 5)
		gy = 16.0
	tTimer.pivot_offset = Vector2.ZERO
	# rozet satırı + boss çubuğu (akış)
	_puY = pr.end.y + 8 + gy
	var puH := 22.0 if _pu.size() else 0.0
	puRow.position = Vector2(L, _puY)
	puRow.size = Vector2(cw, puH)
	_bossY = _puY + puH + 10
	_hudH = _puY + puH + (52.0 if bossBox.visible else 0.0)
	var bw := minf(420, cw - 64)
	var bx := L + (cw - bw) * 0.5
	bossBox.position = Vector2(bx, _bossY)
	bossName.position = Vector2(bw * 0.5, 0)
	bossBar.position = Vector2(0, 23)
	bossBar.size = Vector2(bw, 16)
	bossBar.queue_redraw()
	UIK.place_nine(bossTrack, "hud_bosstrack", 0, 25, bw)
	bossClip.position = Vector2(1, 26)
	bossClip.size = Vector2(bw - 2, 8)
	var bm_ := UIK.meta("hud_bossfill_full")
	bossFill.position = Vector2(bm_.get("ox", -14), bm_.get("oy", -14))
	bossFill.size = Vector2((bw - 2 + 28) * 3, bossFill.texture.get_size().y)
	# duraklat: sat+66, sağ 10, 42×42
	var pm := UIK.meta("hud_pause")
	pauseImg.position = Vector2(W - sar - 10 - 42 + pm.get("ox", -12), _pause_pos().y + pm.get("oy", -12))
	# süper: sağ 16, üst H − sab − 122
	ult.position = Vector2(W - sar - 16 - 74, H - sab - 122)
	skBar.position = Vector2(ult.position.x - 150 - 8, ult.position.y)
	# katliam rozeti: sol sal+10, üst %36 (#hud)
	cb.position = Vector2(sal + 10 + _cbX, maxf(_hudH * 0.36, _lvl_center().y + 42.0))     # seviye madalyonunun altında
	# pankart: top max(%32, sat+150)
	banner.position = Vector2(W * 0.5, maxf(H * 0.32, _evTop + 60.0))
	_evTop = _hudH + 10.0   # olay bildirimi: dalga kartı, rozetler ve boss çubuğunun hep altında
	bnMain.position = Vector2.ZERO
	bnSub.position = Vector2(0, 53 + 6)
	# boss anı plakası: %22, genişlik min(%92, 380)
	var pw := minf(W * 0.92, 380)
	bmN.size_px = clampf(W * 0.07, 22, 32)
	bmN.line_h = roundf(bmN.size_px * 1.355)
	var ph := 12 + 13 + 4 + bmN.line_h + 4 + (12.0 if bmL.text != "" else 0.0) + 13
	bmPlate.size = Vector2(pw, ph)
	bmPlate.position = Vector2((W - pw) * 0.5, H * 0.22)
	bmPlate.pivot_offset = Vector2(pw * 0.5, ph * 0.5)
	_panel_size(bmBg, Vector2(pw, ph))
	bmLines.size = Vector2(pw, ph)
	bmK.position = Vector2(pw * 0.5, 12)
	bmN.position = Vector2(pw * 0.5, 12 + 13 + 4)
	bmL.position = Vector2(pw * 0.5, 12 + 13 + 4 + bmN.line_h + 4)
	lbLevel.visible = false
	lbMoney.visible = false
	var bc := _lvl_center()
	vLevel.position = Vector2(bc.x, bc.y - 13)
	lvTag.position = Vector2(bc.x, bc.y + 15.5)
	vMoney.anchor_x = 1.0
	vMoney.position = Vector2(R - 10, cellY + 1)
	comic.size = r
	comic.queue_redraw()

# ═══════════ ÇİZİMLER ═══════════

## çizgi roman paneli: mürekkep ofset gölge + kontur + üstte ışık şeridi
func _plate(c: Control, r: Rect2, fill: Color, rad := 10.0, bw := 3.0) -> void:
	var sh := StyleBoxFlat.new()
	sh.bg_color = INK
	sh.set_corner_radius_all(int(rad))
	c.draw_style_box(sh, Rect2(r.position + Vector2(0, 3), r.size))
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.set_corner_radius_all(int(rad))
	b.set_border_width_all(int(bw))
	b.border_color = INK
	c.draw_style_box(b, r)
	c.draw_line(r.position + Vector2(rad, bw + 2.5), r.position + Vector2(r.size.x - rad, bw + 2.5), Color(1, 1, 1, 0.16), 2.0)

const XP_COL := Color("#35a7ff")
static var _sbc := {}
## önbellekli düz kutu (her karede yeni StyleBox kurulmasın)
static func _sbS(col: Color, r: int) -> StyleBoxFlat:
	var k := Vector2i(col.to_rgba32(), r)
	if not _sbc.has(k):
		if _sbc.size() > 48: _sbc.clear()
		_sbc[k] = ComicSkin.sb_raw(col, r)
	return _sbc[k]

func _lvl_center() -> Vector2:
	return Vector2(12 + sa[3] + 26, sa[0] + TOP + 26.0)

func _draw_comic(c: Control) -> void:
	if not root.visible: return
	var sat := sa[0]; var sar := sa[1]; var sal := sa[3]
	var L := 12 + sal
	var R := W - 12 - sar
	var cw := R - L
	# ── XP: rozetten çıkan kalın oyuk çubuk (rozet sol ucunu örter, üstüne binmez) ──
	var bc := _lvl_center()
	var xr := Rect2(bc.x + 14, sat + TOP - 2, R - bc.x - 14, 13)
	var xk := clampf(_xp_now(), 0.0, 1.0)
	c.draw_style_box(_sbS(Color("#08070b"), 8), xr.grow(2.0))
	c.draw_style_box(_sbS(Color("#211e2a"), 6), xr)
	var x0 := bc.x + 23.0
	var fr := Rect2(Vector2(x0, xr.position.y + 1.5), Vector2((xr.end.x - 1.5 - x0) * xk, xr.size.y - 3))
	if fr.size.x > 4.0:
		var hot := clampf(1.0 - (_t - _xpAt) / 0.5, 0.0, 1.0)
		c.draw_style_box(_sbS(XP_COL.lerp(Color.WHITE, hot * 0.35), 5), fr)
		c.draw_rect(Rect2(fr.position + Vector2(3, 1.4), Vector2(fr.size.x - 6, 2.6)), Color(1, 1, 1, 0.42))
		ComicSkin.soft(c, Vector2(fr.end.x - 2, fr.get_center().y), Vector2(9, 9) * (1.0 + hot), Color(0.8, 0.95, 1.0, 0.45 + hot * 0.4))
	# SEVİYE madalyonu
	c.draw_circle(bc + Vector2(0, 1), 27.0, Color("#08070b"), true, -1.0, true)
	ComicSkin.medal(c, bc, 25.0, Color("#2b4f8f"))
	ComicSkin.button(c, Rect2(bc.x - 15, bc.y + 15, 30, 15), ComicSkin.GOLD, 5.0)
	# ── DALGA KARTI: üstte "DALGA 2/4" + süre, altta dalga yolu ──
	var pr := _plate_rect()
	# ince cam şerit: savaş alanının önüne geçmez
	c.draw_style_box(_sbS(Color(0.045, 0.04, 0.06, 0.62), 13), pr)
	_draw_track(c, pr)
	# duraklat düğmesi
	var pp := _pause_pos() + Vector2(21, 21)
	ComicSkin.button(c, Rect2(pp - Vector2(21, 21), Vector2(42, 41)), ComicSkin.STEEL, 12.0)
	for dx in [-5.5, 5.5]:
		c.draw_rect(Rect2(pp.x + dx - 4.0, pp.y - 10, 8, 18), INK)
		c.draw_rect(Rect2(pp.x + dx - 2.5, pp.y - 8.5, 5, 15), Color.WHITE)
	# süper düğmesi: kalın mürekkep halka
	var uc := ult.position + Vector2(37, 37)
	c.draw_circle(uc + Vector2(0, 3), 41, INK)

## dalga yolu: her dalga bir düğüm. Biten = altın tik · şimdiki = nabız atan, sıradakine doğru
## süreyle dolan yol · gelecek = koyu · boss dalgası = kızıl kafatası
func _draw_track(c: Control, pr: Rect2) -> void:
	var y := pr.end.y - 11.5
	var x0 := pr.position.x + 18.0
	var x1 := pr.end.x - 18.0
	var w: int = g.wave
	var k := clampf(1.0 - float(g.waveTimer) / _wDur, 0.0, 1.0)
	var n := _wTot
	if n < 2 or n > 12:
		# sonsuz kip: tek dolum çubuğu
		c.draw_style_box(_sbS(Color("#0b0a10"), 4), Rect2(x0 - 6, y - 4, x1 - x0 + 12, 8))
		if k > 0.03: c.draw_style_box(_sbS(ComicSkin.GOLD, 3), Rect2(x0 - 5, y - 3, (x1 - x0 + 10) * k, 6))
		return
	var boss: bool = g.msn.get("isBoss", false)
	# boss'suz görevde son dalga da süreyle dolsun: yolun sonunda bayrak düğümü var
	var N := n if boss else n + 1
	var st := (x1 - x0) / float(N - 1)
	c.draw_style_box(_sbS(Color(0.04, 0.035, 0.055, 0.9), 2), Rect2(x0, y - 2, x1 - x0, 4))
	var done := clampf(float(w - 1) + (k if not (boss and w == n) else 0.0), 0.0, float(N - 1))
	if done > 0.02: c.draw_style_box(_sbS(ComicSkin.GOLD, 3), Rect2(x0, y - 1.5, st * done, 3.0))
	for i in N:
		var p := Vector2(x0 + st * i, y)
		var isB := boss and i == n - 1
		var isF := not boss and i == n
		var cur := i == w - 1
		var past := i < w - 1
		var R := 6.2 if (isB or isF) else 4.4
		if cur:
			var pop := clampf((_t - _wAt) / 0.45, 0.0, 1.0)
			R = 5.8 + sin(_t * 5.0) * 0.3 + (1.0 - pop) * 5.0
			ComicSkin.soft(c, p, Vector2(11, 11), Color(1.0, 0.75, 0.25, 0.40) if not isB else Color(1.0, 0.2, 0.25, 0.7))
		c.draw_circle(p, R + 1.4, Color("#08070b"), true, -1.0, true)
		c.draw_circle(p, R, Color("#d61f36") if isB else (Color("#ffd257") if cur else (ComicSkin.GOLD if past else Color("#4a4556"))), true, -1.0, true)
		if past:
			c.draw_polyline(PackedVector2Array([p + Vector2(-2.0, 0.1), p + Vector2(-0.5, 1.6), p + Vector2(2.1, -1.6)]), INK, 1.4, true)
		elif isB:
			c.draw_circle(p + Vector2(0, -0.8), 3.4, Color.WHITE, true, -1.0, true)
			c.draw_rect(Rect2(p.x - 1.9, p.y + 1.2, 3.8, 2.5), Color.WHITE)
			c.draw_circle(p + Vector2(-1.4, -0.5), 1.0, INK, true, -1.0, true)
			c.draw_circle(p + Vector2(1.4, -0.5), 1.0, INK, true, -1.0, true)
		elif isF:
			c.draw_rect(Rect2(p.x - 2.5, p.y - 3.6, 1.2, 7.4), Color.WHITE)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-1.3, -3.6), p + Vector2(3.5, -1.7), p + Vector2(-1.3, 0.3)]), Color.WHITE)
		elif cur:
			c.draw_circle(p, 2.1, Color.WHITE, true, -1.0, true)

func _draw_glint(c: Control) -> void:
	# #xp-glint: 34 px bant (%50 ± 17), translateX(−50% − 23px) → (60% + 17px), 3,2 sn doğrusal
	var w := c.size.x
	var h := c.size.y
	var f := fmod(_t, 3.2) / 3.2
	var tx := lerpf(-(w * 0.5 + 23), w * 0.6 + 17, f)
	var m := w * 0.5 + tx
	var cl := Color(1, 1, 1, 0)
	var cw := Color(1, 1, 1, 0.35)
	c.draw_polygon(PackedVector2Array([Vector2(m - 17, 0), Vector2(m, 0), Vector2(m, h), Vector2(m - 17, h)]), PackedColorArray([cl, cw, cw, cl]))
	c.draw_polygon(PackedVector2Array([Vector2(m, 0), Vector2(m + 17, 0), Vector2(m + 17, h), Vector2(m, h)]), PackedColorArray([cw, cl, cl, cw]))

func _draw_ghost(c: Control) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(8 / 255.0, 6 / 255.0, 10 / 255.0, 0.55)
	sb.set_corner_radius_all(6)
	c.draw_style_box(sb, Rect2(Vector2.ZERO, c.size))

func _draw_pu(c: Control) -> void:
	if _pu.is_empty(): return
	var gap := 6.0
	var tot := -gap
	for b in _pu: tot += b.w + gap
	var x := (c.size.x - tot) * 0.5
	var age := _t - _puAt
	for b in _pu:
		var col: Color = b.col
		var a := 1.0
		var s := 1.0
		if b.ending:
			a = UIK.kf([[0.0, 1.0], [0.5, 0.3], [1.0, 1.0]], fmod(age, 0.4) / 0.4, UIK.EASE_IN_OUT)
		elif age < 0.22:
			var k := UIK.ez(UIK.EASE_OUT, age / 0.22)
			a = k; s = lerpf(0.8, 1.0, k)
		var w: float = b.w
		var ctr := Vector2(x + w * 0.5, 11)
		c.draw_set_transform(ctr - ctr * s, 0, Vector2(s, s))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(12 / 255.0, 14 / 255.0, 20 / 255.0, 0.9 * a)
		sb.border_color = Color(col, a)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sb.shadow_color = Color(col, 0.3 * a)
		sb.shadow_size = 7
		c.draw_style_box(sb, Rect2(x, 0, w, 22))
		var fg := UIK.font(true, 900, 1.2)
		var ft := UIK.font(true, 800, 1.2)
		var bx := x + 1 + 5
		# <b> 13 px (line-height 1) dikey ortada; metin 10 px
		c.draw_string(fg, Vector2(bx, 11 + (fg.get_ascent(13) - fg.get_descent(13)) * 0.5), I18n.tx(b.g), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col, a))
		var gw: float = b.gw
		c.draw_string(ft, Vector2(bx + gw + 5, 11 + (ft.get_ascent(10) - ft.get_descent(10)) * 0.5), I18n.tx(b.txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, a))
		x += w + gap
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _draw_cb_bar(c: Control) -> void:
	var w := c.size.x
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.12)
	sb.set_corner_radius_all(1)
	c.draw_style_box(sb, Rect2(0, 0, w, 2))
	if _cbFrac > 0:
		c.draw_rect(Rect2(0, 0, w * _cbFrac, 2), Color(CB_COL[clampi(_cbTierShown, 0, 3)]))

var _ultTex: Texture2D = null
var _ultTexId := ""
func _draw_bolt(c: Control) -> void:
	# kahramanın süper güç resmi: yuvarlak madalyon (dolunca parlak, dolarken soluk)
	var cid := ""
	if g and g.player: cid = str(g.player.charId)
	if cid != _ultTexId:
		_ultTexId = cid
		var pth := "res://assets/ui/art/ult/" + cid + ".png"
		_ultTex = load(pth) if cid != "" and ResourceLoader.exists(pth) else null
	if _ultTex:
		var ready2 := _ultSt == 2
		var ctr := Vector2(31, 31)
		var r := 27.0
		var pts2 := PackedVector2Array(); var uvs := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.0
			var v := Vector2(cos(a), sin(a))
			pts2.append(ctr + v * r); uvs.append(Vector2(0.5, 0.5) + v * 0.47)
		var mc := Color.WHITE if ready2 else Color(0.5, 0.5, 0.56)
		c.draw_colored_polygon(pts2, mc, uvs, _ultTex)
		c.draw_arc(ctr, r, 0, TAU, 48, Color(0, 0, 0, 0.55), 2.5, true)
		if ready2: c.draw_arc(ctr, r + 1.5, 0, TAU, 48, Color(_ultCol, 0.9), 2.0, true)
		return
	var k := 26.0 / 24.0
	var pts := PackedVector2Array()
	for p in BOLT: pts.append(p * k)
	var ready_ := _ultSt == 2
	if ready_:
		var sh := PackedVector2Array()
		for p in pts: sh.append(p + Vector2(0, 1))
		c.draw_colored_polygon(sh, Color(0, 0, 0, 0.6))
	var col := Color.WHITE if ready_ else Color(207 / 255.0, 214 / 255.0, 226 / 255.0, 0.45)
	c.draw_colored_polygon(pts, col)
	# çokgen dolgusu kenar yumuşatmasız → yarım piksellik yumuşak kontur
	var ring := pts.duplicate()
	ring.append(pts[0])
	c.draw_polyline(ring, Color(col, col.a * 0.6), 0.75, true)

func _draw_bm_lines(c: Control) -> void:
	var w := c.size.x
	var x0 := w * 0.12
	var x1 := w * 0.88
	var cs := [Color(0, 0, 0, 0), Color("#b06a49"), Color("#f0c7a6"), Color("#b06a49"), Color(0, 0, 0, 0)]
	for y in [0.0, c.size.y - 1.5]:
		for i in 4:
			var a := lerpf(x0, x1, i / 4.0)
			var b := lerpf(x0, x1, (i + 1) / 4.0)
			var ca: Color = cs[i]
			var cb_: Color = cs[i + 1]
			if ca.a == 0: ca = Color(cb_, 0)
			if cb_.a == 0: cb_ = Color(ca, 0)
			c.draw_polygon(PackedVector2Array([Vector2(a, y), Vector2(b, y), Vector2(b, y + 1.5), Vector2(a, y + 1.5)]), PackedColorArray([ca, cb_, cb_, ca]))

func _draw_toast(c: Control) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(18 / 255.0, 21 / 255.0, 31 / 255.0, 0.96)
	sb.border_color = Color("#6b5320")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 15
	sb.shadow_offset = Vector2(0, 10)
	c.draw_style_box(sb, Rect2(Vector2.ZERO, c.size))

# ═══════════ GİRİŞ (düğmeler) ═══════════

func _hit(p: Vector2, pos: Vector2, sz: Vector2, slop := 4.0) -> bool:
	return Rect2(pos - Vector2(slop, slop), sz + Vector2(slop, slop) * 2).has_point(p)

func _input(ev: InputEvent) -> void:
	if not root.visible or not shown: return
	if ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		if st.pressed:
			if g.state != "playing": return
			var pp := _pause_pos()
			if _hit(st.position, pp, Vector2(42, 42)):
				_pausePress = st.index
				get_viewport().set_input_as_handled()
				return
			var uc := ult.position + Vector2(37, 37)
			if st.position.distance_to(uc) <= 37 + 4:
				_ultPress = st.index
				get_viewport().set_input_as_handled()
				# web: pointerdown → anında ateş; olmazsa "nope" sarsıntısı
				if not g.ult.fire(): _ultNopeAt = _t
				return
		else:
			if st.index == _pausePress:
				_pausePress = -1
				get_viewport().set_input_as_handled()
				var pp2 := _pause_pos()
				if _hit(st.position, pp2, Vector2(42, 42), 12) and g.state == "playing":
					g.audio.play("click")
					g.pause_game()
			elif st.index == _ultPress:
				_ultPress = -1
				get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:
		var sd := ev as InputEventScreenDrag
		if sd.index == _ultPress or sd.index == _pausePress: get_viewport().set_input_as_handled()

# ═══════════ API (ui.js) ═══════════

func show_game() -> void:
	root.visible = true
	shown = true
	bossBox.visible = g.enemies.boss != null
	_ultPc = -1; _ultSt = -1; _ultRar = -1
	_puKey = ""
	_cache_reset()
	update_hud()

func hide_hud() -> void:
	root.visible = false
	shown = false
	banner.visible = false
	_pausePress = -1
	_ultPress = -1

var cXp := -1
var cLevel := -1
var cWave := ""
var cTimer := -999
var cMoney := -1
var cBoss := -1

func _cache_reset() -> void:
	cXp = -1; cLevel = -1; cWave = ""; cTimer = -999; cMoney = -1; cBoss = -1

func update_hud() -> void:
	var p = g.player
	var xpPct := mini(100, int(floor(float(p.xp) / maxf(1, float(p.xpNext)) * 100)))
	if xpPct != cXp:
		_xpFrom = _xp_now(); _xpTo = xpPct / 100.0; _xpAt = _t
		cXp = xpPct
	if p.level != cLevel:
		cLevel = p.level
		vLevel.text = str(p.level)
	_wTot = int(g.msn.get("waves", 0)) if g.msn else 0
	var waveStr := "DALGA " + str(g.wave) + ("/" + str(_wTot) if _wTot > 0 else "")
	if waveStr != cWave:
		cWave = waveStr
		tWave.text = waveStr
		_wAt = _t
		_wDur = maxf(1.0, float(g.waveTimer))
	# v56 D2 · HAYALET
	var gd = Journey.ghost_delta(g)
	if gd != _gd:
		_gd = gd
		var vis: bool = gd != null
		if vis != ghost.visible:
			ghost.visible = vis
			_layout()
		if vis:
			ghostTxt.text = ("+" + str(gd) if gd >= 0 else str(gd)) + " REKOR"
			ghostTxt.color = Color("#8fd6a4") if gd >= 0 else Color("#ff8a94")
			ghost.size = Vector2(ghostTxt.text_width() + 12, 12)
			ghostTxt.position = Vector2(6, 1)
			_layout()
	# v61 süper halkası
	if g.ult:
		var U = g.ult
		var pc := int(round(U.charge / 80.0 * 100))
		if pc != _ultPc:
			_ultPc = pc
			ringMat.set_shader_parameter("p", float(pc))
		var st := 2 if U.ready else 1
		if st != _ultSt or U.rar != _ultRar:
			_ultSt = st; _ultRar = U.rar
			_ultCol = JS.col(U.id.col)
			_ult_style()
	# v59 KATLİAM rozeti
	var n := int(g._cbN)
	var age: float = g.time - g._cbT
	var live := n >= 5 and age < 1.4
	if live != _cbLive:
		_cbLive = live
		_cbOnAt = _t
		_cbAFrom = cb.modulate.a if cb.visible else 0.0
		_cbXFrom = _cbX if cb.visible else -24.0
		cb.visible = true
	if live:
		if n != _cbShown:
			_cbShown = n
			cbB.text = "×" + str(n)
			_cbBumpAt = _t
			_cb_size()
		var tier := int(g._cbTier)
		if tier != _cbTierShown:
			_cbTierShown = tier
			cbSmall.text = CB_TIER[clampi(tier, 0, 3)]
			var cc := Color(CB_COL[clampi(tier, 0, 3)])
			cbSmall.color = cc
			cbB.shadow_list = [[Color(0, 0, 0, 0.7), 0.0, 2.0, 0.0], [cc, 0.0, 0.0, 12.0]]
			(cbBg.material as ShaderMaterial).set_shader_parameter("bcol", cc)
			if tier >= 1 and _cbClassTier == 0: _cbTierAt = _t
			_cbClassTier = tier
			_cb_size()
		_cbFrac = maxf(0, 1 - age / 1.4)
		cbBar.queue_redraw()
	elif _cbShown:
		_cbShown = 0
		_cbTierShown = -1
	var tShow: int
	if g.is_boss_wave(g.wave): tShow = -1
	else: tShow = int(ceil(g.waveTimer))
	if tShow != cTimer:
		cTimer = tShow
		tTimer.text = "BOSS" if tShow < 0 else _fmt_time(tShow)
		_timerDanger = tShow >= 0 and tShow <= 5
		tTimer.color = C_BLOOD if _timerDanger else Color("#ffd76a")
	var money := int(floor(p.money))
	if money != cMoney:
		cMoney = money
		vMoney.text = str(money)
	var boss = g.enemies.boss
	if boss:
		var pct := maxi(0, int(round(float(boss.hp) / float(boss.maxHp) * 200)))
		if pct != cBoss:
			_bFrom = _boss_now(); _bTo = pct / 200.0; _bAt = _t
			cBoss = pct
	# ETKİN GÜÇ ROZETLERİ
	var PW = g.powerups
	if PW:
		var sh := int(ceil(PW.shieldT))
		var fr := int(ceil(PW.freezeT))
		var mg := int(ceil(PW.magnetT))
		var key := str(sh) + "|" + str(fr) + "|" + str(mg)
		if key != _puKey:
			_puKey = key
			var had := _pu.size()
			_pu.clear()
			if sh > 0: _pu.append(_badge("O", "KALKAN " + str(sh), "#ffd45a", sh <= 2))
			if fr > 0: _pu.append(_badge("*", "DONUK " + str(fr), "#a8e8ff", fr <= 1))
			if mg > 0: _pu.append(_badge("U", "ÇEKİM " + str(mg), "#5ad2ff", mg <= 2))
			_puAt = _t
			if (had > 0) != (_pu.size() > 0): _layout()

func _badge(gl: String, txt: String, col: String, ending: bool) -> Dictionary:
	var gw := UIK.font(true, 900, 1.2).get_string_size(I18n.tx(gl), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var tw := UIK.font(true, 800, 1.2).get_string_size(I18n.tx(txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	return {"g": gl, "txt": txt, "col": Color(col), "ending": ending, "gw": gw, "w": 1 + 5 + gw + 5 + tw + 8 + 1}

func _fmt_time(sec: int) -> String:
	var s := maxi(0, sec)
	return "%02d:%02d" % [s / 60, s % 60]

func _xp_now() -> float:
	return lerpf(_xpFrom, _xpTo, UIK.ez(UIK.EASE_OUT, clampf((_t - _xpAt) / 0.16, 0, 1)))

func _boss_now() -> float:
	return lerpf(_bFrom, _bTo, clampf((_t - _bAt) / 0.12, 0, 1))

func _ult_style() -> void:
	var ready_ := _ultSt == 2
	ringMat.set_shader_parameter("uc", _ultCol)
	ringMat.set_shader_parameter("ready", 1.0 if ready_ else 0.0)
	if ready_:
		# radial-gradient(circle at 50% 30%, mix(uc 60%, #fff), mix(uc 60%, #3a1a10) 72%)
		coreMat.set_shader_parameter("c0", _ultCol.lerp(Color.WHITE, 0.4))
		coreMat.set_shader_parameter("c1", _ultCol.lerp(Color("#3a1a10"), 0.4))
		coreMat.set_shader_parameter("cy", 0.30)
		coreMat.set_shader_parameter("stop", 0.72)
		coreMat.set_shader_parameter("hl", 0.5)
		coreMat.set_shader_parameter("sh", 0.0)
		coreMat.set_shader_parameter("glow", Color(_ultCol, 1.0))
		ultLab.color = _ultCol
	else:
		coreMat.set_shader_parameter("c0", Color("#3a3040"))
		coreMat.set_shader_parameter("c1", Color("#140f18"))
		coreMat.set_shader_parameter("cy", 0.32)
		coreMat.set_shader_parameter("stop", 0.70)
		coreMat.set_shader_parameter("hl", 0.14)
		coreMat.set_shader_parameter("sh", 0.5)
		coreMat.set_shader_parameter("glow", Color(0, 0, 0, 0))
		ultLab.color = Color(207 / 255.0, 214 / 255.0, 226 / 255.0, 0.6)
	ultIcon.queue_redraw()

func _cb_size() -> void:
	var cw := maxf(cbSmall.text_width(), cbB.text_width())
	var w := maxf(64, 3 + 8 + cw + 9)
	var h := 5 + 9 + 1 + 22 + 1 + 5 + 6
	_panel_size(cbBg, Vector2(w, h))
	cb.size = Vector2(w, h)
	cb.pivot_offset = Vector2(w * 0.5, h * 0.5)
	cbSmall.position = Vector2(11, 5)
	cbB.position = Vector2(11, 15)
	cbB.pivot_offset = Vector2(0, 22 * 0.6)
	cbBar.position = Vector2(11, 15 + 22 + 1 + 3)
	cbBar.size = Vector2(w - 11 - 9, 2)

func banner_show(main: String, sub = "") -> void:
	bnMain.text = main
	_bnSub = sub != null and str(sub) != ""
	bnSub.text = str(sub) if _bnSub else ""
	bnSub.visible = _bnSub
	_bnAt = _t
	banner.visible = true

func _draw_boss_bar() -> void:
	var r := Rect2(Vector2.ZERO, bossBar.size)
	bossBar.draw_style_box(_sbS(Color("#e0a040"), 9), r.grow(3.0))
	bossBar.draw_style_box(_sbS(Color("#08070b"), 8), r.grow(1.6))
	bossBar.draw_style_box(_sbS(Color("#2a1218"), 7), r)
	var w1 := r.size.x * _bDrawn.y
	var w0 := r.size.x * _bDrawn.x
	if w1 > 6.0: bossBar.draw_style_box(_sbS(Color("#ffd9a0"), 7), Rect2(0, 0, w1, r.size.y))
	if w0 > 6.0:
		bossBar.draw_style_box(_sbS(Color("#d61f36"), 7), Rect2(0, 0, w0, r.size.y))
		bossBar.draw_style_box(_sbS(Color("#ff7a86"), 2), Rect2(5, 3, maxf(0.0, w0 - 10.0), 3.5))
	for i in range(1, 4): bossBar.draw_rect(Rect2(r.size.x * i * 0.25 - 0.8, 2, 1.6, r.size.y - 4), Color(0, 0, 0, 0.4))

func show_boss_bar(nm) -> void:
	_bTrail = 1.0
	bossName.text = str(nm)
	if not bossBox.visible:
		bossBox.visible = true
		_layout()
	cBoss = -1
	_bFrom = 1.0; _bTo = 1.0

func hide_boss_bar() -> void:
	if bossBox.visible:
		bossBox.visible = false
		_layout()

func hurt_flash() -> void:
	_hurtA0 = _hurtA
	_hurtOn = true
	_hurtAt = _t

func set_danger(on: bool) -> void:
	if on == _dangerOn: return
	_dangerOn = on
	_dangerAt = _t

func hurt_dir(a: float) -> void:
	var cx := W * 0.5
	var cy := H * 0.5
	var ux := cos(a)
	var uy := sin(a)
	var t := minf(cx / absf(ux) if absf(ux) > 1e-3 else 1e9, cy / absf(uy) if absf(uy) > 1e-3 else 1e9)
	hurtArc.position = Vector2(cx + ux * t, cy + uy * t) - Vector2(150, 75)
	hurtArc.rotation = a + PI / 2
	_arcAt = _t
	hurtArc.visible = true

func boss_moment(kind: String, nm) -> void:
	if not BM.has(kind): return
	var M: Dictionary = BM[kind]
	_bmKind = kind
	bmOn = true
	bm.visible = true
	_bmAt = _t
	_bmUntil = _t + M.ms / 1000.0
	bmK.text = M.k
	bmN.text = "ÖFKELENDİ" if kind == "phase1" else ("SON ÇIRPINIŞ" if kind == "phase2" else (str(nm) if nm != null else ""))
	bmL.text = M.l
	var t := Color(0, 0, 0, 0)
	match kind:
		"phase2": _set_radial(bmVeilMat, t, 0.35, Color(170 / 255.0, 10 / 255.0, 24 / 255.0, 0.6), 1.0, Vector2(0.5, 0.5), Vector2(1.2, 0.8))
		"down": _set_radial(bmVeilMat, Color(240 / 255.0, 199 / 255.0, 122 / 255.0, 0.18), 0.0, Color(10 / 255.0, 6 / 255.0, 4 / 255.0, 0.55), 1.0, Vector2(0.5, 0.5), Vector2(1.2, 0.8))
		"fall": _set_radial(bmVeilMat, t, 0.30, Color(120 / 255.0, 8 / 255.0, 18 / 255.0, 0.62), 1.0, Vector2(0.5, 0.5), Vector2(1.2, 0.9))
		"rise": _set_radial(bmVeilMat, Color(240 / 255.0, 199 / 255.0, 166 / 255.0, 0.22), 0.0, t, 0.70, Vector2(0.5, 0.55), Vector2(1.2, 0.9))
		_: _set_radial(bmVeilMat, t, 0.45, Color(120 / 255.0, 10 / 255.0, 20 / 255.0, 0.45), 1.0, Vector2(0.5, 0.5), Vector2(1.2, 0.8))
	bmK.color = Color({"down": "#f0c77a", "fall": "#ff8a8f", "rise": "#f0c7a6"}.get(kind, "#ff8a7a"))
	bmN.ls = 5.46 if kind == "fall" else 1.64
	bmN.shadow_list = UIK.shadows("rgba(240, 199, 122, 0.55) 0px 0px 22px, rgb(0, 0, 0) 0px 2px 0px" if kind == "down" else "rgba(255, 59, 78, 0.45) 0px 0px 18px, rgb(0, 0, 0) 0px 2px 0px")
	_layout()

## olay simgesi (24 px, beyaz-krem kalın şekil): kristal · ruh damlası · rüzgâr · kese · kılıçlar · hedef · uyarı
static func _ev_glyph(c: CanvasItem, nm: String, o: Vector2) -> void:
	var col := Color("#fff4d6")
	var ink := Color(0, 0, 0, 0.55)
	if nm.begins_with("SUNAK"):
		var P := PackedVector2Array([o + Vector2(0, -12), o + Vector2(7, -4), o + Vector2(5, 6), o + Vector2(0, 12), o + Vector2(-5, 6), o + Vector2(-7, -4)])
		c.draw_colored_polygon(P, Color("#ffc23a"))
		c.draw_colored_polygon(PackedVector2Array([P[0], P[1], o + Vector2(0, -2)]), Color("#fff0b0"))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -2), P[1], P[2], P[3]]), Color("#f08a1a"))
	elif nm.begins_with("RUH"):
		c.draw_circle(o + Vector2(0, 3), 8.0, Color("#8fdcff"), true, -1.0, true)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-7, 0), o + Vector2(1, -13), o + Vector2(7, 0)]), Color("#8fdcff"))
		c.draw_circle(o + Vector2(-3, 3), 1.9, ink, true, -1.0, true); c.draw_circle(o + Vector2(3, 3), 1.9, ink, true, -1.0, true)
	elif nm.begins_with("RÜZ"):
		for i in 3:
			var y := -7.0 + i * 7.0
			var L := [8.0, 11.0, 6.0][i] as float
			c.draw_line(o + Vector2(-11, y), o + Vector2(L - 3.0, y), col, 3.0, true)
			c.draw_arc(o + Vector2(L - 3.0, y - 3.0), 3.0, -PI * 0.6, PI * 0.5, 10, col, 3.0, true)
	elif nm.begins_with("ALTIN"):
		c.draw_circle(o + Vector2(0, 3), 9.0, Color("#c98a3a"), true, -1.0, true)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-6, -11), o + Vector2(6, -11), o + Vector2(3, -4), o + Vector2(-3, -4)]), Color("#c98a3a"))
		c.draw_circle(o + Vector2(0, 3), 5.0, Color("#ffd95a"), true, -1.0, true)
	elif nm.begins_with("MEYDAN"):
		for sg in [-1.0, 1.0]:
			c.draw_line(o + Vector2(-9 * sg, -10), o + Vector2(7 * sg, 7), col, 3.6, true)
			c.draw_line(o + Vector2(3 * sg, 10), o + Vector2(10 * sg, 3), Color("#ffc23a"), 3.0, true)
	elif nm.begins_with("AV"):
		c.draw_arc(o, 8.5, 0, TAU, 28, col, 2.8, true)
		c.draw_circle(o, 2.8, col, true, -1.0, true)
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2)
			c.draw_line(o + d * 6.0, o + d * 13.0, col, 2.8, true)
	else:
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -12), o + Vector2(12, 9), o + Vector2(-12, 9)]), Color("#ffc23a"))
		c.draw_rect(Rect2(o + Vector2(-1.6, -5), Vector2(3.2, 8)), ink); c.draw_rect(Rect2(o + Vector2(-1.6, 4.4), Vector2(3.2, 3)), ink)

func event_banner(nm: String, sub: String, col) -> void:
	var ec := JS.col(col)
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	var b := _txt(box).style(true, 800, 16, 1.6, ec, "rgba(0, 0, 0, 0.7) 0px 2px 0px", 22)
	b.text = nm
	var e := _txt(box).style(false, 400, 11, 0, "#d8d2dc", "", 14)
	e.text = sub
	var tw := maxf(b.text_width(), e.text_width())
	var w := minf(62 + tw + 20, W * 0.9)
	var h := 56.0
	var bg := Draw.new(func(c: Control):
		ComicSkin.nine(c, "panel", Rect2(0, 0, w, h), 1.0, ComicSkin.COAL)
		ComicSkin.nine(c, "panel_gloss", Rect2(0, 0, w, h), 1.0)
		ComicSkin.soft(c, Vector2(30, h * 0.5), Vector2(60, 40), Color(ec, 0.28)))
	bg.size = Vector2(w, h)
	box.add_child(bg)
	box.move_child(bg, 0)
	var gem := Draw.new(func(c: Control):
		ComicSkin.medal(c, Vector2(20, 20), 21.0, ec.darkened(0.45))
		_ev_glyph(c, nm, Vector2(20, 20)))
	gem.size = Vector2(40, 40)
	gem.pivot_offset = Vector2(20, 20)
	gem.position = Vector2(10, (h - 40) * 0.5)
	box.add_child(gem)
	b.position = Vector2(60, 9)
	e.position = Vector2(60, 9 + 22 + 1)
	box.size = Vector2(w, h)
	box.pivot_offset = Vector2(w * 0.5, h * 0.5)
	_evs.append({"node": box, "gem": gem, "at": _t})

func ult_flash(col, rar: int) -> void:
	if Settings.data.get("rm", false): return
	var uc := JS.col(col)
	var r: ColorRect
	if rar >= 4: r = _radial(root, Color(uc, 0.18), 0.2, Color(uc, 0.6), 1.0, Vector2(0.5, 0.55), Vector2(0.7, 0.6))
	else: r = _radial(root, Color(uc, 0), 0.4, Color(uc, 0.45), 1.0, Vector2(0.5, 0.55), Vector2(0.7, 0.6))
	r.size = Vector2(W, H)
	root.move_child(r, 1)
	_flashes.append({"node": r, "at": _t})

func toast(msg: String) -> void:
	_toastTxt.text = msg
	var w := _toastTxt.text_width() + 40 + 2
	toastBox.size = Vector2(w, 36)
	_toastTxt.position = Vector2(w * 0.5, 11)
	if _t > _toastUntil + 0.2: _toastAt = _t
	_toastUntil = _t + 1.8
	toastBox.visible = true
	toastBox.queue_redraw()

func set_dying(on: bool) -> void:
	if on == _dying: return
	_dying = on
	_dyFrom = _dyK
	_dyAt = _t
	if Settings.data.get("rm", false): _dyAt = -9

func set_nm_run(on: bool) -> void:
	nmVeil.visible = on

# ═══════════ KARE ═══════════

func _process(dt: float) -> void:
	_t += dt
	if skBar and g and g.skills and not g.skills.list.is_empty(): skBar.queue_redraw()
	var r := get_viewport().get_visible_rect().size
	if r.x != W or r.y != H: _layout()
	var rm: bool = Settings.data.get("rm", false)
	# düşüş filtresi (0,6 sn ease-out)
	var dyT := 1.0 if _dying else 0.0
	_dyK = lerpf(_dyFrom, dyT, UIK.ez(UIK.EASE_OUT, clampf((_t - _dyAt) / 0.6, 0, 1)))
	dyingRect.visible = _dyK > 0.001
	if dyingRect.visible: (dyingRect.material as ShaderMaterial).set_shader_parameter("k", _dyK)
	# hasar vinyeti: flash → 40 ms ease-in; 130 ms sonra → 90 ms ease-out
	if _hurtOn and _t - _hurtAt >= 0.13: _hurtOn = false; _hurtAt = _t; _hurtA0 = _hurtA
	if _hurtOn: _hurtA = lerpf(_hurtA0, 1.0, UIK.ez(UIK.EASE_IN, clampf((_t - _hurtAt) / 0.04, 0, 1)))
	else: _hurtA = lerpf(_hurtA0, 0.0, UIK.ez(UIK.EASE_OUT, clampf((_t - _hurtAt) / 0.09, 0, 1)))
	vigHurt.visible = _hurtA > 0.002
	if vigHurt.visible: (vigHurt.material as ShaderMaterial).set_shader_parameter("opacity", _hurtA)
	# tehlike vinyeti: dangerBeat 1,05 sn (lub-dub)
	vigDanger.visible = _dangerOn
	if _dangerOn:
		var dk: float = 0.6 if rm else UIK.kf([[0.0, 0.35], [0.12, 0.95], [0.24, 0.5], [0.34, 0.85], [0.6, 0.35], [1.0, 0.35]], fmod(_t - _dangerAt, 1.05) / 1.05, UIK.EASE_IN_OUT)
		(vigDanger.material as ShaderMaterial).set_shader_parameter("opacity", dk)
	# yönlü hasar yayı: 0,95 → 0, 340 ms ease-out
	if hurtArc.visible:
		var ak := (_t - _arcAt) / 0.34
		if ak >= 1: hurtArc.visible = false
		else: hurtArc.modulate.a = lerpf(0.95, 0.0, UIK.ez(UIK.EASE_OUT, ak))
	if root.visible: _tick_hud(rm)
	_tick_banner()
	_tick_bm()
	_tick_toast()

var _hurtA0 := 0.0

func _tick_hud(rm: bool) -> void:
	# XP dolumu (scaleX, 160 ms ease-out) + parıltı
	xpHold.scale = Vector2(_xp_now(), 1.0)
	xpGlint.visible = false
	comic.queue_redraw()
	# süre: ≤5 sn nabız (0,5 sn, %50 opaklık)
	tTimer.modulate.a = UIK.kf([[0.0, 1.0], [0.5, 0.5], [1.0, 1.0]], fmod(_t, 0.5) / 0.5, UIK.EASE_IN_OUT) if _timerDanger else 1.0
	# boss dolgusu (120 ms doğrusal)
	if bossBox.visible:
		var bv := Vector2(_boss_now(), maxf(_boss_now(), move_toward(_bTrail, _bTo, get_process_delta_time() * 0.35)))
		_bTrail = bv.y
		if not bv.is_equal_approx(_bDrawn):
			_bDrawn = bv
			bossBar.queue_redraw()
	# rozetler
	if _pu.size(): puRow.queue_redraw()
	# süper: nefes 1,3 sn · ışın dönüşü 6 sn · basılı 0,92 · "nope" sarsıntısı
	var ready_ := _ultSt == 2
	var s := 1.0
	if ready_ and not rm: s = UIK.kf([[0.0, 1.0], [0.5, 1.08], [1.0, 1.0]], fmod(_t, 1.3) / 1.3, UIK.EASE_IN_OUT)
	var pt := 1.0 if _ultPress >= 0 else 0.0
	_ultPressK += (pt - _ultPressK) * (1 - exp(-get_process_delta_time() / 0.07))
	s *= lerpf(1.0, 0.92, _ultPressK)
	var nx := 0.0
	var na := (_t - _ultNopeAt) / 0.3
	if na < 1: nx = UIK.kf([[0.0, 0.0], [0.25, -3.0], [0.75, 3.0], [1.0, 0.0]], na, UIK.EASE)
	ultCore.scale = Vector2(s, s)
	ultCore.position = Vector2(-10 + nx, -10)
	ultIcon.scale = Vector2(s, s)
	var io := 6.0 if _ultTex else 24.0
	ultIcon.position = Vector2(io + nx, io)
	if ready_ and not rm: ringMat.set_shader_parameter("spin", fmod(_t, 6.0) / 6.0 * TAU)
	# katliam rozeti: açılış/kapanış (opaklık 220 ms ease · translateX 320 ms POP), sayı vuruşu, kademe
	if cb.visible:
		var oa := clampf((_t - _cbOnAt) / 0.22, 0, 1)
		var ox := clampf((_t - _cbOnAt) / 0.32, 0, 1)
		var tgtA := 1.0 if _cbLive else 0.0
		var tgtX := 0.0 if _cbLive else -24.0
		var a := lerpf(_cbAFrom, tgtA, UIK.ez(UIK.EASE, oa))
		var x := lerpf(_cbXFrom, tgtX, UIK.ez(UIK.POP, ox))
		cb.modulate.a = a
		_cbX = x
		cb.position = Vector2(sa[3] + 10 + x, maxf(_hudH * 0.36, _lvl_center().y + 42.0))
		var ts := 1.0
		var tk := (_t - _cbTierAt) / 0.42
		if tk < 1 and not rm: ts = lerpf(1.25, 1.0, UIK.ez(UIK.POP, tk))
		cb.scale = Vector2(ts, ts)
		var bs := 1.0
		var bk := (_t - _cbBumpAt) / 0.24
		if bk < 1 and not rm: bs = lerpf(1.35, 1.0, UIK.ez(UIK.POP, bk))
		cbB.scale = Vector2(bs, bs)
		if not _cbLive and oa >= 1 and ox >= 1: cb.visible = false
	# olay pankartları
	for i in range(_evs.size() - 1, -1, -1):
		var E: Dictionary = _evs[i]
		var box: Control = E.node
		var age: float = _t - E.at
		if age >= 2.6:
			box.queue_free()
			_evs.remove_at(i)
			continue
		var top := _evTop + (40.0 if bmOn else 0.0)
		var y := 0.0
		var sc := 0.86
		var al := 1.0
		if age < 0.48:
			var k := UIK.ez(UIK.POP, age / 0.48)
			y = lerpf(-24, 0, k); sc = lerpf(0.78, 0.86, k); al = clampf(k, 0, 1)
		if age >= 2.2:
			var k2 := UIK.ez(UIK.EASE, clampf((age - 2.2) / 0.38, 0, 1))
			y = lerpf(0, -14, k2); al = 1 - k2
		box.position = Vector2(W * 0.5 - box.size.x * 0.5, top + y)
		box.scale = Vector2(sc, sc)
		box.modulate.a = al
		(E.gem as Control).position.y = 8.0 + UIK.kf([[0.0, 0.0], [0.5, -4.0], [1.0, 0.0]], fmod(age, 1.4) / 1.4, UIK.EASE_IN_OUT)
	# süper flaşları (650 ms ease-out; 700 ms'de silinir)
	for i in range(_flashes.size() - 1, -1, -1):
		var F: Dictionary = _flashes[i]
		var fa: float = _t - F.at
		if fa >= 0.7:
			(F.node as Node).queue_free()
			_flashes.remove_at(i)
		else:
			((F.node as ColorRect).material as ShaderMaterial).set_shader_parameter("opacity", 1.0 - UIK.ez(UIK.EASE_OUT, minf(1, fa / 0.65)))

func _tick_banner() -> void:
	if not banner.visible: return
	var age := _t - _bnAt
	if age >= 2.0:
		banner.visible = false
		return
	var p := age / 2.0
	var E := [0.16, 1.0, 0.3, 1.0]
	var op: float = UIK.kf([[0.0, 0.0], [0.18, 1.0], [0.75, 1.0], [1.0, 0.0]], p, E)
	var sx: float = UIK.kf([[0.0, 1.62], [0.18, 1.0], [1.0, 0.96]], p, E)
	var sy: float = UIK.kf([[0.0, 1.4], [0.18, 1.0], [1.0, 0.96]], p, E)
	var ty: float = UIK.kf([[0.0, -10.0], [0.18, 0.0], [1.0, 0.0]], p, E)
	bnMain.pivot_offset = Vector2(0, 53 * 0.5)
	bnMain.scale = Vector2(sx, sy)
	bnMain.position = Vector2(0, ty * sy)
	bnMain.modulate.a = op
	if _bnSub:
		bnSub.modulate.a = UIK.kf([[0.0, 0.0], [0.12, 0.0], [0.22, 1.0], [0.75, 1.0], [1.0, 0.0]], p, UIK.EASE)
	banner.modulate.a = 0.0 if bmOn else 1.0

func _tick_bm() -> void:
	if not bm.visible: return
	if _t >= _bmUntil:
		bm.visible = false
		bmOn = false
		return
	var age := _t - _bmAt
	var va: float = UIK.kf([[0.0, 0.0], [0.15, 1.0], [1.0, 0.6]], minf(1, age / 2.4), UIK.EASE_OUT)
	bmVeilMat.set_shader_parameter("opacity", va)
	var k := UIK.ez([0.2, 1.4, 0.4, 1.0], minf(1, age / 0.5))
	bmPlate.scale = Vector2(lerpf(1.42, 1.0, k), lerpf(1.25, 1.0, k))

func _tick_toast() -> void:
	if not toastBox.visible: return
	var on := _t < _toastUntil
	var k: float
	if on: k = UIK.ez(UIK.EASE, clampf((_t - _toastAt) / 0.2, 0, 1))
	else:
		k = 1.0 - UIK.ez(UIK.EASE, clampf((_t - _toastUntil) / 0.2, 0, 1))
		if k <= 0:
			toastBox.visible = false
			return
	toastBox.modulate.a = k
	toastBox.position = Vector2((W - toastBox.size.x) * 0.5, H - sa[2] - 110 - 36 + 8 * (1 - k))

func _draw_skills(c: Control) -> void:
	if g == null or g.skills == null: return
	var L: Array = g.skills.list
	var n := L.size()
	for i in n:
		var s: Dictionary = L[i]
		var d: Dictionary = s.def
		var gear: bool = d.get("gear", false)
		var R := 19.0 if gear else 23.0
		var ctr := Vector2(150 - 23.0 - 4 - i * (2 * 23.0 + 12), 37 + 10 + (4.0 if gear else 0.0))
		var col := Color(str(d.get("c", "#ffffff")))
		var ready: bool = s.cd <= 0.45
		c.draw_circle(ctr + Vector2(0, 3), R + 3, INK)
		c.draw_circle(ctr, R + 3, INK)
		c.draw_circle(ctr, R, col.darkened(0.72))
		var id := str(d.get("icon", "")) if not gear else "g:" + str(d.get("gicon", ""))
		if not _skTex.has(id):
			var pth := ("res://assets/ui/art/skill/" + id + ".png") if not gear else ("res://assets/ui/art/gear/" + str(d.get("gicon", "")) + ".png")
			_skTex[id] = load(pth) if ResourceLoader.exists(pth) else null
		var tx: Texture2D = _skTex[id]
		if tx: c.draw_texture_rect(tx, Rect2(ctr - Vector2(R, R) * 0.92, Vector2(R, R) * 1.84), false)
		# bekleme dilimi: kalan süre kadar koyu pasta
		var f: float = clampf(s.cd / maxf(0.1, s.max), 0.0, 1.0)
		if f > 0.02:
			var pts := PackedVector2Array([ctr])
			var seg := 24
			for k in seg + 1:
				var a := -PI * 0.5 + TAU * f * float(k) / seg
				pts.append(ctr + Vector2(cos(a), sin(a)) * R)
			c.draw_colored_polygon(pts, Color(0.02, 0.01, 0.04, 0.62))
		# kenar: hazırken nadirlik renginde parlar, kullanılınca kısa parlama
		var fl: float = clampf(s.flash / 0.6, 0.0, 1.0)
		c.draw_arc(ctr, R + 1.0, 0, TAU, 32, col.lerp(Color.WHITE, fl) if (ready or fl > 0) else Color(0.35, 0.3, 0.42), 2.6 + fl * 2.0, true)
		if fl > 0.0: c.draw_arc(ctr, R + 4 + (1.0 - fl) * 10.0, 0, TAU, 32, Color(col.r, col.g, col.b, fl), 2.0, true)
		if gear:
			# efsanevi eşya rozeti: altın elmas
			var gp := ctr + Vector2(R * 0.72, R * 0.72)
			c.draw_colored_polygon(PackedVector2Array([gp + Vector2(0, -8), gp + Vector2(7, 0), gp + Vector2(0, 8), gp + Vector2(-7, 0)]), INK)
			c.draw_colored_polygon(PackedVector2Array([gp + Vector2(0, -6), gp + Vector2(5, 0), gp + Vector2(0, 6), gp + Vector2(-5, 0)]), Color("#ffc94a"))
			continue

static func _sbx(bg: Color, r: int, bw := 0.0, bc := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = bg
	f.set_corner_radius_all(r)
	if bw > 0.0:
		f.set_border_width_all(int(ceil(bw)))
		f.border_color = bc
	f.anti_aliasing = true
	return f
