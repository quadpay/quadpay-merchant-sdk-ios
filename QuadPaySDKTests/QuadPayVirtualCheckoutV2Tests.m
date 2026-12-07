//
//  QuadPayVirtualCheckoutV2Tests.m
//  QuadPaySDKTests
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import <XCTest/XCTest.h>
#import "QuadPay.h"
#import "QuadPayVirtualCheckoutViewController.h"
#import "QuadPayVirtualCheckoutV2ViewController.h"

static NSString *const kGatewayHost = @"sandbox.gateway.quadpay.com";

@interface QuadPayVirtualCheckoutV2Tests : XCTestCase
@property (nonatomic, strong) NSMutableArray<QuadPayCheckoutResult *> *results;
@property (nonatomic) BOOL completedOnMainThread;
@end

@implementation QuadPayVirtualCheckoutV2Tests

- (void)setUp {
    [[QuadPay sharedInstance] initialize:@"merchant-123" environment:@"sandbox" locale:@"US"];
    self.results = [NSMutableArray array];
}

- (QuadPayCheckoutDetails *)details {
    QuadPayCheckoutDetails *details = [[QuadPayCheckoutDetails alloc] init];
    details.amount = [NSDecimalNumber decimalNumberWithString:@"100"];
    details.merchantReference = @"order-42";
    return details;
}

/// A checkout that records every completion call.
- (QuadPayVirtualCheckoutV2ViewController *)checkoutWithDetails:(QuadPayCheckoutDetails *)details {
    __weak typeof(self) weakSelf = self;
    return [[QuadPayVirtualCheckoutV2ViewController alloc] initWithDetails:details completion:^(QuadPayCheckoutResult *result) {
        weakSelf.completedOnMainThread = [NSThread isMainThread];
        [weakSelf.results addObject:result];
    }];
}

- (NSDictionary *)successMessageFor:(QuadPayVirtualCheckoutV2ViewController *)checkout {
    return @{
        @"messageType": @"VirtualCheckoutResultMessage",
        @"message": @{
            @"schemaVersion": @2,
            @"type": @"checkout.success",
            @"checkoutId": checkout.checkoutId,
            @"orderId": @"19d1228b-a022-456a-a927-102b39b96e54",
            @"payment": @{ @"type": @"tokenized", @"provider": @"gr4vy", @"token": @"tok_test",
                           @"expiryMonth": @"09", @"expiryYear": @"2029", @"brand": @"visa", @"last4": @"4242" },
            @"cardholder": [NSNull null],
            @"customer": [NSNull null],
        },
    };
}

/// Lets any completion the checkout queued on the main queue run.
- (void)drainMainQueue {
    XCTestExpectation *drained = [self expectationWithDescription:@"main queue drained"];
    dispatch_async(dispatch_get_main_queue(), ^{ [drained fulfill]; });
    [self waitForExpectations:@[drained] timeout:1];
}

#pragma mark - Tests

- (void)test_checkout_id_should_be_a_lowercase_uuid {
    NSString *checkoutId = [self checkoutWithDetails:[self details]].checkoutId;

    XCTAssertNotNil([[NSUUID alloc] initWithUUIDString:checkoutId]);
    XCTAssertEqualObjects(checkoutId, checkoutId.lowercaseString);
}

- (void)test_when_result_arrives_from_gateway_main_frame_should_complete_once_on_main_thread {
    QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:[self details]];
    NSDictionary *message = [self successMessageFor:checkout];

    [checkout handleScriptMessageBody:message fromMainFrame:YES protocol:@"https" host:kGatewayHost];
    [checkout handleScriptMessageBody:message fromMainFrame:YES protocol:@"https" host:kGatewayHost];
    [checkout close];
    [self drainMainQueue];

    XCTAssertEqual(self.results.count, 1);
    XCTAssertEqual(self.results.firstObject.outcome, QuadPayCheckoutOutcomeSuccess);
    XCTAssertEqualObjects(self.results.firstObject.payment.tokenized.last4, @"4242");
    XCTAssertTrue(self.completedOnMainThread);
}

- (void)test_when_message_comes_from_a_subframe_or_untrusted_origin_should_ignore_it {
    QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:[self details]];
    NSDictionary *message = [self successMessageFor:checkout];

    [checkout handleScriptMessageBody:message fromMainFrame:NO protocol:@"https" host:kGatewayHost];
    [checkout handleScriptMessageBody:message fromMainFrame:YES protocol:@"http" host:kGatewayHost];
    [checkout handleScriptMessageBody:message fromMainFrame:YES protocol:@"https" host:@"evil.example.com"];
    [checkout handleScriptMessageBody:message fromMainFrame:YES protocol:@"https" host:@"zip.co.evil.com"];
    [checkout handleScriptMessageBody:message fromMainFrame:YES protocol:@"https" host:@"notzip.co"];
    [checkout handleScriptMessageBody:message fromMainFrame:YES protocol:nil host:nil];
    [self drainMainQueue];

    XCTAssertEqual(self.results.count, 0);
}

