class_name EnemyManager
extends RefCounted
## enemyManager.js — Sürüler, zekâ ve dünya boss'ları (birebir).
## 72 px hücreli uzamsal ızgara, sürü ayrışması, elit değiştiriciler,
## Hasat Lordu ve Batak Ejderi durum makineleri. (Web'deki 2B sprite
## pişirme/çizim yolu 3B'ye geçilince ölü koddu — taşınmadı.)

const AFX := {"SHIELD": 1, "SPLIT": 2, "SWIFT": 4, "BLAST": 8, "REGEN": 16, "RAGE": 32}
static var ELITE_AFFIX := [
	{"bit": 1,  "name": "KALKANLI", "col": "#9fb4c9"},
	{"bit": 2,  "name": "BÖLÜNEN",  "col": "#8fd46a"},
	{"bit": 4,  "name": "ÇEVİK",    "col": "#e8e0a0"},
	{"bit": 8,  "name": "PATLAYAN", "col": "#d8a284"},
	{"bit": 16, "name": "YENİLENEN", "col": "#6fe0c8"},
	{"bit": 32, "name": "ÖFKELİ",   "col": "#ff5a4e"},
]
const BOSS_ATK := 0.62
const DRAGON_ATK := 0.60

# ── Uzamsal ızgara ──
class SpatialGrid:
	var cs: float
	var cells := {}
	var used: Array = []
	func _init(cell_size: float) -> void:
		cs = cell_size
	func key(cx: int, cy: int) -> int:
		return ((cx + 32768) << 16) ^ (cy + 32768)
	func clear() -> void:
		for a in used: a.clear()
		used.clear()
	func insert(e) -> void:
		var k := key(int(floor(e.x / cs)), int(floor(e.y / cs)))
		var arr = cells.get(k)
		if arr == null:
			arr = []
			cells[k] = arr
		if arr.is_empty(): used.append(arr)
		arr.append(e)
	func query(x: float, y: float, r: float, out: Array) -> Array:
		out.clear()
		var x0 := int(floor((x - r) / cs)); var x1 := int(floor((x + r) / cs))
		var y0 := int(floor((y - r) / cs)); var y1 := int(floor((y + r) / cs))
		for cx in range(x0, x1 + 1):
			for cy in range(y0, y1 + 1):
				var arr = cells.get(key(cx, cy))
				if arr == null: continue
				out.append_array(arr)
		return out

var game
var pool: Pool
var grid := SpatialGrid.new(72)
var scratch: Array = []
var worldHue := 0.0
var worldColor := "#ff3b4e"
var worldBoss := ""
var speedMul := 1.0
var _charmScratch: Array = []
var eliteChance := 0.0
var bossKind := "titan"
var bossId := "hasatci"
var bossSpawnT := -1.0   # geliştirici/bot: boss doğuş saati
var bossHp0 := 0.0

var wave := 1
var spawning := false
var spawnTimer := 1.2
var interval := 1.0
var batch := 1.0
var weights := {"zombi": 10.0}
var hpMul := 1.0
var dmgMul := 1.0
var bossSpawned := false
var bossDefeated := false
var boss: Ent.Enemy = null
var bossCount := 0
var killSndT := 0.0
var _shotFloor = null
var _shot := {"kind": 0, "pal": "", "c": Color(0.42, 1.0, 0.56)}
var waveT := 0.0
var queue := 0.0
var qTimer := 0.0
var inView := 0
var densityMul := 1.0
var osCap := 64.0
var aliveCap := 120.0
var _frame := 0
var _many := false
var _arOn := false
var _arL := 0.0; var _arR := 0.0; var _arT := 0.0; var _arB := 0.0
var _props: PropField = null
var devDense := 1.0           # geliştirici: dense=k (kalabalık savaş performans testi)
var bossHpMul := 1.0
var bossDeathX := 0.0; var bossDeathY := 0.0; var bossDeathR := 60.0
var _chainOut: Array = []

func _init(g) -> void:
	game = g
	worldColor = D.COLORS.blood
	worldBoss = D.BOSS.name
	pool = Pool.new("enemies", func(): return Ent.Enemy.new(), 300)
	reset()

## Havuzdan düşman al ve kur (web'deki pool reset fonksiyonu).
var _lifeSeq := 0
func obtain(type: String, x: float, y: float, p_hpMul: float, p_dmgMul: float) -> Ent.Enemy:
	var e: Ent.Enemy = pool.take()
	_lifeSeq += 1
	e.lifeTok = _lifeSeq
	e.x = x; e.y = y
	e.type = type
	e.flash = 0; e.kx = 0; e.ky = 0; e.hurtT = 0; e.atkAnim = 0; e.mvAmt = 0
	e.vOn = false; e.hitT = 0; e.hitD = 0.15; e.stopT = 0; e.stopCd = 0; e.stopMv = false; e.slowT = 0.0; e.skT = 4.0 + randf() * 6.0; e.castT = 0.0; e.frost = 0; e.frozenT = 0.0; e.charmT = 0.0; e.charmCd = 0.0; e.flee = 0.0; e.pushT = 0.0; e.thief = false; e.duelTok = 0
	e.thiefStep = 0
	e.txt = null; e.txtT = -9
	e.seed = randf() * 6.283
	e.bob = randf() * 6.283
	e.obCd = 0; e.swordId = 0; e.waveHit = 0
	e.standD = 0
	e.state = "chase"; e.stateT = 0; e.cdx = 0; e.cdy = 0; e.dirx = 0; e.diry = 0
	e.elite = false; e.entryT = 0; e.prey = false; e._ultN = 0
	e.affix = 0; e.shieldHp = 0; e.shieldMax = 0; e.regenT = 0; e.enraged = false; e.affixCol = ""
	e.fuse = 0; e.auraT = 0; e.auraDmg = 0; e.hurtAng = 0; e.leapCd = 0
	e.tx = 0; e.ty = 0
	e.lastCrit = false
	if type == "boss":
		var B := D.BOSS
		e.isBoss = true
		e.bossKind = bossKind if bossKind else "lord"
		e.maxHp = JS.round_js(B.hp * p_hpMul)
		e.hp = e.maxHp
		e.speed = B.speed
		e.radius = B.radius
		# boss vuruşu ilk dünyalarda yumuşak: oyuncu hamleleri okumayı öğrenirken iki hatada ölmesin
		var bw: int = int(game.msn.get("world", 10)) if game.msn else 10
		var soft: float = [0.5, 0.66, 0.76, 0.8][bw - 1] if bw <= 4 else 0.78
		e.dmg = B.dmg * p_dmgMul * 0.7 * soft
		e.xp = B.xp
		e.color = D.COLORS.boss
		e.knockRes = B.knockRes
		e.chargeCd = B.chargeCd * 0.6
		e.bulletDmg = B.bulletDmg * p_dmgMul * soft
		e.bulletSpeed = B.bulletSpeed
		e.spitCd = D.DRAGON.spitCd * 0.6 if e.bossKind == "ejder" else B.spitCd
		e.leapCd = D.DRAGON.leapCd * (0.6 if e.phase >= 2 else 1.0) * 0.8
		e.state = "perch" if e.bossKind == "ejder" else "chase"
		if e.bossKind == "titan":
			# dev boss: daha geniş gövde, saldırı sırası boss kaydından
			e.radius = B.radius * 1.3
			e.speed = B.speed * 0.95
			e.spitCd = 2.2
			e.chargeCd = 0.0
			e.tx = 0.0
	else:
		var s: Dictionary = D.ENEMY_TYPES[type]
		e.isBoss = false
		e.maxHp = JS.round_js(s.hp * p_hpMul * Combat.devHpMul)
		e.hp = e.maxHp
		e.speed = s.speed * (0.88 + randf() * 0.24)
		e.radius = s.radius
		e.dmg = s.dmg * p_dmgMul
		e.xp = s.xp
		e.color = s.color
		e.knockRes = s.knockRes
		e.range = JS.num(s, "range")
		e.fireCd = randf() * float(s.fireCd) if JS.truthy(s.get("fireCd")) else 0.0
		e.bulletDmg = JS.num(s, "bulletDmg") * p_dmgMul
		e.bulletSpeed = JS.num(s, "bulletSpeed")
		if type == "kral":
			e.auraT = s.auraCd * 0.75
			e.auraDmg = s.auraDmg * p_dmgMul
	return e

