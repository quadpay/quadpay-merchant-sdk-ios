//
//  QuadPayURLBuilderTests.m
//  QuadPaySDKTests
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import <XCTest/XCTest.h>
#import "QuadPay.h"
#import "QuadPayURLBuilder.h"

@interface QuadPayURLBuilderTests : XCTestCase
@end

@implementation QuadPayURLBuilderTests

- (void)setUp {
    [[QuadPay sharedInstance] initialize:@"merchant-123" environment:@"sandbox" locale:@"US"];
}

- (QuadPayCheckoutDetails *)minimalDetails {
    QuadPayCheckoutDetails *details = [[QuadPayCheckoutDetails alloc] init];
    details.amount = [NSDecimalNumber decimalNumberWithString:@"100"];
    return details;
}

- (QuadPayCheckoutDetails *)fullDetails {
    QuadPayCheckoutDetails *details = [[QuadPayCheckoutDetails alloc] init];
    details.amount = [NSDecimalNumber decimalNumberWithString:@"100.50"];
    details.merchantReference = @"order-42";
    details.customerEmail = @"a+b@example.com";
    details.customerFirstName = @"Juliette";
    details.customerLastName = @"Quad Lateral";
    details.customerPhoneNumber = @"+1231231234";
    details.customerAddressLine1 = @"240 Meeker Ave";
    details.customerAddressLine2 = @"Apt 35";
    details.customerCity = @"New York";
    details.customerState = @"NY";
    details.customerPostalCode = @"11211";
    details.customerCountry = @"US";
    details.merchantFeeForPaymentPlan = @"0";
    details.checkoutFlow = @"express";
    return details;
}

#pragma mark - v1 (pinned)

// v1 encodes the assembled query in one pass, so `+` and `&` inside values are sent unescaped.
// These tests pin the exact v1 output so that changes for v2 can't alter what shipped merchants send.

- (void)test_when_building_v1_virtual_url_with_all_details_should_match_shipped_output {
    NSString *url = [QuadPayURLBuilder buildVirtualCheckoutURL:[self fullDetails]];

    XCTAssertEqualObjects(url, @"https://sandbox.gateway.quadpay.com/mobile/virtual/authorize?"
                          "MerchantId=merchant-123&Order.Amount=100.5&Metadata.platform=iOS"
                          "&merchantReference=order-42&Order.Email=a+b@example.com&Order.FirstName=Juliette"
                          "&Order.LastName=Quad%20Lateral&Order.Phone=+1231231234"
                          "&Order.BillingAddress.Line1=240%20Meeker%20Ave&Order.BillingAddress.Line2=Apt%2035"
                          "&Order.BillingAddress.City=New%20York&Order.BillingAddress.State=NY"
                          "&Order.BillingAddress.PostalCode=11211&Order.BillingAddress.Country=US"
                          "&merchantFeeForPaymentPlan=0&checkoutFlow=express");
}

- (void)test_when_building_v1_checkout_url_with_minimal_details_should_match_shipped_output {
    NSString *url = [QuadPayURLBuilder buildCheckoutURL:[self minimalDetails]];

    XCTAssertEqualObjects(url, @"https://sandbox.gateway.quadpay.com/mobile/authorize?"
                          "MerchantId=merchant-123&Order.Amount=100&Metadata.platform=iOS");
}

- (void)test_when_assembling_v1_params_with_nil_details_should_throw {
    QuadPayCheckoutDetails *details = nil;
    XCTAssertThrowsSpecificNamed([QuadPayURLBuilder assembleParams:details], NSException, @"DetailsNullException");
}

#pragma mark - v2

/// Decoded query parameters. Fails the test if a name appears twice, which is what a stray `&` in a value causes.
- (NSDictionary<NSString *, NSString *> *)queryOf:(NSURL *)url {
    NSMutableDictionary<NSString *, NSString *> *query = [NSMutableDictionary dictionary];
    for (NSURLQueryItem *item in [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO].queryItems) {
        XCTAssertNil(query[item.name], @"duplicate parameter %@", item.name);
        query[item.name] = item.value;
    }
    return query;
}

/// The least the v2 route accepts: an amount and a merchant reference.
- (QuadPayCheckoutDetails *)v2Details {
    QuadPayCheckoutDetails *details = [self minimalDetails];
    details.merchantReference = @"order-42";
    return details;
}

