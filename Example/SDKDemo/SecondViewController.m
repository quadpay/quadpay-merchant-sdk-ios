//
//  SecondViewController.m
//  SDKDemo
//
//  Created by Paul Sauer on 5/19/20.
//  Copyright © 2020 QuadPay. All rights reserved.
//

#import "SecondViewController.h"
#import <QuadPaySDK/QuadPaySDK.h>
#import <WebKit/WebKit.h>

@interface SecondViewController () <QuadPayVirtualCheckoutDelegate>

@property (nonatomic, strong, nullable) UISwitch *qaModeSwitch;

@end

@implementation SecondViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self addResultCheckoutButton];
    [self addQaModeSwitchInDevelopment];
}

- (QuadPayCheckoutDetails *)checkoutDetails {
    QuadPayCheckoutDetails* details = [[QuadPayCheckoutDetails alloc] init];
    details.amount = [NSDecimalNumber decimalNumberWithString:@"94.40" locale:NULL];
    details.customerPhoneNumber = @"+18146225937";
    details.customerCity = @"New York";
    details.customerState = @"NY";
    details.customerAddressLine1 = @"240 Meeker Ave";
    details.customerAddressLine2 = @"Apt 35";
    details.customerPostalCode = @"11211";
    details.customerCountry = @"US";
    details.customerFirstName = @"Quincy";
    details.customerLastName = @"Payman";
    details.customerEmail = @"sdk_example@quadpay.com";
    details.checkoutFlow = @"express";
    details.merchantReference = [[NSUUID UUID] UUIDString];
    return details;
}

- (IBAction)checkoutButtonPressed:(id)sender {
    /*
        This action handler is where the QuadPay checkout is started
     */
    [self applyGatewayQaMode:^{
        QuadPayVirtualCheckoutViewController* view = [QuadPayVirtualCheckoutViewController startCheckout:self details:[self checkoutDetails]];
        [self presentViewController:view animated:YES completion:nil];
    }];
}

#pragma mark - Checkout with a result

/*
    The result API reports every outcome through one completion instead of the delegate.
    This button sits above the storyboard's "Checkout With QuadPay" button.
 */
- (void)addResultCheckoutButton {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:@"Checkout With Result (v2)" forState:UIControlStateNormal];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button addTarget:self action:@selector(resultCheckoutButtonPressed:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:button];

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [button.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor constant:20],
        [button.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-20],
        [button.heightAnchor constraintEqualToConstant:60],
        // The storyboard button is 60pt tall and 24pt above the bottom; leave a 12pt gap above it.
        [button.bottomAnchor constraintEqualToAnchor:safeArea.bottomAnchor constant:-96],
    ]];
}

- (void)resultCheckoutButtonPressed:(id)sender {
    [self applyGatewayQaMode:^{
        UIViewController *checkout = [QuadPayVirtualCheckoutViewController startCheckoutWithResult:[self checkoutDetails]
                                                                                         completion:^(QuadPayCheckoutResult *result) {
            // The SDK has already dismissed checkout.
            NSString *details = [self copyableDetailsForResult:result];
            NSLog(@"QuadPay checkout result:\n%@", details);
            [self showResultAlert:result details:details];
        }];
        [self presentViewController:checkout animated:YES completion:nil];
    }];
}

#pragma mark - Gateway QA mode (development only)

/*
    Temporary, for testing against the development gateway. Its callback pages load
    mobileVirtualCallback.js?newcdn=true only in QA mode, which it reads from a `zip-qa` cookie.
    Until CMFE-1047 is in the default bundle, only the newcdn=true script posts v2 results; the
    newcdn=false one is what shipped apps get. The SDK's web view shares the app's cookie store,
    so the switch sets or clears that cookie before either checkout starts.
 */
- (BOOL)isDevelopmentGateway {
    return [[QuadPay sharedInstance].environment isEqualToString:@"development"];
}