func reset() -> void:
	# atış kotası + yetenek zamanlayıcısı: koşu saati her savaşta 0'dan başlar (eski değer kalırsa
	# menzilliler dakikalarca ateş edemiyor, yetenekler hiç çıkmıyordu)
	_shotT = 0.0
	_shotTok = 3.0
	_skLast = -9.0
	_skLive.clear()
	pool.release_all()
	wave = 1
	spawning = false
	spawnTimer = 1.2
	interval = 1.0
	batch = 1
	weights = {"zombi": 10.0}
	hpMul = 1; dmgMul = 1
	bossSpawned = false; bossDefeated = false
	boss = null
	bossCount = 0
	killSndT = 0
	waveT = 0; queue = 0; qTimer = 0
	inView = 0

func set_world(wd: Dictionary) -> void:
	worldColor = wd.color
	# görevin boss'u (dünya boss'u ya da rakip boss) — D.BOSSES kaydı
	var msn = game.msn
	bossId = str(msn.get("boss", "")) if msn else ""
	if not D.BOSSES.has(bossId): bossId = D.bossFor(int(wd.id), 10)
	var BD: Dictionary = D.BOSSES[bossId]
	worldBoss = BD.name
	# genel zorluk cilası: düşmanlar biraz daha atak (+%5 hız)
	speedMul = JS.num(wd, "speedMul", 1.0) * 1.05
	bossKind = "ejder" if BD.get("ai", "") == "ejder" else "titan"
	worldHue = wd.hue

func start_wave(w: int) -> void:
	var msn: Dictionary = game.msn
	var eff: float = w + msn.mixOffset
	wave = w
	# genel zorluk cilası: +%6 can, +%4 hasar (ilk dalgalar etkilenmesin diye 2. dalgadan sonra)
	var hard := 1.0 if w <= 1 else 1.06
	# denge v5 — açılış rampası: koşu başında kahraman seviye 1 silahla başlar; dünya çarpanının
	# fazlası ilk dalgalarda kademeli devreye girer (D1: %40 → D2: %70 → D3+: %100). Böylece geç
	# dünyalarda ilk 20 saniyede ezilme yok (D1 %30 → D2 %55 → D3 %80 → D4+ %100), zorluk dalga ilerledikçe dünyanın gerçek düzeyine çıkar.
	var op: float = [0.3, 0.55, 0.8][w - 1] if w <= 3 else 1.0
	var mh: float = 1.0 + (float(msn.hpMul) - 1.0) * op if msn.hpMul > 1.0 else float(msn.hpMul)
	var md: float = 1.0 + (float(msn.dmgMul) - 1.0) * op if msn.dmgMul > 1.0 else float(msn.dmgMul)
	hpMul = D.waveHpMul(w) * mh * hard
	dmgMul = D.waveDmgMul(w) * md * (1.0 if w <= 1 else 1.04)
	weights = D.waveWeights(eff, msn.roster)
	densityMul = JS.num(msn, "density", 1.0) * (0.24 if game.is_boss_wave(w) else 1.0)   # boss dalgası: sürü geri çekilir, sahne boss'un
	interval = D.spawnGap(w, 1)
	batch = D.spawnBatch(w, densityMul, 1)
	waveT = 0; queue = 0; qTimer = 0
	osCap = D.onScreenCap(w)
	aliveCap = JS.num(msn, "aliveCap", 120.0)
	if devDense > 1.0:
		densityMul *= devDense; batch = D.spawnBatch(w, densityMul, 1); interval /= devDense
		osCap *= devDense; aliveCap *= devDense
	var bhm = msn.get("bossHpMul")
	bossHpMul = D.waveHpMul(w) * (float(bhm) if JS.truthy(bhm) else float(msn.hpMul))
	# elitler açılışta yok, 2. dalgada yarı oranda (geç dünyalarda ilk dakikadaki çöküşün ana nedeni:
	# x3,2 can / x1,5 hasar + 2 ek özellikli elitler 1. dalgadan itibaren geliyordu)
	eliteChance = JS.num(msn, "eliteChance") * (0.0 if w <= 1 else (0.5 if w == 2 else 1.0))
	spawnTimer = 0.55
	spawning = true
	bossSpawned = false
	bossDefeated = false
	boss = null
	game.apply_wave_mods()
	if game.is_boss_wave(w): spawn_boss()

## dalga sonu: sürü ölmez; tek bir şok dalgasıyla anında kahramandan uzağa itilir (ekran kenarına,
## kaybolacak kadar değil), sonra normal kovalamaya döner. İtilirken temas hasarı yok.
const PUSH_T := 0.32
func retreat_all() -> void:
	var g = game
	var p = g.player
	var r3 = g.renderer3d
	var hw: float = r3.cam_right if r3 else 300.0
	var hh: float = r3.cam_top if r3 else 500.0
	for e: Ent.Enemy in pool.active:
		if e.hp <= 0 or e.isBoss: continue
		if e.prey and e.hp > 0: continue
		var dx: float = e.x - p.x
		var dy: float = e.y - p.y
		var d := sqrt(dx * dx + dy * dy)
		if d < 1.0:
			var a := randf() * TAU
			dx = cos(a); dy = sin(a); d = 1.0
		var ux := dx / d
		var uy := dy / d
		# hedef: bakış yönündeki ekran kenarının biraz içi (yatay/dikey hangisi önce gelirse) → rahatlatır ama kaybolmaz
		var edge := minf(hw / maxf(absf(ux), 0.01), hh / maxf(absf(uy), 0.01))
		var R := maxf(d, clampf(edge * 0.92, 240.0, 620.0) + randf() * 40.0)
		e.fleeTx = p.x + ux * R
		e.fleeTy = p.y + uy * R
		if g.arena:
			e.fleeTx = clampf(e.fleeTx, g.arena.l + 26, g.arena.r - 26)
			e.fleeTy = clampf(e.fleeTy, g.arena.t + 26, g.arena.b - 26)
		e.fleeSx = e.x
		e.fleeSy = e.y
		e.flee = 0.001
		e.kx = 0; e.ky = 0
		e.charmT = 0.0
		e.castT = 0.0
		e.fuse = 0.0
	g.pools.eBullets.release_all()
	g.pools.rings.take().setup(p.x, p.y, maxf(hw, hh) * 1.1, 0.45, "#cfe8ff")
	g.trauma = maxf(g.trauma, 0.25)
	spawning = false

func clear_all() -> void:
	var g = game
	var act := pool.active
	var i := act.size() - 1
	while i >= 0:
		var e: Ent.Enemy = act[i]
		# AV görevinin kaçan eliti dalga sonunda SİLİNMEZ: silinince görev son dalgada sonsuza dek
		# "avı bul" diye bekliyordu (oyuncu yorumu: 1-4'te 7. dalgadan sonra geçilmiyor)
		if e.prey and e.hp > 0:
			i -= 1
			continue
		if g.in_view(e.x, e.y, 40):
			g.spawn_burst(e.x, e.y, e.color, 5, 130, 2.5, 0.4, false)
			g.spawn_gem(e.x, e.y, maxf(1.0, JS.round_js(e.xp * 0.5)))
		pool.release(e)
		i = mini(i - 1, act.size() - 1)
	g.pools.eBullets.release_all()
	boss = null
	spawning = false

func can_spawn() -> bool:
	return pool.count < mini(int(aliveCap if aliveCap else 120.0), Quality.budget("enemies"))

func pressure() -> float:
	var g = game
	return D.pressureAt(g.time, waveT, g.dyn_mul(), JS.num(g.msn, "breath", -1.0) if g.msn else -1.0)

func spawn_at_point(x: float, y: float):
	var g = game
	var before := pool.count
	spawn_one(weights, hpMul, dmgMul)
	if pool.count == before: return null
	var e: Ent.Enemy = pool.active[pool.count - 1]
	if e == null: return null
	e.x = x; e.y = y
	var A = g.arena
	if A:
		e.x = maxf(A.l + 26, minf(A.r - 26, e.x))
		e.y = maxf(A.t + 26, minf(A.b - 26, e.y))
	if g.props: g.props.resolve(e, e.radius * 0.62)
	return e

