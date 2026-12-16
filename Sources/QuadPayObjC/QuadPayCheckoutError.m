//
//  QuadPayCheckoutError.m
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import "QuadPayCheckoutError.h"

QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeMissingTokens = @"MISSING_TOKENS";
QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeCardDetailsUnavailable = @"CARD_DETAILS_UNAVAILABLE";
QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeInvalidResult = @"INVALID_RESULT";
QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeUnsupportedProvider = @"UNSUPPORTED_PROVIDER";
QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeCheckoutFailed = @"CHECKOUT_FAILED";
QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeCheckoutTimeout = @"CHECKOUT_TIMEOUT";
QuadPayCheckoutErrorCode const QuadPayCheckoutErrorCodeCheckoutCancelled = @"CHECKOUT_CANCELLED";

/// Every code this SDK version recognizes, with its default message.
static NSDictionary<QuadPayCheckoutErrorCode, NSString *> *QPDefaultMessages(void) {
    static NSDictionary<QuadPayCheckoutErrorCode, NSString *> *messages;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        messages = @{
            QuadPayCheckoutErrorCodeMissingTokens: @"Payment details were not issued for this order.",
            QuadPayCheckoutErrorCodeCardDetailsUnavailable: @"Payment details could not be retrieved.",
            QuadPayCheckoutErrorCodeInvalidResult: @"The checkout result could not be read.",
            QuadPayCheckoutErrorCodeUnsupportedProvider: @"This payment method is not supported.",
            QuadPayCheckoutErrorCodeCheckoutFailed: @"Checkout could not be completed.",
            QuadPayCheckoutErrorCodeCheckoutTimeout: @"Checkout timed out.",
            QuadPayCheckoutErrorCodeCheckoutCancelled: @"Checkout was cancelled.",
        };
    });
    return messages;
}

@implementation QuadPayCheckoutError

- (instancetype)initWithCode:(QuadPayCheckoutErrorCode)code {
    NSString *message = QPDefaultMessages()[code] ?: QPDefaultMessages()[QuadPayCheckoutErrorCodeCheckoutFailed];
    return [self initWithCode:code message:message];
}

- (instancetype)initWithCode:(QuadPayCheckoutErrorCode)code message:(NSString *)message {
    if (self = [super init]) {
        _code = QPDefaultMessages()[code] ? [code copy] : QuadPayCheckoutErrorCodeCheckoutFailed;
        _message = [message copy];
    }
    return self;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: %p; code = %@; message = %@>",
            NSStringFromClass([self class]), self, _code, _message];
}

@end
