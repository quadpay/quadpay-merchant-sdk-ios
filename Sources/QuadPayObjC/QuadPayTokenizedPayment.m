//
//  QuadPayTokenizedPayment.m
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import "QuadPayTokenizedPayment.h"

@implementation QuadPayTokenizedPayment

- (instancetype)initWithProvider:(NSString *)provider
                           token:(NSString *)token
                     expiryMonth:(NSString *)expiryMonth
                      expiryYear:(NSString *)expiryYear
                           brand:(NSString *)brand
                           last4:(NSString *)last4
                             cvc:(NSString *)cvc {
    if (self = [super init]) {
        _provider = [provider copy];
        _token = [token copy];
        _expiryMonth = [expiryMonth copy];
        _expiryYear = [expiryYear copy];
        _brand = [brand copy];
        _last4 = [last4 copy];
        _cvc = [cvc copy];
    }
    return self;
}

// Leaves out the token and CVC so that logging this object can't leak them.
- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: %p; provider = %@; brand = %@; last4 = %@>",
            NSStringFromClass([self class]), self, _provider, _brand, _last4];
}

@end
