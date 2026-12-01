// ShadowNotify — iOS yerel bildirimleri (UNUserNotificationCenter). Android'deki ShadowNotify ile aynı
// arayüz (godot/scripts/meta/notify.gd): schedule / cancel / cancel_all / request_permission / has_permission.
#pragma once

#include <godot_cpp/classes/object.hpp>

namespace godot {

class ShadowNotify : public Object {
	GDCLASS(ShadowNotify, Object);

protected:
	static void _bind_methods();

public:
	void schedule(int id, int seconds, const String &title, const String &body);
	void cancel(int id);
	void cancel_all();
	bool has_permission() const;
	void request_permission();
};

} // namespace godot
