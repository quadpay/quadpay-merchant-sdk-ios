#import "QuadPay.h"
#import "QuadPayWebViewController.h"
#import "QuadPayVirtualCheckoutDelegate.h"
#import "QuadPayMessageReceiverDelegate.h"
#import "QuadPayCard.h"
#import "QuadPayCardholder.h"
#import "QuadPayCheckoutDetails.h"
#import "QuadPayURLBuilder.h"
#import "ExceptionMessage.h"
#import "VirtualCheckoutSuccessfulMessage.h"
#import "CheckoutCancelledMessage.h"
#import "QuadPayCheckoutResult.h"

@protocol QuadPayVirtualCheckoutDelegate;

NS_ASSUME_NONNULL_BEGIN

@interface QuadPayVirtualCheckoutViewController : QuadPayWebViewController <QuadPayMessageReceiverDelegate>

@property (nonatomic, weak) id<QuadPayVirtualCheckoutDelegate> delegate;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)aDecoder NS_UNAVAILABLE;
- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil
                         bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;

- (instancetype)initWithDelegate:(id<QuadPayVirtualCheckoutDelegate>)delegate
NS_SWIFT_NAME(init(delegate:)) NS_DESIGNATED_INITIALIZER;

- (void)setDetails:(QuadPayCheckoutDetails*)newDetails
NS_SWIFT_NAME(setDetails(details:));

+ (QuadPayVirtualCheckoutViewController *)startCheckout:(id<QuadPayVirtualCheckoutDelegate>)delegate details:(QuadPayCheckoutDetails*) details
NS_SWIFT_NAME(start(delegate:details:));

/**
 Starts a virtual checkout that reports its outcome through `completion` instead of a delegate.

 Present the returned view controller modally. It has a Close button and can't be swiped away. When checkout ends,
 the SDK dismisses it and then calls `completion` once, on the main thread, with a success, failure or cancellation.

 Call `-[QuadPay initialize:environment:locale:]` first, and set `merchantReference` and an amount above zero on
 `details`. Without them the screen closes straight away and `completion` reports `QuadPayCheckoutErrorCodeCheckoutFailed`.
 */
+ (UIViewController *)startCheckoutWithResult:(QuadPayCheckoutDetails *)details
                                   completion:(void (^)(QuadPayCheckoutResult *result))completion
NS_SWIFT_NAME(startCheckoutWithResult(details:completion:));

@end

NS_ASSUME_NONNULL_END
