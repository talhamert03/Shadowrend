#include "shadow_notify.h"
#include "util.h"

#include <godot_cpp/core/class_db.hpp>

#import <UserNotifications/UserNotifications.h>

using namespace godot;

// izin durumu önbelleği (getNotificationSettings eşzamansız)
static volatile bool sr_notify_ok = false;

static void sr_refresh_permission(void) {
	[[UNUserNotificationCenter currentNotificationCenter] getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *s) {
		sr_notify_ok = s.authorizationStatus == UNAuthorizationStatusAuthorized || s.authorizationStatus == UNAuthorizationStatusProvisional;
	}];
}

static NSString *sr_nid(int id) {
	return [NSString stringWithFormat:@"shadowrend_%d", id];
}

void ShadowNotify::_bind_methods() {
	ClassDB::bind_method(D_METHOD("schedule", "id", "seconds", "title", "body"), &ShadowNotify::schedule);
	ClassDB::bind_method(D_METHOD("cancel", "id"), &ShadowNotify::cancel);
	ClassDB::bind_method(D_METHOD("cancel_all"), &ShadowNotify::cancel_all);
	ClassDB::bind_method(D_METHOD("has_permission"), &ShadowNotify::has_permission);
	ClassDB::bind_method(D_METHOD("request_permission"), &ShadowNotify::request_permission);
}

void ShadowNotify::schedule(int id, int seconds, const String &title, const String &body) {
	if (seconds <= 0) return;
	UNMutableNotificationContent *c = [[UNMutableNotificationContent alloc] init];
	c.title = sr_ns(title);
	c.body = sr_ns(body);
	c.sound = [UNNotificationSound defaultSound];
	UNTimeIntervalNotificationTrigger *t = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:(NSTimeInterval)seconds repeats:NO];
	UNNotificationRequest *r = [UNNotificationRequest requestWithIdentifier:sr_nid(id) content:c trigger:t];
	[[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:r withCompletionHandler:nil];
}

void ShadowNotify::cancel(int id) {
	[[UNUserNotificationCenter currentNotificationCenter] removePendingNotificationRequestsWithIdentifiers:@[ sr_nid(id) ]];
}

void ShadowNotify::cancel_all() {
	UNUserNotificationCenter *nc = [UNUserNotificationCenter currentNotificationCenter];
	[nc removeAllPendingNotificationRequests];
	[nc removeAllDeliveredNotifications];
	sr_refresh_permission();
}

bool ShadowNotify::has_permission() const {
	sr_refresh_permission();
	return sr_notify_ok;
}

void ShadowNotify::request_permission() {
	[[UNUserNotificationCenter currentNotificationCenter]
			requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge)
						  completionHandler:^(BOOL granted, NSError *error) {
							  sr_notify_ok = granted;
						  }];
}