var _farD2 := 52900.0
func update(dt: float) -> void:
	var g = game
	var tstop: bool = g.ult != null and g.ult.time_stopped()
	var froze: bool = tstop or (g.powerups and g.powerups.frozen())
	var cap := mini(int(aliveCap if aliveCap else 120.0), Quality.budget("enemies"))
	if not froze: waveT += dt
	if not froze and spawning:
		var pr := pressure()
		interval = D.spawnGap(wave, pr)
		batch = D.spawnBatch(wave, densityMul if densityMul else 1.0, pr)
		spawnTimer -= dt
		if spawnTimer <= 0:
			spawnTimer = interval
			queue += batch
		if queue > 0:
			qTimer -= dt
			var guard := 12
			while queue > 0 and qTimer <= 0 and guard > 0:
				guard -= 1
				if pool.count >= cap or inView >= (osCap if osCap else 64.0):
					queue = 0
					break
				spawn_one(weights, hpMul, dmgMul)
				queue -= 1
				qTimer += D.RAMP.spread
			if qTimer < 0: qTimer = 0

	var udt := 0.0 if froze else dt
	Prof.b("en.loop")
	var act := pool.active
	var i := act.size() - 1
	# ekranın epey dışındaki düşmanlar iki karede bir (biriken dt ile) güncellenir: kalabalıkta
	# yarı maliyet, oyuncuya yakın/görünür olanlar her kare
	_frame += 1
	var gg: Game = g
	var AR = gg.arena
	_arOn = AR != null
	if _arOn:
		_arL = AR.l; _arR = AR.r; _arT = AR.t; _arB = AR.b
	_props = gg.props if gg.props and gg.props.n else null
	_many = act.size() > 60
	var fl := gg.viewL - 260.0; var fr := gg.viewR + 260.0
	var ft := gg.viewT - 260.0; var fb := gg.viewB + 260.0
	var many := _many
	# çok kalabalıkta (100+) yarım hızlı güncelleme oyuncuya daha yakından başlar
	_farD2 = 19600.0 if act.size() > 100 else 52900.0
	var ppx: float = gg.player.x
	var ppy: float = gg.player.y
	while i >= 0:
		if i >= act.size():
			i = act.size() - 1
			continue
		var e: Ent.Enemy = act[i]
		# kalabalıkta: ekran dışındakiler ve oyuncudan uzak olanlar iki karede bir (biriken dt ile;
		# çizim konumu zaten yumuşatıldığından 30 Hz adım görünmez). Yakındakiler (temas) her kare.
		if many and e.hp > 0 and not e.isBoss and ((_frame + i) & 1) == 1:
			var far: bool = e.x < fl or e.x > fr or e.y < ft or e.y > fb
			if not far:
				var qx: float = e.x - ppx
				var qy: float = e.y - ppy
				far = qx * qx + qy * qy > _farD2
			if far:
				e._acc += udt
				i -= 1
				continue
		var edt := udt + e._acc
		e._acc = 0.0
		if update_enemy(e, edt): pool.release(e)
		i -= 1
	Prof.e("en.loop")
	Prof.b("en.grid")
	grid.clear()
	var vis := 0
	var vl := gg.viewL - 20.0; var vr := gg.viewR + 20.0
	var vt := gg.viewT - 20.0; var vb := gg.viewB + 20.0
	# ızgara ekleme satır içi (kalabalıkta yöntem çağrısı maliyeti)
	var cs := grid.cs
	var cells: Dictionary = grid.cells
	var used: Array = grid.used
	for e: Ent.Enemy in pool.active:
		var k := ((int(floor(e.x / cs)) + 32768) << 16) ^ (int(floor(e.y / cs)) + 32768)
		var arr = cells.get(k)
		if arr == null:
			arr = []
			cells[k] = arr
		if arr.is_empty(): used.append(arr)
		arr.append(e)
		if e.x > vl and e.x < vr and e.y > vt and e.y < vb: vis += 1
	inView = vis
	Prof.e("en.grid")
	Prof.b("en.sep")
	# kalabalıkta (100+) itişme iki adımda bir: konum düzeltmesi 30 Hz'de de görünmez, maliyet yarıya iner
	if pool.active.size() <= 100 or (_frame & 1) == 0: separate()
	Prof.e("en.sep")

	var B: Array = g.pools.eBullets.active
	i = B.size() - 1
	while i >= 0:
		var b = B[i]
		if update_bullet(b, 0.0 if tstop else dt): g.pools.eBullets.release(b)
		i -= 1

	if killSndT > 0: killSndT -= dt

func spawn_one(w: Dictionary, p_hpMul: float, p_dmgMul: float) -> void:
	var total := 0.0
	for k in w: total += w[k]
	var roll := randf() * total
	var type := "zombi"
	for k in w:
		roll -= w[k]
		if roll <= 0:
			type = k
			break
	var g = game
	var m: float = D.WAVES.spawnDist
	var ww: float = (g.viewR - g.viewL) + m * 2
	var hh: float = (g.viewB - g.viewT) + m * 2
	var per := 2.0 * (ww + hh)
	var d := randf() * per
	var x: float; var y: float
	if d < ww:
		x = g.viewL - m + d; y = g.viewT - m
	elif d < ww + hh:
		x = g.viewR + m; y = g.viewT - m + (d - ww)
	elif d < ww * 2 + hh:
		x = g.viewR + m - (d - ww - hh); y = g.viewB + m
	else:
		x = g.viewL - m; y = g.viewB + m - (d - ww * 2 - hh)
	var e := obtain(type, x, y, p_hpMul, p_dmgMul)
	var A = g.arena
	if A:
		e.x = maxf(A.l + 26, minf(A.r - 26, e.x))
		e.y = maxf(A.t + 26, minf(A.b - 26, e.y))
	e.speed *= speedMul
	if g.in_view(e.x, e.y, 10):
		g.spawn_burst(e.x, e.y + e.radius * 0.5, "#3a302c", 5, 80, 3.2, 0.55, false)
		g.spawn_burst(e.x, e.y, worldColor if worldColor else "#b06a49", 4, 120, 2.2, 0.4, true)
	if not e.isBoss and eliteChance > 0 and randf() < eliteChance:
		e.elite = true
		e.maxHp = JS.round_js(e.maxHp * 3.2)
		e.hp = e.maxHp
		e.dmg *= 1.5
		e.xp = maxf(3.0, JS.round_js(e.xp * 3.5))
		e.radius *= 1.28
		e.speed *= 0.92
		e.knockRes *= 0.6
		roll_affix(e)

func roll_affix(e: Ent.Enemy) -> void:
	var g = game
	var n := 2 if (JS.i(g.worldId) >= 7 or g.nmRun) else 1
	var mask := 0
	var guard := 0
	var first = null
	while guard < 8:
		guard += 1
		var A: Dictionary = ELITE_AFFIX[int(randf() * ELITE_AFFIX.size())]
		if mask & A.bit: continue
		if A.bit == AFX.SPLIT and e.type == "patlayici": continue
		mask |= A.bit
		if first == null: first = A
		if JS.bits(mask) >= n: break
	e.affix = mask
	e.affixCol = first.col if first else ""
	if mask & AFX.SHIELD:
		e.shieldMax = e.maxHp * 0.45
		e.shieldHp = e.shieldMax
	if mask & AFX.SWIFT:
		e.speed *= 1.38
		e.knockRes *= 0.8
	e.xp = JS.round_js(e.xp * (1 + 0.2 * JS.bits(mask)))
	if g.in_view(e.x, e.y, 120):
		var label := ""
		for A in ELITE_AFFIX:
			if mask & A.bit: label += (" · " if label else "") + A.name
		g.spawn_text(e.x, e.y - e.radius - 26, label, first.col, 12, false)

func tick_affix(e: Ent.Enemy, dt: float) -> void:
	if e.affix & AFX.REGEN:
		e.regenT += dt
		if e.regenT > 1.6 and e.hp < e.maxHp: e.hp = minf(e.maxHp, e.hp + e.maxHp * 0.05 * dt)
	if (e.affix & AFX.RAGE) and not e.enraged and e.hp < e.maxHp * 0.5:
		e.enraged = true
		e.speed *= 1.35
		e.dmg *= 1.3
		var g = game
		if g.in_view(e.x, e.y, 60):
			g.spawn_text(e.x, e.y - e.radius - 22, "ÖFKE!", "#ff5a4e", 14, true)
			g.spawn_burst(e.x, e.y, "#ff5a4e", 8, 160, 2.6, 0.45, true)

func affix_death(e: Ent.Enemy) -> void:
	var g = game
	if e.affix & AFX.BLAST:
		g.spawn_hazard(e.x, e.y, 96, maxf(8.0, e.dmg * 1.1), 0.6, 0.3, 0, 0)
	if e.affix & AFX.SPLIT:
		for i in 2:
			var a := randf() * 6.283
			var c := obtain(e.type, e.x + cos(a) * 22, e.y + sin(a) * 22, hpMul, dmgMul)
			c.maxHp = maxf(4.0, JS.round_js(e.maxHp / 3.2 * 0.4))
			c.hp = c.maxHp
			c.radius *= 0.82
			c.speed *= speedMul * 1.12
			c.xp = maxf(1.0, JS.round_js(e.xp * 0.12))
		if g.in_view(e.x, e.y, 60): g.spawn_burst(e.x, e.y, "#8fd46a", 10, 190, 2.8, 0.5, false)

