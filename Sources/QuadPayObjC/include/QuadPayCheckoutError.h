//
//  QuadPayCheckoutError.h
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#ifndef QuadPayCheckoutError_h
#define QuadPayCheckoutError_h

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Why a checkout did not succeed. The raw values are the codes in the shared mobile checkout
 contract, so iOS, Android and React Native report the same strings.
 */
typedef NSString *QuadPayCheckoutErrorCode NS_TYPED_ENUM;

/// The order was authorized but the gateway did not issue a payment token.
FOUNDATION_EXPORT QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeMissingTokens;
/// The order was authorized but its card details could not be retrieved.
FOUNDATION_EXPORT QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeCardDetailsUnavailable;
/// The checkout result was incomplete, or in a format this SDK version does not recognize.
FOUNDATION_EXPORT QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeInvalidResult;
/// The merchant is set up for a payment provider that this checkout does not support.
FOUNDATION_EXPORT QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeUnsupportedProvider;
/// Checkout could not be completed. Also reported for any code this SDK version does not recognize.
FOUNDATION_EXPORT QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeCheckoutFailed;
/// Card details were not retrieved within the time allowed after authorization.
FOUNDATION_EXPORT QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeCheckoutTimeout;
/// The shopper cancelled checkout.
FOUNDATION_EXPORT QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeCheckoutCancelled;

@interface QuadPayCheckoutError : NSObject

/// One of the `QuadPayCheckoutErrorCode` constants.
@property (nonatomic, copy, readonly) QuadPayCheckoutErrorCode code;

/// A short explanation that is safe to show the shopper. It never includes payment data or internal details.
@property (nonatomic, copy, readonly) NSString *message;

/// Creates an error with the SDK's default message for `code`.
- (instancetype)initWithCode:(QuadPayCheckoutErrorCode)code;

/**
 Creates an error. A code this SDK version does not recognize is stored as
 `QuadPayCheckoutErrorCodeCheckoutFailed`, so `code` is always one of the constants above.
 @param message Must be safe to show the shopper.
 */
- (instancetype)initWithCode:(QuadPayCheckoutErrorCode)code message:(NSString *)message NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END

#endif /* QuadPayCheckoutError_h */
