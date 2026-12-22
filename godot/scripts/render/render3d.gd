class_name Render3D
extends Node
## render3d.js — 3B Render Motoru (birebir).
## Oyunun tüm oynanış sahnesi (zemin, kahraman, düşmanlar, mermiler, cevherler,
## parçacıklar, alanlar) burada çizilir. Koordinat eşlemesi: oyun (x, y) → 3B (x, 0, z=y).
## Kamera: 44° eğik, 28° FOV perspektif; merkezde 1 dünya birimi ≈ 1 ekran pikseli.
## Godot düzeni: sahne kendi World3D'si olan bir SubViewport'ta çizilir (web'deki
## #game3d WebGL tuvali); boyutu Quality.dpr() ile ölçeklenir (dinamik çözünürlük)
## ve en alttaki CanvasLayer'da tam ekrana gerilir.
## Alt modüller: R3Weapons (süzülen imza silahları) · R3Fx (isabet/ateş/şimşek/
## cevher/parçacık/alan havuzları) · R3Enemies (düşman/boss modelleri, mermiler).

static var TILT := 0.6981317007977318     # 40° (dikeyden) — yukarıdan, okunaklı 3/4 bakış
static var CAM_FOV := 28.0
const ZOOM := 1.05
static var COS_TILT := 0.766044443118978
const TREE_SWAY := {"agac": 1, "fidan": 1}
const DECOR_SWAY := {"ot": 1, "cicek": 1, "saz": 1, "mantar": 1}
const DECOR_SCALE := {"ot": 2.4, "cicek": 2.3, "tas": 2.1, "mum": 1.9, "mantar": 1.9, "saz": 1.8, "kazik": 1.35, "kristal": 2.1, "kor": 2.0, "kemikP": 2.0, "disliP": 1.9, "yaprakP": 2.3, "kar": 2.1, "nilufer": 2.3}

var game
var tier := "mid"
var layer: CanvasLayer
var vp: SubViewport
var view: TextureRect
var scene: Node3D
var camera: Camera3D
var env: Environment
var camDist := 1150.0
## kamera biraz daha uzak (daha geniş görüş); görünür alan sınırları (doğma/ayıklama) da aynı
## oranda genişler — resize()
const CAM_NEAR := 1.26
## geliştirici: kamera uzaklık çarpanı (camzoom=0.4 → yakın çekim, stil incelemesi)
var _dev_zoom := 1.0
var _fixdt := 0.0
var _movT := 0.0
var cam_left := -185.0
var cam_right := 185.0
var cam_top := 560.0
var cam_bottom := -560.0
var _needsFrame := true
var _active := true
var _frozen := false
var _clock := 0.0
var _yaw := 0.0
var _rsPr := -1.0
var _rsW := -1.0
var _rsH := -1.0

# ── ışık durumu (global shader uniform'ları) ──
var _moonHex := Color("#d8e4ff")
var _rimHex := Color("#ff3b4e")
const MOON_POS := Vector3(-260, 420, -180)

# ── zemin ──
var ground: MeshInstance3D
var groundMat: ShaderMaterial
var voidGround: MeshInstance3D
var voidMat: ShaderMaterial
var isles: R3Isles
var death: R3Death
var _islesKey := ""
var _isleRock := Color("#4a4450")
var _isleDeep := Color("#07080d")
var cliff: MeshInstance3D
var cliffMat: ShaderMaterial
var _cliffArena := Vector4.ZERO
var _groundWorld := -1

# ── engeller / süsler / fx ──
var propTex: Texture2D
var propMat: ShaderMaterial
var treeMat: ShaderMaterial
var decorMat: ShaderMaterial
var propGroup: Node3D
var decorGroup: Node3D
var propMeshes := {}
var _propPal := ""
var _propLite := false
var _propStamp := -1
var _propGeos := {}
var decorMeshes := {}
var _decorStamp := -1
var fxMesh: IMesh
var _fxN := 0
const FX_CAP := 160

# ── görev çıpaları ──
var objGroup: Node3D
var npcMesh: MeshInstance3D
var shield              # R3Shield
var beacon: MeshInstance3D
var beaconMat: ShaderMaterial
var beaconRing: MeshInstance3D
var beaconRingMat: ShaderMaterial
var fieldChestView      # R3FieldChest

# ── kahraman ──
var playerRoot: Node3D
var playerShadow: MeshInstance3D
var heroMesh: Node3D
var _heroInst: Node3D        # kahraman sahnesinin kökü (playerRoot'un çocuğu) — değişimde bu silinir
var heroAnim: AnimationPlayer
var walkClip := ""
var walkRate := 1.0
var _walkPaused := false
var heroSkel: Skeleton3D
var idleBones = null
var _poseBase: Array = []
## Meshy kahramanları: animasyonun üstüne kol/el düzeltmesi [kemik, ek dönüş, ölçek]
var _armFix: Array = []
## armHold (meta): yürüyüşün kol hareketi yerine sabit, rahat kol duruşu + bacaklara eşlenen
## sade ileri-geri sallanma (Meshy yürüyüşünde eller bilekten kıvrılıp gövdeye giriyordu)
var _hold: Array = []         # [kemik, taban dönüşü]
var _holdArm := [-1, -1]      # LeftArm, RightArm
var _heroBaseY := 0.0
var _heroBaseValid := false
var _heroTopY := 91.0
var _strideT := 0.0
var heroReady := false
var _currentCharId := ""
var _heroCache := {}
var MODELS: Dictionary = {}

# ── alt modüller ──
var wpn      # R3Weapons
var fx       # R3Fx
var en       # R3Enemies

# ── atmosfer ──
var _atmoWorldId := -1

func _init(g = null) -> void:
	game = g
	name = "Render3D"

func _ready() -> void:
	tier = Quality.tier
	var f := FileAccess.open("res://assets/models/models_meta.json", FileAccess.READ)
	MODELS = JSON.parse_string(f.get_as_text()) if f else {}
	layer = CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# mobil GPU dolum bütçesi: yüksek çözünürlük + keskinleştirme asıl netliği verir; MSAA yalnız
	# yüksek kademede 2× (konturların kenarı), masaüstünde 4×
	# kenar yumuşatma: mobil GPU'lar döşemeli (TBDR) — MSAA çözümü yonga içinde, ucuz. Orta kademede
	# 2×, yüksekte 4×: model/kontur kenarları dişli (pikselli) görünmez
	vp.msaa_3d = Viewport.MSAA_4X if tier == "high" else (Viewport.MSAA_2X if tier == "mid" else Viewport.MSAA_DISABLED)
	vp.positional_shadow_atlas_size = 0
	add_child(vp)
	# cihaz ölçümü: performans raporu çizimin CPU/GPU süresini yazar (darboğaz teşhisi)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	PerfLog.vp_rid = vp.get_viewport_rid()
	view = TextureRect.new()
	view.texture = vp.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# keskinleştirme (CAS benzeri, 5 örnek): ölçeklenen 3B görüntü yumuşak/çamurlu durmasın
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/ui/sharpen.gdshader")
	view.material = sh
	layer.add_child(view)

	scene = Node3D.new()
	vp.add_child(scene)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#07080d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	scene.add_child(we)
	camera = Camera3D.new()
	camera.fov = CAM_FOV
	for a in OS.get_cmdline_user_args():
		if a.begins_with("camzoom="): _dev_zoom = float(a.substr(8))
		if a.begins_with("fixdt="): _fixdt = 1.0 / float(a.substr(6))
		if a.begins_with("tilt="):
			TILT = deg_to_rad(float(a.substr(5)))
			COS_TILT = cos(TILT)
		if a.begins_with("fov="):
			CAM_FOV = float(a.substr(4))
			camera.fov = CAM_FOV
		# geliştirici: global stil değeri — sg=r3_toon:0,r3_sat:1
		if a.begins_with("sg="):
			for kv in a.substr(3).split(","):
				var p := kv.split(":")
				if p.size() == 2: RenderingServer.global_shader_parameter_set(p[0], float(p[1]))
	camera.near = 80
	camera.far = 7000
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	scene.add_child(camera)
	camera.current = true

	_build_lights()
	_build_player_root()
	resize()

## Ağır kurulum (zemin/engel malzemeleri, düşman/efekt/silah çizicileri, kahraman modeli) kare kare:
## açılış yükleme ekranının animasyonu tek uzun karede donmasın (eskiden _ready içinde ~370 ms)
var built := false
func build_async() -> void:
	var tr := get_tree()
	_build_ground()
	await tr.process_frame
	en = R3Enemies.new(self)
	await tr.process_frame
	fx = R3Fx.new(self)
	await tr.process_frame
	death = R3Death.new(self)
	wpn = R3Weapons.new(self)
	await tr.process_frame
	_currentCharId = ""
	load_character(game.player.charId if game and game.player and game.player.charId else D.DEFAULT_CHAR)
	resize()
	built = true

## three Object3D karşılığı: Euler sırası XYZ olan boş düğüm
static func node(parent: Node = null) -> Node3D:
	var n := Node3D.new()
	n.rotation_order = EULER_ORDER_XYZ
	if parent: parent.add_child(n)
	return n

