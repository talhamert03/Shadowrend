extends Control
## ui.js — (GEÇİCİ İSKELET) Arayüz katmanı henüz taşınmadı; oyun akışının
## kırılmaması için tüm çağrılar burada karşılanır. Geliştirme bayrakları:
##   -- autorun [char=<id>] [world=<n>] [mission=<n>] [shot=<png>] [shot_t=<sn>]
var g
var _ldHold := false
var _shot := ""
var _shotT := 6.0
var _gsI := 0
var _t0 := 0.0
var _god := false
var _benchDone := false
var _logT := 0.0
var _hudDone := false
var layer: CanvasLayer
var _vig: TextureRect
var uiroot: Node2D            # güvenli alan içi (çentik altı / gezinme çubuğu üstü)
var _bands: Array = []
var hud: HUD
var menu: ScrMenu
var levelup: ScrLevelUp
var bless: ScrBless
var pause: ScrPause
var missionend: ScrMissionEnd
var gate: ScrGate
var adwatch: ScrAdWatch
var ads: Ads
var pay: Pay
var cloud: Cloud
var notify: Notify
var evo: ScrEvo
var ach: AchToast
var ftue: FtueHint
var ceremony: ScrCeremony      # sandık açılış töreni
var chestinspect: ScrChestInspect
var chardetail: ScrCharDetail
var geardetail: ScrGearDetail
var gearmenu: ScrGearMenu
var chestbuy: ScrChestBuy
var drawer: ScrDrawer
var accjourney: ScrAccJourney
var quests: ScrQuests
var sheet: ScrSheet
var battlepass: ScrBattlePass
var setguide: ScrSetGuide
var event_scr: ScrEvent
var celebrate: ScrCelebrate
var upfx: ScrUpFx
var settings: ScrSettings
var _gradeL: CanvasLayer
var _grade: ColorRect

func _init(a = null) -> void:
	g = a
	name = "UI"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	if _arg("lang") != "": Settings.data["lang"] = _arg("lang")   # geliştirici
	I18n.boot()
	# arayüz katmanı: 3B (−10) ve dünya yazıları (1) üstünde
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	# savaş vinyeti: kenarlar yumuşakça kararır, göz ortadaki aksiyona gider (yalnız savaşta)
	var vg := Gradient.new()
	vg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.01, 0.03, 0.10), Color(0.02, 0.01, 0.03, 0.42)])
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.08, 0.5)
	vt.width = 128
	vt.height = 256
	_vig = TextureRect.new()
	_vig.texture = vt
	_vig.stretch_mode = TextureRect.STRETCH_SCALE
	_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vig.visible = false
	layer.add_child(_vig)
	# çentik/gezinme çubuğu bantları (menüde güvenli alan dışı koyu zemin) + güvenli alan kökü
	for i in 4:
		var b := ColorRect.new()
		b.color = Color("#06050a")
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(b)
		_bands.append(b)
	uiroot = Node2D.new()
	uiroot.name = "safe"
	layer.add_child(uiroot)
	_apply_safe()
	get_viewport().size_changed.connect(_apply_safe)
	# karanlık renk düzeni: menü ve ekran katmanlarının üstünde tam ekran (savaş oynanırken kapalı)
	_gradeL = CanvasLayer.new()
	_gradeL.layer = 6
	add_child(_gradeL)
	_grade = ColorRect.new()
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/ui_grade.gdshader")
	_grade.material = gm
	_gradeL.add_child(_grade)
	ads = Ads.new(g)
	add_child(ads)
	pay = Pay.new(g)
	add_child(pay)
	cloud = Cloud.new(g)
	add_child(cloud)
	notify = Notify.new(g)
	add_child(notify)
	_build_screens()

## arayüz ekranları (menü, HUD, pencereler). Dil değişince yeniden kurulur; Ads/Pay/Cloud (Android
## eklentileri) bir kez kurulur ve korunur — sahneyi baştan yüklemek eklentileri ikinci kez başlatıp
## telefonda çökmeye ve tüm dokuların ikinci kez yüklenmesiyle bellek taşmasına yol açıyordu.
func _build_screens() -> void:
	menu = ScrMenu.new(g)
	uiroot.add_child(menu)
	hud = HUD.new(g)
	layer.add_child(hud)
	levelup = ScrLevelUp.new(g)
	uiroot.add_child(levelup)
	bless = ScrBless.new(g)
	uiroot.add_child(bless)
	pause = ScrPause.new(g)
	uiroot.add_child(pause)
	missionend = ScrMissionEnd.new(g)
	uiroot.add_child(missionend)
	gate = ScrGate.new(g)
	uiroot.add_child(gate)
	adwatch = ScrAdWatch.new(g)
	uiroot.add_child(adwatch)
	evo = ScrEvo.new(g)
	uiroot.add_child(evo)
	ach = AchToast.new(g)
	uiroot.add_child(ach)
	ftue = FtueHint.new()
	layer.add_child(ftue)
	chestinspect = ScrChestInspect.new(g)
	uiroot.add_child(chestinspect)
	ceremony = ScrCeremony.new(g)
	uiroot.add_child(ceremony)
	chardetail = ScrCharDetail.new(g)
	uiroot.add_child(chardetail)
	gearmenu = ScrGearMenu.new(g)
	uiroot.add_child(gearmenu)
	geardetail = ScrGearDetail.new(g)
	uiroot.add_child(geardetail)
	chestbuy = ScrChestBuy.new(g)
	uiroot.add_child(chestbuy)
	settings = ScrSettings.new(g)
	uiroot.add_child(settings)
	drawer = ScrDrawer.new(g)
	uiroot.add_child(drawer)
	accjourney = ScrAccJourney.new(g)
	uiroot.add_child(accjourney)
	quests = ScrQuests.new(g)
	uiroot.add_child(quests)
	battlepass = ScrBattlePass.new(g)
	uiroot.add_child(battlepass)
	setguide = ScrSetGuide.new(g)
	uiroot.add_child(setguide)
	event_scr = ScrEvent.new(g)
	uiroot.add_child(event_scr)
	celebrate = ScrCelebrate.new(g)
	uiroot.add_child(celebrate)
	upfx = ScrUpFx.new(g)
	uiroot.add_child(upfx)
	# genel sayfa en üstte (ayarlar / yaş kapısı üstünden de açılır)
	sheet = ScrSheet.new(g)
	uiroot.add_child(sheet)
	# pencerelerin (z 40) üstünden açılan ekranlar: geliştirme efekti, tören, kutlama, onay vb.
	for o in [ceremony, celebrate, chestbuy, evo, adwatch, upfx, settings, battlepass, setguide, event_scr, sheet, gearmenu]:
		if o: o.z_index = 60
	if hud and hud.toastBox: hud.toastBox.z_index = 90

func _screens() -> Array:
	return [menu, hud, levelup, bless, pause, missionend, gate, adwatch, evo, ach, ftue, chestinspect, ceremony,
		chardetail, gearmenu, geardetail, chestbuy, settings, drawer, accjourney, quests, battlepass, setguide,
		event_scr, celebrate, upfx, sheet]

## dil değişimi: oyunu yeniden başlatmadan tüm ekranları yeni dilde baştan kur, menüye dön ve
## ayarları yeniden aç (kullanıcı nerede olduğunu kaybetmesin)
func relocalize() -> void:
	var reopen_settings: bool = settings != null and settings.visible
	for n in _screens():
		if n and is_instance_valid(n):
			n.visible = false
			n.queue_free()
	await get_tree().process_frame
	_build_screens()
	_apply_safe()
	if g.state != "playing": show_menu()
	if reopen_settings: get_tree().create_timer(0.05).timeout.connect(func(): settings.show_settings(false))
	# alt menü sekmeleri arkada sırayla kurulsun (ilk geçişte takılma olmasın)
	for pg in g.BOOT_PAGES:
		await get_tree().create_timer(0.25).timeout
		if menu and is_instance_valid(menu) and not menu.pages.has(pg) and menu.pages.size() < menu.page_cap(): menu.prebuild(pg)

# geliştirici: missdump=yol — çıkışta çevirisi bulunmayan metinleri (I18n.missing) dosyaya yazar
func _exit_tree() -> void:
	var mp := _arg("missdump")
	if mp == "": return
	var f := FileAccess.open(mp, FileAccess.WRITE)
	if f: f.store_string("\n".join(PackedStringArray(I18n.missing.keys())))