func spawn_boss() -> void:
	var g = game
	bossSpawned = true
	var hm := (bossHpMul if bossHpMul else hpMul) * (1 + bossCount * 0.55)
	var e := obtain("boss", g.player.x, g.viewT - 140, hm, dmgMul)
	bossSpawnT = g.time
	# boss öncesi nefes: kahraman canının %30'unu geri alır (sınava yarım canla girilmesin)
	g.player.heal(g.player.maxHp * 0.3)
	bossHp0 = e.maxHp
	if g.arena:
		e.x = maxf(g.arena.l + 40, minf(g.arena.r - 40, e.x))
		e.y = maxf(g.arena.t + 40, minf(g.arena.b - 40, e.y))
	boss = e
	e.phase = 0; e.weakT = 0
	e.entryT = 1.8
	e.speed *= speedMul
	g.ui.show_boss_bar(worldBoss)
	g.ui.boss_moment("intro", worldBoss)
	g.fx_impact(e.x, e.y, 0, 3, D.COLORS.blood)
	g.audio.play("bossroar")
	g.add_shake(D.FX.shakeBoss)
	g.hit_stop(120)
	g.punch(0.04)
	g.spawn_text(g.player.x, g.player.y - 90, worldBoss + " UYANDI", D.COLORS.blood, 20, true)

func query_circle(x: float, y: float, r: float, out: Array) -> Array:
	return grid.query(x, y, r, out)

func update_enemy(e: Ent.Enemy, dt: float) -> bool:
	if e.hp <= 0:
		on_death(e)
		return true
	var g: Game = game
	var p: Player = g.player
	e.bob += dt
	if e.flash > 0: e.flash -= dt
	if e.affix: tick_affix(e, dt)
	if e.stopCd > 0: e.stopCd -= dt
	if e.stopT > 0: e.stopT -= dt
	elif e.hitT > 0: e.hitT -= dt
	if e.hurtT > 0: e.hurtT -= dt
	if e.atkAnim > 0: e.atkAnim -= dt
	if e.obCd > 0: e.obCd -= dt

	var dx: float = p.x - e.x
	var dy: float = p.y - e.y
	var d2 := dx * dx + dy * dy
	var mvx := 0.0
	var mvy := 0.0
	if e.flee > 0.0:
		# dalga sonu itmesi: PUSH_T içinde hedefe yavaşlayarak savrulur, sonra normal davranışa döner
		e.flee += dt
		var t := minf(1.0, e.flee / PUSH_T)
		var k := 1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t)
		e.x = lerpf(e.fleeSx, e.fleeTx, k)
		e.y = lerpf(e.fleeSy, e.fleeTy, k)
		e.mvAmt = 0.0
		if t >= 1.0: e.flee = 0.0
		return false

	if e.isBoss and e.entryT > 0:
		e.entryT -= dt
		if int(e.entryT * 10) % 3 == 0 and g.in_view(e.x, e.y, 80):
			g.spawn_burst(e.x + (randf() - 0.5) * e.radius * 2, e.y + e.radius * 0.6, "#5a4a40", 2, 90, 3, 0.5, false)
		if e.entryT <= 0:
			g.add_shake(0.35)
			g.punch(0.05)
			g.audio.play("bossarrive")
	elif e.isBoss and boss_phase(e, dt):
		pass
	elif e.isBoss:
		update_boss(e, dt, dx, dy, d2)
		mvx = e.cdx; mvy = e.cdy
	elif e.type == "patlayici":
		var A: Dictionary = D.ENEMY_TYPES.patlayici
		var d := sqrt(d2) if d2 > 0 else 1.0
		if e.fuse > 0:
			e.fuse -= dt
			e.atkAnim = maxf(e.atkAnim, 0.05)
			if e.fuse <= 0:
				detonate(e)
				return true
		else:
			mvx = dx / d * e.speed
			mvy = dy / d * e.speed
			if d < A.fuseR:
				e.fuse = A.fuse
				if g.in_view(e.x, e.y, 60):
					g.spawn_text(e.x, e.y - e.radius - 14, "!", D.COLORS.ember, 22, true)
					g.spawn_burst(e.x, e.y, D.COLORS.ember, 6, 90, 2.4, 0.3, true)
					g.audio.play("telegraph")
	elif e.type == "kral":
		var A: Dictionary = D.ENEMY_TYPES.kral
		var d := sqrt(d2) if d2 > 0 else 1.0
		mvx = dx / d * e.speed
		mvy = dy / d * e.speed
		e.auraT -= dt
		var seen: bool = g.in_view(e.x, e.y, 120)
		if e.auraT <= 0 and seen:
			e.auraT = A.auraCd
			e.atkAnim = A.auraTell
			g.spawn_hazard(e.x, e.y, A.auraR, e.auraDmg if e.auraDmg else A.auraDmg, A.auraTell, A.auraTell + 0.42, 0, 0)
			if g.renderer3d: g.renderer3d.spawn_cast(e.x, e.y, 0.92, 0.16, 0.22)
			g.audio.play("bosscast")
		if seen and randf() < dt * 5:
			var a := randf() * 6.283
			var rr := e.radius * (0.7 + randf() * 0.9)
			g.pools.particles.take().setup(e.x + cos(a) * rr, e.y + sin(a) * rr * 0.6,
				cos(a) * 12, -26 - randf() * 22, 0.6, 2.4, D.COLORS.boss, 0.94, 0, true)
	elif e.type == "atici" and d2 < e.range * e.range:
		e.fireCd -= dt
		var d := sqrt(d2) if d2 > 0 else 1.0
		var A: Dictionary = D.ENEMY_TYPES.atici
		var hw := maxf(60.0, (g.viewR - g.viewL) * 0.5 - 140)
		var hh := maxf(60.0, (g.viewB - g.viewT) * 0.5 - 140)
		var ax := absf(dx) / d
		var ay := absf(dy) / d
		var edge := minf(hw / ax if ax > 0.001 else 9999.0, hh / ay if ay > 0.001 else 9999.0)
		var want := maxf(170.0, minf(A.range - 25, edge * 0.92))
		if not e.standD: e.standD = want
		else: e.standD += (want - e.standD) * minf(1.0, dt * 1.6)
		var stand := e.standD
		var back := minf(JS.num(A, "backRange", 120.0), stand * 0.72)
		if d > stand * 1.06:
			mvx = dx / d * e.speed
			mvy = dy / d * e.speed
		elif d < back:
			mvx = -dx / d * e.speed
			mvy = -dy / d * e.speed
		# şarj: atıştan hemen önce elinde parıltı (oyuncu ne geleceğini görür)
		if e.fireCd > 0.0 and e.fireCd < 0.5 and g.in_view(e.x, e.y, 50) and randf() < dt * 14.0:
			var Sc := shot_style()
			g.spawn_burst(e.x + dx / d * 16, e.y + dy / d * 16 - 6, "#" + (Sc.c as Color).to_html(false), 1, 40, 2.6, 0.35, true)
		if e.fireCd <= 0 and g.in_view(e.x, e.y, 50) and not _shot_ok():
			e.fireCd = 0.35 + randf() * 0.5          # kota dolu: biraz sonra dener
		elif e.fireCd <= 0 and g.in_view(e.x, e.y, 50):
			e.fireCd = A.fireCd * randf_range(0.9, 1.25)
			e.atkAnim = 0.55
			var ux := dx / d
			var uy := dy / d
			var S := shot_style()
			var eb = g.pools.eBullets.take().setup(e.x + ux * 20, e.y + uy * 20,
				ux * e.bulletSpeed, uy * e.bulletSpeed, e.bulletDmg, 6, 5, 0)
			eb.kind = S.kind
			eb.pal = S.pal
			var c: Color = S.c
			if g.renderer3d:
				g.renderer3d.spawn_hit(e.x + ux * 20, e.y + uy * 20, atan2(uy, ux), 0, c.r, c.g, c.b)
			g.spawn_burst(e.x + ux * 18, e.y + uy * 18 - 4, "#" + c.to_html(false), 5, 95, 2.4, 0.28, true)
	else:
		var d := sqrt(d2) if d2 > 0 else 1.0
		mvx = dx / d * e.speed
		mvy = dy / d * e.speed

	# büyülenmiş (Deniz Sireni): kahramanı bırakır, en yakın düşmana yürüyüp ona vurur
	if e.charmT > 0.0 and not e.isBoss:
		e.charmT -= dt
		e.charmCd -= dt
		var vic = null
		var vd := 220.0 * 220.0
		for o in query_circle(e.x, e.y, 220.0, _charmScratch):
			if o == e or o.hp <= 0 or o.charmT > 0.0: continue
			var od: float = (o.x - e.x) * (o.x - e.x) + (o.y - e.y) * (o.y - e.y)
			if od < vd:
				vd = od
				vic = o
		if vic:
			var cdist := sqrt(vd)
			mvx = (vic.x - e.x) / maxf(cdist, 1.0) * e.speed * 1.2
			mvy = (vic.y - e.y) / maxf(cdist, 1.0) * e.speed * 1.2
			if cdist < e.radius + vic.radius + 6.0 and e.charmCd <= 0.0:
				e.charmCd = 0.5
				Combat.apply_hit(g, vic, maxf(2.0, e.dmg * 0.45), atan2(vic.y - e.y, vic.x - e.x), 40.0, 0.0, false)
				if g.in_view(e.x, e.y, 40): g.spawn_burst(vic.x, vic.y - 8, "#ff8ad8", 4, 120, 2.0, 0.3, true)
		else:
			# yakında saldıracak düşman yok: büyü çözülür, kahramana yürümeye devam eder
			e.charmT = 0.0
		if g.in_view(e.x, e.y, 40) and randf() < dt * 3.0:
			g.spawn_burst(e.x, e.y - e.radius - 18, "#ff8ad8", 1, 30, 2.6, 0.6, true)
	# dünya yeteneği: yavaş, uyarılı alan saldırısı (uyarı boyunca düşman durur)
	if not e.isBoss and e.charmT <= 0.0 and e.frozenT <= 0.0:
		_world_skill(e, dt, d2)
		if e.castT > 0.0:
			e.castT -= dt
			mvx = 0.0; mvy = 0.0
	# donmuş (Ayaz Gelini): kıpırdamaz
	if e.frozenT > 0.0:
		mvx = 0.0; mvy = 0.0
		e.stopT = maxf(e.stopT, 0.05)
	if e.stopMv:
		# vuruş düşmanı yavaşlatmaz (yalnız itme yeteneklerinde: pushT)
		if e.stopT > 0:
			if e.pushT > 0.0: mvx *= 0.55; mvy *= 0.55
		else: e.stopMv = false
	if e.slowT > 0.0:
		e.slowT -= dt
		mvx *= 0.5; mvy *= 0.5
	e.mvAmt = absf(mvx) + absf(mvy)
	e.kx *= 0.86; e.ky *= 0.86
	if e.pushT > 0.0: e.pushT -= dt
	elif (e.kx != 0.0 or e.ky != 0.0) and e.charmT <= 0.0 and e.frozenT <= 0.0 and (mvx != 0.0 or mvy != 0.0):
		# sıradan vuruş geri itmesi düşmanı durdurmaz/geri yürütmez: kahramana doğru
		# ilerleme hızı en az %60 kalır (yalnız yan sarsıntı serbest)
		var ml := sqrt(mvx * mvx + mvy * mvy)
		var ux := mvx / ml
		var uy := mvy / ml
		var fwd := (mvx + e.kx) * ux + (mvy + e.ky) * uy
		var minF := ml * 0.6
		if fwd < minF:
			e.kx += ux * (minF - fwd)
			e.ky += uy * (minF - fwd)
	e.x += (mvx + e.kx) * dt
	e.y += (mvy + e.ky) * dt
	if _arOn:
		if e.x < _arL: e.x = _arL
		elif e.x > _arR: e.x = _arR
		if e.y < _arT: e.y = _arT
		elif e.y > _arB: e.y = _arB
	# engel çözümü: kalabalıkta düşman başına iki karede bir (konum o arada çok az değişir)
	if _props:
		if e.isBoss: _props.damage_area(e.x, e.y, e.radius + 18, 9999)
		elif not _many or ((_frame + e.pi) & 1) == 0: _props.resolve(e, e.radius * 0.62)
	var rr2: float = e.radius + p.radius
	if d2 < rr2 * rr2 and e.frozenT <= 0.0 and e.charmT <= 0.0:
		var hp0: float = p.hp
		Combat.damage_player(g, e.dmg, e.x, e.y)
		if p.hp < hp0: melee_hit_fx(e, p)
	return false