static func mesh_node(m: Mesh, mat: Material, parent: Node = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.rotation_order = EULER_ORDER_XYZ
	n.mesh = m
	if mat: n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 16384.0
	if parent: parent.add_child(n)
	return n

static func tex(path: String) -> Texture2D:
	return load(path) as Texture2D

## THREE.Color(a).lerp(THREE.Color(b), t) — doğrusal uzayda karışım, sRGB döner
static func lerp_lin(a: Color, b: Color, t: float) -> Color:
	return a.srgb_to_linear().lerp(b.srgb_to_linear(), t).linear_to_srgb()

# ═══════════ KURULUM ═══════════

func _build_lights() -> void:
	# gök yarıküresi daha nötr (mavi gök + kızıl kontur ten rengini leylağa çeviriyordu)
	RenderingServer.global_shader_parameter_set("r3_hemi_sky", Shd.lin3(Color("#6f7590"), 1.55))
	RenderingServer.global_shader_parameter_set("r3_hemi_ground", Shd.lin3(Color("#221d22"), 1.55))
	RenderingServer.global_shader_parameter_set("r3_ambient", Shd.lin3(Color("#8f94ae"), 0.65))
	RenderingServer.global_shader_parameter_set("r3_rim_dir", Vector3(320, 160, 260).normalized())
	_apply_light_colors()

func _apply_light_colors() -> void:
	# ana ışık sıcak-beyaz, ay rengi yalnız hafif bir ton (tam kızıl ay teni pembeye boyuyordu);
	# dünya rengi kontur ışığında kalır
	RenderingServer.global_shader_parameter_set("r3_moon_col", Shd.lin3(lerp_lin(Color("#fbf6f0"), _moonHex, 0.12), 1.75))
	RenderingServer.global_shader_parameter_set("r3_rim_col", Shd.lin3(_rimHex, 0.3))

func _build_ground() -> void:
	groundMat = ShaderMaterial.new()
	groundMat.shader = load("res://shaders/ground.gdshader")
	# yol kenarı gölgesi 2 ek doku okuması: düşük kademede kapalı
	groundMat.set_shader_parameter("shade", Quality.tier != "low")
	ground = mesh_node(Geo.plane(1, 1, 1, 1, -PI / 2), groundMat, scene)
	ground.visible = false
	# dış boşluk: ada uçurumun üstünde süzülür — paralakslı sis katları + dipte kıvılcımlar
	# (shaders/void.gdshader), kenarlardan inen kaya yarları (cliff.gdshader); renkler dünyadan
	voidMat = ShaderMaterial.new()
	voidMat.shader = load("res://shaders/void.gdshader")
	voidMat.set_shader_parameter("layers", 1.0 if Quality.tier == "low" else 2.0)
	voidMat.set_shader_parameter("noise", tex("res://assets/fx/void_noise.png"))
	voidGround = mesh_node(Geo.plane(14000, 14000, 1, 1, -PI / 2), voidMat, scene)
	voidGround.position.y = -2200          # adacıkların altında (sis katları shader'da sanal)
	isles = R3Isles.new()
	scene.add_child(isles)
	cliffMat = ShaderMaterial.new()
	cliffMat.shader = load("res://shaders/cliff.gdshader")
	cliff = mesh_node(null, cliffMat, scene)
	# engel/süs materyalleri — gren dokusu (ortalama ≈ 1,0 nötr çarpan)
	propTex = tex("res://assets/fx/prop_grain.png")
	propMat = Shd.basic({"map": "srgb", "repeat": true, "tex": propTex})
	# çizgi roman: engel/kaya/mezar taşlarına da mürekkep kontur (düşük kademede yok)
	if Quality.tier != "low": propMat.next_pass = Shd.outline(null, Color(0.5, 0.45, 0.42), 1.2)
	treeMat = _wind_mat(1.1e-4, 0, 1)
	decorMat = _wind_mat(0.012, 1.1, 0)
	propGroup = node(scene)
	decorGroup = node(scene)
	var q := Geo.plane(1, 1)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/atmo_fx.gdshader")
	fm.render_priority = 3
	fxMesh = IMesh.new(q, fm, FX_CAP)
	scene.add_child(fxMesh)
	_build_objective()

func _wind_mat(sway: float, push: float, fade: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wind.gdshader")
	m.set_shader_parameter("map", propTex)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("push", push)
	m.set_shader_parameter("fade", fade)
	return m

# ── SUNAK (dünya olayı): RUH PENÇESİ. Topraktan çıkan üç dev obsidyen pençe, ortada iç içe dönen
# halkaların arasında asılı ruh küresini kavrar. Çevrede altı kırık taş levha: halkada beklendikçe
# tek tek havalanıp rünü yanar (altıncısı yanınca kart seçimi). Zemin ışığı world_events.render'da.
var altarNode: Node3D
var _alOrb: MeshInstance3D
var _alHalo: MeshInstance3D
var _alBeam: MeshInstance3D
var _alRings: Array = []          # iç içe dönen halkalar
var _alClaws: Array = []          # pençe düğümleri (içeri kapanır)
var _alSlabs: Array = []          # [taş düğümü, rün malzemesi]
var _alMotes: Array = []          # küreye çekilen ruh parçacıkları

## yol boyunca kesit süpürme: P noktaları, R yarıçapları (köşeli kesit, sert yüzler)
static func _horn_geo(P: PackedVector3Array, R: PackedFloat32Array, n: int, flat_k := 0.62) -> ArrayMesh:
	var pos := PackedVector3Array(); var nrm := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var rows: Array = []
	for i in P.size():
		var d := (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized()
		var side := Vector3(0, 0, 1)
		var up := side.cross(d).normalized()
		var row := PackedVector3Array()
		for k in n:
			var a := TAU * (k + 0.5) / n
			row.append(P[i] + (up * cos(a) + side * sin(a) * flat_k) * R[i])
		rows.append(row)
	for i in P.size() - 1:
		var mid := (P[i] + P[i + 1]) * 0.5
		for k in n:
			var k1 := (k + 1) % n
			var q := [rows[i][k], rows[i][k1], rows[i + 1][k1], rows[i + 1][k]]
			var fn: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			if fn.length() < 0.5: fn = (q[2] - q[1]).cross(q[3] - q[2]).normalized()
			if fn.dot((q[0] + q[1] + q[2] + q[3]) * 0.25 - mid) < 0.0:
				fn = -fn
				q = [q[3], q[2], q[1], q[0]]
			var b := pos.size()
			for v in q:
				pos.append(v); nrm.append(fn); uv.append(Vector2(0.5, 0.5))
			idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	return Geo._mesh(pos, nrm, uv, idx)

func _build_altar() -> void:
	altarNode = node(scene)
	var stone := Shd.lit({"color": Color("#4d4a66"), "roughness": 0.7, "metalness": 0.0, "rim": true})
	stone.set_shader_parameter("rim_c", Vector3(0.45, 1.0, 0.92))
	stone.set_shader_parameter("rim_s", 1.0)
	stone.next_pass = Shd.outline(null, Color(0.04, 0.04, 0.08), 2.2)
	var rock := Shd.lit({"color": Color("#5f6472"), "roughness": 0.9, "metalness": 0.0, "rim": true})
	rock.set_shader_parameter("rim_c", Vector3(0.6, 1.0, 0.95))
	rock.set_shader_parameter("rim_s", 0.5)
	rock.next_pass = Shd.outline(null, Color(0.04, 0.04, 0.08), 2.0)
	var gold := Shd.lit({"color": Color("#e8b85a"), "metalness": 0.35, "roughness": 0.4, "emissive": Color("#8a4a08"), "emissive_k": 0.8})
	var glowm := Shd.lit({"color": Color("#7ff5e2"), "emissive": Color("#2fe0c8"), "emissive_k": 1.5, "roughness": 0.4, "rim": false})
	# pençe: dışarı açılıp tepede içeri kıvrılan sivri boynuz + altın bilezik + iç yüzünde ışıyan damar
	var P := PackedVector3Array(); var R := PackedFloat32Array()
	var V := PackedVector3Array(); var VR := PackedFloat32Array()
	for i in 10:
		var u := i / 9.0
		var a := lerpf(-0.55, 2.05, u)
		var q := Vector3(20.0 + cos(a) * 38.0, 34.0 + sin(a) * 54.0 + u * 12.0, 0)
		P.append(q)
		R.append(lerpf(15.0, 0.6, pow(u, 1.25)))
		if i >= 2 and i <= 8:
			V.append(q - Vector3(cos(a), sin(a) * 0.8, 0) * R[i] * 0.72)
			VR.append(lerpf(3.4, 0.7, absf(u - 0.5) * 2.0))
	var claw := _horn_geo(P, R, 6)
	var vein := _horn_geo(V, VR, 4, 1.0)
	var foot := Geo.merge([Geo.lathe(PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(17, 9), Vector2(10, 14), Vector2(0, 14)]), 6)], [])
	for i in 3:
		var piv := node(altarNode)
		piv.rotation.y = PI / 2.0 + i * TAU / 3.0
		mesh_node(claw, stone, piv)
		mesh_node(vein, glowm, piv)
		var ft := mesh_node(foot, rock, piv)
		ft.position.x = 50
		var bn := mesh_node(Geo.torus(12.5, 2.4, 5, 14), gold, piv)
		bn.position = P[3]
		bn.rotation = Vector3(PI / 2.0, 0, 0)
		_alClaws.append(piv)
	# ortadaki kırık kaide: alçak altıgen iki parça
	var ped := mesh_node(Geo.lathe(PackedVector2Array([Vector2(0, 0), Vector2(27, 0), Vector2(24, 8), Vector2(18, 8), Vector2(14, 15), Vector2(9, 16), Vector2(0, 12)]), 6), rock, altarNode)
	ped.rotation.y = PI / 6.0
	var pg := mesh_node(Geo.merge([Geo.torus(12, 1.8, 5, 18)], [Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3.ZERO)]), gold, altarNode)
	pg.position.y = 15.5
	# iç içe iki halka + ruh küresi
	for k in 2:
		_alRings.append(mesh_node(Geo.torus(26.0 - k * 5.5, 1.9 - k * 0.3, 6, 32), gold, altarNode))
	var om := Shd.lit({"color": Color("#c9fff4"), "emissive": Color("#35d8c4"), "emissive_k": 0.95, "roughness": 0.35, "rim": true})
	om.set_shader_parameter("rim_c", Vector3(0.8, 1.0, 1.0))
	om.set_shader_parameter("rim_s", 1.2)
	_alOrb = mesh_node(Geo.icosahedron(13.0), om, altarNode)
	# altı kırık levha (üst yüzünde rün çentiği)
	var slab := Geo.merge([Geo.box(26, 9, 17), Geo.box(17, 9, 9)], [Transform3D(Basis(), Vector3(0, 4.5, 0)), Transform3D(Basis(Vector3(0, 1, 0), 0.3), Vector3(3, 4.0, 10))])
	var run := Geo.merge([Geo.box(13, 1.2, 2.6), Geo.box(2.6, 1.2, 9), Geo.box(6, 1.2, 2.2)],
		[Transform3D(Basis(), Vector3(0, 9.6, 0)), Transform3D(Basis(Vector3(0, 1, 0), 0.5), Vector3(-1, 9.6, 0)), Transform3D(Basis(Vector3(0, 1, 0), -0.7), Vector3(5, 9.6, 3))])
	for i in 6:
		var a := PI / 6.0 + i * TAU / 6.0
		var n := node(altarNode)
		n.position = Vector3(cos(a) * 73.0, 0, sin(a) * 73.0)
		n.rotation.y = -a + PI / 2.0
		mesh_node(slab, rock, n)
		var rm := Shd.lit({"color": Color("#2b4a4c"), "emissive": Color("#3ff0d8"), "emissive_k": 0.0, "roughness": 0.5, "rim": false})
		mesh_node(run, rm, n)
		_alSlabs.append([n, rm])
	# küreye süzülen ruh parçacıkları
	var mm := Shd.basic({"color": Color("#8ffff0"), "add": true, "opacity": 0.8, "zwrite": false, "order": 7})
	var mg := Geo.icosahedron(2.6)
	for i in 8: _alMotes.append(mesh_node(mg, mm, altarNode))
	# ışık sütunu: tabanda dolu, yukarı doğru sönen
	var pos := PackedVector3Array(); var nrm := PackedVector3Array(); var uv := PackedVector2Array()
	var idx := PackedInt32Array(); var col := PackedColorArray()
	var segs := 18
	for i in segs + 1:
		var a := TAU * i / segs
		var d := Vector3(cos(a), 0, sin(a))
		pos.append(d * 11.0); pos.append(d * 26.0 + Vector3(0, 300, 0))
		nrm.append(d); nrm.append(d)
		uv.append(Vector2(float(i) / segs, 0)); uv.append(Vector2(float(i) / segs, 1))
		col.append(Color(1, 1, 1, 1)); col.append(Color(1, 1, 1, 0))
	for i in segs:
		var k := i * 2
		idx.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3])
	var bm := Shd.basic({"color": Color("#43e8d2"), "add": true, "opacity": 0.3, "zwrite": false, "cull": "none", "order": 6, "vcol_alpha": true})
	_alBeam = mesh_node(Geo._mesh(pos, nrm, uv, idx, col), bm, altarNode)
	_alBeam.position.y = 62
	var hm := Shd.basic({"color": Color("#2fd8c4"), "add": true, "opacity": 0.3, "zwrite": false, "cull": "none", "order": 6})
	_alHalo = mesh_node(Geo.sphere(17, 16, 10), hm, altarNode)
	altarNode.scale = Vector3.ONE * 1.12
	altarNode.visible = false