- (void)test_when_building_v2_url_should_use_v2_path_and_send_checkout_id_in_metadata {
    NSURL *url = [QuadPayURLBuilder buildVirtualCheckoutV2URL:[self v2Details] checkoutId:@"attempt-1"];

    XCTAssertEqualObjects(url.host, @"sandbox.gateway.quadpay.com");
    XCTAssertEqualObjects(url.path, @"/mobile/virtual/v2/authorize");
    XCTAssertEqualObjects([self queryOf:url], (@{
        @"MerchantId": @"merchant-123",
        @"Order.Amount": @"100",
        @"Metadata.platform": @"iOS",
        @"merchantReference": @"order-42",
        @"Metadata.checkoutId": @"attempt-1",
    }));
}

- (void)test_when_building_v2_url_should_send_the_v1_parameters_plus_checkout_id {
    QuadPayCheckoutDetails *details = [self fullDetails];
    NSURL *v1 = [NSURL URLWithString:[QuadPayURLBuilder buildVirtualCheckoutURL:details]];
    NSURL *v2 = [QuadPayURLBuilder buildVirtualCheckoutV2URL:details checkoutId:@"attempt-1"];

    NSMutableDictionary *expected = [[self queryOf:v1] mutableCopy];
    expected[@"Metadata.checkoutId"] = @"attempt-1";
    XCTAssertEqualObjects([self queryOf:v2], expected);
}

- (void)test_when_building_v2_url_should_escape_values_that_would_break_the_query {
    QuadPayCheckoutDetails *details = [self v2Details];
    details.customerEmail = @"a+b@example.com";
    details.customerLastName = @"O'Brien & Sons";
    details.customerAddressLine1 = @"Unit #5, a=b";
    details.customerCity = @"Querétaro";
    details.merchantReference = @"100% sure?";

    NSURL *url = [QuadPayURLBuilder buildVirtualCheckoutV2URL:details checkoutId:@"attempt-1"];
    NSString *rawQuery = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO].percentEncodedQuery;

    // Form decoding on the gateway reads a raw `+` as a space, so it has to be escaped.
    XCTAssertFalse([rawQuery containsString:@"+"]);
    XCTAssertTrue([rawQuery containsString:@"Order.Email=a%2Bb%40example.com"]);
    NSDictionary *query = [self queryOf:url];
    XCTAssertEqualObjects(query[@"Order.Email"], @"a+b@example.com");
    XCTAssertEqualObjects(query[@"Order.LastName"], @"O'Brien & Sons");
    XCTAssertEqualObjects(query[@"Order.BillingAddress.Line1"], @"Unit #5, a=b");
    XCTAssertEqualObjects(query[@"Order.BillingAddress.City"], @"Querétaro");
    XCTAssertEqualObjects(query[@"merchantReference"], @"100% sure?");
    XCTAssertEqualObjects(query[@"Metadata.checkoutId"], @"attempt-1");
}

- (void)test_when_v2_required_parameters_are_missing_should_return_nil {
    NSDictionary<NSString *, void (^)(QuadPayCheckoutDetails *)> *cases = @{
        @"merchantReference missing": ^(QuadPayCheckoutDetails *d) { d.merchantReference = nil; },
        @"merchantReference empty": ^(QuadPayCheckoutDetails *d) { d.merchantReference = @""; },
        @"amount missing": ^(QuadPayCheckoutDetails *d) { NSDecimalNumber *none = nil; d.amount = none; },
        @"amount zero": ^(QuadPayCheckoutDetails *d) { d.amount = [NSDecimalNumber zero]; },
        @"amount negative": ^(QuadPayCheckoutDetails *d) { d.amount = [NSDecimalNumber decimalNumberWithString:@"-1"]; },
        @"amount not a number": ^(QuadPayCheckoutDetails *d) { d.amount = [NSDecimalNumber notANumber]; },
    };
    for (NSString *name in cases) {
        QuadPayCheckoutDetails *details = [self v2Details];
        cases[name](details);
        XCTAssertNil([QuadPayURLBuilder buildVirtualCheckoutV2URL:details checkoutId:@"attempt-1"], @"%@", name);
    }

    QuadPayCheckoutDetails *noDetails = nil;
    XCTAssertNil([QuadPayURLBuilder buildVirtualCheckoutV2URL:noDetails checkoutId:@"attempt-1"]);
    XCTAssertNil([QuadPayURLBuilder buildVirtualCheckoutV2URL:[self v2Details] checkoutId:@""]);

    [[QuadPay sharedInstance] initialize:@"" environment:@"sandbox" locale:@"US"];
    XCTAssertNil([QuadPayURLBuilder buildVirtualCheckoutV2URL:[self v2Details] checkoutId:@"attempt-1"]);
}

@end
