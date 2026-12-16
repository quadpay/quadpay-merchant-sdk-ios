//
//  QuadPayCheckoutResultTests.m
//  QuadPaySDKTests
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import <XCTest/XCTest.h>
#import "QuadPayCheckoutResultParser.h"

static NSString *const kCheckoutId = @"8a6e0804-2bd0-4672-b79d-d97027f9071a";
static NSString *const kOrderId = @"19d1228b-a022-456a-a927-102b39b96e54";
static NSString *const kToken = @"tok_test_7f3c9a1e";

typedef void (^QPMutation)(NSMutableDictionary *payload);

/// A deep mutable copy, so a test can change one field of a valid payload.
static NSMutableDictionary *QPMutableCopy(NSDictionary *dictionary) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:dictionary options:0 error:NULL];
    return [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:NULL];
}

/// Replaces pointer addresses, which could contain any digits, so assertions on descriptions can't flake.
static NSString *QPWithoutAddresses(NSString *description) {
    NSRegularExpression *pointer = [NSRegularExpression regularExpressionWithPattern:@"0x[0-9a-f]+" options:0 error:NULL];
    return [pointer stringByReplacingMatchesInString:description options:0
                                               range:NSMakeRange(0, description.length) withTemplate:@"0x"];
}

@interface QuadPayCheckoutResultTests : XCTestCase
@end

@implementation QuadPayCheckoutResultTests

#pragma mark - Fixtures

- (NSDictionary *)cardholder {
    return @{
        @"name": @"Juliette Quadrilateral",
        @"firstName": @"Juliette",
        @"lastName": @"Quadrilateral",
        @"address1": @"240 Meeker Ave",
        @"address2": @"Apt 35",
        @"city": @"New York",
        @"state": @"NY",
        @"postalCode": @"11211",
        @"country": @"US",
    };
}

- (NSDictionary *)customer {
    return @{
        @"firstName": @"Juliette",
        @"lastName": @"Quadrilateral",
        @"address1": @"240 Meeker Ave",
        @"address2": @"Apt 35",
        @"city": @"New York",
        @"state": @"NY",
        @"postalCode": @"11211",
        @"country": @"US",
        @"email": @"sdk_test@quadpay.com",
        @"phoneNumber": @"+1231231234",
    };
}

- (NSMutableDictionary *)successWithPayment:(NSDictionary *)payment {
    return QPMutableCopy(@{
        @"schemaVersion": @2,
        @"type": @"checkout.success",
        @"checkoutId": kCheckoutId,
        @"orderId": kOrderId,
        @"payment": payment,
        @"cardholder": [self cardholder],
        @"customer": [self customer],
    });
}

- (NSMutableDictionary *)tokenizedSuccess {
    return [self successWithPayment:@{
        @"type": @"tokenized",
        @"provider": @"gr4vy",
        @"token": kToken,
        @"expiryMonth": @"09",
        @"expiryYear": @"2029",
        @"brand": @"visa",
        @"last4": @"4242",
    }];
}

- (NSMutableDictionary *)rawCardSuccess {
    return [self successWithPayment:@{
        @"type": @"raw_card",
        @"card": @{
            @"number": @"4111111111111111",
            @"cvc": @"123",
            @"expirationMonth": @11,
            @"expirationYear": @2029,
            @"brand": @"Visa",
        },
    }];
}

- (NSMutableDictionary *)failureWithCode:(NSString *)code {
    return QPMutableCopy(@{
        @"schemaVersion": @2,
        @"type": @"checkout.error",
        @"checkoutId": kCheckoutId,
        @"orderId": [NSNull null],
        @"error": @{ @"code": code, @"message": @"Something specific went wrong." },
    });
}

/// Delivers `payload` the way the callback script does: under `message`, with the matching message type.
- (QuadPayCheckoutResult *)parse:(NSDictionary *)payload {
    NSString *messageType = [@"checkout.error" isEqual:payload[@"type"]] ? @"CheckoutErrorMessage" : @"VirtualCheckoutResultMessage";
    return [self parseMessage:@{ @"messageType": messageType, @"message": payload }];
}

- (QuadPayCheckoutResult *)parseMessage:(id)body {
    return [QuadPayCheckoutResultParser resultFromMessage:body forCheckoutId:kCheckoutId];
}