func _update_altar(g) -> void:
	var ev = g.events
	var A: Dictionary = ev.altar if ev else {}
	var on: bool = g.state == "playing" or g.state == "paused" or g.state == "levelup"
	if A.is_empty() or not A.on or not on:
		if altarNode: altarNode.visible = false
		return
	if altarNode == null: _build_altar()
	altarNode.visible = true
	var t: float = g.time
	var at := float(A.t)
	var life: float = ev.ALTAR_LIFE
	var out := clampf((life - at) / 1.6, 0.0, 1.0)
	altarNode.position = Vector3(float(A.x), 0, float(A.y))
	var hk: float = clampf(float(A.hold) / ev.ALTAR_HOLD, 0.0, 1.0)
	# doğuş: pençeler sırayla topraktan fırlar (hafif taşıp oturur), sonra levhalar, en son küre yanar
	for i in 3:
		var u := clampf((at - i * 0.16) / 0.55, 0.0, 1.0)
		var e := 1.0 + 2.6 * pow(u - 1.0, 3.0) + 1.6 * pow(u - 1.0, 2.0)
		var c: Node3D = _alClaws[i]
		c.position.y = -135.0 * (1.0 - e * out)
		# beklerken pençeler küreye kapanır, dolunca titrer
		c.rotation.z = 0.0
		c.scale = Vector3(1.0 - 0.13 * hk + 0.012 * sin(t * 40.0) * hk, 1.0 + 0.05 * hk, 1.0)
	var lit := int(floor(hk * 6.0 + 0.02))
	for i in 6:
		var u := clampf((at - 0.45 - i * 0.07) / 0.4, 0.0, 1.0)
		var S: Array = _alSlabs[i]
		var f := clampf(hk * 6.0 - i, 0.0, 1.0)
		var n: Node3D = S[0]
		n.position.y = -16.0 * (1.0 - u * out) + f * (13.0 + 2.5 * sin(t * 3.0 + i * 1.1))
		n.rotation.x = f * 0.12 * sin(t * 2.0 + i)
		(S[1] as ShaderMaterial).set_shader_parameter("emissive_k", (0.25 + 0.15 * sin(t * 2.6 - i) + f * 2.0 + (0.6 if i < lit else 0.0)) * u)
	var ou := clampf((at - 0.75) / 0.45, 0.0, 1.0) * out
	var os := ou * (1.0 + 0.6 * sin(ou * PI))
	var oy := 72.0 + sin(t * 2.0) * 3.5 + hk * 6.0
	_alOrb.position.y = oy
	_alOrb.scale = Vector3.ONE * maxf(0.01, os * (1.0 + hk * 0.35 + 0.05 * sin(t * 6.0)))
	_alOrb.rotation = Vector3(t * 0.7, t * (1.1 + hk * 4.0), 0)
	for k in 2:
		var r: MeshInstance3D = _alRings[k]
		r.position.y = oy
		r.scale = Vector3.ONE * maxf(0.01, os)
		var sp := t * (1.3 + hk * 5.0) * (1.0 if k == 0 else -1.35)
		r.rotation = Vector3(1.2 + sin(t * 0.9 + k * 2.0) * 0.5, sp, 0.35 * (1 - 2 * k))
	for i in _alMotes.size():
		var mu := fmod(t * (0.35 + hk * 0.9) + i / 8.0, 1.0)
		var ma := i * 2.399 + mu * 3.4
		var rr := lerpf(70.0, 6.0, mu * mu)
		var m: MeshInstance3D = _alMotes[i]
		m.position = Vector3(cos(ma) * rr, lerpf(6.0, oy, pow(mu, 0.7)), sin(ma) * rr)
		m.scale = Vector3.ONE * maxf(0.01, sin(mu * PI) * ou * (1.0 + hk * 0.6))
	_alHalo.position.y = oy
	_alHalo.scale = Vector3.ONE * (1.0 + hk * 0.7 + sin(t * 3.0) * 0.07)
	# ilk saniyelerde ışık sütunu gökten iner gibi parlar, sonra inceden yanar
	var boom := maxf(0.0, 1.0 - at / 1.6)
	_alBeam.scale = Vector3(1.0 + hk * 0.9 + boom * 0.6, 1.0 + hk * 0.3, 1.0 + hk * 0.9 + boom * 0.6)
	(_alBeam.material_override as ShaderMaterial).set_shader_parameter("opacity", (0.10 + 0.20 * hk + 0.22 * boom) * out)
	(_alHalo.material_override as ShaderMaterial).set_shader_parameter("opacity", (0.12 + 0.28 * hk) * ou)

# ── yer efektleri (Ultimate/Vfx zemin tamponları) ──
var _gfx: Array = []          # [MeshInstance3D karışım, MeshInstance3D toplamalı]
var _gfxMesh: Array = []

func _gfx_build() -> void:
	for i in 2:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground_fx_add.gdshader" if i == 1 else "res://shaders/ground_fx.gdshader")
		m.render_priority = 1 + i
		var am := ArrayMesh.new()
		am.custom_aabb = AABB(Vector3(-100000, -50, -100000), Vector3(200000, 100, 200000))
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.add_child(mi)
		_gfx.append(mi)
		_gfxMesh.append(am)

## dünya uzayı (x, z) üçgen listeleri → zemine yatırılmış iki ağ (karışım + toplamalı ışık)
func ground_fx(Vm: PackedVector2Array, Cm: PackedColorArray, Va: PackedVector2Array, Ca: PackedColorArray) -> void:
	if scene == null: return
	if _gfx.is_empty(): _gfx_build()
	_gfx_set(0, Vm, Cm)
	_gfx_set(1, Va, Ca)

