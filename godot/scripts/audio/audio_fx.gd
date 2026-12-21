class_name AudioFX
extends Node
## audio.js — PREMIUM SENTEZ SES MOTORU'nun Godot karşılığı.
## Web'de her ses Web Audio ile sentezlenip (v73b) OfflineAudioContext'te
## tampona pişiyordu; burada aynı tamponlar (tools/bake/pages/sfx.html ile
## oyunun KENDİ sentez koduyla pişirildi) çalınır. Kanal zinciri birebir:
##   ses ─▶ Oyun veriyolu ─▶ DC engeli (20 Hz HP) ─▶ limiter ─▶ ses düzeyi
## Tetik kuralları aynen: aynı 16 ms'de en çok 6 ses (arayüz muaf), ses
## başına asgari aralık (minGap), rastgele varyant + ardıl tekrar yasağı,
## sık seslerde ±%1,2 perde (bank davranışı), gem perde merdiveni.

const BUS := "Oyun"
const MUSIC_BUS := "Muzik"
const VOICES := 28
## aynı anda çalabilecek örnek sayısı (varsayılan 4): çok sık seslerde 3
const MAX_SAME := {"hit": 3, "crit": 3, "gem": 3, "kill": 3, "slashhit": 3, "ulthit": 3, "bombhit": 3}

var g
var _calm := true
var comboTier := 0
var ultKind := ""
var ultTier := 0
var volume := 0.62
var muted := false
var minGap := {}
var variants := {}
var uiSnd := {}
var lastPlayed := {}
var rr := {}
var gemStep := 0
var gemLastT := -10.0
var _vt := 0.0
var _vn := 0
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _init(a = null) -> void:
	g = a
	name = "AudioFX"

func _ready() -> void:
	_setup_bus()
	var f := FileAccess.open("res://assets/audio/sfx/sfx_meta.json", FileAccess.READ)
	var m: Dictionary = JSON.parse_string(f.get_as_text()) if f else {}
	minGap = m.get("minGap", {})
	variants = m.get("variants", {})
	for n in m.get("uiSounds", []): uiSnd[n] = true
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		add_child(p)
		_players.append(p)
	_apply()

## sıkıştırıcı (−9 dB · 6:1 · 8 ms · 180 ms) + ana çıkışta −1 dB sert sınırlayıcı
static func _setup_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0: return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, BUS)
	AudioServer.set_bus_send(i, "Master")
	# web'deki DynamicsCompressor 6 ms önden okumayla çalışıyordu; Godot'ta önden okuma yok —
	# 3 ms atak + 11:1 oran bas ağırlıklı vuruşlarda dalgayı bükerek çıtırtılı bozulma yapıyordu.
	# Daha yumuşak atak/oran; ani tepeleri ana çıkışın sert sınırlayıcısı yakalar.
	var c := AudioEffectCompressor.new()
	c.threshold = -9
	c.ratio = 6
	c.attack_us = 8000
	c.release_ms = 180
	AudioServer.add_bus_effect(i, c)
	# müzik ayrı veriyolunda: efektlerin sert sıkıştırıcısı müziği her vuruşta kısıp açınca
	# baslarda cızırtı/bozulma yapıyordu. Müzik yalnız ana çıkışın yumuşak sınırlayıcısından geçer.
	if AudioServer.get_bus_index(MUSIC_BUS) < 0:
		AudioServer.add_bus()
		var mi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(mi, MUSIC_BUS)
		AudioServer.set_bus_send(mi, "Master")
	# ana çıkış: efekt + müzik toplamı 0 dB'yi aşınca Android sert kırpıyordu (cızırtı). Tek, ucuz
	# bir sert sınırlayıcı tavanı −1 dB'de tutar; sıkıştırıcının 3 ms atağından kaçan vuruşları da yakalar.
	var mb := AudioServer.get_bus_index("Master")
	var has_lim := false
	for ei in AudioServer.get_bus_effect_count(mb):
		if AudioServer.get_bus_effect(mb, ei) is AudioEffectHardLimiter: has_lim = true
	if not has_lim:
		var hl := AudioEffectHardLimiter.new()
		hl.ceiling_db = -1.0
		hl.pre_gain_db = 0.0
		hl.release = 0.12
		AudioServer.add_bus_effect(mb, hl)

func _now() -> float: return Time.get_ticks_usec() / 1e6

func unlock() -> void: pass

func set_volume(v: float) -> void:
	volume = clampf(v, 0, 1)
	_apply()

