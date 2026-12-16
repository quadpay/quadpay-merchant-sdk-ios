QuadPay iOS SDK
===

The QuadPay iOS SDK enables you to offer buy-now-pay-later functionality in your iOS app!

Installation
===

<strong> Swift Package Manager (recommended) </strong>

The SDK is distributed as a Swift package. It requires iOS 15.6+.

**Add the dependency in Xcode**

1. Open your app project, then choose **File → Add Package Dependencies…**
2. Enter `https://github.com/quadpay/quadpay-merchant-sdk-ios` in the search box.
3. Pick a **Dependency Rule**:
   - **Up to Next Major Version** for a normal release, e.g. from `1.4.0`.
   - **Exact Version** for a pre-release such as `1.4.0-beta.1`. Pre-releases are ignored by "Up to Next Major".
   - **Branch** (e.g. `testing-SPM`) to try unreleased work on a branch.
4. Click **Add Package**, then tick the **QuadPaySDK** product for your app target and click **Add Package** again.
   If you skip this step, `import QuadPaySDK` fails with "unable to resolve module dependency". In that case add it under **your target → General → Frameworks, Libraries, and Embedded Content → +**.

**Add the dependency in `Package.swift`**

```swift
dependencies: [
    .package(url: "https://github.com/quadpay/quadpay-merchant-sdk-ios", from: "1.4.0")
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "QuadPaySDK", package: "quadpay-merchant-sdk-ios")
    ])
]
```

**Using the SDK**

```swift
import QuadPaySDK      // Swift: widgets and the checkout classes
```
```objc
@import QuadPayObjC;   // Objective-C: checkout classes
```

**Update, change or remove the dependency**

- **Update to a newer version:** **File → Packages → Update to Latest Package Versions**.
- **Change the version or branch:** select your project → **Package Dependencies** tab → select `quadpay-merchant-sdk-ios` → change the **Dependency Rule**.
- **Remove it:** select your project → **Package Dependencies** tab → select `quadpay-merchant-sdk-ios` → click **−**. Then also remove `QuadPaySDK` from **your target → General → Frameworks, Libraries, and Embedded Content** if it is still listed.
- **Stuck on an old version or the version list is empty:** **File → Packages → Reset Package Caches**, then **Resolve Package Versions**.
- **Local development:** use **Add Local…** in the Add Package dialog and pick this repo's folder. Xcode will not let you add the same package by URL while a local reference to it exists, so remove the local one first.

<strong> CocoaPods (legacy) </strong>

CocoaPods trunk is deprecated, so new integrations should use Swift Package Manager. The podspec is still kept in this repo.

```ruby
pod 'QuadPaySDK'
```

For Objective-C, a pod build still exposes `#import <QuadPaySDK/QuadPaySDK.h>`. Swift Package Manager builds use `@import QuadPayObjC;` instead.

Repository layout
===

```
Package.swift                 Swift package manifest (two targets, one QuadPaySDK product)
Sources/QuadPayObjC/          Objective-C: checkout view controllers, models, gateway messages
Sources/QuadPayObjC/include/  Public Objective-C headers (and the QuadPayObjC.h umbrella header)
Sources/QuadPaySDK/           Swift: payment widgets, config, networking, assets, fonts, www
QuadPaySDK.podspec            Legacy CocoaPods spec
Example/                      Demo app (consumes the package through SPM)
```

If you add a new public Objective-C header, put it in `Sources/QuadPayObjC/include/` **and** import it in `QuadPayObjC.h`, otherwise Xcode warns that the umbrella header does not include it. A new Swift resource (image, plist, font) goes in `Sources/QuadPaySDK/` and, if it is not already covered, needs an entry in the `resources:` list in `Package.swift`.

Publishing a new version
===

With Swift Package Manager a release is just a Git tag. There is no registry and no `pod trunk push`.
The tag name is the version, with no `v` prefix (e.g. `1.4.0`, `1.4.0-beta.1`).

1. Make sure your changes are committed and pushed, and that the package builds.
2. Update `s.version` in `QuadPaySDK.podspec` to the same version. The podspec uses the version as its tag, so it must match the tag exactly.
3. Commit that change.
4. Create and push the tag.

**Release from `master`** (stable version)

```bash
git checkout master
git pull
# merge your work first, then:
git tag 1.4.0
git push origin 1.4.0
```

**Release from a branch** (pre-release / testing)

A tag can point at a commit on any branch. Use a pre-release suffix so that "Up to Next Major" consumers do not pick it up.

```bash
git checkout my-branch
git tag 1.4.0-beta.1
git push origin 1.4.0-beta.1
```

You can also test a branch without any tag by using the **Branch** dependency rule in Xcode.

**Rules and tips**

- Version numbers are sorted by semver. A stray higher tag (for example `2.0.1` from an unrelated branch) becomes the "latest" for everyone, so keep tags on one line of history.
- Do not move or re-use a tag that has been pushed, because Xcode and SPM cache the commit it pointed to. Publish a new version instead (`1.4.0-beta.2`).
- Delete a mistaken tag with `git tag -d <tag>` and `git push origin --delete <tag>`. Only do this if nobody has used it.
- After pushing, check the tag on GitHub, then in a test app use **Exact Version** and the new tag.
- If you also publish through CocoaPods (legacy): `pod lib lint QuadPaySDK.podspec`, then `pod trunk push QuadPaySDK.podspec`.

Integration documentation
===
Please find integration documentation at [https://docs.us.zip.co/docs/mobile-sdk-ios](https://docs.us.zip.co/docs/mobile-sdk-ios).

Storing Secrets in SDK
===
Please review the documentation [here](./docs/KEYS.md) to learn more about storing secrets in the SDK.

Example
===
This repo also contains a demo app at `./Example` to show a basic implementation of the QuadPay SDK. It consumes the SDK through Swift Package Manager, so open `Example/SDKDemo.xcworkspace` (no `pod install` is needed) and make sure the `QuadPaySDK` package product is linked to the `SDKDemo` target.