## yakın dövüşçü oyuncuya değince: temas noktasında çizgi roman darbe (kesik + POW kıvılcımı)
func melee_hit_fx(e, p) -> void:
	var g = game
	if not g.renderer3d: return
	var a := atan2(p.y - e.y, p.x - e.x)
	var k: float = e.radius / (e.radius + p.radius)
	var hx: float = e.x + (p.x - e.x) * k
	var hy: float = e.y + (p.y - e.y) * k
	g.renderer3d.spawn_hit(hx, hy, a, 2 if e.type == "muhafiz" or e.type == "agir" else 1, 1.0, 0.86, 0.62)
	g.renderer3d.spawn_pow(hx, hy)

## bu dünyanın atıcı modeline göre mermi biçimi (models_meta "shot": yay → ok, asa → büyü küresi)
func shot_style() -> Dictionary:
	var wd = game.world_def()
	var fl = wd.get("floor") if wd else null
	if fl == _shotFloor: return _shot
	_shotFloor = fl
	_shot = {"kind": 0, "pal": "", "c": Color(0.42, 1.0, 0.56)}
	var r3 = game.renderer3d
	if r3 == null or not r3.MODELS.has("enemies"): return _shot
	for id in r3.MODELS.enemies:
		var m: Dictionary = r3.MODELS.enemies[id]
		if m.get("floor") == fl and m.types.has("atici") and m.has("shot"):
			var pal: String = m.shot.pal
			var P: Dictionary = R3Fx.FIRE_PAL.get(pal, R3Fx.FIRE_PAL.necro)
			_shot = {"kind": 1 if m.shot.kind == "arrow" else 2, "pal": pal, "c": Color(P.tx, P.ty, P.tz)}
			break
	return _shot

func boss_phase(e: Ent.Enemy, dt: float) -> bool:
	if e.weakT > 0:
		e.weakT -= dt
		e.cdx = 0; e.cdy = 0
		e._wkFx -= dt
		if e._wkFx <= 0:
			e._wkFx = 0.14
			game.spawn_burst(e.x, e.y - e.radius * 0.4, "#ffd29a", 3, 150, 2.4, 0.4, true)
		return e.weakT > 0
	var f := e.hp / e.maxHp
	var nxt := 2 if f <= 0.30 else (1 if f <= 0.60 else 0)
	if nxt <= e.phase: return false
	var g = game
	e.phase = nxt
	e.weakT = 1.6
	e.state = "perch" if e.bossKind == "ejder" else "chase"
	e.cdx = 0; e.cdy = 0
	e.spitCd = maxf(e.spitCd, 2.0)
	_tq.clear()
	g.add_shake(0.3)
	g.hit_stop(90)
	g.punch(0.035)
	g.audio.play("bossphase")
	g.spawn_burst(e.x, e.y, "#ff3b4e" if nxt == 2 else "#ffb347", 22, 300, 3.6, 0.7, true)
	g.spawn_text(e.x, e.y - e.radius - 26, "SON ÇIRPINIŞ" if nxt == 2 else "ÖFKELENDİ", D.COLORS.blood, 22, true)
	g.spawn_text(e.x, e.y - e.radius - 2, "ZAYIF AN", "#ffd29a", 15, true)
	g.ui.boss_moment("phase2" if nxt == 2 else "phase1", worldBoss)
	if nxt == 2:
		for i in 2:
			var a := randf() * 6.283
			spawn_at_point(e.x + cos(a) * 90, e.y + sin(a) * 90)
	return true

