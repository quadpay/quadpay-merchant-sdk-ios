//
//  QuadPayVirtualCheckoutV2ViewController.h
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#ifndef QuadPayVirtualCheckoutV2ViewController_h
#define QuadPayVirtualCheckoutV2ViewController_h

#import "QuadPayWebViewController.h"
#import "QuadPayCheckoutDetails.h"
#import "QuadPayCheckoutResult.h"

NS_ASSUME_NONNULL_BEGIN

/**
 Runs one v2 virtual checkout attempt and reports its outcome through a completion.
 Internal to the SDK. Merchants start it with `+[QuadPayVirtualCheckoutViewController startCheckoutWithResult:completion:]`.
 */
@interface QuadPayVirtualCheckoutV2ViewController : QuadPayWebViewController

/// The lowercase UUID sent to the gateway for this attempt. Results for any other ID are ignored.
@property (nonatomic, copy, readonly) NSString *checkoutId;

/// A navigation controller showing a new attempt, ready to present modally. It has a Close button and can't be swiped away.
+ (UINavigationController *)navigationControllerWithDetails:(QuadPayCheckoutDetails *)details
                                                 completion:(void (^)(QuadPayCheckoutResult *result))completion;

- (instancetype)initWithDetails:(QuadPayCheckoutDetails *)details
                     completion:(void (^)(QuadPayCheckoutResult *result))completion NS_DESIGNATED_INITIALIZER;

- (nullable instancetype)initWithCoder:(NSCoder *)aDecoder NS_UNAVAILABLE;
- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;

#pragma mark - Exposed for tests

/// Handles a script message once its frame and origin are known.
- (void)handleScriptMessageBody:(nullable id)body
                  fromMainFrame:(BOOL)isMainFrame
                       protocol:(nullable NSString *)protocol
                           host:(nullable NSString *)host;

/// Ends the attempt with `CHECKOUT_FAILED` when a main-frame response isn't 2xx. Returns whether to load the response.
- (BOOL)shouldLoadMainFrameResponseWithStatusCode:(NSInteger)statusCode;

/// The Close button action. Ends the attempt as cancelled.
- (void)close;

@end

NS_ASSUME_NONNULL_END

#endif /* QuadPayVirtualCheckoutV2ViewController_h */
