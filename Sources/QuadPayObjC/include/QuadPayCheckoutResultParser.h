//
//  QuadPayCheckoutResultParser.h
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#ifndef QuadPayCheckoutResultParser_h
#define QuadPayCheckoutResultParser_h

#import <Foundation/Foundation.h>
#import "QuadPayCheckoutResult.h"

NS_ASSUME_NONNULL_BEGIN

/**
 Interprets messages posted to the `quadpay` script message handler during a v2 checkout attempt.
 Internal to the SDK; not part of the public API. The caller checks that a message came from the
 trusted main-frame document before passing it here.

 Messages that end the attempt:
 - `VirtualCheckoutResultMessage` and `CheckoutErrorMessage` carry the v2 result under `message`:
   `{schemaVersion: 2, type: "checkout.success" | "checkout.error", checkoutId, orderId, payment, cardholder, customer, error}`.
   The outcome follows `type`, not `messageType`.
 - `CheckoutCancelledMessage` comes from the cancel page shared with v1. It has no checkout ID, so it
   cancels the active attempt.

 Parsing rules for a result whose `checkoutId` matches:
 - Data the merchant has to act on must be well formed: `schemaVersion`, `type`, the success `orderId` and `payment`, and
   the error `code`. If any of these is missing or malformed, or the schema version, result type or payment type is unknown,
   the result is a failure with `QuadPayCheckoutErrorCodeInvalidResult`. It keeps `orderId` when that is readable, so an
   order that was created can still be reconciled.
 - Descriptive data is normalized instead of rejected, so it can't hide a real outcome: a missing error message gets the
   default message, a malformed failure `orderId` is dropped, and cardholder or customer fields that are null, missing or
   not strings become empty strings.
 - Unknown extra fields are ignored. Parsing never throws.
 */
@interface QuadPayCheckoutResultParser : NSObject

/**
 @param body The `WKScriptMessage` body.
 @param checkoutId The ID the SDK sent for the active attempt.
 @return The attempt's terminal result, or nil when the message doesn't end this attempt (any other message type, or a
 result for a different `checkoutId`). The caller must ignore a nil message.
 */
+ (nullable QuadPayCheckoutResult *)resultFromMessage:(nullable id)body forCheckoutId:(NSString *)checkoutId;

@end

NS_ASSUME_NONNULL_END

#endif /* QuadPayCheckoutResultParser_h */
