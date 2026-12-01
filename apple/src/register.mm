// GDExtension girişi: ShadowPay ve ShadowAds sınıflarını kaydeder ve Engine singleton'ı olarak
// yayımlar (oyun kodu Engine.get_singleton("ShadowPay") / ("ShadowAds") ile bulur).
#include "shadow_ads.h"
#include "shadow_notify.h"
#include "shadow_pay.h"

#include <gdextension_interface.h>
#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static ShadowPay *g_pay = nullptr;
static ShadowAds *g_ads = nullptr;
static ShadowNotify *g_notify = nullptr;

static void sr_init(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_CLASS(ShadowPay);
	GDREGISTER_CLASS(ShadowAds);
	GDREGISTER_CLASS(ShadowNotify);
	g_pay = memnew(ShadowPay);
	g_ads = memnew(ShadowAds);
	g_notify = memnew(ShadowNotify);
	Engine::get_singleton()->register_singleton("ShadowPay", g_pay);
	Engine::get_singleton()->register_singleton("ShadowAds", g_ads);
	Engine::get_singleton()->register_singleton("ShadowNotify", g_notify);
}

static void sr_uninit(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	Engine::get_singleton()->unregister_singleton("ShadowPay");
	Engine::get_singleton()->unregister_singleton("ShadowAds");
	Engine::get_singleton()->unregister_singleton("ShadowNotify");
	memdelete(g_pay);
	memdelete(g_ads);
	memdelete(g_notify);
	g_notify = nullptr;
	g_pay = nullptr;
	g_ads = nullptr;
}

extern "C" {
GDExtensionBool GDE_EXPORT shadow_apple_init(GDExtensionInterfaceGetProcAddress p_get_proc_address, const GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(sr_init);
	init_obj.register_terminator(sr_uninit);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init_obj.init();
}
}
