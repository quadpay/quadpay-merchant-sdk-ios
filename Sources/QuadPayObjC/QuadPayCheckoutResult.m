//
//  QuadPayCheckoutResult.m
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import "QuadPayCheckoutResult.h"

@implementation QuadPayCheckoutResult

- (instancetype)initWithOutcome:(QuadPayCheckoutOutcome)outcome
                     checkoutId:(NSString *)checkoutId
                        orderId:(nullable NSString *)orderId
                        payment:(nullable QuadPayCheckoutPayment *)payment
                     cardholder:(nullable QuadPayCardholder *)cardholder
                       customer:(nullable QuadPayCustomer *)customer
                          error:(nullable QuadPayCheckoutError *)error {
    if (self = [super init]) {
        _outcome = outcome;
        _checkoutId = [checkoutId copy];
        _orderId = [orderId copy];
        _payment = payment;
        _cardholder = cardholder;
        _customer = customer;
        _error = error;
    }
    return self;
}

+ (instancetype)successWithCheckoutId:(NSString *)checkoutId
                              orderId:(NSString *)orderId
                              payment:(QuadPayCheckoutPayment *)payment
                           cardholder:(QuadPayCardholder *)cardholder
                             customer:(QuadPayCustomer *)customer {
    return [[self alloc] initWithOutcome:QuadPayCheckoutOutcomeSuccess checkoutId:checkoutId orderId:orderId
                                 payment:payment cardholder:cardholder customer:customer error:nil];
}

+ (instancetype)failureWithCheckoutId:(NSString *)checkoutId
                              orderId:(NSString *)orderId
                                error:(QuadPayCheckoutError *)error {
    QuadPayCheckoutOutcome outcome = [error.code isEqualToString:QuadPayCheckoutErrorCodeCheckoutCancelled]
        ? QuadPayCheckoutOutcomeCancelled
        : QuadPayCheckoutOutcomeFailure;
    return [[self alloc] initWithOutcome:outcome checkoutId:checkoutId orderId:orderId
                                 payment:nil cardholder:nil customer:nil error:error];
}

+ (instancetype)cancelledWithCheckoutId:(NSString *)checkoutId {
    QuadPayCheckoutError *error = [[QuadPayCheckoutError alloc] initWithCode:QuadPayCheckoutErrorCodeCheckoutCancelled];
    return [self failureWithCheckoutId:checkoutId orderId:nil error:error];
}

static NSString *QPOutcomeName(QuadPayCheckoutOutcome outcome) {
    switch (outcome) {
        case QuadPayCheckoutOutcomeSuccess: return @"success";
        case QuadPayCheckoutOutcomeFailure: return @"failure";
        case QuadPayCheckoutOutcomeCancelled: return @"cancelled";
    }
    return @"unknown";
}

// Cardholder and customer details are left out so that logging this object can't leak them.
- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: %p; outcome = %@; checkoutId = %@; orderId = %@; payment = %@; error = %@>",
            NSStringFromClass([self class]), self, QPOutcomeName(_outcome), _checkoutId, _orderId, _payment, _error.code];
}

@end
