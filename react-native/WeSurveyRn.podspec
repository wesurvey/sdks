Pod::Spec.new do |s|
  s.name             = 'WeSurveyRn'
  s.version          = '0.1.0'
  s.summary          = 'WeSurvey React Native bridge.'
  s.homepage         = 'https://github.com/wesurvey/wesurvey-react-native-sdk'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'WeSurvey' => 'opensource@wesurvey.cn' }
  s.source           = { :git => 'https://github.com/wesurvey/wesurvey-react-native-sdk.git', :tag => s.version.to_s }
  s.frameworks       = 'UIKit', 'WebKit'
  s.dependency 'React-Core'
  s.platform = :ios, '13.0'
  s.swift_version = '5.7'

  # Local monorepo dev compiles ios/SDK symlinks directly; published npm packages
  # omit ios/SDK (via package.json "files") and depend on the released WeSurvey pod.
  use_published = ENV['WESURVEY_USE_PUBLISHED_SDK'] == 'true' || !File.exist?(File.join(__dir__, 'ios/SDK/WeSurvey.swift'))
  if use_published
    s.source_files = 'ios/*.{h,m,mm,swift}'
    s.dependency 'WeSurvey', s.version.to_s
  else
    s.source_files = 'ios/**/*.{h,m,mm,swift}'
  end
end