func update_boss(e: Ent.Enemy, dt: float, dx: float, dy: float, d2: float) -> void:
	if e.bossKind == "ejder":
		update_dragon(e, dt, dx, dy, d2)
		return
	if e.bossKind == "titan":
		update_titan(e, dt, dx, dy, d2)
		return
	var g = game
	var B := D.BOSS
	var d := sqrt(d2) if d2 > 0 else 1.0
	if e.state == "chase":
		e.cdx = dx / d * e.speed
		e.cdy = dy / d * e.speed
		e.chargeCd -= dt
		e.spitCd -= dt
		if e.spitCd <= 0:
			e.spitCd = B.spitCd
			e.atkAnim = BOSS_ATK
			var n: int = int(B.spitCount) + (6 if e.phase >= 1 else 0)
			var off := randf() * 6.283
			for i in n:
				var a := off + (float(i) / n) * 6.283
				g.pools.eBullets.take().setup(e.x, e.y, cos(a) * e.bulletSpeed, sin(a) * e.bulletSpeed, e.bulletDmg, 7, 6, 1)
			g.audio.play("bossvolley")
		if e.chargeCd <= 0:
			e.state = "windup"
			e.stateT = 0.62
			e.dirx = dx / d; e.diry = dy / d
			g.spawn_text(e.x, e.y - e.radius - 16, "!", D.COLORS.blood, 30, true)
			g.audio.play("bosswindup")
			if g.renderer3d: g.renderer3d.spawn_cast(e.x, e.y, 0.95, 0.22, 0.26)
	elif e.state == "windup":
		e.stateT -= dt
		e.cdx = e.dirx * -16
		e.cdy = e.diry * -16
		if e.stateT <= 0:
			e.state = "charge"
			e.stateT = B.chargeTime
			e.cdx = e.dirx * B.chargeSpeed
			e.cdy = e.diry * B.chargeSpeed
			g.add_shake(0.16)
			g.audio.play("bosscharge")
	else:
		e.stateT -= dt
		if randf() < dt * 40:
			g.pools.particles.take().setup(e.x, e.y + e.radius * 0.5, (randf() - 0.5) * 40, -20, 0.35, 3, D.COLORS.boss, 0.92, 0, true)
		if e.stateT <= 0:
			e.state = "chase"
			e.chargeCd = B.chargeCd * (0.6 if e.phase >= 2 else 1.0)
			e.cdx = 0; e.cdy = 0
			if e.phase >= 2: g.spawn_hazard(e.x, e.y, 130, e.bulletDmg * 2.2, 0.7, 1.0, 0, 1, 0, 0)


# ═══════════ DEV BOSS ZEKÂSI (titan) ═══════════
# Döngü: yürü (spitCd sayar) → seçilen hamlenin uyarısı (state = "cast_<hamle>", boss durur,
# çizici saldırı klibini oynatır) → etki → yürüyüşe dön. Evre 1/2'de hamleler sıklaşır ve güçlenir.
# Hasar bütçesi: tek hamle ≈ temas hasarının 0,8–1,6 katı; her hamle önceden görünür uyarı verir.
const TITAN_TELL := {"slam": 0.95, "quake": 0.7, "ring": 0.55, "fan": 0.5, "summon": 0.8, "leap": 0.75, "nova": 0.8, "charge": 0.62}
var _tq: Array = []

func _titan_next(e: Ent.Enemy) -> String:
	var mv: Array = D.BOSSES[bossId].get("moves", ["charge", "ring"])
	# sırayla ama her turda bir kez karıştırılmış (aynı hamle art arda gelmez)
	if _tq.is_empty():
		_tq = mv.duplicate()
		_tq.shuffle()
		if e.tx >= 0.0 and _tq.size() > 1 and _tq[0] == mv[int(e.tx) % mv.size()]:
			_tq.push_back(_tq.pop_front())
	var m: String = _tq.pop_front()
	e.tx = float(mv.find(m))
	return m

func update_titan(e: Ent.Enemy, dt: float, dx: float, dy: float, d2: float) -> void:
	var g = game
	var B := D.BOSS
	var p = g.player
	var d := sqrt(d2) if d2 > 0 else 1.0
	var col: String = D.BOSSES[bossId].get("col", "#ff3b4e")
	var ph := e.phase
	var dm: float = e.bulletDmg
	if e.state == "chase":
		var near := d < e.radius + 40.0
		e.cdx = 0.0 if near else dx / d * e.speed
		e.cdy = 0.0 if near else dy / d * e.speed
		e.spitCd -= dt
		if e.spitCd <= 0.0 and g.in_view(e.x, e.y, 120):
			var m := _titan_next(e)
			e.state = "cast_" + m
			e.stateT = TITAN_TELL.get(m, 0.6) * (0.85 if ph >= 2 else 1.0)
			e.atkAnim = e.stateT + 0.35
			e.dirx = dx / d; e.diry = dy / d
			e.ty = 0.0
			g.audio.play("bosswindup")
			if g.renderer3d: g.renderer3d.spawn_cast(e.x, e.y, Color(col).r, Color(col).g, Color(col).b)
			match m:
				"slam":
					g.spawn_hazard(e.x, e.y, 190.0 + ph * 20.0, dm * 2.4, e.stateT, e.stateT + 0.35, 0, 0)
				"quake":
					var n := 4 + ph
					for i in n:
						var a := randf() * TAU
						var rr := 0.0 if i == 0 else 70.0 + randf() * 120.0
						var dl := e.stateT + i * 0.16
						g.spawn_hazard(p.x + cos(a) * rr, p.y + sin(a) * rr, 86.0, dm * 1.6, dl, dl + 0.3, 0, 1)
				"leap":
					e.cdx = 0.0; e.cdy = 0.0
					var A = g.arena
					var lx: float = p.x; var ly: float = p.y
					if A:
						lx = clampf(lx, A.l + 60, A.r - 60); ly = clampf(ly, A.t + 60, A.b - 60)
					e.dirx = lx; e.diry = ly   # hedef konum (sıçrama başında hıza çevrilir)
					g.spawn_hazard(lx, ly, 150.0, dm * 2.2, e.stateT + 0.45, e.stateT + 0.8, 0, 0)
					g.audio.play("bossleap")
				"charge":
					g.spawn_text(e.x, e.y - e.radius - 16, "!", D.COLORS.blood, 30, true)
			if m != "leap":
				e.cdx = 0.0; e.cdy = 0.0
		return
	if e.state == "leapair":
		e.stateT -= dt
		if e.stateT <= 0.0:
			e.state = "chase"
			e.spitCd = 1.4
			e.cdx = 0.0; e.cdy = 0.0
			g.add_shake(0.3); g.hit_stop(70); g.audio.play("bossland")
			g.spawn_burst(e.x, e.y, col, 16, 260, 3.6, 0.6, true)
			if ph >= 1:
				var n := 10 + ph * 2
				var off := randf() * TAU
				for i in n:
					var a := off + float(i) / n * TAU
					g.pools.eBullets.take().setup(e.x, e.y, cos(a) * 200.0, sin(a) * 200.0, dm * 0.8, 7, 6, 1)
		return
	if e.state == "charging":
		e.stateT -= dt
		if randf() < dt * 40:
			g.pools.particles.take().setup(e.x, e.y + e.radius * 0.5, (randf() - 0.5) * 40, -20, 0.35, 3, col, 0.92, 0, true)
		if e.stateT <= 0.0:
			e.state = "chase"
			e.spitCd = 1.3
			e.cdx = 0; e.cdy = 0
			if ph >= 1: g.spawn_hazard(e.x, e.y, 130, dm * 2.0, 0.6, 0.9, 0, 1, 0, 0)
		return
	# cast_<hamle>: uyarı süresi
	var m := e.state.substr(5)
	if m == "leap":
		e.cdx = 0.0; e.cdy = 0.0
		e.stateT -= dt
		if e.stateT <= 0.0:
			e.state = "leapair"
			e.stateT = 0.45
			e.cdx = (e.dirx - e.x) / 0.45
			e.cdy = (e.diry - e.y) / 0.45
			e.spitCd = [2.3, 1.8, 1.4][clampi(ph, 0, 2)]
		return
	e.cdx = 0.0; e.cdy = 0.0
	if m == "charge":
		e.cdx = e.dirx * -16; e.cdy = e.diry * -16
	e.stateT -= dt
	if e.stateT > 0.0: return
	var gap: float = [2.3, 1.8, 1.4][clampi(ph, 0, 2)]
	e.state = "chase"
	e.spitCd = gap
	g.audio.play("bossvolley")
	match m:
		"charge":
			e.state = "charging"
			e.stateT = B.chargeTime
			e.cdx = e.dirx * B.chargeSpeed * 1.05
			e.cdy = e.diry * B.chargeSpeed * 1.05
			g.add_shake(0.16)
			g.audio.play("bosscharge")
		"ring":
			var n := int(B.spitCount) + ph * 5
			for w in (2 if ph >= 1 else 1):
				var off := randf() * TAU
				for i in n:
					var a := off + float(i) / n * TAU
					var sp: float = e.bulletSpeed * (1.0 + w * 0.35)
					g.pools.eBullets.take().setup(e.x, e.y, cos(a) * sp, sin(a) * sp, dm, 7, 6, 1)
		"fan":
			var a0 := atan2(p.y - e.y, p.x - e.x)
			var n := 7 + ph * 2
			for i in n:
				var a := a0 + (float(i) / (n - 1) - 0.5) * 1.1
				var sp: float = e.bulletSpeed * 1.5
				g.pools.eBullets.take().setup(e.x + cos(a) * e.radius, e.y + sin(a) * e.radius, cos(a) * sp, sin(a) * sp, dm, 7, 6, 1)
		"nova":
			for w in (2 + ph):
				var n := 14
				var off := w * 0.22
				var sp: float = e.bulletSpeed * (0.8 + w * 0.3)
				for i in n:
					var a := off + float(i) / n * TAU
					g.pools.eBullets.take().setup(e.x, e.y, cos(a) * sp, sin(a) * sp, dm * 0.85, 7, 6, 1)
		"summon":
			var k := 3 + ph
			for i in k:
				var a := randf() * TAU
				spawn_at_point(e.x + cos(a) * (e.radius + 60), e.y + sin(a) * (e.radius + 60))
			g.spawn_burst(e.x, e.y, col, 18, 220, 3.2, 0.6, true)
		"slam", "quake":
			g.add_shake(0.22 if m == "slam" else 0.1)
			g.spawn_burst(e.x, e.y + e.radius * 0.4, col, 14, 240, 3.4, 0.5, true)

