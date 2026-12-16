//
//  QuadPayCheckoutResultParser.m
//  QuadPaySDK
//
//  Copyright © 2026 QuadPay. All rights reserved.
//

#import "QuadPayCheckoutResultParser.h"

static NSString *const QPMessageTypeResult = @"VirtualCheckoutResultMessage";
static NSString *const QPMessageTypeError = @"CheckoutErrorMessage";
static NSString *const QPMessageTypeCancelled = @"CheckoutCancelledMessage";
static NSString *const QPResultTypeSuccess = @"checkout.success";
static NSString *const QPResultTypeError = @"checkout.error";
static NSString *const QPPaymentTypeTokenized = @"tokenized";
static NSString *const QPPaymentTypeRawCard = @"raw_card";

#pragma mark - Value helpers

static NSString *_Nullable QPString(id _Nullable value) {
    return [value isKindOfClass:[NSString class]] ? value : nil;
}

static NSString *_Nullable QPNonEmptyString(id _Nullable value) {
    NSString *string = QPString(value);
    return string.length > 0 ? string : nil;
}

static NSDictionary *_Nullable QPDictionary(id _Nullable value) {
    return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

/// A JSON number that isn't a boolean.
static NSNumber *_Nullable QPNumber(id _Nullable value) {
    if (![value isKindOfClass:[NSNumber class]] || CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) {
        return nil;
    }
    return value;
}

static BOOL QPIsNullOrAbsent(id _Nullable value) {
    return value == nil || value == [NSNull null];
}

/// YES when `string` is `minLength` to `maxLength` ASCII digits.
static BOOL QPIsDigits(NSString *_Nullable string, NSUInteger minLength, NSUInteger maxLength) {
    if (string.length < minLength || string.length > maxLength) {
        return NO;
    }
    for (NSUInteger i = 0; i < string.length; i++) {
        unichar c = [string characterAtIndex:i];
        if (c < '0' || c > '9') {
            return NO;
        }
    }
    return YES;
}

/// For fields typed `object | null`. Sets `*object` to the object, or nil when the value is null or absent.
/// Returns NO when the value is anything else.
static BOOL QPOptionalDictionary(id _Nullable value, NSDictionary *_Nullable *_Nonnull object) {
    *object = QPDictionary(value);
    return *object != nil || QPIsNullOrAbsent(value);
}

/// Copies `keys` from `fields`, using an empty string for any value that is null, missing or not a string.
/// The existing cardholder and customer models declare every field non-null, and their initializers assert on missing values.
static NSDictionary<NSString *, NSString *> *QPStringFields(NSDictionary *fields, NSArray<NSString *> *keys) {
    NSMutableDictionary<NSString *, NSString *> *result = [NSMutableDictionary dictionaryWithCapacity:keys.count];
    for (NSString *key in keys) {
        result[key] = QPString(fields[key]) ?: @"";
    }
    return result;
}

#pragma mark - Parser

@implementation QuadPayCheckoutResultParser

+ (nullable QuadPayCheckoutResult *)resultFromMessage:(nullable id)body forCheckoutId:(NSString *)checkoutId {
    if (checkoutId.length == 0) {
        return nil;
    }
    NSDictionary *message = QPDictionary(body);
    id messageType = message[@"messageType"];
    if ([QPMessageTypeCancelled isEqual:messageType]) {
        return [QuadPayCheckoutResult cancelledWithCheckoutId:checkoutId];
    }
    if (![QPMessageTypeResult isEqual:messageType] && ![QPMessageTypeError isEqual:messageType]) {
        return nil;
    }
    NSDictionary *payload = QPDictionary(message[@"message"]);
    if (![checkoutId isEqual:payload[@"checkoutId"]]) {
        return nil;
    }
    return [self resultFromPayload:payload checkoutId:checkoutId];
}

+ (QuadPayCheckoutResult *)resultFromPayload:(NSDictionary *)payload checkoutId:(NSString *)checkoutId {
    QuadPayCheckoutResult *result = nil;
    if ([@2 isEqual:payload[@"schemaVersion"]]) {
        if ([QPResultTypeSuccess isEqual:payload[@"type"]]) {
            result = [self successFromPayload:payload checkoutId:checkoutId];
        } else if ([QPResultTypeError isEqual:payload[@"type"]]) {
            result = [self failureFromPayload:payload checkoutId:checkoutId];
        }
    }
    if (result == nil) {
        QuadPayCheckoutError *error = [[QuadPayCheckoutError alloc] initWithCode:QuadPayCheckoutErrorCodeInvalidResult];
        result = [QuadPayCheckoutResult failureWithCheckoutId:checkoutId orderId:QPNonEmptyString(payload[@"orderId"]) error:error];
    }
    return result;
}

+ (nullable QuadPayCheckoutResult *)successFromPayload:(NSDictionary *)payload checkoutId:(NSString *)checkoutId {
    NSString *orderId = QPNonEmptyString(payload[@"orderId"]);
    QuadPayCheckoutPayment *payment = [self paymentFromValue:payload[@"payment"]];
    NSDictionary *cardholderFields = nil;
    NSDictionary *customerFields = nil;
    if (orderId == nil || payment == nil
        || !QPOptionalDictionary(payload[@"cardholder"], &cardholderFields)
        || !QPOptionalDictionary(payload[@"customer"], &customerFields)) {
        return nil;
    }

    NSArray *cardholderKeys = @[@"name", @"firstName", @"lastName", @"address1", @"address2",
                                @"city", @"state", @"postalCode", @"country"];
    NSArray *customerKeys = @[@"firstName", @"lastName", @"address1", @"address2", @"city",
                              @"state", @"postalCode", @"country", @"email", @"phoneNumber"];
    QuadPayCardholder *cardholder = cardholderFields
        ? [[QuadPayCardholder alloc] initWithDict:QPStringFields(cardholderFields, cardholderKeys)]
        : nil;
    QuadPayCustomer *customer = customerFields
        ? [[QuadPayCustomer alloc] initWithDict:QPStringFields(customerFields, customerKeys)]
        : nil;

    return [QuadPayCheckoutResult successWithCheckoutId:checkoutId orderId:orderId payment:payment
                                             cardholder:cardholder customer:customer];
}

+ (nullable QuadPayCheckoutResult *)failureFromPayload:(NSDictionary *)payload checkoutId:(NSString *)checkoutId {
    NSDictionary *errorFields = QPDictionary(payload[@"error"]);
    NSString *code = QPNonEmptyString(errorFields[@"code"]);
    if (code == nil) {
        return nil;
    }
    NSString *message = QPNonEmptyString(errorFields[@"message"]);
    QuadPayCheckoutError *error = message
        ? [[QuadPayCheckoutError alloc] initWithCode:code message:message]
        : [[QuadPayCheckoutError alloc] initWithCode:code];
    return [QuadPayCheckoutResult failureWithCheckoutId:checkoutId orderId:QPNonEmptyString(payload[@"orderId"]) error:error];
}

+ (nullable QuadPayCheckoutPayment *)paymentFromValue:(nullable id)value {
    NSDictionary *payment = QPDictionary(value);
    if ([QPPaymentTypeTokenized isEqual:payment[@"type"]]) {
        QuadPayTokenizedPayment *tokenized = [self tokenizedPaymentFromFields:payment];
        return tokenized ? [[QuadPayCheckoutPayment alloc] initWithTokenizedPayment:tokenized] : nil;
    }
    if ([QPPaymentTypeRawCard isEqual:payment[@"type"]]) {
        QuadPayCard *card = [self cardFromValue:payment[@"card"]];
        return card ? [[QuadPayCheckoutPayment alloc] initWithCard:card] : nil;
    }
    return nil;
}

+ (nullable QuadPayTokenizedPayment *)tokenizedPaymentFromFields:(NSDictionary *)fields {
    NSString *provider = QPNonEmptyString(fields[@"provider"]);
    NSString *token = QPNonEmptyString(fields[@"token"]);
    NSString *expiryMonth = QPString(fields[@"expiryMonth"]);
    NSString *expiryYear = QPString(fields[@"expiryYear"]);
    NSString *brand = QPString(fields[@"brand"]);
    NSString *last4 = QPString(fields[@"last4"]);
    id cvcValue = fields[@"cvc"];

    BOOL valid = provider != nil && token != nil && brand != nil
        && QPIsDigits(expiryMonth, 2, 2) && expiryMonth.integerValue >= 1 && expiryMonth.integerValue <= 12
        && QPIsDigits(expiryYear, 4, 4)
        && QPIsDigits(last4, 4, 4)
        && (QPIsNullOrAbsent(cvcValue) || QPIsDigits(QPString(cvcValue), 3, 4));
    if (!valid) {
        return nil;
    }
    return [[QuadPayTokenizedPayment alloc] initWithProvider:provider token:token expiryMonth:expiryMonth
                                                  expiryYear:expiryYear brand:brand last4:last4 cvc:QPString(cvcValue)];
}

/// The existing raw card shape, with expiry month and year as numbers.
+ (nullable QuadPayCard *)cardFromValue:(nullable id)value {
    NSDictionary *fields = QPDictionary(value);
    NSString *number = QPNonEmptyString(fields[@"number"]);
    NSString *cvc = QPNonEmptyString(fields[@"cvc"]);
    NSString *brand = QPString(fields[@"brand"]);
    NSNumber *expirationMonth = QPNumber(fields[@"expirationMonth"]);
    NSNumber *expirationYear = QPNumber(fields[@"expirationYear"]);
    if (number == nil || cvc == nil || brand == nil || expirationMonth == nil || expirationYear == nil) {
        return nil;
    }
    return [[QuadPayCard alloc] initWithDict:@{
        @"number": number,
        @"cvc": cvc,
        @"brand": brand,
        @"expirationMonth": expirationMonth,
        @"expirationYear": expirationYear,
    }];
}

@end
