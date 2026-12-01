#include "shadow_ads.h"
#include "util.h"

#include <godot_cpp/core/class_db.hpp>

#import <AppTrackingTransparency/AppTrackingTransparency.h>
#import <GoogleMobileAds/GoogleMobileAds.h>
#import <UserMessagingPlatform/UserMessagingPlatform.h>

using namespace godot;

ShadowAds *ShadowAds::singleton = nullptr;

// ---------------------------------------------------------------------------------------------
// Birim başına yüklenmiş ödüllü reklam + tam ekran olay temsilcisi
@interface SRAds : NSObject <GADFullScreenContentDelegate>
@property(nonatomic, strong) NSMutableDictionary<NSString *, GADRewardedAd *> *ads;
@property(nonatomic, strong) NSMutableSet<NSString *> *loading;
@property(nonatomic, copy) NSString *showing;
@property(nonatomic, assign) BOOL started;
@end

@implementation SRAds

- (instancetype)init {
	if ((self = [super init])) {
		_ads = [NSMutableDictionary dictionary];
		_loading = [NSMutableSet set];
	}
	return self;
}

- (void)load:(NSString *)unit {
	if (!self.started || self.ads[unit] || [self.loading containsObject:unit]) return;
	[self.loading addObject:unit];
	[GADRewardedAd loadWithAdUnitID:unit
							request:[GADRequest request]
				  completionHandler:^(GADRewardedAd *ad, NSError *error) {
					  [self.loading removeObject:unit];
					  String u = sr_str(unit);
					  if (error || !ad) {
						  String e = sr_str(error.localizedDescription ?: @"yok");
						  sr_main(^{ if (ShadowAds::singleton) ShadowAds::singleton->_emit2("load_failed", u, e); });
						  return;
					  }
					  ad.fullScreenContentDelegate = self;
					  self.ads[unit] = ad;
					  sr_main(^{ if (ShadowAds::singleton) ShadowAds::singleton->_emit1("loaded", u); });
				  }];
}

- (void)show:(NSString *)unit {
	GADRewardedAd *ad = self.ads[unit];
	UIViewController *vc = sr_root_vc();
	String u = sr_str(unit);
	if (!ad || !vc) {
		sr_main(^{ if (ShadowAds::singleton) ShadowAds::singleton->_emit2("show_failed", u, "yok"); });
		return;
	}
	[self.ads removeObjectForKey:unit];
	self.showing = unit;
	[ad presentFromRootViewController:vc
			 userDidEarnRewardHandler:^{
				 sr_main(^{ if (ShadowAds::singleton) ShadowAds::singleton->_emit1("rewarded", u); });
			 }];
}

- (void)adDidDismissFullScreenContent:(id<GADFullScreenPresentingAd>)ad {
	String u = sr_str(self.showing ?: @"");
	self.showing = nil;
	sr_main(^{ if (ShadowAds::singleton) ShadowAds::singleton->_emit1("closed", u); });
}

- (void)ad:(id<GADFullScreenPresentingAd>)ad didFailToPresentFullScreenContentWithError:(NSError *)error {
	String u = sr_str(self.showing ?: @"");
	String e = sr_str(error.localizedDescription ?: @"");
	self.showing = nil;
	sr_main(^{ if (ShadowAds::singleton) ShadowAds::singleton->_emit2("show_failed", u, e); });
}

@end

static SRAds *sr_ads = nil;

// onay (UMP) → izleme izni (ATT) → SDK başlat → "ready"
static void sr_start_sdk(void) {
	if (sr_ads.started) return;
	[[GADMobileAds sharedInstance] startWithCompletionHandler:^(GADInitializationStatus *status) {
		sr_ads.started = YES;
		sr_main(^{ if (ShadowAds::singleton) ShadowAds::singleton->_emit0("ready"); });
	}];
}

