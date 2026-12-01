// ShadowPay — iOS: App Store oyun içi satın alma (StoreKit). Android'deki ShadowPay eklentisiyle
// aynı arayüz (godot/scripts/meta/pay.gd): start / is_ready / buy / consume ve aynı sinyaller.
#pragma once

#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>

namespace godot {

class ShadowPay : public Object {
	GDCLASS(ShadowPay, Object);

protected:
	static void _bind_methods();

public:
	static ShadowPay *singleton;

	void start(const PackedStringArray &ids);
	bool is_ready() const;
	void buy(const String &product);
	void consume(const String &token);

	// Objective-C tarafından (ana iş parçacığı) çağrılır
	void _emit_price(const String &product, const String &formatted);
	void _emit_purchased(const String &product, const String &token);
	void _emit_consumed(const String &token);
	void _emit_pending(const String &product);
	void _emit_failed(const String &product, int code, const String &msg);

	ShadowPay();
	~ShadowPay();
};

} // namespace godot
