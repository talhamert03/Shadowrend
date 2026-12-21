class_name UltProbe
extends Node
## Geliştirici: ultprobe=kahraman,kahraman… — her süperi kalabalıkta ateşler; kare başına betik süresini
## (ortalama / %95 / en uzun), üçgen sayısını ve ışık-duman boyama alanını (ekran katı) sakin anla karşılaştırır.
const KEYS := ["update", "ult.update", "enemies.update", "weapons.update", "update_particles", "render_frame", "r3d.render", "r3.fx", "r3.death", "ov.ult", "ov.vfx", "ov.flush"]
static var tris := 0
static var area := 0.0
static func add(V: PackedVector2Array) -> void:
	tris += V.size() / 3
	for i in range(0, V.size() - 2, 3): area += absf((V[i + 1] - V[i]).cross(V[i + 2] - V[i])) * 0.5
var g
var ids: PackedStringArray
var _i := -1
var _t := 0.0
var _rec := {}
var _prev := {}
var _phase := 0
func _init(game, list: String) -> void:
	g = game; ids = list.split(","); Prof.on = true
	process_priority = 1000
func _process(_dt: float) -> void:
	if g.state != "playing" or g.time < 5.0: return
	g.player.hp = g.player.maxHp
	var cur := {}
	for k in KEYS: cur[k] = float(Prof._acc.get(k, 0.0)) - float(_prev.get(k, 0.0))
	for k in KEYS: _prev[k] = float(Prof._acc.get(k, 0.0))
	if _i >= 0 and cur.update >= 0.0 and cur.update + cur.render_frame > 0.0:
		for k in KEYS:
			if not _rec.has(k): _rec[k] = []
			_rec[k].append(cur[k])
		if not _rec.has("tri"): _rec["tri"] = []; _rec["area"] = []
		_rec.tri.append(float(tris)); _rec.area.append(area / (390.0 * 844.0))
	tris = 0; area = 0.0
	if g.time < _t: return
	if _i >= 0: _report("sakin " if _phase == 0 else "SUPER " + ids[_i] + "/" + str(g.ult.id.k))
	_rec = {}
	if _phase == 1 or _i < 0:
		_i += 1; _phase = 0; _t = g.time + 0.9
		if _i >= ids.size(): get_tree().quit(); return
		while g.enemies.pool.active.size() < 120: g.enemies.spawn_one(g.enemies.weights, g.enemies.hpMul * 20.0, 0.01)
		for e in g.enemies.pool.active:
			var a := randf() * TAU
			var r := 70.0 + randf() * 260.0
			e.x = g.player.x + cos(a) * r; e.y = g.player.y + sin(a) * r
	else:
		_phase = 1; _t = g.time + 2.2
		g.ult.reset(4, ids[_i]); g.ult.ready = true; g.ult.fire()
func _report(n: String) -> void:
	var s := "ULT " + n
	for k in ["tri", "area"] + KEYS:
		var A: Array = _rec.get(k, [])
		if A.is_empty(): continue
		var sum := 0.0
		for v in A: sum += v
		A = A.duplicate(); A.sort()
		s += "  %s %.1f/%.1f/%.1f" % [k, sum / A.size(), A[int(A.size() * 0.95)], A[-1]]
	print(s)
