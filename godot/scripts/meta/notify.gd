class_name Notify
extends Node
## Yerel bildirimler (ShadowNotify eklentisi · Android AlarmManager / iOS UNUserNotificationCenter).
## Sunucu yok: oyun arka plana geçerken bildirimler telefona kurulur, oyuna dönünce hepsi silinir.
##   1  · açılmakta olan sandık hazır olduğunda
##   2  · ücretsiz sandık yeniden alınabilir olduğunda
##   10/11/12 · oyuna 1 / 3 / 7 gün girilmezse geri çağırma
## İzin: Android 13+ ve iOS'ta oyunun ilk açılışında, menü görününce bir kez istenir.
## Ayarlar'daki "BİLDİRİMLER" kapalıysa hiçbir şey kurulmaz.

const OFF_KEY := "kh_notif_off"
const ASKED_KEY := "kh_notif_asked"
const ID_CHEST := 1
const ID_FREE := 2
const ID_BACK := [10, 11, 12]
const BACK_SEC := [24 * 3600, 3 * 24 * 3600, 7 * 24 * 3600]

var g
var _p: Object = null

func _init(game) -> void:
	g = game
	name = "Notify"
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	if not Engine.has_singleton("ShadowNotify"): return
	_p = Engine.get_singleton("ShadowNotify")
	_p.call("cancel_all")

func available() -> bool: return _p != null

func enabled() -> bool:
	return str(Store.get_item(OFF_KEY, "0")) != "1"

func set_enabled(on: bool) -> void:
	Store.set_item(OFF_KEY, "0" if on else "1")
	if on: ask_permission(true)
	elif _p: _p.call("cancel_all")

## izin isteği: ilk açılışta (ya da ayardan açılınca)
func ask_permission(force := false) -> void:
	if not _p or not enabled(): return
	if not force and str(Store.get_item(ASKED_KEY, "0")) == "1": return
	Store.set_item(ASKED_KEY, "1")
	# dokunuş bitsin, sonra sistem penceresi açılsın (iOS: pencere dokunuş sırasında açılırsa
	# bırakış olayı oyuna hiç ulaşmaz)
	var tr := Engine.get_main_loop() as SceneTree
	if tr: tr.create_timer(0.6).timeout.connect(func(): if _p: _p.call("request_permission"))
	else: _p.call("request_permission")

## oyun açılışı: gerekiyorsa izin penceresini aç, pencere kapanınca (ya da hiç açılmadıysa) next çağrılır
var _out := false
var _next := Callable()
func ask_at_boot(next: Callable) -> void:
	if not _p or not enabled() or str(Store.get_item(ASKED_KEY, "0")) == "1":
		next.call()
		return
	_next = next
	_out = false
	ask_permission()
	# pencere açıldıysa uygulama odağı kaybeder; 2,5 sn içinde kaybetmediyse pencere yok demektir
	get_tree().create_timer(2.5).timeout.connect(func(): if not _out: _settle())

func _settle() -> void:
	if not _next.is_valid(): return
	var n := _next
	_next = Callable()
	n.call()

func _en() -> bool: return I18n.lang == "en"

func _chest_name(t: String) -> String:
	var c: Dictionary = ChestSystem.chests().get(t, {})
	return I18n.tx(str(c.get("name", "SANDIK")))

## arka plana geçerken: tüm bildirimleri yeniden kur
func _schedule_all() -> void:
	if not _p or not enabled(): return
	_p.call("cancel_all")
	var now := Clock.now()
	var en := _en()
	# 1 · açılmakta olan sandık
	if g.chests:
		for c in g.chests.slots:
			if c and c.st == "unlocking":
				var sec := int(ceil((float(c.at) - now) / 1000.0))
				if sec > 30:
					var nm := _chest_name(str(c.t))
					if en: _p.call("schedule", ID_CHEST, sec, "Your chest is open!", nm + " is ready. Tap to claim your loot and start the next chest.")
					else: _p.call("schedule", ID_CHEST, sec, "Sandığın açıldı!", nm + " hazır. Dokun, ganimetini al ve sıradaki sandığı açmaya başla.")
	# 2 · ücretsiz sandık
	if g.chests:
		var fs := int(ceil(g.chests.free_ready_in() / 1000.0))
		if fs > 60:
			if en: _p.call("schedule", ID_FREE, fs, "Free chest ready", "A free chest is waiting for you in the shop.")
			else: _p.call("schedule", ID_FREE, fs, "Ücretsiz sandık hazır", "Mağazada seni bedava bir sandık bekliyor.")
	# 10–12 · geri çağırma
	var TT: Array
	if en:
		TT = [["The horde is back!", "Your hero is waiting. Jump in and claim today's reward."],
			["The blood moon is rising", "New waves gather at the gates. Can you survive them?"],
			["The Harvest misses you", "Your chests and heroes are waiting. Come back for a quick run!"]]
	else:
		TT = [["Sürü geri döndü!", "Kahramanın seni bekliyor. Gir ve bugünün ödülünü al."],
			["Kızıl ay yükseliyor", "Kapıda yeni dalgalar toplanıyor. Hayatta kalabilecek misin?"],
			["Hasat seni özledi", "Sandıkların ve kahramanların seni bekliyor. Kısa bir tura ne dersin?"]]
	for i in ID_BACK.size():
		_p.call("schedule", ID_BACK[i], BACK_SEC[i], TT[i][0], TT[i][1])

func _notification(what: int) -> void:
	if not _p: return
	if _next.is_valid():
		if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT: _out = true
		elif _out and (what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN):
			get_tree().create_timer(0.4).timeout.connect(_settle)
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_schedule_all()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		# oyundayken bildirim gelmesin; çıkarken yeniden kurulur
		_p.call("cancel_all")