func set_muted(m: bool) -> void:
	muted = m
	_apply()

func _apply() -> void:
	var i := AudioServer.get_bus_index(BUS)
	if i < 0: return
	var dev_mute := OS.get_cmdline_user_args().has("nosfx=1")  # geliştirici: yalnız müzik (ses analizi)
	AudioServer.set_bus_volume_db(i, -80.0 if (muted or volume <= 0 or dev_mute) else linear_to_db(volume))

func _stream(file: String) -> AudioStream:
	if not _streams.has(file):
		var path := "res://assets/audio/sfx/" + file + ".wav"
		if _pending.has(file):
			# arka planda yükleniyorsa ana iş parçacığı BEKLEMEZ: bu sefer ses atlanır
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return null
			_streams[file] = ResourceLoader.load_threaded_get(path)
			_pending.erase(file)
		else:
			_streams[file] = load(path) if ResourceLoader.exists(path) else null
	return _streams[file]

var _pending := {}

## sesleri arka planda önceden yükle (ilk dokunuşta disk okuma takılması olmasın)
func warm(names: Array) -> void:
	for nm in names:
		for k in int(variants.get(nm, 1)):
			var file: String = str(nm) + "_" + str(k)
			if _streams.has(file) or _pending.has(file): continue
			var path := "res://assets/audio/sfx/" + file + ".wav"
			if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK: _pending[file] = true

## savaş perdesi arkasında: tüm efekt sesleri arka planda yüklenmeye başlar
func warm_battle() -> void:
	warm(variants.keys())

## audio.pick: rastgele, ardıl tekrar yok
func _pick(nm: String, n: int) -> int:
	var last: int = rr.get(nm, -1)
	var i := randi() % n
	if i == last and n > 1: i = (i + 1 + randi() % (n - 1)) % n
	rr[nm] = i
	return i

func _file_for(nm: String, k: int, now: float) -> String:
	match nm:
		"gem":
			if now - gemLastT > 0.7: gemStep = 0
			gemLastT = now
			var s := gemStep
			gemStep = mini(gemStep + 1, 15)
			return "gem_" + str(s)
		"ulthit": return "ulthit_" + ultKind + "_" + str(k)
		"ultfire": return "ultfire_" + ultKind + "_" + str(clampi(ultTier, 1, 4))
		"combo": return "combo_" + str(clampi(comboTier, 0, 3))
	var nv: int = int(variants.get(nm, 1))
	return nm + "_" + str(k % maxi(1, nv))

func play(nm: String, _a = null, _b = null, _c = null) -> void:
	if muted: return
	var now := _now()
	if not uiSnd.has(nm):
		if now - _vt > 0.016:
			_vt = now
			_vn = 0
		_vn += 1
		if _vn > 6: return
	var gap: float = float(minGap.get(nm, 0.035))
	if now - float(lastPlayed.get(nm, -10.0)) < gap: return
	lastPlayed[nm] = now
	# aynı sesten aynı anda en çok N örnek: yoğun savaşta onlarca vuruş üst üste binip hem
	# çamurlaşıyor hem 28 sesin hepsini doldurup çalan sesleri yarıda kestiriyordu (tık/cızırtı)
	var same := 0
	for q in _players:
		if q.playing and q.get_meta("nm", "") == nm: same += 1
	if same >= int(MAX_SAME.get(nm, 4)): return
	var k := _pick(nm, 3)
	var st := _stream(_file_for(nm, k, now))
	if st == null: return
	# boşta bir ses seç
	var p: AudioStreamPlayer = null
	for vi in VOICES:
		var cand := _players[(_next + vi) % VOICES]
		if not cand.playing:
			p = cand
			_next = (_next + vi + 1) % VOICES
			break
	if p == null:
		# hepsi dolu: sıradan (sık) ses hiç çalınmaz — çalanı yarıda kesmek tık yapar.
		# Önemli ses (arayüz / seyrek) bitmeye en yakın sesin yerini alır.
		if not (uiSnd.has(nm) or gap >= 0.15): return
		var best := -1.0
		for q in _players:
			var L := q.stream.get_length() if q.stream else 0.0
			var r := q.get_playback_position() / L if L > 0.0 else 1.0
			if r > best:
				best = r
				p = q
	p.set_meta("nm", nm)
	p.stream = st
	p.pitch_scale = 1.0 + (randf() * 2 - 1) * 0.012 if gap < 0.15 else 1.0
	p.play()
