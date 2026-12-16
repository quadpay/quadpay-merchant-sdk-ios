//
//  QuadPayCheckoutPayment.m
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import "QuadPayCheckoutPayment.h"

@implementation QuadPayCheckoutPayment

- (instancetype)initWithTokenizedPayment:(QuadPayTokenizedPayment *)tokenized {
    if (self = [super init]) {
        _type = QuadPayCheckoutPaymentTypeTokenized;
        _tokenized = tokenized;
    }
    return self;
}

- (instancetype)initWithCard:(QuadPayCard *)card {
    if (self = [super init]) {
        _type = QuadPayCheckoutPaymentTypeRawCard;
        _card = card;
    }
    return self;
}

// Card details are left out so that logging this object can't leak them.
- (NSString *)description {
    if (_type == QuadPayCheckoutPaymentTypeTokenized) {
        return [NSString stringWithFormat:@"<%@: %p; type = tokenized; tokenized = %@>",
                NSStringFromClass([self class]), self, _tokenized];
    }
    return [NSString stringWithFormat:@"<%@: %p; type = raw_card>", NSStringFromClass([self class]), self];
}

@end
