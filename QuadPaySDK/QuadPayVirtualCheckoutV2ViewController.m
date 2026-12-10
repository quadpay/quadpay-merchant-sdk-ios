//
//  QuadPayVirtualCheckoutV2ViewController.m
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import "QuadPayVirtualCheckoutV2ViewController.h"
#import "QuadPayCheckoutResultParser.h"
#import "QuadPayURLBuilder.h"

/// Zip domains whose pages may end an attempt, along with the gateway host the attempt started on.
/// Checkout moves between Zip hosts, and the callback page's host isn't guaranteed to match the one we load.
static NSArray<NSString *> *QPTrustedDomains(void) {
    return @[@"zip.co", @"quadpay.com", @"quadpay.xyz"];
}

@interface QuadPayVirtualCheckoutV2ViewController () <WKScriptMessageHandler>

@property (nonatomic, copy, readwrite) NSString *checkoutId;
@property (nonatomic, strong) QuadPayCheckoutDetails *details;
@property (nonatomic, copy, nullable) void (^completion)(QuadPayCheckoutResult *result);
@property (nonatomic, copy, nullable) NSString *gatewayHost;
@property (nonatomic) BOOL detailsInvalid;
@property (nonatomic) BOOL finished;

@end

@implementation QuadPayVirtualCheckoutV2ViewController

+ (UINavigationController *)navigationControllerWithDetails:(QuadPayCheckoutDetails *)details
                                                 completion:(void (^)(QuadPayCheckoutResult *))completion {
    QuadPayVirtualCheckoutV2ViewController *checkout = [[self alloc] initWithDetails:details completion:completion];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:checkout];
    // A swipe would end checkout without the shopper choosing to; Close is the way out.
    navigation.modalInPresentation = YES;
    return navigation;
}

- (instancetype)initWithDetails:(QuadPayCheckoutDetails *)details
                     completion:(void (^)(QuadPayCheckoutResult *))completion {
    if (self = [super initWithNibName:nil bundle:nil]) {
        _checkoutId = [[NSUUID UUID].UUIDString lowercaseString];
        _details = details;
        _completion = [completion copy];
    }
    return self;
}

#pragma mark - Lifecycle

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Close"
                                                                              style:UIBarButtonItemStyleDone
                                                                             target:self
                                                                             action:@selector(close)];
#if DEBUG
    if (@available(iOS 16.4, *)) {
        self.webView.inspectable = YES; // Lets Safari's Web Inspector attach while testing.
    }
#endif
    NSURL *url = [QuadPayURLBuilder buildVirtualCheckoutV2URL:self.details checkoutId:self.checkoutId];
    if (url == nil) {
        NSLog(@"QuadPay: can't start checkout. Call -[QuadPay initialize:environment:locale:] first, "
              "and pass a merchantReference and an amount above zero.");
        self.detailsInvalid = YES; // Reported once the screen is up, so there's something to dismiss.
        return;
    }
    self.gatewayHost = url.host;
    [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.detailsInvalid) {
        [self finishWithErrorCode:QuadPayCheckoutErrorCodeCheckoutFailed];
    }
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    // Dismissed by something other than this attempt finishing, for example by the app.
    if (self.isBeingDismissed || self.navigationController.isBeingDismissed || self.isMovingFromParentViewController) {
        [self finishWithResult:[QuadPayCheckoutResult cancelledWithCheckoutId:self.checkoutId]];
    }
}

- (void)close {
    [self finishWithResult:[QuadPayCheckoutResult cancelledWithCheckoutId:self.checkoutId]];
}

#pragma mark - Messages

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    WKSecurityOrigin *origin = message.frameInfo.securityOrigin;
    [self handleScriptMessageBody:message.body
                    fromMainFrame:message.frameInfo.isMainFrame
                         protocol:origin.protocol
                             host:origin.host];
}

- (void)handleScriptMessageBody:(id)body fromMainFrame:(BOOL)isMainFrame protocol:(NSString *)protocol host:(NSString *)host {
    if (self.finished) {
        return;
    }
    if (!isMainFrame || ![self isTrustedProtocol:protocol host:host]) {
#if DEBUG
        NSLog(@"QuadPay: ignored a message from %@://%@ (%@)", protocol, host, isMainFrame ? @"main frame" : @"subframe");
#endif
        return;
    }
    QuadPayCheckoutResult *result = [QuadPayCheckoutResultParser resultFromMessage:body forCheckoutId:self.checkoutId];
    if (result == nil) {
#if DEBUG
        id messageType = [body isKindOfClass:[NSDictionary class]] ? body[@"messageType"] : nil;
        NSLog(@"QuadPay: ignored a %@ that doesn't end this checkout", messageType ?: @"message");
#endif
        return;
    }
    [self finishWithResult:result];
}

