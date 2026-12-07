//
//  QuadPayTokenizedPayment.h
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#ifndef QuadPayTokenizedPayment_h
#define QuadPayTokenizedPayment_h

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 A payment token issued by a third-party provider for a Zip checkout.
 It never contains the full card number.
 */
@interface QuadPayTokenizedPayment : NSObject

/// The provider that issued the token, for example `gr4vy`. Send it to your payment processor with `token`.
@property (nonatomic, copy, readonly) NSString *provider;

/// Opaque payment token. Don't parse, display or log it.
@property (nonatomic, copy, readonly) NSString *token;

/// Expiry month as two digits, `01` to `12`.
@property (nonatomic, copy, readonly) NSString *expiryMonth;

/// Expiry year as four digits.
@property (nonatomic, copy, readonly) NSString *expiryYear;

/// Card brand as reported by the provider.
@property (nonatomic, copy, readonly) NSString *brand;

/// Last four digits of the card number.
@property (nonatomic, copy, readonly) NSString *last4;

/// Card security code. Nil unless your integration has been approved to receive it.
@property (nonatomic, copy, readonly, nullable) NSString *cvc;

- (instancetype)initWithProvider:(NSString *)provider
                           token:(NSString *)token
                     expiryMonth:(NSString *)expiryMonth
                      expiryYear:(NSString *)expiryYear
                           brand:(NSString *)brand
                           last4:(NSString *)last4
                             cvc:(nullable NSString *)cvc NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END

#endif /* QuadPayTokenizedPayment_h */
