// ShadowAds — iOS: AdMob ödüllü reklam + UMP onay formu + App Tracking Transparency izni.
// Android'deki ShadowAds eklentisiyle aynı arayüz (godot/scripts/meta/ads.gd).
#pragma once

#include <godot_cpp/classes/object.hpp>

namespace godot {

class ShadowAds : public Object {
	GDCLASS(ShadowAds, Object);

protected:
	static void _bind_methods();

public:
	static ShadowAds *singleton;

	void init(bool test, const String &device);
	bool is_loaded(const String &unit) const;
	void load(const String &unit);
	void show(const String &unit);
	bool privacy_required() const;
	void show_privacy();

	void _emit0(const String &sig);
	void _emit1(const String &sig, const String &unit);
	void _emit2(const String &sig, const String &unit, const String &err);

	ShadowAds();
	~ShadowAds();
};

} // namespace godot
