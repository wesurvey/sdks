Pod::Spec.new do |s|
  s.name             = 'WeSurvey'
  s.version          = '0.1.0'
  s.summary          = 'WeSurvey App embed SDK for iOS.'
  s.homepage         = 'https://github.com/wesurvey/wesurvey-ios-sdk'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'WeSurvey' => 'opensource@wesurvey.cn' }
  s.source           = { :git => 'https://github.com/wesurvey/wesurvey-ios-sdk.git', :tag => s.version.to_s }
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.7'
  s.source_files     = 'Sources/WeSurvey/**/*.swift'
  s.frameworks       = 'UIKit', 'WebKit'
end
