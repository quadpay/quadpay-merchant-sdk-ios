// Re-exports the Objective-C half of the SDK when built with Swift Package Manager,
// so `import QuadPaySDK` exposes the checkout classes just like the CocoaPods build.
#if canImport(QuadPayObjC)
@_exported import QuadPayObjC
#endif