func _gfx_set(i: int, V: PackedVector2Array, C: PackedColorArray) -> void:
	var am: ArrayMesh = _gfxMesh[i]
	am.clear_surfaces()
	if V.size() < 3: return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_COLOR] = C
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)

## objective.glb: insan · kalkan kaidesi · kalkan mücevheri (propModels/shieldDome pişirmesi)
var _objMeshes := {}
func _glb_meshes(path: String) -> Dictionary:
	var out := {}
	var ps = load(path)
	if ps == null: return out
	var inst: Node = ps.instantiate()
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var nm := String(mi.name)
		if nm == "" or out.has(nm): nm = String(mi.get_parent().name)
		out[nm] = mi.mesh
	inst.free()
	return out

func _build_objective() -> void:
	objGroup = node(scene)
	_objMeshes = _glb_meshes("res://assets/arena/objective.glb")
	npcMesh = mesh_node(_objMeshes.get("human"), propMat, objGroup)
	npcMesh.visible = false
	shield = R3Shield.new(self, propMat)
	objGroup.add_child(shield.group)
	beaconMat = Shd.basic({"color": Color("#7fe3b0"), "add": true, "opacity": 0.30, "zwrite": false, "cull": "none", "order": 6})
	var cg := Geo.cylinder(1, 1.25, 1, 12, 1, true)
	beacon = mesh_node(cg, beaconMat, objGroup)
	beacon.visible = false
	# silindir tabanı y=0'a (three: cg.translate(0, 0.5, 0))
	beacon.mesh = Geo.merge([cg], [Transform3D(Basis(), Vector3(0, 0.5, 0))])
	beaconRingMat = Shd.basic({"color": Color("#9ff2c4"), "add": true, "opacity": 0.8, "zwrite": false, "order": 6})
	var rg := Geo.merge([Geo.torus(1, 0.045, 6, 30)], [Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3.ZERO)])
	beaconRing = mesh_node(rg, beaconRingMat, objGroup)
	beaconRing.visible = false
	fieldChestView = R3FieldChest.new(self)

func _build_player_root() -> void:
	playerRoot = node(scene)
	var shm := Shd.basic({"color": Color(0, 0, 0), "alpha": true, "opacity": 0.4, "zwrite": false})
	playerShadow = mesh_node(Geo.circle(1, 24, 0, TAU, -PI / 2), shm, scene)
	playerShadow.position.y = 0.4

# ═══════════ KAHRAMAN ═══════════

## Menüde çağrılır: model arka planda yüklenir (ağ + ayrıştırma bir kez).
func preload_character(char_id: String) -> void:
	var m = MODELS.heroes.get(char_id)
	if m == null: return
	var path: String = "res://assets/models/" + str(m.file)
	if not _heroCache.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path)

func _hero_scene(path: String) -> PackedScene:
	if _heroCache.has(path): return _heroCache[path]
	var ps: PackedScene
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ps = ResourceLoader.load_threaded_get(path)
	else:
		ps = load(path)
	_heroCache[path] = ps
	return ps

func load_character(char_id: String) -> void:
	if _currentCharId == char_id: return
	_currentCharId = char_id
	# eski kahraman: sahne kökü silinir. (heroMesh'in ebeveyni silinmez — Meshy kahramanlarında
	# heroMesh sahne kökünün kendisi, ebeveyni playerRoot: silinince oyuncu düğümü giderdi ve
	# sonraki kahraman görünmez kalırdı)
	if _heroInst and is_instance_valid(_heroInst):
		_heroInst.queue_free()
	_heroInst = null
	heroMesh = null
	heroAnim = null; heroSkel = null; idleBones = null; _poseBase = []; _armFix = []; _hold = []; _holdArm = [-1, -1]
	heroReady = false; _heroBaseValid = false
	var md = MODELS.heroes.get(char_id)
	if wpn: wpn.on_character(char_id, md)
	if md == null: return
	var ps := _hero_scene("res://assets/models/" + str(md.file))
	if ps == null: return
	var inst: Node3D = ps.instantiate()
	playerRoot.add_child(inst)
	_heroInst = inst
	# HD: kahraman küçük görünse de otomatik LOD ağı sadeleştirmesin (her zaman tam detay)
	for gi in inst.find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).lod_bias = 128.0
	# GLB kökü → hero_<id> grubu → ölçekli/konumlu model düğümü (bake'te uygulandı)
	var grp := inst.find_child("hero_" + char_id, true, false) as Node3D
	heroMesh = (grp.get_child(0) as Node3D) if grp and grp.get_child_count() > 0 else inst
	if md.has("baseScale"):
		# Meshy iskeletli model (pişirilmemiş): oyun boyuna ölçekle, kalçayı merkeze al
		var bs := float(md.baseScale)
		var rp: Array = md.get("rigPos", [0, 0, 0])
		inst.scale = Vector3.ONE * bs
		inst.position = Vector3(float(rp[0]), float(rp[1]), float(rp[2])) * bs
		heroMesh = inst
	heroMesh.rotation_order = EULER_ORDER_XYZ
	# sink: modelin tabanı yere tam bassın diye aşağı kaydırma (yürüyüş klibi hafif havada tutanlar)
	heroMesh.position.y -= float(md.get("sink", 0.0))
	_heroBaseY = heroMesh.position.y
	_heroBaseValid = true
	_heroTopY = float(md.get("topY", 91.0))
	walkRate = float(md.get("walkRate", 1.0))
	# malzeme: MeshStandard + charLook (pürüz ≤ 0,48 · metal 0,08–0,22 · kenar ışığı) + lift
	_apply_char_look(inst, float(md.get("lift", 0.0)), 0.48)
	if md.has("rigidPart"):
		var rp_cfg = md.rigidPart
		for c in (rp_cfg if rp_cfg is Array else [rp_cfg]): _rigid_part(inst, c)
	heroAnim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if heroAnim:
		heroAnim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var clip = md.get("walkClip")
		var lst := heroAnim.get_animation_list()
		walkClip = str(clip) if clip != null and lst.has(str(clip)) else (lst[0] if lst.size() else "")
		if walkClip != "":
			_strip_root_motion(heroAnim.get_animation(walkClip))
			if md.has("walkAmp"): _damp_walk(heroAnim.get_animation(walkClip), float(md.walkAmp))
			heroAnim.get_animation(walkClip).loop_mode = Animation.LOOP_LINEAR
			heroAnim.play(walkClip)
			heroAnim.advance(0)
			_walkPaused = false
	var sk := inst.find_children("*", "Skeleton3D", true, false)
	heroSkel = sk[0] if sk.size() else null
	if heroSkel:
		# armFix: {"LeftArm": [x°, y°, z°, ölçek?]} — A-pozdan gelen açık kol ve avucu yukarı
		# bakan elleri gövdeye yaklaştırır (yerel eksende, animasyondan sonra çarpılır)
		if md.get("armHold", false):
			var hbs: Array = md.get("holdBones", ["LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand"])
			for bn in hbs:
				var hb := heroSkel.find_bone(str(bn))
				if hb >= 0: _hold.append([hb, heroSkel.get_bone_pose_rotation(hb)])
			var ha: Array = md.get("holdArm", ["LeftArm", "RightArm"])
			_holdArm = [heroSkel.find_bone(str(ha[0])), heroSkel.find_bone(str(ha[1]))]
		var af: Dictionary = md.get("armFix", {})
		for bn in af:
			var bix := heroSkel.find_bone(bn)
			if bix < 0: continue
			var r: Array = af[bn]
			var q := Quaternion.from_euler(Vector3(deg_to_rad(r[0]), deg_to_rad(r[1]), deg_to_rad(r[2])))
			_armFix.append([bix, q, float(r[3]) if r.size() > 3 else 1.0])
		var bi := func(names: Array) -> int:
			for n in names:
				var i := heroSkel.find_bone(n)
				if i >= 0: return i
			return -1
		var idle := {
			"chest": bi.call(["Spine2", "Chest", "Spine02", "Spine1", "Spine01"]),
			"spine": bi.call(["Spine"]),
			"neck": bi.call(["Neck", "neck", "NeckTwist01"]),
			"head": bi.call(["Head"]),
		}
		if idle.chest >= 0 or idle.spine >= 0 or idle.neck >= 0 or idle.head >= 0:
			idleBones = idle
			var seen := {}
			for k in ["chest", "spine", "neck", "head"]:
				var b: int = idle[k]
				if b >= 0 and not seen.has(b):
					seen[b] = 1
					_poseBase.append([b, heroSkel.get_bone_pose_rotation(b)])
	heroReady = true

## Yerinde yürüme: bazı dışa aktarımlarda (Tripo/Mixamo "in place" değil) kalça konumu klip boyunca
## ilerler — döngü başa sardıkça model kayar/havaya uçar. Konum izlerinde baştan sona doğrusal kayma
## çıkarılır (adım salınımı korunur). Kaynak bir kez düzeltilir.
static func _strip_root_motion(an: Animation) -> void:
	if an == null or an.has_meta("_inplace"): return
	an.set_meta("_inplace", true)
	var L := an.length
	if L <= 0.0: return
	for t in an.get_track_count():
		if an.track_get_type(t) != Animation.TYPE_POSITION_3D: continue
		var k := an.track_get_key_count(t)
		if k < 2: continue
		var a: Vector3 = an.track_get_key_value(t, 0)
		var b: Vector3 = an.track_get_key_value(t, k - 1)
		var drift := b - a
		if drift.length() < 0.05: continue
		var t0 := an.track_get_key_time(t, 0)
		var span := maxf(0.001, an.track_get_key_time(t, k - 1) - t0)
		for i in k:
			var u := (an.track_get_key_time(t, i) - t0) / span
			an.track_set_key_value(t, i, (an.track_get_key_value(t, i) as Vector3) - drift * u)