func _arg(k: String, d: String = "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == k: return "1"
		if a.begins_with(k + "="): return a.substr(k.length() + 1)
	return d

## geliştirici: 3B sandık sahnesi (chesttest=<kademe> open=<0..1> seam=<0..1>)
func _chest_test() -> void:
	var st := ChestStage.new()
	layer.add_child(st)
	st.position = Vector2(20, 200)
	st.setup(350, 300)
	st.set_tier(int(_arg("chesttest", "1")))
	st.p = {"open": float(_arg("open", "0")), "seam": float(_arg("seam", "0"))}

## açılış perdesi: yükleme ekranı opakken menü/HUD/renk düzeni hiç çizilmez (arkada her kare
## ~1900 öğe + tam ekran renk gölgelendiricisi çiziliyordu → açılış ekranı takılıyordu)
func boot_veil(on: bool) -> void:
	layer.visible = not on
	_gradeL.visible = not on

func boot() -> void:
	# cihazda (geliştirici bayrağı yoksa) ana menüyle açılır
	if _arg("menu") != "":
		_shot = _arg("shot", "")
		_shotT = float(_arg("shot_t", "6"))
		_t0 = Time.get_ticks_msec() / 1000.0
	if _arg("autorun") == "":
		g.state = "menu"
		if g.music: g.music.set_state("menu")
		show_menu()
		if _arg("chesttest") != "": _chest_test()
		# geliştirici: kaydırma — swipes=t@x0x y0>x1x y1;… (0,15 sn'de 6 sürükleme adımı)
		for sw in _arg("swipes").split(";", false):
			var a := sw.split("@")
			var pq := a[1].split(">")
			var p0 := pq[0].split("x")
			var p1 := pq[1].split("x")
			var A := Vector2(float(p0[0]), float(p0[1]))
			var B := Vector2(float(p1[0]), float(p1[1]))
			var t0 := float(a[0])
			_gest.append([t0, "down", A])
			for k in range(1, 7): _gest.append([t0 + 0.025 * k, "drag", A.lerp(B, k / 6.0)])
			_gest.append([t0 + 0.18, "up", B])
		for tk in _arg("taps").split(",", false):
			var pp := tk.split("@")
			var at := Vector2(195, 422)
			if pp.size() > 1:
				var xy := pp[1].split("x")
				at = Vector2(float(xy[0]), float(xy[1]))
			_taps.append([float(pp[0]), at])
		if _arg("bpxp") != "": g.add_battle_pass_xp(float(_arg("bpxp")))   # geliştirici: savaş bileti XP
		if _arg("stones") != "":
			g.add_stones(float(_arg("stones")))
			menu.refresh_wallet(true)
		# geliştirici: gearall=N — her eşyadan N kart (çanta testi)
		if _arg("gearall") != "":
			for e in D.EQUIPMENT: g.add_gear_cards(e.id, int(_arg("gearall")) + randi() % 3)
		if _arg("page") != "":
			menu.set_page(_arg("page"), true)
			var pg = menu.pages.get(_arg("page"))
			if _arg("evtab") != "": show_event(_arg("evtab"))   # geliştirici: etkinlik ekranı
			if pg and _arg("chw") != "" and pg.has_method("render_chapters"):
				pg.render_chapters(int(_arg("chw")))   # geliştirici: bölüm seçimini aç
			if pg and _arg("gsel") != "" and "sel_id" in pg:
				# geliştirici: gsel=eşya — çantada eşyayı seç (tepsi testi)
				g.add_gear_cards(_arg("gsel"), 30)
				g.add_rubies(20000)
				pg.render()
				var gs := _arg("gsel")
				get_tree().create_timer(1.0).timeout.connect(func(): pg._card_tap(gs, false))
			if pg and _arg("pscroll") != "" and "shell" in pg and pg.shell:
				pg.shell.set_scroll(pg.root, minf(float(_arg("pscroll")), pg.shell.scroll_max(pg.root)))
		if _arg("navtest") != "": _nav_test()
		if _arg("tabcycle") != "": _tab_cycle()
		if _arg("setlang") != "":
			# geliştirici: setlang=en — ayarlardan dil değiştirmeyi taklit et (çökme testi)
			get_tree().create_timer(float(_arg("setlang_t", "6"))).timeout.connect(func(): I18n.set_lang(_arg("setlang"), get_tree()))
		if _arg("promo") != "": _promo()
		if _arg("qetap") != "":
			get_tree().create_timer(4.0).timeout.connect(func():
				var ap = menu.pages.get("cephane")
				if ap: ap._slot_tap(_arg("qetap"), false, null))
		if _arg("cbopen") != "":
			# geliştirici: cbopen=<sandık> — mağaza sandık pop-up'ını aç
			get_tree().create_timer(float(_arg("shopbuy_t", "6"))).timeout.connect(func(): chest_buy(_arg("cbopen"), {}))
		if _arg("shopbuy") != "":
			# geliştirici: shopbuy=<paket> — mağazada gem paketi satın al (görsel durum testi)
			get_tree().create_timer(float(_arg("shopbuy_t", "6"))).timeout.connect(func(): menu.pages["magaza"]._buy_pack(_arg("shopbuy")))
		# geliştirici: katman aç — ov=drawer|aj|quests|odds:<tür>|doc:<k>|wipe
		var ov := _arg("ov")
		if _arg("cd") != "": open_char_detail(_arg("cd"))      # geliştirici: kahraman detayı
		if ov.begins_with("gd:"):
			# geliştirici: ov=gd:eşya_id[:plus] — eşya inceleme (+ basma paneli testi)
			var pp := ov.split(":")
			g.add_gear_cards(pp[1], 1)
			g.add_rubies(50000)
			if pp.size() > 2:
				if not (g.meta.get("gearPlus") is Dictionary): g.meta["gearPlus"] = {}
				g.meta.gearPlus[pp[1]] = int(pp[2])
			open_gear_detail(pp[1], pp[3] if pp.size() > 3 else "")
			if pp.size() > 4:
				# geliştirici: 5. alan = otomatik + bas (dövme animasyonu testi)
				get_tree().create_timer(float(pp[4])).timeout.connect(func(): geardetail._plus())
		elif ov == "drawer": show_daily_drawer()
		elif ov == "aj": show_account_journey()
		elif ov == "quests": show_quests()
		elif ov == "wipe": confirm_wipe()
		elif ov == "bp": show_battle_pass()
		elif ov == "sg": show_set_guide()
		elif ov == "set": show_settings()
		elif ov.begins_with("fly:"):
			# geliştirici: para uçuşu (fly:gem / fly:coin) — ekran ortasından cüzdana
			var kind := "stone" if ov.substr(4) == "gem" else "ruby"
			get_tree().create_timer(5.0).timeout.connect(func():
				menu.fly_currency(menu.shell, menu.shell.find(".dk-tab", 2), kind))
		elif ov.begins_with("hu:"): get_tree().create_timer(float(_arg("ovt", "0.1"))).timeout.connect(func(): celebrate.hero_unlock(ov.substr(3)))
		elif ov.begins_with("alu:"): get_tree().create_timer(float(_arg("ovt", "0.1"))).timeout.connect(func(): celebrate.level_up({"fromLevel": 4, "toLevel": 5, "rewards": [{"level": 5, "chest": ov.substr(4)}] if ov.substr(4) != "0" else []}))
		elif ov.begins_with("upx:"):
			var cid := ov.substr(4)
			g.add_char_cards(cid, 300)
			g.add_rubies(90000)
			get_tree().create_timer(float(_arg("ovt", "0.1"))).timeout.connect(func():
				chardetail.open(cid)
				chardetail._upgrade())
		elif ov.begins_with("upg:"):
			# geliştirici: eşya yükseltme töreni — upg:<eşya id> (ovt=sn gecikme)
			var gid := ov.substr(4)
			g.add_gear_cards(gid, 300)
			g.add_rubies(90000)
			get_tree().create_timer(float(_arg("ovt", "0.1"))).timeout.connect(func(): menu.pages["cephane"]._upgrade(gid))
		elif ov == "gift": celebrate.gift({"h": 6.5, "gold": 240, "chest": "ahsap", "full": false})
		elif ov.begins_with("odds:"): show_odds(ov.substr(5))
		elif ov.begins_with("doc:"): open_doc(ov.substr(4))
		if _arg("rollsim") == "2": _dev_rollsim2()
		# geliştirici: eqslot=<yuva> — o yuvaya giyilebilir bir eşya kuşan, yuvaya dokunulmuş gibi menüyü aç
		if _arg("eqslot") != "":
			var es := _arg("eqslot")
			for e in D.EQUIPMENT:
				if (es.begins_with("e_") and str(e.id) == es) or (str(e.slot) == es and int(e.rarity) == 1):
					g.add_gear_cards(e.id, 3)
					if g.can_wear(e.id) and not g.is_equipped(e.id): g.toggle_equip(e.id)
					break
			get_tree().create_timer(4.0).timeout.connect(func():
				var ap = menu.pages.get("cephane")
				if ap and not es.begins_with("e_"): ap._slot_tap(es, true, null))
		elif _arg("rollsim") != "": _dev_rollsim()
		if _arg("chestshots") != "": _dev_chestshots(_arg("chestshots"))
		# geliştirici: rollfuzz=1|max — her sandık türü için çok sayıda zar + kart kurulumu (hata avı)
		if _arg("rollfuzz") != "":
			if _arg("rollfuzz") == "max":
				for id in D.CHARACTERS:
					if not g.meta.charsOwned.has(id): g.meta.charsOwned.append(id)
					g.meta.charLevels[id] = D.char_max(id)
				for it in D.EQUIPMENT:
					if not g.meta.owned.has(it.id): g.meta.owned.append(it.id)
				for id in D.WEAPON_META:
					if not g.meta.weaponsOwned.has(id): g.meta.weaponsOwned.append(id)
			var n := 0
			for t in ChestSystem.chests():
				for k in 300:
					var rw: Array = g.chests.apply_pity(g.chests.roll_rewards(t), t)
					for r in rw:
						var cd: Dictionary = ceremony._make_card(r, 196, 266, k % 2 == 0)
						cd.node.free()
						n += 1
			print("ROLLFUZZ done cards=", n)
		# geliştirici: cerstress=ekran — yuvalar doluyken ekran (quests/bp/aj) açıkken iki sandık kazanılır
		if _arg("cerstress") != "":
			for i in 4: g.chests.slots[i] = {"t": "ahsap", "st": "locked", "at": 0.0, "ad": false, "cut": 0.0}
			get_tree().create_timer(6.0).timeout.connect(func():
				match _arg("cerstress"):
					"stale":
						# takılı kalmış eski kilit + art arda iki doğrudan açılış (sıra)
						g.chests.ceremonyActive = true
						chest_ceremony("kemik", -1, func(): print("CERSTRESS done1"))
						chest_ceremony("ahsap", -1, func(): print("CERSTRESS done2"))
						return
					"bp": show_battle_pass()
					"aj": accjourney.open()
					_: show_quests()
				get_tree().create_timer(1.5).timeout.connect(func():
					print("CERSTRESS give")
					g.give_chest("kemik")
					g.give_chest("yaygin")
					if _arg("cerskip") != "":
						# geliştirici: cerskip=1 — kayıt denetimi: tören sürerken ve her ödülden sonra kuyruk
						get_tree().create_timer(3.0).timeout.connect(func():
							print("GIFTQ açık=", Store.get_item("kh_openq", "")); ceremony._finish()
							print("GIFTQ 1 bitti=", Store.get_item("kh_openq", ""))
							get_tree().create_timer(4.0).timeout.connect(func():
								print("GIFTQ ikinci=", Store.get_item("kh_openq", ""), " vis=", ceremony.visible); ceremony._finish()
								print("GIFTQ 2 bitti=", Store.get_item("kh_openq", "")); get_tree().quit()))))
			get_tree().create_timer(40.0).timeout.connect(func():
				print("CERSTRESS end vis=", ceremony.visible, " active=", g.chests.ceremonyActive, " phase=", ceremony.S.get("phase", ""), " q=", g._openQ.size()))
		if _arg("ceremony") != "":
			# cerwait=sn: menü ısınması bittikten sonra (gerçek dokunuş gibi) aç
			var cw := float(_arg("cerwait")) if _arg("cerwait") != "" else 0.0
			if cw > 0.0: get_tree().create_timer(cw).timeout.connect(func(): chest_ceremony(_arg("ceremony"), -1, func(): pass))
			else: chest_ceremony(_arg("ceremony"), -1, func(): pass)
		# geliştirici: yuvaları doldur — slots=ahsap:locked,kan:unlocking,kadim:ready
		if _arg("slots") != "":
			var sl := _arg("slots").split(",")
			for i in mini(4, sl.size()):
				var pr := sl[i].split(":")
				if pr.size() < 2: continue
				var tt: float = float(ChestSystem.chests()[pr[0]].time) * 1000.0
				g.chests.slots[i] = {"t": pr[0], "st": pr[1], "at": Clock.now() + tt * 0.6 if pr[1] == "unlocking" else 0.0, "ad": false, "cut": 0.0}
			menu.render_slots()
		if _arg("mkbuy") != "":
			get_tree().create_timer(float(_arg("shopbuy_t", "6"))).timeout.connect(func(): menu.pages["magaza"]._mk_buy(_arg("mkbuy"), "gold"))
		if _arg("ajpend") != "":
			g.meta["ajPend"] = []
			for x in _arg("ajpend").split(","):
				g.meta.ajPend.append(int(x))
				g.meta.account.level = maxi(int(g.meta.account.level), int(x))
			menu.refresh_lv_dot()
		if _arg("ciopen") != "":
			(func():
				while is_instance_valid(g.boot_screen): await get_tree().process_frame
				chest_inspect(int(_arg("ciopen")))).call()
		return
	if _arg("autorun") != "":
		var ch := _arg("char", "")
		_shot = _arg("shot", "")
		_shotT = float(_arg("shot_t", "6"))
		_t0 = Time.get_ticks_msec() / 1000.0
		if ch != "":
			if not g.meta.charsOwned.has(ch): g.meta.charsOwned.append(ch)
			g.meta.selectedChar = ch
		g.meta.ftue = 1
		# denge botu: lvl=N kahraman seviyesi, gear=R:L tüm yuvalara R nadirlikte L seviye eşya
		if _arg("lvl") != "":
			g.meta.charLevels[g.meta.selectedChar] = int(_arg("lvl"))
		# geliştirici: eqid=e_a,e_b — bu eşyaları kuşan (efsanevi yetenek testi)
		if _arg("eqid") != "":
			for gid in _arg("eqid").split(","):
				g.add_gear_cards(gid, 3)
				if g.gear_by_id(gid) and not g.is_equipped(gid): g.equip_gear(gid, true)
		if _arg("gear") != "":
			var gp := _arg("gear").split(":")
			var gr := float(gp[0]); var gl := int(gp[1]) if gp.size() > 1 else 1
			var mp: Dictionary = g.char_gear_map()
			mp.clear()
			for it in D.EQUIPMENT:
				if ChestSystem.rk(it.rarity) != gr or mp.has(it.slot): continue
				if not g.can_wear(it.id): continue
				if not g.meta.owned.has(it.id): g.meta.owned.append(it.id)
				g.meta.gearLevels[it.id] = gl
				mp[it.slot] = it.id
		# geliştirici: zamanlı dokunuşlar savaşta da (taps=sn@xXy,…)
		for tk in _arg("taps").split(",", false):
			var pp := tk.split("@")
			var at := Vector2(195, 422)
			if pp.size() > 1:
				var xy := pp[1].split("x")
				at = Vector2(float(xy[0]), float(xy[1]))
			_taps.append([float(pp[0]), at])
		g.devSpeed = int(_arg("speed", "1"))
		_god = _arg("god") != ""
		if _arg("bench") != "": Combat.devHpMul = 8.0
		if _arg("dense") != "": g.enemies.devDense = float(_arg("dense"))
		g.start_run(int(_arg("world", "1")), int(_arg("mission", "1")))
		if _arg("vol") != "":
			# geliştirici: vol=N — silahlara N atış (çoklu atış görüntü denetimi)
			get_tree().create_timer(1.0).timeout.connect(func():
				for wk in g.weapons.slots:
					var wv: Dictionary = g.weapons.W[wk]
					var va := []
					for q in 12: va.append(int(_arg("vol")))
					wv["volley"] = va)
		if _arg("spawnn") != "":
			# geliştirici: spawnn=N — savaş başında N düşman (kalabalık performans testi)
			get_tree().create_timer(1.0).timeout.connect(func():
				var E = g.enemies
				E.aliveCap = 9999.0; E.osCap = 9999.0
				for i in int(_arg("spawnn")): E.spawn_one(E.weights, E.hpMul * float(_arg("spawnhp", "20")), E.dmgMul * 0.05))
		if _arg("horde") != "":
			# geliştirici: horde=N — video çekimi: sahnede sürekli kalabalık sürü (canlı tanıtım görüntüsü)
			var ht := Timer.new(); ht.wait_time = 1.5; add_child(ht)
			ht.timeout.connect(func():
				var E = g.enemies
				if g.state != "playing": return
				E.aliveCap = 9999.0; E.osCap = 9999.0
				var need: int = int(_arg("horde")) - E.pool.active.size()
				for i in clampi(need, 0, 25): E.spawn_one(E.weights, E.hpMul * float(_arg("spawnhp", "3")), E.dmgMul * 0.05))
			ht.start()
		if _arg("ultprobe") != "": add_child(UltProbe.new(g, _arg("ultprobe")))
		if _arg("ultat") != "":
			# geliştirici: ultat=sn[,sn…] — tanıtım çekimi: süper gücü bu anlarda ateşle
			for ts in _arg("ultat").split(","):
				get_tree().create_timer(float(ts), false).timeout.connect(func():
					if g.ult:
						g.ult._set_ready()
						g.ult.fire())
		if _arg("bossat") != "":
			get_tree().create_timer(float(_arg("bossat"))).timeout.connect(func(): g.enemies.spawn_boss())
		if _arg("pausenow") != "":
			get_tree().create_timer(float(_arg("pausenow"))).timeout.connect(func(): g.pause_game())
		if _arg("endnow") != "":
			# geliştirici: endnow=win|lose@sn — savaşı zorla bitir (görev sonu ekranı testi)
			var en := _arg("endnow").split("@")
			get_tree().create_timer(float(en[1]) if en.size() > 1 else 4.0).timeout.connect(func():
				if en[0] == "win": g.mission_complete()
				else:
					g._dying = 0.001
					g.game_over())
		if _arg("pudrop") != "":
			# geliştirici: pudrop — kahramanın çevresine dört güç + XP kristalleri
			get_tree().create_timer(1.2).timeout.connect(func():
				var P = g.pools.powerups
				var ks := ["magnet", "heal", "shield", "freeze"]
				for i in 4: P.take().setup(g.player.x - 105 + i * 70, g.player.y + 150, ks[i])
				for i in 9: g.pools.gems.take().setup(g.player.x - 120 + (i % 3) * 120, g.player.y - 160 - (i / 3) * 40, [1, 6, 30][i % 3]))
		if _arg("altarpick") != "":
			get_tree().create_timer(maxf(2.0, float(_arg("altarpick")))).timeout.connect(func(): g.events._bless_altar())
		if _arg("altar") != "":
			# geliştirici: altar — savaş başında kahramanın yanında sunak
			get_tree().create_timer(1.5).timeout.connect(func():
				var ev = g.events
				ev._start(ev.EV[0])
				ev.altar.x = g.player.x + float(_arg("altar")); ev.altar.y = g.player.y - 40.0)
		if _arg("wpn") != "":
			# geliştirici: wpn=id:sv,id:sv — savaşa yalnız bu silahlarla başla (efekt testi)
			get_tree().create_timer(0.5).timeout.connect(func():
				g.weapons.slots = {}
				for kv in _arg("wpn").split(",", false):
					var pr := kv.split(":")
					g.weapons.slots[pr[0]] = int(pr[1]) if pr.size() > 1 else 1
				g.weapons.on_weapon_gained())
		if _arg("sigall") != "":
			# geliştirici: sigall — kahramanın tüm imza kartlarını uygula (mitik dallar dahil test)
			get_tree().create_timer(0.8).timeout.connect(func():
				for c in D.SIGNATURES.get(g.player.charId, []):
					var cc: Dictionary = c.duplicate(true)
					cc["sig"] = true
					g.weapons.apply_special(cc))
		if _arg("lvnow") != "":
			# geliştirici: savaş başlayınca seviye kartı ekranı
			get_tree().create_timer(float(_arg("lvnow"))).timeout.connect(func():
				g.player.pendingLevels += 1
				g.enter_level_up())
		if _arg("px") != "" or _arg("py") != "":
			g.player.x = float(_arg("px", "0"))
			g.player.y = float(_arg("py", "0"))
			g.cam = Vector2(g.player.x, g.player.y)
		var hide := _arg("hide", "")
		if hide != "":
			var r3 = g.renderer3d
			for k in hide.split(","):
				match k:
					"ground": r3.ground.queue_free(); r3.ground = MeshInstance3D.new()
					"void": r3.voidGround.visible = false; r3.voidGround.position.y = -9999
					"cliff": r3.cliff.visible = false
					"props": r3.propGroup.visible = false
					"decor": r3.decorGroup.visible = false
					"fx": r3.fxMesh.visible = false; r3.fxMesh.scale = Vector3.ZERO
					"bars": r3.fx.dev_nobars = true

var _taps: Array = []
var _gest: Array = []

## geliştirici: her alt ağacı tek tek gizleyip çizim çağrısı düşüşünü ölçer — drawprobe=<kare>
## geliştirici: tour=1 — sekmeler arasında gezer; her karenin betik süresini (çizim hariç) ölçer
func _tour() -> void:
	while not g.booted or is_instance_valid(g.boot_screen): await get_tree().process_frame
	for i in 20: await get_tree().process_frame
	print("TOUR0 pages=", menu.pages.keys(), " lazy=", menu.pages.cephane._lazy.size() if menu.pages.has("cephane") else -1, " rendered=", menu._rendered, " rev=", Store.rev)
	var st := [0, 0.0]
	get_tree().process_frame.connect(func(): st[0] = Time.get_ticks_usec())
	var fl := []
	if _arg("stale") != "":
		# veri değişti (altın kazanıldı): boşta tazelemenin kare maliyeti
		RenderingServer.frame_pre_draw.connect(func(): fl.append(snappedf((Time.get_ticks_usec() - st[0]) / 1000.0, 0.1)))
		g.add_rubies(7)
		for f in 260: await get_tree().process_frame
		print("STALE ", fl)
		get_tree().quit()
		return
	RenderingServer.frame_pre_draw.connect(func():
		var ms: float = (Time.get_ticks_usec() - st[0]) / 1000.0
		st[1] = maxf(st[1], ms); fl.append(snappedf(ms, 0.1)))
	for k in 2:
		for p in ["savas", "magaza", "savas", "cephane", "savas", "kahraman", "savas", "etkinlik", "savas"]:
			st[1] = 0.0
			var t0 := Time.get_ticks_usec()
			menu.set_page(p)
			var sync := (Time.get_ticks_usec() - t0) / 1000.0
			var w := 0
			for f in 30:
				await get_tree().process_frame
				if f == 0: st[1] = 0.0; fl.clear()
				if st[1] > 8.0: w += 1
			print("TOUR ", k, " ", p, " sync_ms=", snappedf(sync, 0.1), " max_ms=", snappedf(st[1], 0.1), " ", fl)
	get_tree().quit()

func _draw_probe() -> void:
	var cands: Array = []
	var r0: Node = get_tree().root
	var sub := _arg("probesub")
	if sub != "":
		var f := get_tree().root.find_child(sub, true, false)
		if f: r0 = f
	var st: Array = [[r0, 0 if sub == "" else 2]]
	while st.size():
		var it: Array = st.pop_back()
		var x: Node = it[0]
		if x is CanvasItem and not (x as CanvasItem).visible: continue
		if x is CanvasItem and int(it[1]) >= 2: cands.append(x)
		if int(it[1]) < (9 if sub == "" else 7):
			for c in x.get_children(): st.append([c, int(it[1]) + (1 if x is CanvasItem else 0)])
	var base := 0.0
	for k in 3: await get_tree().process_frame
	base = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var res: Array = []
	for x in cands:
		if not is_instance_valid(x) or not (x as CanvasItem).visible: continue
		(x as CanvasItem).visible = false
		await get_tree().process_frame
		await get_tree().process_frame
		var d := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		(x as CanvasItem).visible = true
		if base - d >= (40 if sub == "" else 15): res.append([base - d, str(x.get_path()).replace("/root/Main/UI/", ""), x.get_class()])
	res.sort_custom(func(a, b): return a[0] > b[0])
	print("PROBE base=", base, " cands=", cands.size())
	for r in res.slice(0, 40): print("PROBE ", r[0], " ", r[2], " ", r[1])

## geliştirici: betik sınıfı başına _process kapatılıp TIME_PROCESS düşüşü ölçülür — procprobe=<kare>
## geliştirici: her işleyen düğümün _process'ini 40 kez doğrudan çağırıp süre ölçer (betiğe göre toplam,
## µs/kare) — proctime=<kare>. Yan etkili; ölçümden sonra oyun kapatılmalı.
func _proc_time() -> void:
	var by := {}
	var cnt := {}
	var st: Array = [get_tree().root]
	while st.size():
		var x: Node = st.pop_back()
		for c in x.get_children(): st.append(c)
		if x == self or not x.is_processing() or not x.has_method("_process"): continue
		var sc = x.get_script()
		var nm: String = sc.resource_path.get_file() if sc and sc.resource_path != "" else ("inner:" + str(x.get_parent().get_script().resource_path.get_file() if x.get_parent() and x.get_parent().get_script() else "?"))
		var t0 := Time.get_ticks_usec()
		for i in 40: x.call("_process", 0.016)
		by[nm] = float(by.get(nm, 0.0)) + (Time.get_ticks_usec() - t0) / 40.0
		cnt[nm] = int(cnt.get(nm, 0)) + 1
	var ks := by.keys()
	ks.sort_custom(func(a, b): return by[a] > by[b])
	var tot := 0.0
	for k in ks: tot += by[k]
	print("PTIME total_us=", snappedf(tot, 1))
	# canlı (oturmamış) animasyonlu düğümler: katman → [düğüm anahtarı, animasyon adları]
	for L in get_tree().root.find_children("*", "Lyr", true, false):
		if not (L as Lyr).is_visible_in_tree(): continue
		var live := []
		for n in (L as Lyr)._dyn:
			if not n.settled: live.append(str(n.d.get("key", "?")) + ":" + ",".join((n.anims as Array).map(func(A): return str(A.get("name", "")) + "/" + str(A.get("iter", 1)))))
		if live.size(): print("PLIVE ", L.data.get("name", "?"), " n=", live.size(), " ", live.slice(0, 8))
	for k in ks.slice(0, 25): print("PTIME ", snappedf(by[k], 0.1), " us ", k, " x", cnt[k])

func _proc_probe() -> void:
	var groups := {}
	var st: Array = [get_tree().root]
	while st.size():
		var x: Node = st.pop_back()
		for c in x.get_children(): st.append(c)
		if x == self: continue
		if x.is_processing():
			var sc = x.get_script()
			var nm: String = sc.resource_path.get_file() if sc and sc.resource_path != "" else ("inner:" + x.get_class() + ":" + str(x.get_parent().get_script().resource_path.get_file() if x.get_parent() and x.get_parent().get_script() else ""))
			if not groups.has(nm): groups[nm] = []
			groups[nm].append(x)
	var meas := func(n: int) -> float:
		var t := 0.0
		for k in n:
			await get_tree().process_frame
			t += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		return t / n
	var base: float = await meas.call(30)
	print("PPROBE base=", snappedf(base, 0.1))
	for nm in groups:
		for x in groups[nm]: if is_instance_valid(x): x.set_process(false)
		var v: float = await meas.call(20)
		for x in groups[nm]: if is_instance_valid(x): x.set_process(true)
		await meas.call(4)
		print("PPROBE ", snappedf(base - v, 0.1), " ", nm, " x", groups[nm].size())

## geliştirici: görünür tuval öğelerinin dökümü (çizim çağrısı kaynağı) — dumpci=<kare>
func _dump_ci() -> void:
	var by := {}
	var mats := {}
	var n := 0
	var st: Array = [get_tree().root]
	while st.size():
		var x: Node = st.pop_back()
		if x is CanvasItem and not (x as CanvasItem).visible: continue
		if x is CanvasLayer and not (x as CanvasLayer).visible: continue
		for c in x.get_children(): st.append(c)
		if x is Node3D and not (x as Node3D).visible: continue
		if x is VisualInstance3D:
			var p3 := str(x.get_path()).split("/")
			var t3 := "3D " + "/".join(p3.slice(0, mini(5, p3.size())))
			by[t3] = int(by.get(t3, 0)) + 1
		if x is Viewport and x != get_tree().root: by["VP " + str(x.get_path())] = 1
		if not (x is CanvasItem): continue
		n += 1
		var path := str(x.get_path())
		var parts := path.split("/")
		var top := "/".join(parts.slice(0, mini(6, parts.size())))
		by[top] = int(by.get(top, 0)) + 1
		var ci := x as CanvasItem
		if ci.material: mats[x.get_class() + (":" + ci.material.shader.resource_path.get_file() if ci.material is ShaderMaterial and ci.material.shader else "")] = int(mats.get(x.get_class(), 0)) + 1
	var ks := by.keys()
	ks.sort_custom(func(a, b): return by[a] > by[b])
	print("CI total=", n)
	for k in ks.slice(0, 25): print("CI ", by[k], " ", k)
	# her karede çalışan düğümler (betik sınıfına göre)
	var pr := {}
	var st2: Array = [get_tree().root]
	while st2.size():
		var x: Node = st2.pop_back()
		for c in x.get_children(): st2.append(c)
		if x.is_processing() or x.is_physics_processing():
			var sc = x.get_script()
			var nm: String = (sc.resource_path.get_file() if sc and sc.resource_path != "" else (sc.get_global_name() if sc else x.get_class())) if sc else x.get_class()
			if sc and nm == "": nm = "inner:" + x.get_class()
			pr[nm] = int(pr.get(nm, 0)) + 1
	var pk := pr.keys()
	pk.sort_custom(func(a, b): return pr[a] > pr[b])
	for k in pk.slice(0, 25): print("PROC ", pr[k], " ", k)
	var mk := mats.keys()
	mk.sort_custom(func(a, b): return mats[a] > mats[b])
	for k in mk.slice(0, 15): print("MAT ", mats[k], " ", k)

func _process(_dt: float) -> void:
	Prof.cur = "ui"
	Prof.hitch(_dt)
	if _arg("dumpci") != "" and Engine.get_process_frames() == int(_arg("dumpci")): _dump_ci()
	if _arg("drawprobe") != "" and Engine.get_process_frames() == int(_arg("drawprobe")): _draw_probe()
	if _arg("tour") != "" and Engine.get_process_frames() == int(_arg("tour")): _tour()
	if _arg("mkt") != "" and Engine.get_process_frames() == int(_arg("mkt")):
		for o in Market.offers(g): print("MKT ", o.slot, " ", o.id, " rar=", o.rar, " n=", o.n, " altın=", o.price, " gem=", o.gem, " açma=", o.get("unlock", false))
	if _arg("procprobe") != "" and Engine.get_process_frames() == int(_arg("procprobe")): _proc_probe()
	if _arg("proctime") != "" and Engine.get_process_frames() == int(_arg("proctime")): _proc_time()
	# geliştirici: perfmon — profilleyicisiz kare işlem süresi (PROF'un kendi yükü olmadan)
	if _arg("tridump") != "" and Engine.get_process_frames() == int(_arg("tridump")): _tri_dump()
	if _arg("perfmon") != "" and Engine.get_process_frames() % 60 == 0:
		print("PERFMON draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " objs=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " proc_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " st=", g.state, " en=", g.enemies.list.size() if g.enemies and "list" in g.enemies else -1)
	if Prof.on and Engine.get_process_frames() % 30 == 0:
		Prof.frame()
		print("MENUPERF draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " items=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " proc_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " vmem=", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0), "MB fps=", Engine.get_frames_per_second())
	if _grade:
		var gv: bool = g.state != "playing"
		if _grade.visible != gv: _grade.visible = gv
	if _bands.size():
		var bv: bool = g.state != "playing" and g.state != "paused"
		if _bands[0].visible != bv:
			for b in _bands: b.visible = bv
		if _vig.visible == bv:
			_vig.visible = not bv
			_vig.size = get_viewport().get_visible_rect().size
	# geliştirici: zamanlı dokunuşlar — taps=1.5,3.0@200x400 (sn[@x,y])
	if _t0 > 0 and not _gest.is_empty():
		var nowg := Time.get_ticks_msec() / 1000.0 - _t0
		while not _gest.is_empty() and nowg >= float(_gest[0][0]):
			var G0: Array = _gest.pop_front()
			if G0[1] == "drag":
				var dv := InputEventScreenDrag.new()
				dv.position = G0[2]
				Input.parse_input_event(dv)
			else:
				var tv := InputEventScreenTouch.new()
				tv.pressed = G0[1] == "down"
				tv.position = G0[2]
				Input.parse_input_event(tv)
	if _t0 > 0 and not _taps.is_empty():
		var now0 := Time.get_ticks_msec() / 1000.0 - _t0
		while not _taps.is_empty() and now0 >= float(_taps[0][0]):
			var tp: Array = _taps.pop_front()
			for pr in [true, false]:
				var ev := InputEventScreenTouch.new()
				ev.pressed = pr
				ev.position = tp[1]
				Input.parse_input_event(ev)
	if _t0 > 0 and g.state == "playing":
		if _god and g.player.hp < g.player.maxHp * 0.5: g.player.hp = g.player.maxHp
		if _arg("bench") != "":
			# geliştirici: bench=sn — seviye atlamadan imza silahıyla sabit süre; 4. sn'den itibaren hasar
			g.player.xp = 0.0; g.player.pendingLevels = 0
			if g.time < 4.0: Combat.devDmg = 0.0
			elif g.time >= 4.0 + float(_arg("bench")) and not _benchDone:
				_benchDone = true
				print("BENCH ", g.player.charId, " dps=", snappedf(Combat.devDmg / float(_arg("bench")), 0.1), " kills=", g.kills)
				get_tree().quit()
		if _arg("bossbench") != "":
			g.player.xp = 0.0; g.player.pendingLevels = 0
		if _arg("bossbench") != "" and not _benchDone and g.time >= float(_arg("bossbench")):
			# geliştirici: bossbench=sn (wave=son ile) — boss dalgasında sabit sürede verilen hasar
			_benchDone = true
			var bb = g.enemies.boss
			print("BBENCH ", JSON.stringify({"char": g.player.charId, "rar": JS.i(g.char_def().get("rarity")), "dps": snappedf(Combat.devDmg / maxf(1.0, g.time), 0.1), "bossT": snappedf(g.enemies.bossSpawnT, 0.1), "bossHp": g.enemies.bossHp0,
				"bossFrac": snappedf(1.0 - (bb.hp / bb.maxHp if bb else 0.0), 0.001), "plv": g.player.level}))
			get_tree().quit()
		var now := Time.get_ticks_msec() / 1000.0
		if now - _logT > 3.0:
			_logT = now
			print("T=", snappedf(g.time, 0.1), " wave=", g.wave, " lvl=", g.player.level, " kills=", g.kills, " hp=", snappedf(g.player.hp, 1), " en=", g.enemies.pool.active.size(), " fps=", Engine.get_frames_per_second(), " proc_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " objs=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " w=", g.weapons.slots.keys())
	if _arg("quit") != "" and Engine.get_write_movie_path() == "" and _t0 > 0 and Time.get_ticks_msec() / 1000.0 - _t0 > _shotT + 40: get_tree().quit()
	var hv := _arg("hudv", "")
	if hv != "" and not _hudDone and _shot != "" and Time.get_ticks_msec() / 1000.0 - _t0 > _shotT - float(_arg("hudw", "1")):
		_hudDone = true
		_hud_test(hv)
	# geliştirici: gshots=4.3,4.6,… — savaş saatine (g.time) göre çoklu kare (shot yolu + _i)
	var gs := _arg("gshots", "")
	if gs != "" and _shot != "":
		if g.state != "playing": return
		var L := gs.split(",")
		if _gsI < L.size() and g.time >= float(L[_gsI]):
			get_viewport().get_texture().get_image().save_png(_shot.replace(".png", "_" + str(_gsI) + ".png"))
			_gsI += 1
			if _gsI >= L.size() and _arg("quit") != "": get_tree().quit()
		return
	# geliştirici: vshots=0.2,0.5,… — sandık inceleme / popup'ın kendi saatine göre çoklu kare; vact=t:unlock|open|poke
	var vs := _arg("vshots", "")
	if vs != "":
		var V = chestinspect.view
		if _arg("homein") != "":      # geliştirici: ana sayfa girişi (homein=1, kendi saatiyle)
			if is_instance_valid(g.boot_screen): return
			if not has_meta("hin"): set_meta("hin", true); menu.home_in()
			V = {"t": menu._t - menu.hin_t0}
		if V == null and ceremony.visible:      # inceleme → tören geçişi: 2,2 sn sonra tek kare
			if not has_meta("cer"): set_meta("cer", 0.0)
			set_meta("cer", float(get_meta("cer")) + minf(get_process_delta_time(), 0.05))
			if float(get_meta("cer")) > 2.2:
				get_viewport().get_texture().get_image().save_png(_shot)
				get_tree().quit()
		if V == null: return
		var va := _arg("vact").split(":")
		if va.size() == 2 and not has_meta("va") and V.t >= float(va[0]):
			set_meta("va", true)
			if va[1] == "unlock": chestinspect._unlock()
			elif va[1] == "open": chestinspect._open_chest()
			else: V.poke()
		var VL := vs.split(",")
		if V.t >= float(VL[_gsI]):
			get_viewport().get_texture().get_image().save_png(_shot.replace(".png", "_" + str(_gsI) + ".png"))
			_gsI += 1
			if _gsI >= VL.size(): get_tree().quit()
		return
	# geliştirici: mshots=6.0,6.3,… — menüde duvar saatine göre çoklu kare (shot yolu + _i)
	var ms := _arg("mshots", "")
	if ms != "" and _shot != "":
		var L2 := ms.split(",")
		if _gsI < L2.size() and Time.get_ticks_msec() / 1000.0 - _t0 >= float(L2[_gsI]):
			get_viewport().get_texture().get_image().save_png(_shot.replace(".png", "_" + str(_gsI) + ".png"))
			_gsI += 1
			if _gsI >= L2.size() and _arg("quit") != "": get_tree().quit()
		return
	if _shot != "" and Time.get_ticks_msec() / 1000.0 - _t0 > _shotT:
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot)
		print("SHOT ", _shot, " fps=", Engine.get_frames_per_second(), " state=", g.state, " enemies=", g.enemies.pool.active.size())
		_shot = ""
		if _arg("quit") != "": get_tree().quit()

## denge botu kart seçimi: evrim > imza kademesi > özel perk > güç nimeti > rün; canı azsa şifa
func _bot_pick(choices: Array) -> Dictionary:
	var best: Dictionary = choices[0]
	var bs := -1e9
	var hpf: float = g.player.hp / maxf(1.0, g.player.maxHp)
	for c in choices:
		var sc := 0.0
		if c.get("evo"): sc = 100.0
		elif c.get("sig"): sc = 60.0 - float(c.get("level", 0)) * 4.0
		elif c.get("kind") == "special": sc = 50.0
		elif c.get("kind") == "guc": sc = 40.0
		elif c.get("kind") == "passive": sc = 35.0 + (5.0 if c.get("id") in ["kalp", "zirh"] else 0.0)
		elif c.get("kind") == "heal": sc = 70.0 if hpf < 0.45 else 5.0
		else: sc = 30.0
		sc += randf() * 6.0
		if sc > bs: bs = sc; best = c
	return best

func play_battle_intro(info, mid: Callable, end: Callable) -> void:
	missionend.hide_end()
	if _arg("autorun") != "" and _arg("gate") == "":
		mid.call()
		end.call()
		return
	gate.play(info if info is Dictionary else {}, mid, end)

func show_bless_pick(list, cb: Callable, opt = null) -> void:
	if _arg("autopick") != "" or _arg("autorun") != "" and _arg("bless") == "":
		if list is Array and list.size(): cb.call(list[0])
		return
	hud.banner.visible = false
	if opt is Dictionary and String(opt.get("cls", "")).contains("altar"):
		bless.show_pick(list, cb, opt)      # sunak: karanlık ritüel sahnesi (+ / − bedel kartları)
		return
	levelup.show_bless(list, cb, opt)      # çizgi roman kart ekranı (eski kutsama ekranı yerine)
func show_level_up(choices) -> void:
	if _arg("bot") != "" and choices is Array and choices.size():
		g.call_deferred("pick_upgrade", _bot_pick(choices))
		return
	if _arg("autopick") != "" and choices is Array and choices.size():
		g.call_deferred("pick_upgrade", choices[0])
		return
	hud.banner.visible = false
	levelup.show_choices(choices)
func hide_level_up() -> void: levelup.hide_screen()
func show_game() -> void:
	menu.close()
	missionend.hide_end()
	hud.show_game()
func show_menu() -> void:
	UITex.battle = false
	hud.hide_hud()
	missionend.hide_end()
	pause.hide_pause()
	levelup.hide_screen()
	menu.open("savas")
	get_tree().create_timer(1.6).timeout.connect(_coach)
	# bekleyen dönüş hediyesi / hesap seviyesi (ui.js showMenu)
	if g._pendingGift:
		var G = g._pendingGift
		g._pendingGift = null
		get_tree().create_timer(0.9).timeout.connect(func(): _gift_when_free(G))
	if g._pendingLevelUp:
		var P = g._pendingLevelUp
		g._pendingLevelUp = null
		get_tree().create_timer(0.6).timeout.connect(func(): celebrate.level_up(P))
## dönüş hediyesi: tören/katman/savaş sürerken bekler (üstlerine açılıp onları kilitlemesin)
func _gift_when_free(G) -> void:
	var busy: bool = g.state != "menu" or is_instance_valid(g.boot_screen) or (ceremony and ceremony.visible) or sheet.visible or chestinspect.visible \
		or chestbuy.visible or celebrate.visible or (upfx != null and upfx.visible) or quests.visible or battlepass.visible or setguide.visible or event_scr.visible or settings.visible
	if busy:
		get_tree().create_timer(0.5).timeout.connect(func(): _gift_when_free(G))
		return
	celebrate.gift(G)
func show_pause() -> void: pause.show_pause()
func hide_pause() -> void: pause.hide_pause()
func show_settings() -> void: _ov("set", func(): settings.show_settings(pause.visible))
func hide_settings() -> void: settings.hide_settings()
func settings_open() -> bool: return settings.visible
## yasal belge / destek sayfası (sheet) — GEÇİCİ: menü sayfaları taşınınca tam sayfa
func open_doc(kind: String, on_close := Callable()) -> void:
	if kind == "support":
		toast("DESTEK: talhamert38@gmail.com")
		return
	sheet.doc(kind, on_close)
func confirm_wipe() -> void: sheet.wipe()
func show_odds(t: String) -> void: sheet.odds(t)
func show_quests() -> void: _ov("qx", func(): quests.open())
func show_daily_drawer() -> void: _ov("dd", func(): drawer.open())
func show_account_journey() -> void: _ov("aj", func(): accjourney.open())
func show_battle_pass() -> void: _ov("bp", func(): battlepass.open())
func show_set_guide() -> void: _ov("sg", func(): setguide.open())
func show_event(t: String) -> void: _ov("ev", func(): event_scr.open(t))
## ui.js showArmory: menü açıkken cüzdan + açık sayfa tazelenir (kuşanım · kahraman · ana sayfa)
func show_armory() -> void:
	if menu == null or not menu.visible: return
	menu.refresh_wallet()
	if menu.page == "cephane" or menu.page == "kahraman" or menu.page == "savas":
		menu._render(menu.page)
func show_mission_end(won, info) -> void:
	if _arg("bot") != "":
		var m: Dictionary = g.msn if g.msn else {}
		print("BOTRESULT ", JSON.stringify({"won": bool(won), "char": g.meta.selectedChar, "lvl": g.char_level(),
			"world": g.worldId, "mission": g.missionId, "wave": g.wave, "waves": m.get("waves", 0), "time": snappedf(g.time, 0.1),
			"kills": g.kills, "plv": g.player.level, "hp": snappedf(g.player.hp, 1), "maxHp": g.player.maxHp, "gear": _arg("gear"), "seed": _arg("seed"),
			"minHp": snappedf(g.input.botMinHp, 0.01), "hurt": int(g.input.botHurt), "skill": _arg("botskill", "0.5"), "whp": _arg("whp"),
			"bossT": snappedf(g.enemies.bossSpawnT, 0.1), "bossHp": g.enemies.bossHp0, "dps": snappedf(Combat.devDmg / maxf(1.0, g.time), 0.1), "rar": JS.i(g.char_def().get("rarity"))}))
		get_tree().quit()
		return
	hud.hide_hud()
	levelup.hide_screen()
	pause.hide_pause()
	missionend.show_end(bool(won), info if info is Dictionary else {})
	var na = g._achNew
	g._achNew = []
	if na is Array and na.size(): ach.push(na, 2.3)
## ödüllü reklam (AdMob): yerleşim adı AdIds.REAL_UNITS anahtarı; ödül yalnız reklam izlenince
func show_rewarded(placement: String, on_reward: Callable, on_fail := Callable()) -> void:
	ads.show(placement, on_reward, on_fail)

func show_ad_watch(n, cb) -> void:
	missionend.hide_end()
	adwatch.show_ad(int(n), cb)
func show_boss_bar(b) -> void: hud.show_boss_bar(b)
func hide_boss_bar() -> void: hud.hide_boss_bar()
func boss_moment(k, b) -> void: hud.boss_moment(str(k), b)
func banner(a, b = "", _c = null) -> void: hud.banner_show(str(a), b)
func event_banner(a, b = "", c = null) -> void: hud.event_banner(str(a), str(b), c if c != null else "#f0c77a")
func evo_cinema(e, cb: Callable) -> void: evo.play(e if e is Dictionary else {}, cb)
func ftue_show(k, _t = null) -> void: ftue.show_kind(str(k) if k != null else "")
func hurt_dir(a) -> void: hud.hurt_dir(float(a))
func hurt_flash() -> void: hud.hurt_flash()
func powerup_flash(_k) -> void: hud._puKey = ""
func refresh_wallet() -> void: menu.refresh_wallet()
func render_events() -> void:
	if menu and menu.pages.has("etkinlik") and menu.pages["etkinlik"].is_visible_in_tree(): menu.pages["etkinlik"].render()
func set_danger(on) -> void: hud.set_danger(bool(on))
func set_dying(on) -> void: hud.set_dying(bool(on))
func set_nm_frame(_on) -> void: pass
func set_nm_run(on) -> void: hud.set_nm_run(bool(on))
var _pick = null
func set_pick(w, m) -> void:
	_pick = {"w": int(w), "m": int(m)}
func stored_pick(): return _pick
func toast(s) -> void: hud.toast(str(s))

## katman açılışı: süre ölçümü + kullandığı dokuların kaydı (UIPrewarm bir sonraki sefer ön yükler)
const OVERLAYS := ["_cb", "_ci", "_cd", "_gd", "_dd", "_qx", "_bp", "_aj", "_set"]
var _ovWait := false
func _ov(k: String, f: Callable) -> void:
	# dokuları önbellekte değilse önce arka planda yüklenir (en çok ~0,45 sn); bu sürede ana iş
	# parçacığı çözme yapmaz, düğme basış animasyonu akmaya devam eder (dondurma yerine kısa gecikme)
	if _ovWait: return
	if g.state == "menu":
		_ovWait = true
		await UITex.await_ready(self, UITex.manifest("_" + k), 0.45)
		_ovWait = false
	Prof.s("ov:" + k)
	var rk := UITex.rec_begin("_" + k)
	f.call()
	UITex.rec_end(rk)
	Prof.t("ov:" + k)

## eşya inceleme ekranı
func open_gear_detail(id: String, mode := "") -> void:
	if geardetail: _ov("gd", func(): geardetail.open(id, mode))
	else: toast("YAKINDA")

## kahraman detay ekranı
func open_char_detail(id: String) -> void:
	if chardetail: _ov("cd", func(): chardetail.open(id))
	else: toast("YAKINDA")

## sandık satın alma pop-up'ı (mağaza vitrini / günün fırsatı)
func chest_buy(t: String, o: Dictionary) -> void:
	_ov("cb", func(): chestbuy.open(t, o))

## sandık inceleme pop-up'ı (yuva i)
func chest_inspect(i: int) -> void:
	_ov("ci", func(): chestinspect.open(i))

## açılış töreni; slot < 0 → yuva harcamaz (ücretsiz/zafer/mağaza)
func chest_ceremony(type: String, slot: int, done: Callable, given: Array = []) -> void:
	chest_ceremony_ok(type, slot, done, given)

## tören açılamazsa (beklenmedik kurulum hatası) sandık KAYBOLMAZ ve ekran kilitlenmez:
## ödüller doğrudan verilir, geri çağrı yine çalışır
func chest_ceremony_ok(type: String, slot: int, done: Callable, given: Array = []) -> bool:
	if ceremony:
		Prof.s("ceremony")
		# tören boyunca kullanılan dokular kaydedilir (ScrCeremony._finish kapatır)
		UITex.rec_begin("_cer")
		var ok = ceremony.play(type, slot, done, given)
		if not ceremony.visible and UITex.rec == "_cer": UITex.rec = ""
		Prof.t("ceremony")
		if ok == true: return true
		push_warning("tören açılamadı (" + type + ") — ödüller doğrudan verildi")
		g.chests.ceremonyActive = false
		if g.state == "menu" and menu: menu.visible = true
	if given.is_empty() and ChestSystem.chests().has(type):
		var rw: Array = g.chests.apply_pity(g.chests.roll_rewards(type), type)
		g.chests.apply_rewards(rw)
		if ceremony: toast((ChestSystem.chests()[type].get("name", "SANDIK")) + " AÇILDI")
	if slot >= 0:
		g.chests.slots[slot] = null
		g.chests.save()
	if done.is_valid(): done.call()
	return false
func ult_flash(c, r) -> void: hud.ult_flash(c, int(r))
func update_hud() -> void: hud.update_hud()

## Geliştirici: HUD durum testi (web tools webhud.mjs ile aynı durumlar)
func _hud_test(hv: String) -> void:
	match hv:
		"1":
			g.powerups.shieldT = 5; g.powerups.freezeT = 1.5; g.powerups.magnetT = 4
			g._cbN = 12; g._cbT = g.time; g._cbTier = 2
			g.ult.charge = 80; g.ult.ready = true
			show_boss_bar("KADİM HASATÇI")
			event_banner("KUŞATMA", "Halka kapanıyor — kaçış yok", "#ff6a3d")
			toast("HENÜZ HAZIR DEĞİL")
		"2":
			g.ult.charge = 40
			banner("DALGA 2 / 5", "SOLGUN MEZARLIK")
		"3":
			boss_moment("intro", "KADİM HASATÇI")
		"4":
			g.enter_level_up()
		"6":
			g.pause_game()
		"11", "12", "13":
			g.pause_game()
			show_settings()
			settings._set_tab({"11": "oyun", "12": "erisim", "13": "hesap"}[hv])
		"9":
			evo_cinema({"icon": "kilic", "from": "SEHER KILICI", "to": "ŞAFAK KILICI"}, func(): pass)
		"10":
			show_ad_watch(3, func(): pass)
			ach.push([{"name": "DOKUNULMAZ", "gold": 100}])
		"7":
			g.kills = 187
			g.mission_complete()
		"8":
			g.kills = 42
			g.player.hp = 0
			g.game_over()
		"5":
			g.state = "levelup"
			var mk := func(o: Dictionary) -> Dictionary:
				var c := {"tag": "X", "name": "Kadim Yürek", "desc": "Azami can +22 — aldığın an dolar.", "stats": [], "stag": "CELIK", "stagN": 0}
				c.merge(o, true)
				return c
			show_level_up([mk.call({"kind": "passive", "id": "kalp", "level": 1, "max": 4, "name": "Kadim Yürek"}),
				mk.call({"kind": "special", "sig": true, "myth": true, "seher": true, "id": "ikiz", "icon": "kilic", "tier": 2, "level": 1, "max": 5, "name": "İkiz Savuruş", "desc": "Aynı hedefe ters yönden ikinci kesik.", "stag": "KOR", "stagN": 1}),
				mk.call({"kind": "special", "id": "perkx", "icon": "yay", "level": 0, "max": 1, "name": "Uzun Kavis", "desc": "Menzil +%8, hasar +%10.", "stag": "RUH", "stagN": 3})])

# ═══════════ GERİ TUŞU (ui.js handleBack) ═══════════
## Android geri tuşu / masaüstünde ESC: en üstteki katman kapanır; oyunda duraklatır /
## sürdürür; menüde alt sayfadan kök sekmeye döner; yalnız kök sekmede uygulama kapanır.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not handle_back(): get_tree().quit()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		handle_back()
		get_viewport().set_input_as_handled()

func handle_back() -> bool:
	if gate and gate.visible: return true
	if ceremony and ceremony.visible: return true
	if upfx and upfx.visible:
		if upfx._t > 0.9: upfx._close()
		return true
	if celebrate and celebrate.visible:
		celebrate._close()
		return true
	if sheet and sheet.visible:
		sheet.close()
		return true
	if settings_open():
		hide_settings()
		return true
	for S in [chestbuy, chestinspect, geardetail, chardetail, drawer, battlepass, setguide, event_scr, quests, accjourney]:
		if S and S.visible:
			S.close()
			return true
	if g.state == "playing":
		g.pause_game()
		return true
	if g.state == "paused":
		g.resume_game()
		return true
	if menu and menu.visible:
		var jp = menu.pages.get("dunyalar")
		if menu.page == "dunyalar" and jp and jp.mode == "chapters":
			jp.open_worlds()
			return true
		if menu.page != "savas":
			menu.set_page("savas")
			return true
	return false

## güvenli alan: arayüz kökü üst boşluk kadar aşağı; bantlar boşlukları örter
func _apply_safe() -> void:
	if uiroot == null: return
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size
	var sa := UIK.safe(vp)
	var k := UIK.ui_scale(vp)
	var w := vs.x * k
	var x0 := (vs.x - w) * 0.5
	uiroot.position = Vector2(x0, sa[0])
	uiroot.scale = Vector2.ONE * k
	var bot := vs.y - sa[2]
	_bands[0].position = Vector2.ZERO
	_bands[0].size = Vector2(vs.x, sa[0])
	_bands[1].position = Vector2(0, bot)
	_bands[1].size = Vector2(vs.x, sa[2])
	_bands[2].position = Vector2(0, sa[0])
	_bands[2].size = Vector2(x0, bot - sa[0])
	_bands[3].position = Vector2(x0 + w, sa[0])
	_bands[3].size = Vector2(vs.x - x0 - w, bot - sa[0])

## geliştirici: navtest — harita → dünya → bölüm seç → harita → dünya listesi mi? · bölüm → geri
## geliştirici: promo=1 — tanıtım videosu çekimi: ana menü → sandık açılışı → kuşanım → eşya detayı → kahramanlar → mağaza
func _promo() -> void:
	var w := func(t: float): await get_tree().create_timer(t).timeout
	await w.call(float(_arg("promo_t", "15")))
	print("PROMO home")
	await w.call(3.0)
	print("PROMO chest")
	# vitrin için en zengin sonucu seç (çok sayıda nadir/efsanevi)
	var ct := _arg("promo_chest", "ejderha")
	var bestR: Array = []
	var bestS := -1.0
	for i in 40:
		var rw: Array = g.chests.roll_rewards(ct)
		var sc := 0.0
		for r in rw: sc += pow(ChestSystem.rk_of(r), 2.0)
		if sc > bestS: bestS = sc; bestR = rw
	chest_ceremony(ct, -1, func(): pass, bestR)
	await w.call(1.2)
	for i in 45:
		if not ceremony or not ceremony.visible: break
		ceremony._tap()
		await w.call(0.75 if i > 0 else 1.6)
	await w.call(0.8)
	print("PROMO armory")
	menu._tap("cephane")
	await w.call(3.0)
	var best := ""
	var br := -1.0
	for e in D.EQUIPMENT:
		if g.meta.owned.has(e.id) and ChestSystem.rk(e.rarity) > br:
			br = ChestSystem.rk(e.rarity); best = e.id
	if best != "":
		print("PROMO gear ", best)
		open_gear_detail(best)
		await w.call(3.2)
		geardetail.close()
		await w.call(0.8)
	print("PROMO heroes")
	menu._tap("kahraman")
	await w.call(3.0)
	print("PROMO shop")
	menu._tap("magaza")
	await w.call(3.0)
	menu._tap("savas")
	await w.call(2.0)
	print("PROMO end")

## geliştirici: tabcycle=1 — 8 sn sonra alt menü sekmelerini 1,2 sn arayla iki tur gezer (takılma ölçümü)
func _tab_cycle() -> void:
	await get_tree().create_timer(8.0).timeout
	print("TABCYCLE start")
	for r in 2:
		for p in ["cephane", "kahraman", "magaza", "etkinlik", "savas"]:
			print("TAB ", p)
			menu._tap(p)
			await get_tree().create_timer(1.2).timeout
	print("TABCYCLE end")

## geliştirici: tridump=kare — görünür 3B nesnelerin üçgen payı (örnek sayısı dahil), en büyükler
func _tri_dump() -> void:
	var acc := {}
	var stack: Array = [get_tree().root]
	while stack.size():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if not (n is GeometryInstance3D) or not (n as Node3D).is_visible_in_tree(): continue
		var tris := 0
		var key := str(n.name)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var m: Mesh = (n as MeshInstance3D).mesh
			for si in m.get_surface_count():
				var arr := m.surface_get_arrays(si)
				var ix = arr[Mesh.ARRAY_INDEX]
				var vv = arr[Mesh.ARRAY_VERTEX]
				tris += (ix.size() / 3) if ix != null and ix.size() > 0 else ((vv.size() / 3) if vv != null else 0)
			var mo: Material = (n as MeshInstance3D).material_override
			if mo == null and m.get_surface_count() > 0: mo = m.surface_get_material(0)
			if mo and mo.next_pass: tris *= 2
			key = "MI:" + str(m.resource_path.get_file() if m.resource_path != "" else n.get_parent().name + "/" + n.name)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			if mm.mesh == null: continue
			var t1 := 0
			for si in mm.mesh.get_surface_count():
				var arr := mm.mesh.surface_get_arrays(si)
				var ix = arr[Mesh.ARRAY_INDEX]
				var vv2 = arr[Mesh.ARRAY_VERTEX]
				t1 += (ix.size() / 3) if ix != null and ix.size() > 0 else ((vv2.size() / 3) if vv2 != null else 0)
			var cnt: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			var mo2: Material = (n as MultiMeshInstance3D).material_override
			tris = t1 * cnt * (2 if mo2 and mo2.next_pass else 1)
			var gp: Node = n.get_parent()
			var scr = gp.get_script() if gp else null
			var scn: String = (scr as Script).resource_path.get_file() if scr else ""
			if scn == "" and gp and gp.get_parent() and gp.get_parent().get_script(): scn = "^" + (gp.get_parent().get_script() as Script).resource_path.get_file()
			key = "MM:" + scn + ":" + str(mm.mesh.resource_name if mm.mesh.resource_name != "" else mm.mesh.resource_path.get_file()) + " n=" + str(cnt) + " t1=" + str(t1)
		acc[key] = int(acc.get(key, 0)) + tris
	var ks := acc.keys()
	ks.sort_custom(func(a, b): return acc[a] > acc[b])
	var tot := 0
	for k in ks: tot += int(acc[k])
	print("TRIDUMP total=", tot)
	for k in ks.slice(0, 18): print("TRI ", k, " ", acc[k])

func _nav_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var M = menu
	await M._open_worlds()
	var J = M.pages["dunyalar"]
	print("NAV1 mode=", J.mode, " shell=", J.shell.data.get("name"))
	J.render_chapters(2)
	print("NAV2 mode=", J.mode, " shell=", J.shell.data.get("name"))
	J._pick(2, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	print("NAV3 page=", M.page, " mode=", J.mode, " shell=", J.shell.data.get("name"))
	await M._open_worlds()
	print("NAV4 page=", M.page, " mode=", J.mode, " shell=", J.shell.data.get("name"))
	J.render_chapters(1)
	J._back()
	print("NAV5 page=", M.page, " mode=", J.mode, " shell=", J.shell.data.get("name"))
	await M._open_chapters()
	J._back()
	await get_tree().process_frame
	await M._open_worlds()
	print("NAV6 page=", M.page, " mode=", J.mode, " shell=", J.shell.data.get("name"))
## geliştirici: rollsim=2 — sandık başına "en az bir epik / efsanevi" olasılığı (paketler ayrı)
func _dev_rollsim2() -> void:
	for id in D.CHARACTERS:
		if not g.owns_char(id): g.meta.charsOwned.append(id)
	for t in ["ahsap", "yaygin", "kemik", "kan", "kadim", "mistik", "ejderha"]:
		var N := 20000
		var e := 0; var l := 0; var lh := 0; var lg := 0; var pl := 0; var pe := 0; var cards := 0
		var gc := 0; var hcN := 0; var newH := 0; var gE := 0; var hE := 0
		for i in N:
			var be := 0.0
			var hl := false; var gl := false; var ppl := false; var ppe := false
			for r in g.chests.roll_rewards(t):
				if not (r.kind in ["char", "gear"]): continue
				cards += int(r.get("cards", 1))
				if r.kind == "gear":
					gc += int(r.get("cards", 1)); gE += 1
				else:
					hE += 1
					hcN += int(r.get("cards", 1))
					if not r.get("pack"): newH += 1
				var k: float = ChestSystem.rk_of(r)
				if r.get("pack"):
					if k >= 4: ppl = true
					elif k >= 3: ppe = true
					continue
				be = maxf(be, k)
				if k >= 4:
					if r.kind == "char": hl = true
					else: gl = true
			if be >= 3: e += 1
			if be >= 4: l += 1
			if hl: lh += 1
			if gl: lg += 1
			if ppl: pl += 1
			if ppe: pe += 1
		var f := func(x): return "%.2f%%" % (100.0 * x / N)
		var oneIn := func(x): return ("1/%d" % int(round(float(N) / x))) if x > 0 else "-"
		print("ODDS ", t, " epik+=", f.call(e), " efs=", f.call(l), " (", oneIn.call(l), ") efsKahraman=", f.call(lh), " efsEşya=", f.call(lg), " paketEfs=", f.call(pl), " paketEpik=", f.call(pe), " kart/sandık=", snappedf(cards / float(N), 0.1), " eşyaKart=", snappedf(gc / float(N), 0.1), " kahramanKart=", snappedf(hcN / float(N), 0.1), " kahramanDüşmesi=", f.call(newH), " eşyaÖdülü=", snappedf(gE / float(N), 0.01), " kahramanÖdülü=", snappedf(hE / float(N), 0.01))
	get_tree().quit()

func _dev_rollsim() -> void:
	for t in ["ahsap", "yaygin", "kemik", "kan", "kadim", "ejderha"]:
		var c := {}
		for i in 2000:
			for r in g.chests.roll_rewards(t):
				if r.kind in ["char", "gear"]:
					var k := str(r.kind) + ("P" if r.get("pack") else "") + str(int(r.rarity))
					c[k] = int(c.get(k, 0)) + 1
		var ks := c.keys(); ks.sort()
		var s := ""
		for k in ks: s += "%s=%.1f%% " % [k, c[k] / 20.0]
		print("ROLL ", t, " ", s)
	get_tree().quit()
## geliştirici: chestshots=<klasör>[:open] — 7 sandığı ChestStage ile çizip PNG kaydeder (simge üretimi)
func _dev_chestshots(dir: String) -> void:
	var op := 0.0
	if dir.ends_with(":open"):
		dir = dir.trim_suffix(":open"); op = 1.0
	var st := ChestStage.new()
	add_child(st)
	st.setup(450, 450)
	st.vp.size = Vector2i(900, 900)
	for t in range(1, 8):
		st.set_tier(t)
		st.p = {"open": op, "seam": 0.0}
		for i in 14: await get_tree().process_frame
		var im: Image = st.vp.get_texture().get_image()
		im.save_png(dir + "/c" + str(t) + ("o" if op > 0 else "") + ".png")
		if _arg("chestanim") != "" and str(t) in _arg("chestanim").split(","):
			for fr in 36:
				st.p = {"open": clampf((fr - 22) / 9.0, 0.0, 1.0), "seam": clampf((fr - 14) / 8.0, 0.0, 1.0)}
				for i in 4: await get_tree().process_frame
				(st.vp.get_texture().get_image() as Image).save_png(dir + "/a" + str(t) + "_%02d.png" % fr)
	get_tree().quit()

## HAFİF YÖNLENDİRME: yeni oyuncuya menüde tek satırlık ipuçları. Hiçbir şeyi kilitlemez, dokunuşu
## engellemez; her ipucu yalnız BİR kez ve menüye her dönüşte en çok bir tane gösterilir.
func _coach() -> void:
	if menu == null or not menu.visible or g.state == "playing" or _arg("autorun") != "": return
	if not (g.meta.get("coach") is Dictionary): g.meta["coach"] = {}
	var C: Dictionary = g.meta.coach
	if C.size() >= 6: return
	var tip := ""
	var key := ""
	var cleared := 0
	for w in g.progress: cleared += JS.i(g.progress[w])
	var ready := false
	var waiting := false
	for c in g.chests.slots:
		if c and c.st == "ready": ready = true
		if c and c.st == "locked": waiting = true
	var worn := 0
	var map: Dictionary = g.char_gear_map()
	for k in map:
		if map[k]: worn += 1
	var spare := false
	for id in g.meta.owned:
		if g.gear_by_id(id) and not g.is_equipped(id) and g.can_wear(id): spare = true
	if cleared == 0 and not C.has("start"):
		key = "start"; tip = "SAVAŞ’A BAS — İLK GÖREVİN SENİ BEKLİYOR"
	elif ready and not C.has("chest"):
		key = "chest"; tip = "SANDIĞIN HAZIR — ALTTAKİ YUVAYA DOKUN"
	elif waiting and not ready and not C.has("unlock") and cleared >= 1:
		key = "unlock"; tip = "SANDIĞA DOKUN, AÇILMAYA BAŞLASIN"
	elif spare and worn == 0 and not C.has("gear"):
		key = "gear"; tip = "YENİ EŞYAN VAR — KUŞANIM’DAN KUŞAN"
	elif g.can_upgrade_char(str(g.meta.selectedChar)) and not C.has("hero"):
		key = "hero"; tip = "KAHRAMANIN YÜKSELMEYE HAZIR — KAHRAMAN SEKMESİ"
	elif cleared >= 3 and not C.has("daily"):
		key = "daily"; tip = "GÜNLÜK GÖREVLER ÖDÜL VERİR — SAĞ ÜSTTEKİ DEFTERE BAK"
	if key == "": return
	C[key] = 1
	g.save_meta()
	toast(I18n.t(tip))
	hud._toastUntil = hud._t + 4.2      # ipucu okunacak kadar kalsın
