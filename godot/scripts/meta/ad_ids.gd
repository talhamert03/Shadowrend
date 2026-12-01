class_name AdIds
extends RefCounted
## AdMob kimlikleri. TEST = true iken Google'ın resmî test kimlikleri kullanılır (gerçek reklam
## gelmez, hesabın askıya alınma riski yoktur). Gerçek kimlikler AdMob panelinden gelince
## REAL_* doldurulur ve TEST = false yapılır.

const TEST := false

## Google Play Games Services projesi kimliği (Play Console → Play Games Services → Kurulum ve
## yönetim → Yapılandırma: "Proje kimliği", yalnız rakamlar). Boşsa giriş/bulut kaydı kapalı kalır.
const GAMES_PROJECT_ID := "263823360353"

## kendi telefonunda gerçek kimliklerle denerken: logcat'te "Use RequestConfiguration...
## setTestDeviceIds(Arrays.asList("…"))" satırındaki kimlik
const TEST_DEVICE := ""

const REAL_APP_ID := "ca-app-pub-1770141144744598~2103434988"
const REAL_UNITS := {
	"magaza_sandik": "ca-app-pub-1770141144744598/2965924667",
	"sandik_hizlandir": "ca-app-pub-1770141144744598/2774352971",
	"dirilis": "ca-app-pub-1770141144744598/3895862956",
	# günlük ücretsiz gem: mağaza sandığıyla aynı ödüllü birim (ayrı birim açılırsa buraya)
	"gunluk_gem": "ca-app-pub-1770141144744598/2965924667",
}

const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"

## iOS (AdMob'da ayrı bir iOS uygulaması). Uygulama kimliği Info.plist'e export_presets.cfg →
## iOS → additional_plist_content (GADApplicationIdentifier) ile girer. Birimler boşsa iOS'ta
## Google'ın iOS test birimi kullanılır.
const REAL_APP_ID_IOS := "ca-app-pub-1770141144744598~1450054597"
const REAL_UNITS_IOS := {
	"magaza_sandik": "ca-app-pub-1770141144744598/1112189426",
	"sandik_hizlandir": "ca-app-pub-1770141144744598/3884646247",
	"dirilis": "ca-app-pub-1770141144744598/2756443586",
	"gunluk_gem": "ca-app-pub-1770141144744598/1112189426",
}
const TEST_REWARDED_IOS := "ca-app-pub-3940256099942544/1712485313"

const APP_ID := TEST_APP_ID if TEST or REAL_APP_ID == "" else REAL_APP_ID

static func unit(placement: String) -> String:
	if OS.get_name() == "iOS":
		var ui: String = REAL_UNITS_IOS.get(placement, REAL_UNITS_IOS.get("magaza_sandik", ""))
		return TEST_REWARDED_IOS if TEST or ui == "" else ui
	var u: String = REAL_UNITS.get(placement, "")
	return TEST_REWARDED if TEST or u == "" else u

## ön yükleme: her BİRİM bir kez (aynı birimi paylaşan yerleşimler tekrar yüklemesin)
static func placements() -> Array:
	var out := []
	var seen := {}
	for k in REAL_UNITS:
		var u := unit(k)
		if seen.has(u): continue
		seen[u] = true
		out.append(k)
	return out
