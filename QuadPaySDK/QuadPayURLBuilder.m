//
//  QuadPayURLBuilder.m
//  QuadPaySDK
//
//  Copyright © 2020 QuadPay. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "QuadPayURLBuilder.h"

/// Percent-encodes everything except RFC 3986 unreserved characters, so `&`, `=`, `+` and `#` in a value
/// can't change how the gateway splits or decodes the query.
static NSString *QPPercentEncode(NSString *value) {
    static NSCharacterSet *unreserved;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        unreserved = [NSCharacterSet characterSetWithCharactersInString:
                      @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"];
    });
    return [value stringByAddingPercentEncodingWithAllowedCharacters:unreserved] ?: @"";
}

static void QPAddQueryItem(NSMutableArray<NSURLQueryItem *> *items, NSString *name, NSString *value) {
    if (value) {
        [items addObject:[NSURLQueryItem queryItemWithName:name value:value]];
    }
}

@implementation  QuadPayURLBuilder

+ (NSString *) buildVirtualCheckoutURL:(QuadPayCheckoutDetails*) details {
    NSString* base = [[QuadPay sharedInstance] getBaseUrl];
    base = [base stringByAppendingString:@"mobile/virtual/authorize?"];
    NSString* params = [[QuadPayURLBuilder assembleParams:details] stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];;
    return [base stringByAppendingString:params];
}

+ (NSString *) buildCheckoutURL:(QuadPayCheckoutDetails*) details {
    NSString* base = [[QuadPay sharedInstance] getBaseUrl];
    base = [base stringByAppendingString:@"mobile/authorize?"];
    NSString* params = [[QuadPayURLBuilder assembleParams:details] stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];;
    return [base stringByAppendingString:params];
}

+ (NSURL *) buildVirtualCheckoutV2URL:(QuadPayCheckoutDetails*) details checkoutId:(NSString *) checkoutId {
    BOOL hasPositiveAmount = details.amount != nil
        && [details.amount compare:[NSDecimalNumber zero]] == NSOrderedDescending;
    if ([[QuadPay sharedInstance] merchantId].length == 0 || !hasPositiveAmount
        || details.merchantReference.length == 0 || checkoutId.length == 0) {
        return nil;
    }
    NSMutableArray<NSURLQueryItem *> *items = [[QuadPayURLBuilder queryItemsForDetails:details] mutableCopy];
    // The gateway only echoes the ID back in the result when it arrives in the Metadata dictionary.
    QPAddQueryItem(items, @"Metadata.checkoutId", checkoutId);

    NSMutableArray<NSString *> *pairs = [NSMutableArray arrayWithCapacity:items.count];
    for (NSURLQueryItem *item in items) {
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", QPPercentEncode(item.name), QPPercentEncode(item.value)]];
    }
    NSString *base = [[QuadPay sharedInstance] getBaseUrl];
    return [NSURL URLWithString:[NSString stringWithFormat:@"%@mobile/virtual/v2/authorize?%@",
                                 base, [pairs componentsJoinedByString:@"&"]]];
}

// v1 joins the raw values here and the callers encode the whole string in one pass.
// Left as is so shipped integrations send exactly what they always have.
+ (NSString *) assembleParams:(QuadPayCheckoutDetails*) details {
    if (details == NULL) {
        @throw [NSException exceptionWithName:@"DetailsNullException" reason:@"Checkout details cannot be null" userInfo:NULL];
    }
    NSMutableArray<NSString *> *pairs = [NSMutableArray array];
    for (NSURLQueryItem *item in [QuadPayURLBuilder queryItemsForDetails:details]) {
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", item.name, item.value]];
    }
    return [pairs componentsJoinedByString:@"&"];
}

/// Query parameters for every checkout URL, in the order the gateway has always received them.
+ (NSArray<NSURLQueryItem *> *) queryItemsForDetails:(QuadPayCheckoutDetails*) details {
    NSMutableArray<NSURLQueryItem *> *items = [NSMutableArray array];
    QPAddQueryItem(items, @"MerchantId", [NSString stringWithFormat:@"%@", [[QuadPay sharedInstance] merchantId]]);
    QPAddQueryItem(items, @"Order.Amount", [NSString stringWithFormat:@"%@", details.amount]);
    QPAddQueryItem(items, @"Metadata.platform", @"iOS");
    QPAddQueryItem(items, @"merchantReference", details.merchantReference);
    QPAddQueryItem(items, @"Order.Email", details.customerEmail);
    QPAddQueryItem(items, @"Order.FirstName", details.customerFirstName);
    QPAddQueryItem(items, @"Order.LastName", details.customerLastName);
    QPAddQueryItem(items, @"Order.Phone", details.customerPhoneNumber);
    QPAddQueryItem(items, @"Order.BillingAddress.Line1", details.customerAddressLine1);
    QPAddQueryItem(items, @"Order.BillingAddress.Line2", details.customerAddressLine2);
    QPAddQueryItem(items, @"Order.BillingAddress.City", details.customerCity);
    QPAddQueryItem(items, @"Order.BillingAddress.State", details.customerState);
    QPAddQueryItem(items, @"Order.BillingAddress.PostalCode", details.customerPostalCode);
    QPAddQueryItem(items, @"Order.BillingAddress.Country", details.customerCountry);
    QPAddQueryItem(items, @"merchantFeeForPaymentPlan", details.merchantFeeForPaymentPlan);
    QPAddQueryItem(items, @"checkoutFlow", details.checkoutFlow);
    return items;
}

@end