/// Applies each mutation to a fresh valid payload and expects an INVALID_RESULT failure for the same attempt.
- (void)assertInvalidResultForMutations:(NSDictionary<NSString *, QPMutation> *)mutations
                              ofPayload:(NSMutableDictionary *(^)(void))makePayload {
    for (NSString *name in mutations) {
        NSMutableDictionary *payload = makePayload();
        mutations[name](payload);
        QuadPayCheckoutResult *result = [self parse:payload];
        XCTAssertNotNil(result, @"%@", name);
        XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeFailure, @"%@", name);
        XCTAssertEqualObjects(result.error.code, QuadPayCheckoutErrorCodeInvalidResult, @"%@", name);
        XCTAssertEqualObjects(result.checkoutId, kCheckoutId, @"%@", name);
        XCTAssertNil(result.payment, @"%@", name);
    }
}

#pragma mark - Bridge messages

- (void)test_when_result_is_for_another_attempt_should_return_nil {
    NSMutableDictionary *otherAttempt = [self tokenizedSuccess];
    otherAttempt[@"checkoutId"] = @"another-attempt";
    NSMutableDictionary *missingId = [self tokenizedSuccess];
    [missingId removeObjectForKey:@"checkoutId"];
    NSMutableDictionary *numericId = [self failureWithCode:@"CHECKOUT_FAILED"];
    numericId[@"checkoutId"] = @42;

    XCTAssertNil([self parse:otherAttempt]);
    XCTAssertNil([self parse:missingId]);
    XCTAssertNil([self parse:numericId]);
}

- (void)test_when_there_is_no_active_attempt_should_return_nil {
    NSDictionary *result = @{ @"messageType": @"VirtualCheckoutResultMessage", @"message": [self tokenizedSuccess] };
    NSDictionary *cancel = @{ @"messageType": @"CheckoutCancelledMessage" };

    XCTAssertNil([QuadPayCheckoutResultParser resultFromMessage:result forCheckoutId:@""]);
    XCTAssertNil([QuadPayCheckoutResultParser resultFromMessage:cancel forCheckoutId:@""]);
}

- (void)test_when_message_is_not_a_v2_result_should_return_nil {
    NSArray *bodies = @[
        [NSNull null], @"VirtualCheckoutResultMessage", @[], @42, @{},
        @{ @"message": [self tokenizedSuccess] },
        @{ @"messageType": @"SomethingElse", @"message": [self tokenizedSuccess] },
        @{ @"messageType": @"ExceptionMessage", @"message": @{ @"message": @"An internal error has occurred" } },
        @{ @"messageType": @"VirtualCheckoutSuccessfulMessage", @"message": @{ @"orderId": kOrderId } },
        @{ @"messageType": @"VirtualCheckoutResultMessage" },
        @{ @"messageType": @"VirtualCheckoutResultMessage", @"message": @"not an object" },
    ];
    for (id body in bodies) {
        XCTAssertNil([self parseMessage:body], @"%@", body);
    }
    XCTAssertNil([self parseMessage:nil]);
}

- (void)test_when_cancel_page_posts_legacy_message_should_cancel_active_attempt {
    NSArray *bodies = @[
        @{ @"messageType": @"CheckoutCancelledMessage" },
        @{ @"messageType": @"CheckoutCancelledMessage", @"message": @{ @"reason": @"Shopper went back" } },
    ];
    for (NSDictionary *body in bodies) {
        QuadPayCheckoutResult *result = [self parseMessage:body];
        XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeCancelled, @"%@", body);
        XCTAssertEqualObjects(result.checkoutId, kCheckoutId, @"%@", body);
        XCTAssertEqualObjects(result.error.code, QuadPayCheckoutErrorCodeCheckoutCancelled, @"%@", body);
    }
}

- (void)test_when_message_type_disagrees_with_result_type_should_follow_result_type {
    NSDictionary *body = @{ @"messageType": @"VirtualCheckoutResultMessage", @"message": [self failureWithCode:@"CHECKOUT_TIMEOUT"] };

    QuadPayCheckoutResult *result = [self parseMessage:body];
    XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeFailure);
    XCTAssertEqualObjects(result.error.code, QuadPayCheckoutErrorCodeCheckoutTimeout);
}

