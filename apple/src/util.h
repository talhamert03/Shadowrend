// Ortak yardımcılar: NSString <-> godot::String, ana iş parçacığında çalıştırma, kök görünüm denetleyicisi.
#pragma once

#include <godot_cpp/variant/string.hpp>

#import <UIKit/UIKit.h>

static inline godot::String sr_str(NSString *s) {
	return s ? godot::String::utf8([s UTF8String]) : godot::String();
}

static inline NSString *sr_ns(const godot::String &s) {
	return [NSString stringWithUTF8String:s.utf8().get_data()];
}

// Godot iOS'ta ana döngüsünü UIKit ana iş parçacığında çalıştırır; sinyaller oraya taşınır,
// bir sonraki döngü turunda (geri çağrının içinden değil) yayılır.
static inline void sr_main(void (^b)(void)) {
	dispatch_async(dispatch_get_main_queue(), b);
}

static inline UIViewController *sr_root_vc() {
	UIWindow *win = nil;
	for (UIScene *sc in [UIApplication sharedApplication].connectedScenes) {
		if (![sc isKindOfClass:[UIWindowScene class]]) continue;
		for (UIWindow *w in ((UIWindowScene *)sc).windows) {
			if (w.isKeyWindow) { win = w; break; }
		}
		if (!win && ((UIWindowScene *)sc).windows.count) win = ((UIWindowScene *)sc).windows.firstObject;
	}
	UIViewController *vc = win.rootViewController;
	while (vc.presentedViewController) vc = vc.presentedViewController;
	return vc;
}