## Yürüyüş genliği: uzun cüppeli modellerde (Prizma) geniş adım cüppeyi bacaklarla sağa sola
## savurur, gövde yalpalar. Her döner kemik izi kendi ortalama pozuna doğru amp oranında
## yaklaştırılır (adım kısalır, süzülür gibi yürür); konum izlerinin salınımı da aynı oranda.
static func _damp_walk(an: Animation, amp: float) -> void:
	if an == null or an.has_meta("_damp"): return
	an.set_meta("_damp", true)
	for t in an.get_track_count():
		var k := an.track_get_key_count(t)
		if k < 3: continue
		var ty := an.track_get_type(t)
		if ty == Animation.TYPE_ROTATION_3D:
			var q0: Quaternion = an.track_get_key_value(t, 0)
			var acc := Vector4.ZERO
			for i in k:
				var q: Quaternion = an.track_get_key_value(t, i)
				if q.dot(q0) < 0.0: q = -q
				acc += Vector4(q.x, q.y, q.z, q.w)
			var m := Quaternion(acc.x, acc.y, acc.z, acc.w).normalized()
			for i in k:
				var q: Quaternion = an.track_get_key_value(t, i)
				an.track_set_key_value(t, i, m.slerp(q, amp))
		elif ty == Animation.TYPE_POSITION_3D:
			var c := Vector3.ZERO
			for i in k: c += an.track_get_key_value(t, i)
			c /= k
			for i in k:
				var v: Vector3 = an.track_get_key_value(t, i)
				an.track_set_key_value(t, i, c + (v - c) * amp)

## bacağa bağlı sarkan parça (ör. pelerin/kın) bacakla savrulmasın: kemik ekseninden r'den uzak
## köşeleri hedef kemiğe (kalça) bağlar — yükleme anında bir kez, ağın kopyası üzerinde
func _rigid_part(inst: Node, cfg: Dictionary) -> void:
	var sk_a := inst.find_children("*", "Skeleton3D", true, false)
	if sk_a.is_empty(): return
	var sk: Skeleton3D = sk_a[0]
	var from_b := sk.find_bone(str(cfg.get("bone", "")))
	var child_b := sk.find_bone(str(cfg.get("child", "")))
	var to_b := sk.find_bone(str(cfg.get("to", "Hips")))
	if from_b < 0 or to_b < 0: return
	var a: Vector3 = sk.get_bone_global_rest(from_b).origin
	var b: Vector3 = sk.get_bone_global_rest(child_b).origin if child_b >= 0 else a + Vector3(0, -0.4, 0)
	var r: float = float(cfg.get("r", 0.08))
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.skin == null or not (m.mesh is ArrayMesh): continue
		# bind indeksi → iskelet kemiği
		var fb := -1; var tb := -1
		for i in m.skin.get_bind_count():
			var bn := m.skin.get_bind_name(i)
			var bi := sk.find_bone(bn) if bn != "" else m.skin.get_bind_bone(i)
			if bi == from_b: fb = i
			if bi == to_b: tb = i
		if fb < 0 or tb < 0: continue
		# kemik başlarını ağ uzayına çevir (bind pozunun tersi): iskelet ~54× ölçekli
		var cb := -1
		for i in m.skin.get_bind_count():
			var bn2 := m.skin.get_bind_name(i)
			if (sk.find_bone(bn2) if bn2 != "" else m.skin.get_bind_bone(i)) == child_b: cb = i
		a = m.skin.get_bind_pose(fb).affine_inverse() * Vector3.ZERO
		b = (m.skin.get_bind_pose(cb).affine_inverse() * Vector3.ZERO) if cb >= 0 else a + Vector3(0, -0.4, 0)
		var src := m.mesh as ArrayMesh
		var dst := ArrayMesh.new()
		var moved := 0
		for si in src.get_surface_count():
			var arr := src.surface_get_arrays(si)
			var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var BI = arr[Mesh.ARRAY_BONES]
			var BW = arr[Mesh.ARRAY_WEIGHTS]
			if BI == null or BW == null:
				dst.add_surface_from_arrays(src.surface_get_primitive_type(si), arr)
				dst.surface_set_material(si, src.surface_get_material(si))
				continue
			var nw: int = BI.size() / V.size()
			for vi in V.size():
				var wsum := 0.0
				for k in nw:
					if int(BI[vi * nw + k]) == fb: wsum += float(BW[vi * nw + k])
				if wsum < 0.3: continue
				var p: Vector3 = V[vi]
				var ab := b - a
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
				if p.distance_to(a + ab * t) < r: continue
				for k in nw:
					BI[vi * nw + k] = tb if k == 0 else 0
					BW[vi * nw + k] = 1.0 if k == 0 else 0.0
				moved += 1
			arr[Mesh.ARRAY_BONES] = BI
			arr[Mesh.ARRAY_WEIGHTS] = BW
			dst.add_surface_from_arrays(src.surface_get_primitive_type(si), arr, [], {}, src.surface_get_format(si) & ~Mesh.ARRAY_FORMAT_VERTEX & ~Mesh.ARRAY_FORMAT_INDEX)
			dst.surface_set_material(si, src.surface_get_material(si))
		if moved > 0: m.mesh = dst
		if OS.has_environment("RIGDBG"): print("RIGID moved=", moved, " r=", r, " a=", a, " b=", b, " mesh=", m.name, " aabb=", src.get_aabb())

## charLook.applyCharLook + lift: her yüzey malzemesini three Standard karşılığına çevirir.
func _apply_char_look(root: Node, lift: float, rough_max: float) -> void:
	Shd.convert_tree(root, {"lift": lift, "rough_max": rough_max, "metal_min": 0.08, "metal_max": 0.22, "rim": true, "outline": 1.7})

# ═══════════ BOYUT ═══════════

func resize() -> void:
	var w := maxf(1.0, game.w if game else 390.0)
	var h := maxf(1.0, game.h if game else 844.0)
	var pr := Quality.dpr()
	_needsFrame = true
	if pr == _rsPr and w == _rsW and h == _rsH: return
	_rsPr = pr; _rsW = w; _rsH = h
	vp.size = Vector2i(maxi(1, int(round(w * pr))), maxi(1, int(round(h * pr))))
	# çözünürlük ekranın altındaysa (uyarlamalı ölçek) daha güçlü keskinleştir
	if view.material:
		var under := clampf(1.0 - pr / maxf(1.0, Quality._device_ratio()), 0.0, 0.6)
		(view.material as ShaderMaterial).set_shader_parameter("amount", 0.2 + under * 0.45)
	var halfHPerp := h / 2 / ZOOM
	var halfH := halfHPerp / cos(TILT)
	var halfW := (w / 2) / ZOOM
	camDist = halfHPerp / tan(deg_to_rad(CAM_FOV) / 2)
	cam_left = -halfW * CAM_NEAR; cam_right = halfW * CAM_NEAR
	cam_top = halfH * CAM_NEAR; cam_bottom = -halfH * CAM_NEAR
	if fx: fx.set_point_scale(pr, h)

func set_active(on: bool) -> void:
	_active = on
	view.visible = on
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on and not _frozen else SubViewport.UPDATE_DISABLED

## Donuk kaplamada (duraklat/seviye) son kare tutulur, GPU boşta kalır.
func set_frozen(on: bool) -> void:
	if on == _frozen: return
	_frozen = on
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if on or not _active else SubViewport.UPDATE_ALWAYS

# ═══════════ ANA RENDER ═══════════