#pragma mark - Success

- (void)test_when_payload_is_tokenized_success_should_return_tokenized_payment {
    QuadPayCheckoutResult *result = [self parse:[self tokenizedSuccess]];

    XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeSuccess);
    XCTAssertEqualObjects(result.checkoutId, kCheckoutId);
    XCTAssertEqualObjects(result.orderId, kOrderId);
    XCTAssertNil(result.error);
    XCTAssertEqual(result.payment.type, QuadPayCheckoutPaymentTypeTokenized);
    XCTAssertNil(result.payment.card);
    QuadPayTokenizedPayment *tokenized = result.payment.tokenized;
    XCTAssertEqualObjects(tokenized.provider, @"gr4vy");
    XCTAssertEqualObjects(tokenized.token, kToken);
    XCTAssertEqualObjects(tokenized.expiryMonth, @"09");
    XCTAssertEqualObjects(tokenized.expiryYear, @"2029");
    XCTAssertEqualObjects(tokenized.brand, @"visa");
    XCTAssertEqualObjects(tokenized.last4, @"4242");
    XCTAssertNil(tokenized.cvc);
    XCTAssertEqualObjects(result.cardholder.name, @"Juliette Quadrilateral");
    XCTAssertEqualObjects(result.cardholder.addressLine1, @"240 Meeker Ave");
    XCTAssertEqualObjects(result.customer.email, @"sdk_test@quadpay.com");
}

- (void)test_when_tokenized_success_includes_cvc_should_return_it {
    NSMutableDictionary *payload = [self tokenizedSuccess];
    payload[@"payment"][@"cvc"] = @"123";

    XCTAssertEqualObjects([self parse:payload].payment.tokenized.cvc, @"123");
}

- (void)test_when_provider_is_not_gr4vy_should_pass_it_through {
    NSMutableDictionary *payload = [self tokenizedSuccess];
    payload[@"payment"][@"provider"] = @"another-provider";

    XCTAssertEqualObjects([self parse:payload].payment.tokenized.provider, @"another-provider");
}

- (void)test_when_payload_is_raw_card_success_should_return_existing_card_model {
    QuadPayCheckoutResult *result = [self parse:[self rawCardSuccess]];

    XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeSuccess);
    XCTAssertEqual(result.payment.type, QuadPayCheckoutPaymentTypeRawCard);
    XCTAssertNil(result.payment.tokenized);
    QuadPayCard *card = result.payment.card;
    XCTAssertEqualObjects(card.number, @"4111111111111111");
    XCTAssertEqualObjects(card.cvc, @"123");
    XCTAssertEqualObjects(card.expirationMonth, @11);
    XCTAssertEqualObjects(card.expirationYear, @2029);
    XCTAssertEqualObjects(card.brand, @"Visa");
}

- (void)test_when_cardholder_and_customer_are_null_or_absent_should_return_nil {
    NSMutableDictionary *payload = [self tokenizedSuccess];
    payload[@"cardholder"] = [NSNull null];
    [payload removeObjectForKey:@"customer"];

    QuadPayCheckoutResult *result = [self parse:payload];
    XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeSuccess);
    XCTAssertNil(result.cardholder);
    XCTAssertNil(result.customer);
}

- (void)test_when_cardholder_or_customer_fields_are_null_missing_or_not_strings_should_use_empty_strings {
    // The existing models assert on missing fields, so passing these through would crash a debug build.
    NSMutableDictionary *payload = [self tokenizedSuccess];
    payload[@"cardholder"] = [@{ @"name": @"Juliette Quadrilateral", @"city": [NSNull null] } mutableCopy];
    payload[@"customer"][@"address2"] = [NSNull null];
    payload[@"customer"][@"postalCode"] = @11211;

    QuadPayCheckoutResult *result = [self parse:payload];
    XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeSuccess);
    XCTAssertEqualObjects(result.cardholder.name, @"Juliette Quadrilateral");
    XCTAssertEqualObjects(result.cardholder.city, @"");
    XCTAssertEqualObjects(result.cardholder.country, @"");
    XCTAssertEqualObjects(result.customer.address2, @"");
    XCTAssertEqualObjects(result.customer.postalCode, @"");
    XCTAssertEqualObjects(result.customer.email, @"sdk_test@quadpay.com");
}