func update_dragon(e: Ent.Enemy, dt: float, dx: float, dy: float, d2: float) -> void:
	var g = game
	var DR := D.DRAGON
	var d := sqrt(d2) if d2 > 0 else 1.0
	if e.state == "leap":
		e.stateT -= dt
		if e.stateT <= 0:
			e.state = "perch"
			e.cdx = 0; e.cdy = 0
			e.spitCd = maxf(e.spitCd, 0.7)
			g.add_shake(0.24)
			g.hit_stop(70)
			g.audio.play("bossland")
			g.spawn_burst(e.x, e.y, "#7bd66a", 14, 240, 3.4, 0.6, true)
			if e.phase >= 2:
				var off := randf() * 6.283
				var n := 10
				var sp := 210.0
				for i in n:
					var a := off + (float(i) / n) * 6.283
					g.pools.eBullets.take().setup(e.x, e.y, cos(a) * sp, sin(a) * sp, DR.spitDmg * dmgMul * 0.55, 7, 6, 1)
		return
	e.cdx = 0; e.cdy = 0
	if e.state == "tell":
		e.stateT -= dt
		if e.stateT <= 0:
			e.state = "leap"
			e.stateT = DR.leapTime
			e.cdx = (e.tx - e.x) / DR.leapTime
			e.cdy = (e.ty - e.y) / DR.leapTime
		return
	e.spitCd -= dt
	e.leapCd -= dt
	if e.spitCd <= 0 and g.in_view(e.x, e.y, 200):
		e.spitCd = DR.spitCd * (0.78 if e.phase >= 1 else 1.0)
		e.atkAnim = DRAGON_ATK
		var ux := dx / d
		var uy := dy / d
		var px := -uy
		var py := ux
		var p = g.player
		for i in range(-1, 2):
			var tx: float = p.x + px * i * DR.spitSpread
			var ty: float = p.y + py * i * DR.spitSpread
			g.spawn_hazard(tx, ty, DR.spitR, DR.spitDmg * dmgMul, DR.spitTell, DR.spitTell + 0.3, 0, 1,
				DR.poisonDur, DR.poisonDmg * dmgMul)
		g.audio.play("poison")
	if e.leapCd <= 0 and d > 70:
		e.leapCd = DR.leapCd * (0.6 if e.phase >= 2 else 1.0)
		e.state = "tell"
		e.stateT = DR.leapTell
		var p = g.player
		e.tx = p.x; e.ty = p.y
		var A = g.arena
		if A:
			e.tx = maxf(A.l + 60, minf(A.r - 60, e.tx))
			e.ty = maxf(A.t + 60, minf(A.b - 60, e.ty))
		g.spawn_hazard(e.tx, e.ty, DR.leapR, DR.leapDmg * dmgMul,
			DR.leapTell + DR.leapTime, DR.leapTell + DR.leapTime + 0.4, 0, 0)
		g.spawn_text(e.x, e.y - e.radius - 18, "!", D.COLORS.blood, 28, true)
		g.audio.play("bossleap")
		if g.renderer3d: g.renderer3d.spawn_cast(e.x, e.y, 0.52, 0.92, 0.34)

func detonate(e: Ent.Enemy) -> void:
	var g = game
	var A: Dictionary = D.ENEMY_TYPES.patlayici
	g.spawn_hazard(e.x, e.y, A.blastR, A.blastDmg * dmgMul, 0.001, 0.34, 0, 0)
	if g.in_view(e.x, e.y, 80):
		g.spawn_burst(e.x, e.y, D.COLORS.ember, 12, 230, 3.2, 0.5, true)
		g.spawn_burst(e.x, e.y, "#7d0e1c", 7, 150, 2.6, 0.55, false)
		g.add_shake(0.12)
	if g.renderer3d: g.renderer3d.enemy_death(e, e.hurtAng, true)
	chain_blast(e)

func chain_blast(e: Ent.Enemy) -> void:
	var g = game
	var R := JS.num(D.ENEMY_TYPES.patlayici, "blastR", 90.0) * 1.15
	var out := _chainOut
	out.clear()
	query_circle(e.x, e.y, R + 40, out)
	var n := 0
	for o in out:
		if o == e or o.hp <= 0 or o.isBoss or o.entryT > 0: continue
		var dx: float = o.x - e.x
		var dy: float = o.y - e.y
		var reach: float = R + o.radius
		if dx * dx + dy * dy > reach * reach: continue
		var a := atan2(dy, dx)
		o.hp -= o.maxHp * (0.15 if o.elite else 0.4) + 1
		o.flash = D.FX.hitFlashTime; o.hurtAng = a; o.hitT = 0.2; o.hitD = 0.2; o.regenT = 0
		var k: float = 280.0 * o.knockRes
		o.kx += cos(a) * k; o.ky += sin(a) * k
		o.pushT = 0.4
		n += 1
	if not g.in_view(e.x, e.y, 80): return
	g.pools.rings.take().setup(e.x, e.y, R, 0.34, "#ffb45a")
	g.spawn_burst(e.x, e.y, "#ffd08a", 10, 260, 3.2, 0.42, true)
	if g.renderer3d: g.renderer3d.spawn_hit(e.x, e.y, 0, 2, 1.0, 0.62, 0.3)
	if n > 0: g.audio.play("chainboom")
	if n >= 3: g.spawn_text(e.x, e.y - 46, "ZİNCİR ×" + str(n), "#ffb45a", 16, true)

func on_death(e: Ent.Enemy) -> void:
	var g = game
	var p = g.player
	g.kills += 1
	g.combo()
	if g.ult: g.ult.on_kill(e)
	if e.prey and g.mode: g.mode.on_kill(e)
	if (e.thief or e.duelTok) and g.events: g.events.on_kill(e)
	if e.elite: g._eliteK += 1
	if e.affix: affix_death(e)
	if e.type == "patlayici": chain_blast(e)
	if e.elite and not e.isBoss and g.in_view(e.x, e.y, 40): g.audio.play("elitdown")
	if g.renderer3d: g.renderer3d.enemy_death(e, e.hurtAng, false)
	if g.in_view(e.x, e.y, 40):
		# çizgi roman ölüm patlaması (yıldız + parçalar + duman pufları; model beyaz flaş + çözülme)
		if g.renderer3d: g.renderer3d.spawn_death(e.x, e.y, e.hurtAng, JS.col(e.color), e.elite or e.lastCrit)
		g.spawn_burst(e.x, e.y, "#7d0e1c", 3, 96, 2.4, 0.5, false)
		if int(e.seed * 997) % 3 == 0:
			for i in 3:
				g.pools.particles.take().setup(e.x + (randf() - 0.5) * 6, e.y, 0, -90 - i * 26, 0.5, 2.8 - i * 0.5,
					worldColor if worldColor else e.color, 0.9, 0, true)
		if e.elite or e.isBoss:
			g.fx_impact(e.x, e.y, e.hurtAng, 3, e.color)
			for i in 8:
				g.pools.particles.take().setup(e.x, e.y, (randf() - 0.5) * 140, -180 - randf() * 120, 0.7, 2.6,
					"#d8a284" if (i & 1) else "#cfd6e2", 0.95, 420, true)
		elif e.lastCrit:
			var ha := e.hurtAng
			for i in 6:
				var a := ha + (randf() - 0.5) * 1.3
				var v := 150.0 + randf() * 120.0
				g.pools.particles.take().setup(e.x, e.y, cos(a) * v, sin(a) * v * 0.6 - 40, 0.36, 2.4, e.color, 0.9, 260, false)
			for i in 2:
				g.pools.particles.take().setup(e.x, e.y, 0, -120 - i * 30, 0.5, 2.6 - i * 0.6, "#f0eae4", 0.9, 0, true)
	g.spawn_gem(e.x, e.y, e.xp)
	# yakın dövüşçü öldürdükçe toparlanır (canının %0,8'i): sürüye dalmak ödüllenir
	var hp1: Player = g.player
	if hp1.brawler and not hp1.noHeal and hp1.hp > 0.0: hp1.hp = minf(hp1.maxHp, hp1.hp + hp1.maxHp * 0.008)
	g.roll_heart_drop(e)
	if g.powerups: g.powerups.roll(e.x, e.y, e.elite or e.isBoss)
	if killSndT <= 0:
		g.audio.play("kill")
		killSndT = 0.06
	if not e.isBoss and p.explodeChance > 0 and randf() < p.explodeChance:
		g.explode(e.x, e.y, 34 + e.maxHp * 0.15, 70, false)
	if e.isBoss:
		boss = null
		bossSpawned = false
		bossDefeated = true
		bossDeathX = e.x; bossDeathY = e.y
		bossDeathR = e.radius if e.radius else 60.0
		bossCount += 1
		g.ui.hide_boss_bar()
		g.hit_stop(D.FX.bossHitStopMs * 1.8)
		g.add_shake(0.45)
		g.explode(e.x, e.y, 120, 150, true)
		g.spawn_burst(e.x, e.y, D.COLORS.gold, 30, 340, 4, 0.9, true)
		g.spawn_burst(e.x, e.y, D.COLORS.boss, 22, 280, 4, 0.7, false)
		g.spawn_text(e.x, e.y - 40, worldBoss + " DEVRİLDİ", D.COLORS.gold, 22, true)
		g.spawn_text(e.x, e.y - 70, "GANİMET SANDIĞI DÜŞTÜ!", "#ffe9a8", 15, true)
		for i in 16:
			var a := (i / 16.0) * 6.283
			g.spawn_gem(e.x + cos(a) * 50, e.y + sin(a) * 50, 5)

