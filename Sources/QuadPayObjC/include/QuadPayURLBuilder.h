//
//  QuadPayURLBuilder.h
//  QuadPaySDK
//
//  Copyright © 2020 QuadPay. All rights reserved.
//

#ifndef QuadPayURLBuilder_h
#define QuadPayURLBuilder_h
#import "QuadPay.h"
#import "QuadPayCheckoutDetails.h"

@interface QuadPayURLBuilder : NSObject

+(NSString *) buildVirtualCheckoutURL:(QuadPayCheckoutDetails*) details;
+(NSString *) buildCheckoutURL:(QuadPayCheckoutDetails*) details;

/**
 The v2 virtual checkout URL, whose callback page returns a v2 checkout result for `checkoutId`.
 Each query value is percent-encoded on its own, so values containing `&`, `+` or `=` reach the gateway intact.
 @return nil when something the v2 route requires is missing: the merchant ID set with
 `-[QuadPay initialize:environment:locale:]`, an amount above zero, `merchantReference`, or `checkoutId`.
 The gateway doesn't handle a request without them gracefully.
 */
+(NSURL *) buildVirtualCheckoutV2URL:(QuadPayCheckoutDetails*) details checkoutId:(NSString *) checkoutId;

+(NSString *) assembleParams:(QuadPayCheckoutDetails*) details;

@end

#endif /* QuadPayURLBuilder_h */