static void sr_after_consent(void) {
	if (![UMPConsentInformation sharedInstance].canRequestAds) {
		// onay verilmedi: kişiselleştirilmemiş reklam da istenemez; SDK yine başlar, yüklemeler başarısız döner
	}
	if (@available(iOS 14, *)) {
		if (ATTrackingManager.trackingAuthorizationStatus == ATTrackingManagerAuthorizationStatusNotDetermined) {
			[ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus st) {
				dispatch_async(dispatch_get_main_queue(), ^{ sr_start_sdk(); });
			}];
			return;
		}
	}
	sr_start_sdk();
}

// ---------------------------------------------------------------------------------------------

void ShadowAds::_bind_methods() {
	ClassDB::bind_method(D_METHOD("init", "test", "device"), &ShadowAds::init);
	ClassDB::bind_method(D_METHOD("is_loaded", "unit"), &ShadowAds::is_loaded);
	ClassDB::bind_method(D_METHOD("load", "unit"), &ShadowAds::load);
	ClassDB::bind_method(D_METHOD("show", "unit"), &ShadowAds::show);
	ClassDB::bind_method(D_METHOD("privacy_required"), &ShadowAds::privacy_required);
	ClassDB::bind_method(D_METHOD("show_privacy"), &ShadowAds::show_privacy);

	ADD_SIGNAL(MethodInfo("ready"));
	ADD_SIGNAL(MethodInfo("loaded", PropertyInfo(Variant::STRING, "unit")));
	ADD_SIGNAL(MethodInfo("load_failed", PropertyInfo(Variant::STRING, "unit"), PropertyInfo(Variant::STRING, "err")));
	ADD_SIGNAL(MethodInfo("rewarded", PropertyInfo(Variant::STRING, "unit")));
	ADD_SIGNAL(MethodInfo("closed", PropertyInfo(Variant::STRING, "unit")));
	ADD_SIGNAL(MethodInfo("show_failed", PropertyInfo(Variant::STRING, "unit"), PropertyInfo(Variant::STRING, "err")));
}

ShadowAds::ShadowAds() {
	singleton = this;
}

ShadowAds::~ShadowAds() {
	singleton = nullptr;
	sr_ads = nil;
}

void ShadowAds::init(bool test, const String &device) {
	if (sr_ads) return;
	sr_ads = [[SRAds alloc] init];
	if (!device.is_empty()) {
		[GADMobileAds sharedInstance].requestConfiguration.testDeviceIdentifiers = @[ sr_ns(device) ];
	}
	UMPRequestParameters *p = [[UMPRequestParameters alloc] init];
	[[UMPConsentInformation sharedInstance]
			requestConsentInfoUpdateWithParameters:p
								 completionHandler:^(NSError *err) {
									 if (err) {
										 NSLog(@"ShadowAds: onay bilgisi alınamadı %@", err);
										 sr_after_consent();
										 return;
									 }
									 [UMPConsentForm loadAndPresentIfRequiredFromViewController:sr_root_vc()
																			  completionHandler:^(NSError *ferr) {
																				  sr_after_consent();
																			  }];
								 }];
}

bool ShadowAds::is_loaded(const String &unit) const {
	return sr_ads && sr_ads.ads[sr_ns(unit)] != nil;
}

void ShadowAds::load(const String &unit) {
	if (sr_ads) [sr_ads load:sr_ns(unit)];
}

void ShadowAds::show(const String &unit) {
	if (sr_ads) [sr_ads show:sr_ns(unit)];
	else _emit2("show_failed", unit, "baslatilmadi");
}

bool ShadowAds::privacy_required() const {
	return [UMPConsentInformation sharedInstance].privacyOptionsRequirementStatus == UMPPrivacyOptionsRequirementStatusRequired;
}

void ShadowAds::show_privacy() {
	[UMPConsentForm presentPrivacyOptionsFormFromViewController:sr_root_vc()
											  completionHandler:^(NSError *err) {
											  }];
}

void ShadowAds::_emit0(const String &sig) { emit_signal(sig); }
void ShadowAds::_emit1(const String &sig, const String &unit) { emit_signal(sig, unit); }
void ShadowAds::_emit2(const String &sig, const String &unit, const String &err) { emit_signal(sig, unit, err); }