func update_bullet(b, dt: float) -> bool:
	b.life -= dt
	if b.life <= 0: return true
	b.x += b.vx * dt
	b.y += b.vy * dt
	var p = game.player
	var dx: float = p.x - b.x
	var dy: float = p.y - b.y
	var rr: float = b.r + p.radius
	if dx * dx + dy * dy < rr * rr:
		Combat.damage_player(game, b.dmg, b.x - b.vx, b.y - b.vy)
		var g = game
		if g.renderer3d:
			var ang := atan2(b.vy, b.vx)
			if b.hue: g.renderer3d.spawn_hit(b.x, b.y, ang, 1, 1.0, 0.42, 0.24)
			elif b.pal != "":
				var c: Color = _shot.c
				g.renderer3d.spawn_hit(b.x, b.y, ang, 1, c.r, c.g, c.b)
			else: g.renderer3d.spawn_hit(b.x, b.y, ang, 1, 0.42, 1.0, 0.56)
		return true
	return false

func separate() -> void:
	for arr in grid.used:
		var n: int = arr.size()
		if n < 2: continue
		for i in n - 1:
			var a: Ent.Enemy = arr[i]
			var jmax := mini(n, i + 7)
			for j in range(i + 1, jmax):
				var b: Ent.Enemy = arr[j]
				var dx := b.x - a.x
				var dy := b.y - a.y
				var minD := (a.radius + b.radius) * 0.86
				var d2 := dx * dx + dy * dy
				if d2 >= minD * minD or d2 < 0.0001: continue
				var d := sqrt(d2)
				var push := (minD - d) * 0.5
				var nx := dx / d
				var ny := dy / d
				var ma := a.radius * a.radius
				var mb := b.radius * b.radius
				var wa := mb / (ma + mb)
				var wb := ma / (ma + mb)
				a.x -= nx * push * wa; a.y -= ny * push * wa
				b.x += nx * push * wb; b.y += ny * push * wb

# ═════════════ düşman dünya yetenekleri (göz alıcı, yavaş, uyarılı) ═════════════
# Her dünyada farklı düşmanlar farklı alan saldırısı yapar; hepsi önce renkli bir uyarı halkası
# çizer (≥1,1 sn), sonra vurur. Aynı anda en çok 2 + dünya/3 düşman yeteneği ve yetenekler arası
# en az 0,7 sn: kalabalıkta üst üste binip haksız olmaz.
## [tür, yetenek, renk] — renk: 0 kan · 1 zehir · 2 kor · 3 hiçlik · 4 ayaz · 5 altın
const WORLD_SKILLS := {
	1: [],
	2: [["atici", "meteor", 2]],
	3: [["zombi", "pool", 1]],
	4: [["muhafiz", "nova", 0]],
	5: [["atici", "meteor", 3], ["agir", "slam", 3]],
	6: [["muhafiz", "nova", 4], ["atici", "meteor", 4]],
	7: [["agir", "slam", 5], ["muhafiz", "nova", 5]],
	8: [["atici", "meteor", 4], ["agir", "slam", 4]],
	9: [["agir", "slam", 0], ["zombi", "pool", 1]],
	10: [["agir", "slam", 5], ["atici", "meteor", 2], ["muhafiz", "nova", 3]],
}
var _skLast := -9.0
var _skLive: Array = []        # düşmanların açtığı tehlikeler
var _shotT := 0.0
var _shotTok := 3.0

## menzilli atış kotası (jeton kovası): saniyede ~2,2 + dünya×0,25 mermi
func _shot_ok() -> bool:
	var g = game
	var rate := 2.2 + float(g.worldId) * 0.25
	var now: float = g.time
	if now < _shotT: _shotT = now          # saat geri gittiyse (yeni koşu) kotayı bozma
	_shotTok = clampf(_shotTok + (now - _shotT) * rate, 0.0, rate * 1.2)
	_shotT = now
	if _shotTok < 1.0: return false
	_shotTok -= 1.0
	return true

func _world_skill(e: Ent.Enemy, dt: float, d2: float) -> void:
	var g = game
	var list: Array = WORLD_SKILLS.get(int(g.worldId), [])
	if list.is_empty(): return
	var sk: Array = []
	for it in list:
		if it[0] == e.type:
			sk = it
			break
	if sk.is_empty(): return
	e.skT -= dt
	if e.skT > 0.0: return
	if d2 > 380.0 * 380.0 or not g.in_view(e.x, e.y, 30):
		e.skT = 1.0
		return
	# eşzamanlı sınır + aralık
	_skLive = _skLive.filter(func(h): return h != null and is_instance_valid(h) if h is Object else false)
	var live := 0
	for h in _skLive:
		if g.pools.hazards.active.has(h): live += 1
	var cap := 2 + int(g.worldId) / 3
	if _skLast > g.time: _skLast = -9.0
	if live >= cap or g.time - _skLast < 0.7:
		e.skT = 0.8 + randf()
		return
	var kind: String = sk[1]
	var hue: int = sk[2]
	var p = g.player
	var h = null
	match kind:
		"slam":
			h = g.spawn_hazard(e.x, e.y, 82.0, e.dmg * 0.9, 2.25, 2.6, 0, hue)
			e.castT = 1.25
			e.atkAnim = 1.25
		"nova":
			h = g.spawn_hazard(e.x, e.y, 105.0, e.dmg * 0.75, 2.35, 2.7, 0, hue)
			e.castT = 1.35
			e.atkAnim = 1.35
		"meteor":
			# oyuncunun bulunduğu yere (hafif önüne) yavaş düşen büyü
			var lx: float = p.x + p.vx * 0.25 if "vx" in p else p.x
			var ly: float = p.y + p.vy * 0.25 if "vy" in p else p.y
			h = g.spawn_hazard(lx, ly, 58.0, maxf(e.bulletDmg, e.dmg) * 1.0, 2.4, 2.75, 0, hue)
			e.castT = 0.5
			e.atkAnim = 0.8
		"pool":
			h = g.spawn_hazard(e.x, e.y, 62.0, e.dmg * 0.6, 2.1, 2.5, 0, hue, 3.2, maxf(2.0, e.dmg * 0.18))
			e.castT = 0.6
	if h == null:
		e.skT = 2.0
		return
	_skLive.append(h)
	_skLast = g.time
	e.skT = 8.0 + randf() * 4.0
	var col: String = HZ_HEX[clampi(hue, 0, HZ_HEX.size() - 1)]
	g.spawn_burst(e.x, e.y - e.radius, col, 8, 110, 2.6, 0.45, true)
	if g.renderer3d: g.renderer3d.spawn_cast(e.x, e.y, Color(col).r, Color(col).g, Color(col).b)
	g.audio.play("telegraph")

const HZ_HEX := ["#ff4a5e", "#6ad65a", "#ff8a2c", "#b06bff", "#7fd8ff", "#ffd774"]