# geliştirici: probefirst — uzun karede, hemen önce İLK KEZ görünen 3B düğümleri yazar (derleme teşhisi)
static var _probe := OS.get_cmdline_user_args().has("probefirst")
var _seen := {}
var _fresh: Array = []
var _probeT := 0
func _probe_scan(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D and (c as Node3D).is_visible_in_tree():
			var on := true
			if c is MultiMeshInstance3D:
				var mm := (c as MultiMeshInstance3D).multimesh
				on = mm != null and mm.visible_instance_count != 0
			if on and not _seen.has(c.get_instance_id()):
				_seen[c.get_instance_id()] = true
				var mat = (c as GeometryInstance3D).material_override
				_fresh.append(str(c.get_path()).right(70) + " mat=" + (str(mat.shader.resource_path) if mat is ShaderMaterial and mat.shader else str(mat)))
		_probe_scan(c)

func render(g) -> void:
	if not built: return
	if _probe:
		var nowp := Time.get_ticks_msec()
		if _probeT > 0 and nowp - _probeT > 700 and not _fresh.is_empty():
			print("PROBE stall ", nowp - _probeT, "ms after first-visible: ", _fresh)
		_probeT = nowp
		_fresh.clear()
		_probe_scan(scene)
	var now := Time.get_ticks_msec() * 1.0
	var dt := minf(0.1, (now - _clock) / 1000.0) if _clock > 0 else 0.016
	if _fixdt <= 0.0 and Engine.get_write_movie_path() != "": _fixdt = maxf(0.001, get_process_delta_time())
	if _fixdt > 0.0:
		# film kaydı: duvar saati değil sabit kare adımı (animasyonlar kayıtta akıcı)
		dt = _fixdt
		_movT += dt
		now = _movT * 1000.0
	_clock = now
	RenderingServer.global_shader_parameter_set("r3_time", now / 1000.0)
	if g.player.charId and g.player.charId != _currentCharId:
		load_character(g.player.charId)
	_update_camera(g)
	Prof.b("r3.ground"); _update_ground(g); Prof.e("r3.ground")
	Prof.b("r3.props"); _update_props(g); Prof.e("r3.props")
	Prof.b("r3.decor"); _update_decor(g); Prof.e("r3.decor")
	_update_objective(g)
	_update_altar(g)
	Prof.b("r3.fchest"); if fieldChestView: fieldChestView.update(g)
	Prof.e("r3.fchest")
	_update_atmosphere(g, dt)
	if isles: isles.update(now / 1000.0, dt)
	Prof.b("r3.player"); _update_player(g, dt); Prof.e("r3.player")
	Prof.b("r3.wpn"); wpn.update(g, dt); Prof.e("r3.wpn")
	Prof.b("r3.en"); en.update(g, dt); Prof.e("r3.en")
	Prof.b("r3.fx"); fx.update(g, dt); Prof.e("r3.fx")
	Prof.b("r3.death"); death.update(dt, fx.cam); Prof.e("r3.death")
	if _warmN > 0: _warm_tick()

func _update_camera(g) -> void:
	var cx: float = g.cam.x + g.shakeX
	var cy: float = g.cam.y + g.shakeY
	var dist: float = camDist * CAM_NEAR * (1 - g.zoomP) * _dev_zoom
	var height: float = dist * cos(TILT)
	var back: float = dist * sin(TILT)
	var pos := Vector3(cx, height, cy + back)
	var rl: float = g.shakeR
	camera.look_at_from_position(pos, Vector3(cx, 0, cy), Vector3(rl, 1, 0))
	RenderingServer.global_shader_parameter_set("r3_moon_dir", (MOON_POS - Vector3(cx, 0, cy)).normalized())
	voidGround.position.x = cx
	voidGround.position.z = cy
	_update_screen_quad()
	_quadCam = Vector2(g.cam.x, g.cam.y)
	if g._botMode: _botG = g

## ekranın zemindeki izdüşümü (yamuk): menzilli silahlar yalnız EKRANDAKİ düşmanı hedefler.
## Kenarlardan pay bırakılır (üstte HUD, yanlarda çerçeve) — düşman görünmeden vurulmaz.
var screen_quad := PackedVector2Array()
func _update_screen_quad() -> void:
	if camera == null or not camera.is_inside_tree(): return
	var sz := Vector2(vp.size)
	var ins := [Vector2(0.04, 0.09), Vector2(0.96, 0.09), Vector2(0.96, 0.95), Vector2(0.04, 0.95)]
	var q := PackedVector2Array()
	for f in ins:
		var sp: Vector2 = sz * (f as Vector2)
		var o := camera.project_ray_origin(sp)
		var d := camera.project_ray_normal(sp)
		if absf(d.y) < 1e-4: return
		var t := (24.0 - o.y) / d.y          # düşman gövdesi yüksekliği (~24) düzlemi
		var w := o + d * t
		q.append(Vector2(w.x, w.z))
	screen_quad = q

var _quadCam := Vector2.ZERO
var _botG = null   # yalnız denge botu: kamera seyrek çizilir, dörtgen oyuncu kamerasına kaydırılır

func on_screen(x: float, y: float) -> bool:
	var q := screen_quad
	if q.size() != 4: return true
	var p := Vector2(x, y)
	if _botG: p -= Vector2(_botG.cam.x, _botG.cam.y) - _quadCam
	var sgn := 0.0
	for i in 4:
		var a: Vector2 = q[i]
		var b: Vector2 = q[(i + 1) % 4]
		var c := (b - a).cross(p - a)
		if c == 0.0: continue
		if sgn == 0.0: sgn = signf(c)
		elif signf(c) != sgn: return false
	return true

func _update_ground(g) -> void:
	var A = g.arena
	if A == null or g.arenaLayout.is_empty():
		ground.visible = false
		return
	ground.visible = true
	var av := Vector4(A.x0, A.y0, A.w, A.h)
	if av != _cliffArena:
		_cliffArena = av
		cliff.mesh = _cliff_mesh(A.x0, A.y0, A.w, A.h, 440.0)
		voidMat.set_shader_parameter("arena", av)
	ground.scale = Vector3(A.w, 1, A.h)
	ground.position = Vector3(A.x0 + A.w / 2, 0, A.y0 + A.h / 2)
	var wid: int = g.worldId
	if wid != _groundWorld:
		_groundWorld = wid
		var k := clampi(wid, 1, 10)
		var gd := "res://assets/arena/w%d/ground/" % k
		var look: Dictionary = GROUND_LOOK[k]
		var gt := tex(gd + "g.png")
		groundMat.set_shader_parameter("arena", av)
		groundMat.set_shader_parameter("g_tex", gt)
		groundMat.set_shader_parameter("p_tex", tex(gd + "p.png"))
		groundMat.set_shader_parameter("mask", tex(gd + "mask.png"))
		for key in GROUND_LOOK[1]: groundMat.set_shader_parameter(key, look.get(key, GROUND_LOOK[1][key]))
		_build_isles(A, gt, look.get("g_tone", GROUND_LOOK[1].g_tone), wid)

## boyalı zemin ayarları (shaders/ground.gdshader uniform adları); eksik anahtar dünya 1'den gelir
const GROUND_LOOK := {
	1: {"g_size": 500.0, "p_size": 330.0, "organic": true, "g_tone": Vector3(0.94, 0.92, 0.80), "p_tone": Vector3(0.74, 0.76, 0.80), "patch_tone": Vector3(0.82, 0.88, 0.92), "warm": Vector3(1.08, 1.05, 0.98), "cool": Vector3(0.86, 0.91, 1.0)},
	2: {"g_tone": Vector3(1.22, 1.10, 1.08), "p_tone": Vector3(1.35, 1.22, 1.12), "patch_tone": Vector3(1.10, 0.92, 0.84), "warm": Vector3(1.14, 1.02, 0.94), "cool": Vector3(0.88, 0.88, 0.98)},
	3: {"g_tone": Vector3(0.88, 0.96, 0.96), "p_tone": Vector3(0.98, 1.0, 0.98), "patch_tone": Vector3(0.78, 0.92, 0.98)},
	4: {"organic": false, "g_size": 420.0, "p_size": 300.0, "g_tone": Vector3(1.16, 1.14, 1.14), "p_tone": Vector3(0.80, 0.98, 1.05), "patch_tone": Vector3(0.88, 0.86, 0.94)},
	5: {"g_tone": Vector3(0.96, 0.94, 0.98), "p_tone": Vector3(1.12, 1.10, 1.12), "patch_tone": Vector3(0.90, 0.86, 1.02)},
	6: {"g_tone": Vector3(0.72, 0.76, 0.78), "p_tone": Vector3(0.66, 0.66, 0.70), "patch_tone": Vector3(0.84, 0.92, 0.96)},
	7: {"organic": false, "g_size": 560.0, "g_tone": Vector3(0.62, 0.60, 0.61), "p_tone": Vector3(0.66, 0.66, 0.68), "patch_tone": Vector3(0.90, 0.88, 0.92)},
	8: {"g_size": 760.0, "g_tone": Vector3(0.66, 0.70, 0.74), "p_tone": Vector3(0.86, 0.90, 0.92), "patch_tone": Vector3(1.10, 1.10, 1.08)},
	9: {"g_tone": Vector3(0.88, 0.88, 0.86), "p_tone": Vector3(0.62, 0.61, 0.61), "patch_tone": Vector3(0.86, 0.90, 0.86)},
	10: {"organic": false, "g_size": 640.0, "p_size": 380.0, "g_tone": Vector3(0.92, 0.86, 0.82), "p_tone": Vector3(0.96, 0.95, 0.96), "patch_tone": Vector3(0.88, 0.90, 1.0)},
}

func _build_isles(A, mtex: Texture2D, tone: Vector3, wid: int) -> void:
	var wd = game.world_def() if game else null
	if wd and _atmoWorldId != int(wd.id): _set_world_atmosphere(wd)      # kaya/sis renkleri önce
	var top := Color("#4c5a3c")
	var img := mtex.get_image() if mtex else null
	if img:
		if img.is_compressed(): img.decompress()
		img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
		top = img.get_pixel(0, 0)
		top = Color(top.r * tone.x, top.g * tone.y, top.b * tone.z)
	isles.build(Vector4(A.x0, A.y0, A.w, A.h), top, _isleRock, _isleDeep, 1000 + wid * 17)

## arenanın dört kenarında aşağı inen duvar halkası (dış yüz normalleri dışa)
static func _cliff_mesh(x0: float, z0: float, w: float, h: float, dep: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x1 := x0 + w
	var z1 := z0 + h
	var y0 := -1.0
	var y1 := -dep
	# [a, b, normal]: a→b kenar boyunca
	var walls := [
		[Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(0, 0, 1)],    # güney (kameraya bakan)
		[Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector3(0, 0, -1)],   # kuzey
		[Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(-1, 0, 0)],   # batı
		[Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(1, 0, 0)],    # doğu
	]
	for wl in walls:
		var a: Vector3 = wl[0]
		var b: Vector3 = wl[1]
		var n: Vector3 = wl[2]
		var q := [a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.add_vertex(q[i])
	return st.commit()

## Görev yüklemesinde (perde arkası): engel/süs geometrilerini önceden kur.
func prepare_arena(_world_id: int, _layout: Dictionary) -> void:
	_prop_geos(_layout.get("mapId", "mezarlik"))
	_needsFrame = true

func _prop_geos(pal: String) -> Dictionary:
	var lite := Quality.tier == "low"
	var key := pal + ("_lite" if lite else "")
	if not _propGeos.has(key):
		_propGeos[key] = _glb_meshes("res://assets/arena/props_" + key + ".glb")
	return _propGeos[key]

func _sync_prop_meshes(F, pal: String) -> void:
	_propStamp = F.stamp
	var lite := Quality.tier == "low"
	if pal != _propPal or lite != _propLite:
		_propPal = pal
		_propLite = lite
		for k in propMeshes: propMeshes[k].queue_free()
		propMeshes = {}
	var geos := _prop_geos(pal)
	for k in F.byKind:
		var need: int = F.byKind[k].size()
		var m: IMesh = propMeshes.get(k)
		if m and m.cap >= need: continue
		if m: m.queue_free()
		var geo = geos.get(k)
		if geo == null: continue
		m = IMesh.new(geo, treeMat if TREE_SWAY.has(k) else propMat, maxi(4, need))
		propGroup.add_child(m)
		m.commit(0)
		propMeshes[k] = m
	for k in propMeshes:
		if not F.byKind.has(k): propMeshes[k].commit(0)

func _update_props(g) -> void:
	var F = g.props
	if F == null or F.n == 0:
		for k in propMeshes: propMeshes[k].commit(0)
		return
	var pal: String = g.arenaMapId if g.arenaMapId else "mezarlik"
	if F.stamp != _propStamp or pal != _propPal: _sync_prop_meshes(F, pal)
	if not F.dirty: return
	for k in F.byKind:
		var mesh: IMesh = propMeshes.get(k)
		if mesh == null: continue
		var list: Array = F.byKind[k]
		var n := 0
		for j in list.size():
			var i: int = list[j]
			if F.dead[i]: continue
			var brk: float = F.brk[i]
			var sy := 1.0
			var lean := 0.0
			if brk > 0:
				var t := 1 - brk / 0.30
				sy = 1 - t * 0.86
				lean = t * 1.05
			mesh.set_trs(n, F.x[i], 0, F.y[i], lean * 0.66, F.rot[i], lean * 0.5, F.sx[i], sy, F.sz[i])
			var f: float = F.flash[i]
			var h1: float = F.x[i] * 0.0173 + F.y[i] * 0.0091
			var h2: float = F.x[i] * 0.0067 - F.y[i] * 0.0151
			var v1: float = h1 - floor(h1)
			var v2: float = h2 - floor(h2)
			var tr: float = 0.92 + v1 * 0.16
			var tg: float = 0.93 + (v1 + v2) * 0.07
			var tb: float = 0.92 + v2 * 0.16
			if f > 0:
				var u := minf(1.0, f * 7)
				tr += (2.4 - tr) * u; tg += (2.1 - tg) * u; tb += (1.6 - tb) * u
			mesh.set_col(n, tr, tg, tb)
			n += 1
		mesh.commit(n)
	F.dirty = false

func _update_decor(g) -> void:
	if g.player: RenderingServer.global_shader_parameter_set("r3_player", Vector2(g.player.x, g.player.y))
	var st: int = g.decorStamp
	if st != _decorStamp: _sync_decor(g, st)
	if _fxN:
		var b := Quality.budget("atmo")
		fxMesh.count = mini(_fxN, b if b else 70)
		fxMesh.multimesh.visible_instance_count = fxMesh.count

func _sync_decor(g, st: int) -> void:
	_decorStamp = st
	for k in decorMeshes: decorMeshes[k].queue_free()
	decorMeshes = {}
	var list: Array = g.decor if g.decor else []
	var pal: String = g.arenaMapId if g.arenaMapId else "mezarlik"
	var geos := _glb_meshes("res://assets/arena/decor_" + pal + ".glb")
	var by := {}
	for d in list:
		if not by.has(d.kind): by[d.kind] = []
		by[d.kind].append(d)
	for k in by:
		var geo = geos.get(k)
		if geo == null: continue
		var L: Array = by[k]
		var m := IMesh.new(geo, decorMat if DECOR_SWAY.has(k) else propMat, L.size())
		for i in L.size():
			var d: Dictionary = L[i]
			var s: float = JS.num(d, "s", 1.0) * float(DECOR_SCALE.get(k, 2))
			m.set_ys(i, d.x, 0, d.y, JS.num(d, "rot"), s, s, s)
			var h: float = d.x * 0.0173 + d.y * 0.0091
			var v1: float = h - floor(h)
			m.set_col(i, 0.9 + v1 * 0.2, 0.92 + v1 * 0.12, 0.9 + (1 - v1) * 0.16)
		decorGroup.add_child(m)
		m.commit(L.size())
		decorMeshes[k] = m
	var fxl: Array = g.fx if g.fx else []
	var n := mini(fxl.size(), FX_CAP)
	for i in n:
		var f: Array = fxl[i]
		# paket: origin = aA.xyz · sütun0 = (aA.w, aB.x, aB.y) · sütun1 = (aB.z, aB.w, 0)
		var o := i * fxMesh.stride
		var B := fxMesh.buf
		B[o] = f[3]; B[o + 1] = f[6]; B[o + 2] = 0; B[o + 3] = f[0]
		B[o + 4] = f[4]; B[o + 5] = f[7]; B[o + 6] = 0; B[o + 7] = f[1]
		B[o + 8] = f[5]; B[o + 9] = 0; B[o + 10] = 1; B[o + 11] = f[2]
		fxMesh.set_col(i, f[8], f[9], f[10])
	_fxN = n
	fxMesh.commit(n)

# ═══════════ GÖREV ÇIPALARI ═══════════

func _update_objective(g) -> void:
	var O = g.objectives
	if O == null: return
	var t: float = g.time
	var ph: String = O.phase
	if ph == "waiting" or ph == "escort":
		var p = O.npc
		var moving: bool = (p.vx * p.vx + p.vy * p.vy) > 900
		var sway: float = sin(p.anim) * 0.10 if moving else sin(t * 1.6) * 0.035
		var bob: float = absf(sin(p.anim)) * 3.4 if moving else sin(t * 1.6) * 0.7
		var face: float = atan2(p.vx, p.vy) if moving else JS.num(p, "face")
		p.face = face
		npcMesh.rotation = Vector3(sway * 0.35, face, sway)
		npcMesh.position = Vector3(p.x, bob, p.y)
		npcMesh.visible = true
	elif npcMesh.visible:
		npcMesh.visible = false
	var shat: float = O.domeT
	shield.update(t, O.npc.x, O.npc.y, shat, ph == "waiting" or shat > 0)
	if ph == "escort":
		var d = O.dest
		var pulse := 0.5 + sin(t * 2.3) * 0.5
		beacon.position = Vector3(d.x, 0, d.y)
		beacon.scale = Vector3(58, 300 + pulse * 210, 58)
		beaconMat.set_shader_parameter("opacity", 0.16 + pulse * 0.16)
		beacon.visible = true
		beaconRing.position = Vector3(d.x, 2, d.y)
		var rr := 150 + pulse * 26
		beaconRing.scale = Vector3(rr, rr, rr)
		beaconRing.visible = true
	elif beacon.visible:
		beacon.visible = false
		beaconRing.visible = false

# ═══════════ DÜNYA ATMOSFERİ ═══════════

func _set_world_atmosphere(wd) -> void:
	_atmoWorldId = wd.id
	var colorHex := JS.col(wd.color)
	var moonHex := JS.col(wd.moon[0])
	var mo: Array = wd.moon
	var m0 := JS.col(mo[0])
	var m1 := JS.col(mo[1])
	var m2 := JS.col(mo[2])
	var m3 := JS.col(mo[3])
	var deep := lerp_lin(lerp_lin(Color("#05060b"), m3, 0.45), Color("#0b0d16"), 0.35)
	var mist := lerp_lin(lerp_lin(m2, m3, 0.35), Color("#3a3f55"), 0.25)
	# bulut denizi: dünyanın ay paleti — gölge (koyu) · gövde · ışıklı tepe; tepeler hafif beyaza
	voidMat.set_shader_parameter("c_deep", deep)
	# bulutlar oyun alanından daha koyu ve az doygun kalır (göz zemindeki savaşta)
	var mute := func(c: Color, k: float) -> Color: return lerp_lin(c, Color("#3c3d4c"), k)
	voidMat.set_shader_parameter("c_shadow", mute.call(lerp_lin(m3, m2, 0.35), 0.3))
	voidMat.set_shader_parameter("c_body", mute.call(lerp_lin(m3, m2, 0.85), 0.32))
	voidMat.set_shader_parameter("c_hi", mute.call(lerp_lin(m2, m1, 0.7), 0.22))
	voidMat.set_shader_parameter("c_ink", lerp_lin(Color("#020206"), m3, 0.35))
	voidMat.set_shader_parameter("c_spark", m0)
	if isles:
		isles.set_cloud_colors(mute.call(lerp_lin(m3, m2, 0.4), 0.38), mute.call(lerp_lin(m2, m1, 0.25), 0.36),
			mute.call(lerp_lin(m1, m0, 0.35), 0.24), lerp_lin(Color("#030207"), m3, 0.4), deep)
	cliffMat.set_shader_parameter("c_rock", lerp_lin(Color("#34303a"), colorHex, 0.12))
	cliffMat.set_shader_parameter("c_lip", lerp_lin(Color("#9a9088"), m0, 0.25))
	cliffMat.set_shader_parameter("c_mist", mist)
	cliffMat.set_shader_parameter("c_deep", deep)
	_isleRock = lerp_lin(Color("#4a4450"), colorHex, 0.14)
	_isleDeep = deep
	env.background_color = lerp_lin(Color("#07080d"), colorHex, 0.05)
	_moonHex = moonHex
	_rimHex = colorHex
	_apply_light_colors()

func _update_atmosphere(g, _dt: float) -> void:
	var wd = g.world_def()
	if wd == null: return
	if _atmoWorldId != int(wd.id): _set_world_atmosphere(wd)

# ═══════════ KAHRAMAN GÜNCELLEME ═══════════

func _update_player(g, dt: float) -> void:
	var p = g.player
	playerRoot.position = Vector3(p.x, 0, p.y)
	playerShadow.position = Vector3(p.x, 0.4, p.y)
	playerShadow.scale = Vector3(15, 15, 15)
	var dx := cos(p.facing)
	var dz := sin(p.facing)
	var targetYaw := atan2(dx, dz)
	var diff := targetYaw - _yaw
	while diff > PI: diff -= TAU
	while diff < -PI: diff += TAU
	if p.moving: _yaw += diff * minf(1, dt * 10)
	playerRoot.rotation.y = _yaw
	var flick: bool = p.invuln > 0 and int(g.time * 24) % 2 == 0 and g._deathT < 0.0
	playerRoot.visible = not flick
	# ölüm: kahraman sırtüstü devrilir (yerçekimiyle hızlanır, küçük sekme)
	if g._deathT >= 0.0:
		var u := clampf(g._deathT / 0.55, 0.0, 1.0)
		var f := u * u
		var bo := sin(clampf((g._deathT - 0.55) / 0.22, 0.0, 1.0) * PI) * 0.1
		playerRoot.rotation.x = -f * 1.42 + bo
		playerRoot.position.y = -f * 2.0
	elif playerRoot.rotation.x != 0.0:
		playerRoot.rotation.x = 0.0
	if heroSkel:
		for e in _poseBase: heroSkel.set_bone_pose_rotation(e[0], e[1])
	if heroAnim and walkClip != "":
		if p.moving:
			if _walkPaused:
				_walkPaused = false
			heroAnim.advance(dt * walkRate)
		else:
			if not _walkPaused:
				heroAnim.seek(0, true)
				_walkPaused = true
			heroAnim.advance(0)
	if not _hold.is_empty():
		# animasyonun kol salınımından ileri-geri bileşeni (bacaklarla eş zamanlı) → sade salınım
		var sw := 0.0
		if p.moving and _holdArm[0] >= 0:
			for e in _hold:
				if e[0] == _holdArm[0]:
					var d: Quaternion = (e[1] as Quaternion).inverse() * heroSkel.get_bone_pose_rotation(e[0])
					sw = clampf(d.get_euler().x * 0.8, -0.3, 0.3)
		for e in _hold: heroSkel.set_bone_pose_rotation(e[0], e[1])
		if sw != 0.0:
			if _holdArm[0] >= 0: heroSkel.set_bone_pose_rotation(_holdArm[0], heroSkel.get_bone_pose_rotation(_holdArm[0]) * Quaternion(Vector3.RIGHT, sw))
			if _holdArm[1] >= 0: heroSkel.set_bone_pose_rotation(_holdArm[1], heroSkel.get_bone_pose_rotation(_holdArm[1]) * Quaternion(Vector3.RIGHT, -sw))
	for e in _armFix:
		heroSkel.set_bone_pose_rotation(e[0], heroSkel.get_bone_pose_rotation(e[0]) * e[1])
		if e[2] != 1.0: heroSkel.set_bone_pose_scale(e[0], Vector3.ONE * e[2])
	if not p.moving and idleBones and heroSkel:
		var t: float = g.time
		var breathe := sin(t * 1.7)
		_rot_bone(idleBones.chest, Vector3.RIGHT, breathe * 0.028)
		_rot_bone(idleBones.spine, Vector3.RIGHT, breathe * 0.018)
		_rot_bone(idleBones.neck, Vector3.UP, sin(t * 0.45) * 0.06)
		_rot_bone(idleBones.head, Vector3.UP, sin(t * 0.33 + 1.2) * 0.05)
		_rot_bone(idleBones.head, Vector3.RIGHT, sin(t * 0.8) * 0.02)
		if heroMesh and _heroBaseValid: heroMesh.position.y = _heroBaseY + breathe * 0.4
	elif heroMesh and _heroBaseValid:
		var hm := heroMesh
		if p.moving and heroAnim == null:
			_strideT += dt
			var ph := _strideT * 8.4
			hm.position.y = _heroBaseY + absf(sin(ph)) * 2.2
			hm.rotation.z = sin(ph * 0.5) * 0.055
			hm.rotation.x = -0.07 + cos(ph * 2) * 0.012
		else:
			var k := minf(1, dt * 8)
			var breathe2 := sin(g.time * 1.7) * 0.5
			hm.position.y += ((_heroBaseY + breathe2) - hm.position.y) * k
			hm.rotation.z += (0 - hm.rotation.z) * k
			hm.rotation.x += (0 - hm.rotation.x) * k

## three bone.rotateX/Y(a): yerel eksende sonradan çarpım
func _rot_bone(b: int, axis: Vector3, a: float) -> void:
	if b < 0: return
	heroSkel.set_bone_pose_rotation(b, heroSkel.get_bone_pose_rotation(b) * Quaternion(axis, a))

# ═══════════ DIŞ API (main.js çağrıları) ═══════════

func prepare_world_enemies(floor_id: String) -> void: en.prepare(floor_id)
## savaş perdesi arkasında: düşman/boss modelleri kareye bölünerek, savaş içinde ilk kez beliren
## 3B nesneler (sunak) gizli kurulur → warm_scene hepsinin gölgelendiricisini perde altında derler
func prepare_battle_async(floor_id: String) -> void:
	await en.prepare_async(floor_id)
	if altarNode == null: _build_altar()
func spawn_hit(x: float, y: float, ang: float, t: int, cr := 1.0, cg := 0.92, cb := 0.76) -> void: fx.spawn_hit(x, y, ang, t, cr, cg, cb)
static var _clean := OS.get_cmdline_user_args().has("clean=1")
func spawn_death(x: float, y: float, ang: float, col: Color, big: bool) -> void:
	if death and not _clean: death.spawn(x, y, ang, col, big)   # clean=1: ölüm patlaması yok (mağaza görseli)
func spawn_pow(x: float, y: float) -> void: if death and not _clean: death.pow_spark(x, y)
func spawn_cast(x: float, y: float, cr: float, cg: float, cb: float) -> void: fx.spawn_cast(x, y, cr, cg, cb)
func spawn_flame_impact(x: float, y: float, ang: float, sc := 1.0) -> void: fx.spawn_flame_impact(x, y, ang, sc)
func spawn_judgement(x: float, y: float) -> void: wpn.spawn_judgement(x, y)
func spawn_lightning_arc(x1: float, y1: float, x2: float, y2: float) -> void: wpn.spawn_lightning_arc(x1, y1, x2, y2)
func spawn_storm_strike(x: float, y: float) -> void: wpn.spawn_storm_strike(x, y)
func enemy_death(e, ang: float, quiet := false) -> void: en.enemy_death(e, ang, quiet)
# ═══════════ GÖLGELENDİRİCİ ISITMA (savaş perdesi altında) ═══════════
# Uyumluluk çizicisi gölgelendiricileri İLK ÇİZİMDE derler (mobilde 30–300 ms): ilk düşman modeli,
# ilk vuruş kıvılcımı, ilk silah efekti savaşın ortasında takılma yapıyordu. Perde kapalıyken
# sahnedeki tüm gizli düğümler ve boş örnek ağları birkaç kare görünür/1 örnekli çizilir, sonra
# eski hâline döner (ağlarda kesme payı geniş → ekran dışında da çizilir).
var _warmN := 0
var _warmList: Array = []

func warm_scene(frames := 3) -> void:
	_warm_restore()
	_warmN = frames
	_warm_collect(scene)

func _warm_collect(n: Node) -> void:
	for c in n.get_children():
		if c == vp: continue
		if c is Node3D and not (c as Node3D).visible:
			_warmList.append([c, "vis"])
		if c is MultiMeshInstance3D:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm and mm.instance_count > 0 and mm.visible_instance_count == 0: _warmList.append([c, "mm"])
		_warm_collect(c)

func _warm_tick() -> void:
	_warmN -= 1
	if _warmN <= 0:
		_warm_restore()
		return
	# mantık her kare görünürlüğü/sayıyı yeniden yazabilir → her ısıtma karesinde yeniden zorla
	for e in _warmList:
		var n = e[0]
		if not is_instance_valid(n): continue
		if e[1] == "vis": (n as Node3D).visible = true
		else: (n as MultiMeshInstance3D).multimesh.visible_instance_count = 1

func _warm_restore() -> void:
	for e in _warmList:
		var n = e[0]
		if not is_instance_valid(n): continue
		if e[1] == "vis": (n as Node3D).visible = false
		else: (n as MultiMeshInstance3D).multimesh.visible_instance_count = 0
	_warmList.clear()
	_warmN = 0

func prewarm_field_chests() -> void: if fieldChestView: fieldChestView.prewarm()