- (void)test_when_message_has_unknown_extra_fields_should_ignore_them {
    NSMutableDictionary *payload = [self tokenizedSuccess];
    payload[@"futureField"] = @{ @"nested": @YES };
    payload[@"payment"][@"futureField"] = @"ignored";
    payload[@"cardholder"][@"futureField"] = @42;
    NSDictionary *body = @{ @"messageType": @"VirtualCheckoutResultMessage", @"message": payload, @"futureField": @1 };

    XCTAssertEqual([self parseMessage:body].outcome, QuadPayCheckoutOutcomeSuccess);
}

#pragma mark - Malformed results

- (void)test_when_required_success_data_is_malformed_should_return_invalid_result {
    [self assertInvalidResultForMutations:@{
        @"schemaVersion missing": ^(NSMutableDictionary *p) { [p removeObjectForKey:@"schemaVersion"]; },
        @"schemaVersion 1": ^(NSMutableDictionary *p) { p[@"schemaVersion"] = @1; },
        @"schemaVersion 3": ^(NSMutableDictionary *p) { p[@"schemaVersion"] = @3; },
        @"schemaVersion string": ^(NSMutableDictionary *p) { p[@"schemaVersion"] = @"2"; },
        @"type missing": ^(NSMutableDictionary *p) { [p removeObjectForKey:@"type"]; },
        @"type unknown": ^(NSMutableDictionary *p) { p[@"type"] = @"checkout.pending"; },
        @"orderId missing": ^(NSMutableDictionary *p) { [p removeObjectForKey:@"orderId"]; },
        @"orderId empty": ^(NSMutableDictionary *p) { p[@"orderId"] = @""; },
        @"orderId number": ^(NSMutableDictionary *p) { p[@"orderId"] = @42; },
        @"payment missing": ^(NSMutableDictionary *p) { [p removeObjectForKey:@"payment"]; },
        @"payment not an object": ^(NSMutableDictionary *p) { p[@"payment"] = @"tokenized"; },
        @"payment type missing": ^(NSMutableDictionary *p) { [p[@"payment"] removeObjectForKey:@"type"]; },
        @"payment type unknown": ^(NSMutableDictionary *p) { p[@"payment"][@"type"] = @"bank_transfer"; },
        @"cardholder not an object": ^(NSMutableDictionary *p) { p[@"cardholder"] = @"Juliette"; },
        @"customer not an object": ^(NSMutableDictionary *p) { p[@"customer"] = @[]; },
    } ofPayload:^{ return [self tokenizedSuccess]; }];
}

- (void)test_when_tokenized_payment_is_malformed_should_return_invalid_result {
    [self assertInvalidResultForMutations:@{
        @"provider missing": ^(NSMutableDictionary *p) { [p[@"payment"] removeObjectForKey:@"provider"]; },
        @"provider empty": ^(NSMutableDictionary *p) { p[@"payment"][@"provider"] = @""; },
        @"token missing": ^(NSMutableDictionary *p) { [p[@"payment"] removeObjectForKey:@"token"]; },
        @"token empty": ^(NSMutableDictionary *p) { p[@"payment"][@"token"] = @""; },
        @"token number": ^(NSMutableDictionary *p) { p[@"payment"][@"token"] = @4111111111111111; },
        @"expiryMonth not padded": ^(NSMutableDictionary *p) { p[@"payment"][@"expiryMonth"] = @"9"; },
        @"expiryMonth 00": ^(NSMutableDictionary *p) { p[@"payment"][@"expiryMonth"] = @"00"; },
        @"expiryMonth 13": ^(NSMutableDictionary *p) { p[@"payment"][@"expiryMonth"] = @"13"; },
        @"expiryMonth number": ^(NSMutableDictionary *p) { p[@"payment"][@"expiryMonth"] = @9; },
        @"expiryYear two digits": ^(NSMutableDictionary *p) { p[@"payment"][@"expiryYear"] = @"29"; },
        @"expiryYear number": ^(NSMutableDictionary *p) { p[@"payment"][@"expiryYear"] = @2029; },
        @"expiryYear non-ASCII digits": ^(NSMutableDictionary *p) { p[@"payment"][@"expiryYear"] = @"٢٠٢٩"; },
        @"brand missing": ^(NSMutableDictionary *p) { [p[@"payment"] removeObjectForKey:@"brand"]; },
        @"last4 three digits": ^(NSMutableDictionary *p) { p[@"payment"][@"last4"] = @"242"; },
        @"last4 letters": ^(NSMutableDictionary *p) { p[@"payment"][@"last4"] = @"42a2"; },
        @"last4 number": ^(NSMutableDictionary *p) { p[@"payment"][@"last4"] = @4242; },
        @"cvc two digits": ^(NSMutableDictionary *p) { p[@"payment"][@"cvc"] = @"12"; },
        @"cvc five digits": ^(NSMutableDictionary *p) { p[@"payment"][@"cvc"] = @"12345"; },
        @"cvc number": ^(NSMutableDictionary *p) { p[@"payment"][@"cvc"] = @123; },
    } ofPayload:^{ return [self tokenizedSuccess]; }];
}