- (void)addQaModeSwitchInDevelopment {
    if (![self isDevelopmentGateway]) {
        return;
    }
    UILabel *label = [[UILabel alloc] init];
    label.text = @"Gateway QA mode (newcdn=true)";
    label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    label.adjustsFontForContentSizeCategory = YES;
    self.qaModeSwitch = [[UISwitch alloc] init];
    self.qaModeSwitch.on = YES;

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[label, self.qaModeSwitch]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 12;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:row];

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [row.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor constant:20],
        [row.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-20],
        // The result button ends 96pt above the bottom and is 60pt tall; leave a 12pt gap above it.
        [row.bottomAnchor constraintEqualToAnchor:safeArea.bottomAnchor constant:-168],
    ]];
}

- (void)applyGatewayQaMode:(void (^)(void))completion {
    if (![self isDevelopmentGateway]) {
        completion();
        return;
    }
    WKHTTPCookieStore *cookies = [WKWebsiteDataStore defaultDataStore].httpCookieStore;
    if (self.qaModeSwitch.isOn) {
        NSHTTPCookie *cookie = [NSHTTPCookie cookieWithProperties:@{
            NSHTTPCookieName: @"zip-qa",
            NSHTTPCookieValue: @"Development-US",
            NSHTTPCookieDomain: [NSURL URLWithString:[[QuadPay sharedInstance] getBaseUrl]].host,
            NSHTTPCookiePath: @"/",
            NSHTTPCookieSecure: @"TRUE",
        }];
        [cookies setCookie:cookie completionHandler:completion];
        return;
    }
    [cookies getAllCookies:^(NSArray<NSHTTPCookie *> *all) {
        dispatch_group_t deleted = dispatch_group_create();
        for (NSHTTPCookie *cookie in all) {
            if ([cookie.name isEqualToString:@"zip-qa"]) {
                dispatch_group_enter(deleted);
                [cookies deleteCookie:cookie completionHandler:^{ dispatch_group_leave(deleted); }];
            }
        }
        dispatch_group_notify(deleted, dispatch_get_main_queue(), completion);
    }];
}