- (BOOL)isTrustedProtocol:(NSString *)protocol host:(NSString *)host {
    if (![protocol.lowercaseString isEqualToString:@"https"] || host.length == 0) {
        return NO;
    }
    NSString *lowercaseHost = host.lowercaseString;
    if (self.gatewayHost && [lowercaseHost isEqualToString:self.gatewayHost.lowercaseString]) {
        return YES;
    }
    for (NSString *domain in QPTrustedDomains()) {
        if ([lowercaseHost isEqualToString:domain] || [lowercaseHost hasSuffix:[@"." stringByAppendingString:domain]]) {
            return YES;
        }
    }
    return NO;
}

#pragma mark - Navigation

- (void)webView:(WKWebView *)webView
decidePolicyForNavigationResponse:(WKNavigationResponse *)navigationResponse
decisionHandler:(void (^)(WKNavigationResponsePolicy))decisionHandler {
    NSInteger statusCode = [navigationResponse.response isKindOfClass:[NSHTTPURLResponse class]]
        ? ((NSHTTPURLResponse *)navigationResponse.response).statusCode
        : 200;
    BOOL load = !navigationResponse.isForMainFrame || [self shouldLoadMainFrameResponseWithStatusCode:statusCode];
    decisionHandler(load ? WKNavigationResponsePolicyAllow : WKNavigationResponsePolicyCancel);
}

- (BOOL)shouldLoadMainFrameResponseWithStatusCode:(NSInteger)statusCode {
    if (statusCode >= 200 && statusCode <= 299) {
        return YES;
    }
#if DEBUG
    NSLog(@"QuadPay: checkout page returned HTTP %ld", (long)statusCode);
#endif
    [self finishWithErrorCode:QuadPayCheckoutErrorCodeCheckoutFailed];
    return NO;
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    [self handleNavigationError:error];
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    [self handleNavigationError:error];
}

- (void)handleNavigationError:(NSError *)error {
    // Cancelled loads, including ones a policy decision stopped, aren't failures.
    BOOL cancelled = ([error.domain isEqualToString:NSURLErrorDomain] && error.code == NSURLErrorCancelled)
        || ([error.domain isEqualToString:@"WebKitErrorDomain"] && error.code == 102);
    if (cancelled) {
        return;
    }
#if DEBUG
    NSLog(@"QuadPay: checkout page failed to load (%@ %ld)", error.domain, (long)error.code);
#endif
    [self finishWithErrorCode:QuadPayCheckoutErrorCodeCheckoutFailed];
}

- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView {
    // The page is gone and would show blank, so don't leave the shopper on it.
    [self finishWithErrorCode:QuadPayCheckoutErrorCodeCheckoutFailed];
}

// Links the shopper taps, and pages opened in a new window, open outside checkout, as in v1.
- (WKWebView *)webView:(WKWebView *)webView
createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration
   forNavigationAction:(WKNavigationAction *)navigationAction
        windowFeatures:(WKWindowFeatures *)windowFeatures {
    [self openExternally:navigationAction.request.URL];
    return nil;
}

- (void)webView:(WKWebView *)webView
decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    BOOL tappedLink = navigationAction.navigationType == WKNavigationTypeLinkActivated;
    if (tappedLink && [self openExternally:navigationAction.request.URL]) {
        decisionHandler(WKNavigationActionPolicyCancel);
        return;
    }
    decisionHandler(WKNavigationActionPolicyAllow);
}

- (BOOL)openExternally:(nullable NSURL *)url {
    if (url == nil || ![[UIApplication sharedApplication] canOpenURL:url]) {
        return NO;
    }
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    return YES;
}

#pragma mark - Finishing

- (void)finishWithErrorCode:(QuadPayCheckoutErrorCode)code {
    QuadPayCheckoutError *error = [[QuadPayCheckoutError alloc] initWithCode:code];
    [self finishWithResult:[QuadPayCheckoutResult failureWithCheckoutId:self.checkoutId orderId:nil error:error]];
}

- (void)finishWithResult:(QuadPayCheckoutResult *)result {
    if (self.finished) {
        return;
    }
    self.finished = YES;
    void (^completion)(QuadPayCheckoutResult *) = self.completion;
    self.completion = nil;

    // Stop the page and stop listening. Removing the handler also lets this controller be released.
    [self.webView stopLoading];
    [self.webView.configuration.userContentController removeScriptMessageHandlerForName:@"quadpay"];
#if DEBUG
    NSLog(@"QuadPay: checkout %@ ended: %@", result.checkoutId, result.error.code ?: @"success");
#endif

    void (^deliver)(void) = ^{
        if (completion) {
            completion(result);
        }
    };
    UIViewController *presented = self.navigationController ?: self;
    if (presented.presentingViewController != nil && !presented.isBeingDismissed) {
        [presented.presentingViewController dismissViewControllerAnimated:YES completion:deliver];
    } else {
        dispatch_async(dispatch_get_main_queue(), deliver);
    }
}

@end