- (void)test_when_message_comes_from_any_zip_host_should_accept_it {
    NSArray *hosts = @[@"gateway.dev.us.zip.co", @"master.gateway.quadpay.xyz", @"GATEWAY.QUADPAY.COM", @"zip.co"];
    for (NSString *host in hosts) {
        QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:[self details]];
        [checkout handleScriptMessageBody:[self successMessageFor:checkout] fromMainFrame:YES protocol:@"https" host:host];
    }
    [self drainMainQueue];

    XCTAssertEqual(self.results.count, hosts.count);
}

- (void)test_when_result_is_for_another_attempt_should_ignore_it {
    QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:[self details]];
    QuadPayVirtualCheckoutV2ViewController *otherAttempt = [self checkoutWithDetails:[self details]];

    [checkout handleScriptMessageBody:[self successMessageFor:otherAttempt] fromMainFrame:YES protocol:@"https" host:kGatewayHost];
    [self drainMainQueue];

    XCTAssertEqual(self.results.count, 0);
}

- (void)test_when_cancel_page_posts_its_message_should_complete_as_cancelled {
    QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:[self details]];

    [checkout handleScriptMessageBody:@{ @"messageType": @"CheckoutCancelledMessage" }
                        fromMainFrame:YES protocol:@"https" host:kGatewayHost];
    [self drainMainQueue];

    XCTAssertEqual(self.results.count, 1);
    XCTAssertEqual(self.results.firstObject.outcome, QuadPayCheckoutOutcomeCancelled);
    XCTAssertEqualObjects(self.results.firstObject.checkoutId, checkout.checkoutId);
}

- (void)test_when_close_is_tapped_should_complete_as_cancelled_and_ignore_later_results {
    QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:[self details]];

    [checkout close];
    [checkout handleScriptMessageBody:[self successMessageFor:checkout] fromMainFrame:YES protocol:@"https" host:kGatewayHost];
    [self drainMainQueue];

    XCTAssertEqual(self.results.count, 1);
    XCTAssertEqual(self.results.firstObject.outcome, QuadPayCheckoutOutcomeCancelled);
}

- (void)test_when_main_frame_response_is_not_2xx_should_fail_checkout {
    QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:[self details]];

    XCTAssertTrue([checkout shouldLoadMainFrameResponseWithStatusCode:200]);
    XCTAssertTrue([checkout shouldLoadMainFrameResponseWithStatusCode:204]);
    [self drainMainQueue];
    XCTAssertEqual(self.results.count, 0);

    XCTAssertFalse([checkout shouldLoadMainFrameResponseWithStatusCode:401]);
    [self drainMainQueue];
    XCTAssertEqual(self.results.count, 1);
    XCTAssertEqualObjects(self.results.firstObject.error.code, QuadPayCheckoutErrorCodeCheckoutFailed);
}

- (void)test_when_details_lack_merchant_reference_should_fail_once_the_screen_is_shown {
    QuadPayCheckoutDetails *details = [self details];
    details.merchantReference = nil;
    QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:details];

    [checkout loadViewIfNeeded];
    [self drainMainQueue];
    XCTAssertEqual(self.results.count, 0, @"nothing to dismiss until the screen is up");

    [checkout viewDidAppear:NO];
    [self drainMainQueue];
    XCTAssertEqual(self.results.count, 1);
    XCTAssertEqualObjects(self.results.firstObject.error.code, QuadPayCheckoutErrorCodeCheckoutFailed);
}

- (void)test_when_checkout_finishes_should_release_the_controller {
    __weak QuadPayVirtualCheckoutV2ViewController *weakCheckout = nil;
    @autoreleasepool {
        QuadPayCheckoutDetails *details = [self details];
        details.merchantReference = nil; // Keeps the web view from loading anything.
        QuadPayVirtualCheckoutV2ViewController *checkout = [self checkoutWithDetails:details];
        weakCheckout = checkout;
        [checkout loadViewIfNeeded]; // Registers the message handler, which retains the controller.
        [checkout close];
    }
    [self drainMainQueue];

    XCTAssertNil(weakCheckout);
}

- (void)test_start_checkout_with_result_should_return_a_screen_that_cannot_be_swiped_away {
    UIViewController *presented = [QuadPayVirtualCheckoutViewController startCheckoutWithResult:[self details]
                                                                                     completion:^(QuadPayCheckoutResult *result) {}];

    XCTAssertTrue([presented isKindOfClass:[UINavigationController class]]);
    XCTAssertTrue([((UINavigationController *)presented).topViewController isKindOfClass:[QuadPayVirtualCheckoutV2ViewController class]]);
    XCTAssertTrue(presented.modalInPresentation);
}

@end
