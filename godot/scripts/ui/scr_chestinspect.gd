class_name ScrChestInspect
extends Scr
## Sandık inceleme popup'ı — durum + satın alma mantığı; çizim ve animasyon ChestView'da.

var slot := -1
var view: ChestView
var _tick := 0.0

func _init(game) -> void:
	super(game)
	name = "ChestInspect"

func open(i: int) -> void:
	if g.chests.slots[i] == null: return
	cancel_fade()
	_drop()
	slot = i
	_tick = 0.0
	visible = true
	z_index = 40
	view = ChestView.new()
	add_child(view)
	view.begin(self, g, i, 844.0 + Scr.dh_of(self))
	g.audio.play("panel")

func _state_name() -> String:
	var c = g.chests.slots[slot]
	if c.st == "ready": return "ready"
	if c.st == "unlocking": return "unlocking" if g.chests.can_ad_boost(slot) else "adused"
	return "busy" if g.chests.any_unlocking() else "locked"

func _build() -> void:
	if view: view.set_state(_state_name())

func close() -> void:
	if not visible: return
	if view: view.closing = true
	fade_hide(_close_now)

func _drop() -> void:
	if view: view.queue_free()
	view = null

func _close_now() -> void:
	visible = false
	slot = -1
	_drop()

func _input(ev: InputEvent) -> void:
	if not visible or view == null: return
	if g.ui.sheet.visible: return            # üstte olasılık sayfası açık
	if view.handle(ev): get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not visible or slot < 0 or view == null: return
	if g.chests.slots[slot] == null:
		close()
		return
	view.tick(minf(dt, 0.05))
	if slot < 0: return
	# geri sayım: süre dolunca hazır duruma geçer
	_tick += dt
	if _tick >= 1.0:
		_tick = 0.0
		if g.chests.tick(): g.ui.menu.render_slots()
		_build()

func _unlock() -> void:
	if g.chests.start_unlock(slot):
		g.audio.play("unlockstart")
		_build()
		g.ui.menu.render_slots()
	else:
		g.audio.play("error")
		g.ui.toast("AYNI ANDA TEK SANDIK ÇÖZÜLÜR")

func _open_chest() -> void:
	g.chests.tick()     # süresi az önce dolan sandık "hazır"a geçsin (düğme hazır görünüp tepkisiz kalmasın)
	var c = g.chests.slots[slot]
	if c == null or c.st != "ready": return
	var i := slot
	view.open_burst(func(): _to_ceremony(c, i))

## sandık titreyip parladıktan sonra tören perdesine geç
func _to_ceremony(c, i: int) -> void:
	close()
	g.audio.play("pick")
	g.ui.chest_ceremony(str(c.t), i, func(): g.ui.menu.refresh_wallet(); g.ui.menu.render_slots())

func _instant() -> void:
	var c = g.chests.slots[slot]
	if c == null or c.st != "unlocking": return
	var cost: float = g.chests.skip_cost_for(slot)
	if g.read_stones() < cost:
		g.audio.play("error")
		g.ui.toast("YETERSİZ GEM — " + str(int(cost)) + " GEREKİR")
		return
	if not g.spend_stones(cost): return
	g.audio.play("gemspend")
	g.ui.menu.refresh_wallet()
	var i := slot
	view.open_burst(func(): _to_ceremony(c, i))

func _ad_boost() -> void:
	var i := slot
	if not g.chests.can_ad_boost(i):
		g.audio.play("error")
		return
	g.audio.play("click")
	close()
	g.ui.show_rewarded("sandik_hizlandir", func():
		g.chests.apply_ad_boost(i)
		g.audio.play("adreward")
		g.ui.show_menu()
		g.ui.menu.set_page("savas")
		g.ui.menu.render_slots()
		g.ui.toast("30 DAKİKA İLERLETİLDİ")
		open(i))