- (void)test_when_raw_card_is_malformed_should_return_invalid_result {
    [self assertInvalidResultForMutations:@{
        @"card missing": ^(NSMutableDictionary *p) { [p[@"payment"] removeObjectForKey:@"card"]; },
        @"card not an object": ^(NSMutableDictionary *p) { p[@"payment"][@"card"] = @"4111111111111111"; },
        @"number missing": ^(NSMutableDictionary *p) { [p[@"payment"][@"card"] removeObjectForKey:@"number"]; },
        @"number empty": ^(NSMutableDictionary *p) { p[@"payment"][@"card"][@"number"] = @""; },
        @"cvc missing": ^(NSMutableDictionary *p) { [p[@"payment"][@"card"] removeObjectForKey:@"cvc"]; },
        @"brand missing": ^(NSMutableDictionary *p) { [p[@"payment"][@"card"] removeObjectForKey:@"brand"]; },
        @"expirationMonth missing": ^(NSMutableDictionary *p) { [p[@"payment"][@"card"] removeObjectForKey:@"expirationMonth"]; },
        @"expirationMonth string": ^(NSMutableDictionary *p) { p[@"payment"][@"card"][@"expirationMonth"] = @"11"; },
        @"expirationMonth boolean": ^(NSMutableDictionary *p) { p[@"payment"][@"card"][@"expirationMonth"] = @YES; },
        @"expirationYear null": ^(NSMutableDictionary *p) { p[@"payment"][@"card"][@"expirationYear"] = [NSNull null]; },
    } ofPayload:^{ return [self rawCardSuccess]; }];
}

- (void)test_when_error_code_is_missing_should_return_invalid_result {
    [self assertInvalidResultForMutations:@{
        @"error missing": ^(NSMutableDictionary *p) { [p removeObjectForKey:@"error"]; },
        @"error not an object": ^(NSMutableDictionary *p) { p[@"error"] = @"CHECKOUT_FAILED"; },
        @"code missing": ^(NSMutableDictionary *p) { [p[@"error"] removeObjectForKey:@"code"]; },
        @"code number": ^(NSMutableDictionary *p) { p[@"error"][@"code"] = @500; },
    } ofPayload:^{ return [self failureWithCode:@"CHECKOUT_FAILED"]; }];
}

- (void)test_when_success_is_invalid_but_order_id_is_readable_should_keep_order_id {
    NSMutableDictionary *payload = [self tokenizedSuccess];
    payload[@"payment"][@"last4"] = @"bad";

    QuadPayCheckoutResult *result = [self parse:payload];
    XCTAssertEqualObjects(result.error.code, QuadPayCheckoutErrorCodeInvalidResult);
    XCTAssertEqualObjects(result.orderId, kOrderId);
}

#pragma mark - Errors

- (void)test_when_error_code_is_known_should_return_it_with_gateway_message {
    NSArray *codes = @[QuadPayCheckoutErrorCodeMissingTokens, QuadPayCheckoutErrorCodeCardDetailsUnavailable,
                       QuadPayCheckoutErrorCodeInvalidResult, QuadPayCheckoutErrorCodeUnsupportedProvider,
                       QuadPayCheckoutErrorCodeCheckoutFailed, QuadPayCheckoutErrorCodeCheckoutTimeout];
    for (NSString *code in codes) {
        QuadPayCheckoutResult *result = [self parse:[self failureWithCode:code]];
        XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeFailure, @"%@", code);
        XCTAssertEqualObjects(result.error.code, code);
        XCTAssertEqualObjects(result.error.message, @"Something specific went wrong.", @"%@", code);
        XCTAssertEqualObjects(result.checkoutId, kCheckoutId, @"%@", code);
        XCTAssertNil(result.orderId, @"%@", code);
        XCTAssertNil(result.payment, @"%@", code);
    }
}

