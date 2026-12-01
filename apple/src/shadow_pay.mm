#include "shadow_pay.h"
#include "util.h"

#include <godot_cpp/core/class_db.hpp>

#import <StoreKit/StoreKit.h>

using namespace godot;

ShadowPay *ShadowPay::singleton = nullptr;

// ---------------------------------------------------------------------------------------------
// StoreKit gözlemcisi: ürün bilgileri (yerel fiyat) + ödeme kuyruğu
@interface SRPayObserver : NSObject <SKProductsRequestDelegate, SKPaymentTransactionObserver>
@property(nonatomic, strong) NSMutableDictionary<NSString *, SKProduct *> *products;
@property(nonatomic, strong) NSMutableDictionary<NSString *, SKPaymentTransaction *> *open;
@property(nonatomic, strong) SKProductsRequest *request;
@property(nonatomic, assign) BOOL ready;
@end

@implementation SRPayObserver

- (instancetype)init {
	if ((self = [super init])) {
		_products = [NSMutableDictionary dictionary];
		_open = [NSMutableDictionary dictionary];
	}
	return self;
}

- (void)fetch:(NSSet<NSString *> *)ids {
	self.request = [[SKProductsRequest alloc] initWithProductIdentifiers:ids];
	self.request.delegate = self;
	[self.request start];
}

- (void)productsRequest:(SKProductsRequest *)request didReceiveResponse:(SKProductsResponse *)response {
	for (SKProduct *p in response.products) {
		self.products[p.productIdentifier] = p;
		NSNumberFormatter *f = [[NSNumberFormatter alloc] init];
		f.numberStyle = NSNumberFormatterCurrencyStyle;
		f.locale = p.priceLocale;
		NSString *s = [f stringFromNumber:p.price] ?: @"";
		String pid = sr_str(p.productIdentifier), fs = sr_str(s);
		sr_main(^{ if (ShadowPay::singleton) ShadowPay::singleton->_emit_price(pid, fs); });
	}
	for (NSString *bad in response.invalidProductIdentifiers) {
		NSLog(@"ShadowPay: App Store'da bulunamayan ürün %@", bad);
	}
	self.ready = YES;
}

- (void)request:(SKRequest *)request didFailWithError:(NSError *)error {
	NSLog(@"ShadowPay: ürün isteği başarısız %@", error);
	self.ready = NO;
}

- (void)paymentQueue:(SKPaymentQueue *)queue updatedTransactions:(NSArray<SKPaymentTransaction *> *)transactions {
	for (SKPaymentTransaction *t in transactions) {
		String pid = sr_str(t.payment.productIdentifier);
		switch (t.transactionState) {
			case SKPaymentTransactionStatePurchased:
			case SKPaymentTransactionStateRestored: {
				NSString *tok = t.transactionIdentifier ?: [[NSUUID UUID] UUIDString];
				self.open[tok] = t;
				String ts = sr_str(tok);
				sr_main(^{ if (ShadowPay::singleton) ShadowPay::singleton->_emit_purchased(pid, ts); });
			} break;
			case SKPaymentTransactionStateFailed: {
				int code = (t.error.code == SKErrorPaymentCancelled) ? 1 : (int)t.error.code + 100;
				String msg = sr_str(t.error.localizedDescription ?: @"");
				[queue finishTransaction:t];
				sr_main(^{ if (ShadowPay::singleton) ShadowPay::singleton->_emit_failed(pid, code, msg); });
			} break;
			case SKPaymentTransactionStateDeferred: {
				sr_main(^{ if (ShadowPay::singleton) ShadowPay::singleton->_emit_pending(pid); });
			} break;
			default: {
			} break;
		}
	}
}

@end

static SRPayObserver *sr_pay = nil;

// ---------------------------------------------------------------------------------------------

void ShadowPay::_bind_methods() {
	ClassDB::bind_method(D_METHOD("start", "ids"), &ShadowPay::start);
	ClassDB::bind_method(D_METHOD("is_ready"), &ShadowPay::is_ready);
	ClassDB::bind_method(D_METHOD("buy", "product"), &ShadowPay::buy);
	ClassDB::bind_method(D_METHOD("consume", "token"), &ShadowPay::consume);

	ADD_SIGNAL(MethodInfo("price", PropertyInfo(Variant::STRING, "product"), PropertyInfo(Variant::STRING, "formatted")));
	ADD_SIGNAL(MethodInfo("purchased", PropertyInfo(Variant::STRING, "product"), PropertyInfo(Variant::STRING, "token")));
	ADD_SIGNAL(MethodInfo("consumed", PropertyInfo(Variant::STRING, "token")));
	ADD_SIGNAL(MethodInfo("pending", PropertyInfo(Variant::STRING, "product")));
	ADD_SIGNAL(MethodInfo("purchase_failed", PropertyInfo(Variant::STRING, "product"), PropertyInfo(Variant::INT, "code"), PropertyInfo(Variant::STRING, "msg")));
}

ShadowPay::ShadowPay() {
	singleton = this;
}

ShadowPay::~ShadowPay() {
	if (sr_pay) [[SKPaymentQueue defaultQueue] removeTransactionObserver:sr_pay];
	sr_pay = nil;
	singleton = nullptr;
}

void ShadowPay::start(const PackedStringArray &ids) {
	if (!sr_pay) {
		sr_pay = [[SRPayObserver alloc] init];
		// gözlemci erken eklenir: önceki oturumda ödenip bitirilmemiş satın almalar yeniden gelir
		[[SKPaymentQueue defaultQueue] addTransactionObserver:sr_pay];
	}
	NSMutableSet *s = [NSMutableSet set];
	for (int i = 0; i < ids.size(); i++) [s addObject:sr_ns(ids[i])];
	[sr_pay fetch:s];
}

bool ShadowPay::is_ready() const {
	return sr_pay && sr_pay.ready && [SKPaymentQueue canMakePayments];
}

void ShadowPay::buy(const String &product) {
	SKProduct *p = sr_pay ? sr_pay.products[sr_ns(product)] : nil;
	if (!p) {
		_emit_failed(product, 2, "urun bulunamadi");
		return;
	}
	[[SKPaymentQueue defaultQueue] addPayment:[SKPayment paymentWithProduct:p]];
}

void ShadowPay::consume(const String &token) {
	NSString *k = sr_ns(token);
	SKPaymentTransaction *t = sr_pay ? sr_pay.open[k] : nil;
	if (t) {
		[[SKPaymentQueue defaultQueue] finishTransaction:t];
		[sr_pay.open removeObjectForKey:k];
	}
	_emit_consumed(token);
}

void ShadowPay::_emit_price(const String &product, const String &formatted) { emit_signal("price", product, formatted); }
void ShadowPay::_emit_purchased(const String &product, const String &token) { emit_signal("purchased", product, token); }
void ShadowPay::_emit_consumed(const String &token) { emit_signal("consumed", token); }
void ShadowPay::_emit_pending(const String &product) { emit_signal("pending", product); }
void ShadowPay::_emit_failed(const String &product, int code, const String &msg) { emit_signal("purchase_failed", product, code, msg); }
