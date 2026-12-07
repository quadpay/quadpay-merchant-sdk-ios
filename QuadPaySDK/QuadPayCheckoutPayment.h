//
//  QuadPayCheckoutPayment.h
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#ifndef QuadPayCheckoutPayment_h
#define QuadPayCheckoutPayment_h

#import <Foundation/Foundation.h>
#import "QuadPayCard.h"
#import "QuadPayTokenizedPayment.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, QuadPayCheckoutPaymentType) {
    /// A provider token. Read `tokenized`.
    QuadPayCheckoutPaymentTypeTokenized = 0,
    /// Virtual card details. Read `card`.
    QuadPayCheckoutPaymentTypeRawCard = 1,
};

/// The payment from a successful checkout. Check `type`, then read the matching property.
@interface QuadPayCheckoutPayment : NSObject

@property (nonatomic, readonly) QuadPayCheckoutPaymentType type;

/// Set when `type` is `QuadPayCheckoutPaymentTypeTokenized`; nil otherwise.
@property (nonatomic, strong, readonly, nullable) QuadPayTokenizedPayment *tokenized;

/// Set when `type` is `QuadPayCheckoutPaymentTypeRawCard`; nil otherwise.
@property (nonatomic, strong, readonly, nullable) QuadPayCard *card;

- (instancetype)initWithTokenizedPayment:(QuadPayTokenizedPayment *)tokenized NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithCard:(QuadPayCard *)card NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END

#endif /* QuadPayCheckoutPayment_h */