- (void)test_when_error_code_is_cancelled_should_return_cancelled_outcome {
    QuadPayCheckoutResult *result = [self parse:[self failureWithCode:@"CHECKOUT_CANCELLED"]];

    XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeCancelled);
    XCTAssertEqualObjects(result.error.code, QuadPayCheckoutErrorCodeCheckoutCancelled);
}

- (void)test_when_error_code_is_unknown_should_report_checkout_failed {
    QuadPayCheckoutResult *result = [self parse:[self failureWithCode:@"SOMETHING_NEW"]];

    XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeFailure);
    XCTAssertEqualObjects(result.error.code, QuadPayCheckoutErrorCodeCheckoutFailed);
    XCTAssertEqualObjects(result.error.message, @"Something specific went wrong.");
}

- (void)test_when_error_message_is_missing_should_use_default_message {
    NSMutableDictionary *payload = [self failureWithCode:@"CHECKOUT_TIMEOUT"];
    [payload[@"error"] removeObjectForKey:@"message"];

    XCTAssertEqualObjects([self parse:payload].error.message, @"Checkout timed out.");
}

- (void)test_when_failure_order_id_is_a_string_should_keep_it_and_drop_anything_else {
    NSMutableDictionary *withOrder = [self failureWithCode:@"CHECKOUT_TIMEOUT"];
    withOrder[@"orderId"] = kOrderId;
    XCTAssertEqualObjects([self parse:withOrder].orderId, kOrderId);

    NSMutableDictionary *numericOrder = [self failureWithCode:@"CHECKOUT_TIMEOUT"];
    numericOrder[@"orderId"] = @42;
    QuadPayCheckoutResult *result = [self parse:numericOrder];
    XCTAssertEqualObjects(result.error.code, QuadPayCheckoutErrorCodeCheckoutTimeout);
    XCTAssertNil(result.orderId);
}

#pragma mark - Models

- (void)test_when_error_is_created_with_unknown_code_should_store_checkout_failed {
    QuadPayCheckoutError *error = [[QuadPayCheckoutError alloc] initWithCode:@"SOMETHING_NEW"];

    XCTAssertEqualObjects(error.code, QuadPayCheckoutErrorCodeCheckoutFailed);
    XCTAssertEqualObjects(error.message, @"Checkout could not be completed.");
}

- (void)test_when_cancelled_result_is_created_should_carry_cancelled_code {
    QuadPayCheckoutResult *result = [QuadPayCheckoutResult cancelledWithCheckoutId:kCheckoutId];

    XCTAssertEqual(result.outcome, QuadPayCheckoutOutcomeCancelled);
    XCTAssertEqualObjects(result.error.code, QuadPayCheckoutErrorCodeCheckoutCancelled);
    XCTAssertEqualObjects(result.error.message, @"Checkout was cancelled.");
}

- (void)test_descriptions_should_not_include_token_cvc_card_number_or_personal_details {
    NSMutableDictionary *tokenized = [self tokenizedSuccess];
    tokenized[@"payment"][@"cvc"] = @"987";
    NSString *tokenizedDescription = QPWithoutAddresses([[self parse:tokenized] description]);
    NSString *rawCardDescription = QPWithoutAddresses([[self parse:[self rawCardSuccess]] description]);

    XCTAssertTrue([tokenizedDescription containsString:@"last4 = 4242"]);
    XCTAssertFalse([tokenizedDescription containsString:kToken]);
    XCTAssertFalse([tokenizedDescription containsString:@"987"]);
    XCTAssertFalse([tokenizedDescription containsString:@"Juliette"]);
    XCTAssertFalse([rawCardDescription containsString:@"4111111111111111"]);
    XCTAssertFalse([rawCardDescription containsString:@"Juliette"]);
}

@end
