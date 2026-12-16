Pod::Spec.new do |s|
  s.name						= 'QuadPaySDK'
  s.authors						= "Zip Co."
  s.version						= '1.4.0-beta.1'
  s.summary						= 'Integrate Zip (formally QuadPay) into your iOS app'
  s.homepage					= 'https://github.com/quadpay/quadpay-merchant-sdk-ios'
  s.license						= { :type => "mit", :file => "LICENSE" }
  s.source						= { :git => 'https://github.com/quadpay/quadpay-merchant-sdk-ios.git', :tag => s.version.to_s }
  s.ios.deployment_target		= '15.6'
  s.source_files				    = 'Sources/**/*.{h,m,swift}'
  s.resource_bundles        = {'QuadPaySDK' => ['Sources/QuadPaySDK/*.xcassets','Sources/QuadPaySDK/www', 'Sources/QuadPaySDK/Configuration/*.plist', 'Sources/QuadPaySDK/Font'] } 
  s.requires_arc            = true
  s.frameworks					    = 'UIKit', 'Foundation', 'Security', 'WebKit'
  s.swift_version = '5.7'
end
