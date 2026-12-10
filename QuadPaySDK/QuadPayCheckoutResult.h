//
//  QuadPayCheckoutResult.h
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#ifndef QuadPayCheckoutResult_h
#define QuadPayCheckoutResult_h

#import <Foundation/Foundation.h>
#import "QuadPayCardholder.h"
#import "QuadPayCustomer.h"
#import "QuadPayCheckoutError.h"
#import "QuadPayCheckoutPayment.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, QuadPayCheckoutOutcome) {
    /// Read `payment`. `orderId` is set.
    QuadPayCheckoutOutcomeSuccess = 0,
    /// Read `error`.
    QuadPayCheckoutOutcomeFailure = 1,
    /// The shopper cancelled. `error.code` is `QuadPayCheckoutErrorCodeCheckoutCancelled`.
    QuadPayCheckoutOutcomeCancelled = 2,
};

/// The one terminal outcome of a checkout attempt.
@interface QuadPayCheckoutResult : NSObject

@property (nonatomic, readonly) QuadPayCheckoutOutcome outcome;

/// The identifier the SDK created for this checkout attempt. Quote it when contacting Zip support.
@property (nonatomic, copy, readonly) NSString *checkoutId;

/// The Zip order ID. Always set on success. On failure, set only if an order was created before checkout failed.
@property (nonatomic, copy, readonly, nullable) NSString *orderId;

/// The payment to charge. Set on success; nil otherwise.
@property (nonatomic, strong, readonly, nullable) QuadPayCheckoutPayment *payment;

/// Cardholder details, when the gateway returns them. Only set on success.
@property (nonatomic, strong, readonly, nullable) QuadPayCardholder *cardholder;

/// Customer details, when the gateway returns them. Only set on success.
@property (nonatomic, strong, readonly, nullable) QuadPayCustomer *customer;

/// Why checkout didn't succeed. Set on failure and cancellation; nil on success.
@property (nonatomic, strong, readonly, nullable) QuadPayCheckoutError *error;

+ (instancetype)successWithCheckoutId:(NSString *)checkoutId
                              orderId:(NSString *)orderId
                              payment:(QuadPayCheckoutPayment *)payment
                           cardholder:(nullable QuadPayCardholder *)cardholder
                             customer:(nullable QuadPayCustomer *)customer
NS_SWIFT_NAME(success(checkoutId:orderId:payment:cardholder:customer:));

/**
 A checkout that did not succeed. The outcome is `QuadPayCheckoutOutcomeCancelled` when `error.code` is
 `QuadPayCheckoutErrorCodeCheckoutCancelled`, and `QuadPayCheckoutOutcomeFailure` otherwise.
 */
+ (instancetype)failureWithCheckoutId:(NSString *)checkoutId
                              orderId:(nullable NSString *)orderId
                                error:(QuadPayCheckoutError *)error
NS_SWIFT_NAME(failure(checkoutId:orderId:error:));

/// A cancelled checkout with the default cancellation message.
+ (instancetype)cancelledWithCheckoutId:(NSString *)checkoutId
NS_SWIFT_NAME(cancelled(checkoutId:));

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END

#endif /* QuadPayCheckoutResult_h */