- (void)showResultAlert:(QuadPayCheckoutResult *)result details:(NSString *)details {
    NSString *title = @"Checkout Cancelled";
    NSString *message = result.error.message ?: @"";
    if (result.outcome == QuadPayCheckoutOutcomeSuccess) {
        title = @"Checkout Succeeded";
        message = [self describePayment:result.payment orderId:result.orderId];
    } else if (result.outcome == QuadPayCheckoutOutcomeFailure) {
        title = @"Checkout Failed";
        message = [NSString stringWithFormat:@"%@\n%@", result.error.code, result.error.message];
    }
    message = [message stringByAppendingFormat:@"\n\nCheckout ID: %@", result.checkoutId];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Copy Details" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        UIPasteboard.generalPasteboard.string = details;
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

/*
    The result as JSON, ready to paste into a ticket or chat. It leaves out the token, CVC,
    full card number, and the cardholder and customer details.
 */
- (NSString *)copyableDetailsForResult:(QuadPayCheckoutResult *)result {
    NSString *outcome = @"cancelled";
    if (result.outcome == QuadPayCheckoutOutcomeSuccess) {
        outcome = @"success";
    } else if (result.outcome == QuadPayCheckoutOutcomeFailure) {
        outcome = @"failure";
    }

    NSMutableDictionary *details = [NSMutableDictionary dictionary];
    details[@"outcome"] = outcome;
    details[@"checkoutId"] = result.checkoutId;
    details[@"orderId"] = result.orderId ?: [NSNull null];
    details[@"environment"] = [QuadPay sharedInstance].environment ?: [NSNull null];

    QuadPayTokenizedPayment *tokenized = result.payment.tokenized;
    QuadPayCard *card = result.payment.card;
    if (tokenized) {
        details[@"payment"] = @{
            @"type": @"tokenized",
            @"provider": tokenized.provider,
            @"brand": tokenized.brand,
            @"last4": tokenized.last4,
            @"expiryMonth": tokenized.expiryMonth,
            @"expiryYear": tokenized.expiryYear,
            @"includesCvc": @(tokenized.cvc != nil),
        };
    } else if (card) {
        NSString *number = card.number ?: @"";
        details[@"payment"] = @{
            @"type": @"raw_card",
            @"brand": card.brand ?: @"",
            @"last4": number.length >= 4 ? [number substringFromIndex:number.length - 4] : @"",
            @"expirationMonth": card.expirationMonth ?: [NSNull null],
            @"expirationYear": card.expirationYear ?: [NSNull null],
        };
    }
    if (result.error) {
        details[@"error"] = @{ @"code": result.error.code, @"message": result.error.message };
    }

    NSData *json = [NSJSONSerialization dataWithJSONObject:details
                                                   options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys
                                                     error:NULL];
    return [[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding] ?: @"";
}

// Shows enough to recognise the payment without showing the token or card number.
- (NSString *)describePayment:(QuadPayCheckoutPayment *)payment orderId:(NSString *)orderId {
    if (payment.type == QuadPayCheckoutPaymentTypeTokenized) {
        QuadPayTokenizedPayment *tokenized = payment.tokenized;
        return [NSString stringWithFormat:@"%@ token for %@ ending %@, expires %@/%@\nOrder: %@",
                tokenized.provider, tokenized.brand, tokenized.last4,
                tokenized.expiryMonth, tokenized.expiryYear, orderId];
    }
    NSString *number = payment.card.number;
    NSString *last4 = number.length >= 4 ? [number substringFromIndex:number.length - 4] : @"";
    return [NSString stringWithFormat:@"Virtual card ending %@\nOrder: %@", last4, orderId];
}

- (void)didFailWithError:(QuadPayVirtualCheckoutViewController*)viewController error:(nonnull NSString *)error {
    [viewController dismissViewControllerAnimated:true completion:^ {}];
    NSLog(@"%@", [NSString stringWithFormat:@"QuadPay checkout encountered an error %@", error]);
}

- (void)checkoutCancelled:(QuadPayVirtualCheckoutViewController*)viewController reason:(NSString *)reason {
    NSLog(@"%@", [NSString stringWithFormat:@"User cancelled QuadPay checkout with reason %@", reason]);
    [viewController dismissViewControllerAnimated:true completion:^ {
        /*
            Your code to handle cancellation (if any), this demo just shows an alert!
         */
        [self showUserCancelledAlert];
    }];
}

- (void) checkoutSuccessful:(QuadPayVirtualCheckoutViewController*)viewController card:(nonnull QuadPayCard *)card cardholder:(nonnull QuadPayCardholder *)cardholder customer:(nonnull QuadPayCustomer *)customer orderId:(nonnull NSString *)orderId {
    NSLog(@"%@", [NSString stringWithFormat:@"Card: %@ Issued for %@", [card toString], [cardholder toString]]);
    [viewController dismissViewControllerAnimated:true completion:^ {
        /*
            Your code to handle order creation with the provided card details, this demo just shows an alert!
         */
        [self showCheckoutSuccessAlert:card cardholder:cardholder customer:customer];
    }];
}


- (void)showUserCancelledAlert {
    UIAlertController* alert = [UIAlertController alertControllerWithTitle:@"User Cancelled"
                                   message:@"The user has cancelled the QuadPay checkout!"
                                   preferredStyle:UIAlertControllerStyleAlert];
     
    UIAlertAction* defaultAction = [UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault
       handler:^(UIAlertAction * action) {}];
     
    [alert addAction:defaultAction];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)showCheckoutSuccessAlert:(QuadPayCard*) card cardholder:(QuadPayCardholder*) cardholder customer:(QuadPayCustomer*) customer {
    UIAlertController* alert = [UIAlertController alertControllerWithTitle:@"Checkout Succeeded"
                                                                   message:[NSString stringWithFormat:
                                                                            @"QuadPay checkout succeeded, card issued: %@", card.number]
                                   preferredStyle:UIAlertControllerStyleAlert];
    
    UIAlertAction* defaultAction = [UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault
       handler:^(UIAlertAction * action) {}];
 
    [alert addAction:defaultAction];
    [self presentViewController:alert animated:YES completion:nil];
    NSLog(@"%@", [NSString stringWithFormat:
           @"QuadPay checkout succeeded, card issued: %@, customer: %@", card.number, [customer toString]]);
}

@end
