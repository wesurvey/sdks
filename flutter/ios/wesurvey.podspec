Pod::Spec.new do |s|
  s.name             = 'wesurvey'
  s.version          = '0.1.0'
  s.summary          = 'WeSurvey App embed SDK Flutter plugin.'
  s.homepage         = 'https://github.com/wesurvey/wesurvey-flutter-sdk'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'WeSurvey' => 'opensource@wesurvey.cn' }
  s.source           = { :path => '.' }
  s.frameworks       = 'UIKit', 'WebKit'
  s.dependency 'Flutter'
  s.platform = :ios, '13.0'
  s.swift_version = '5.7'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }

  # Local monorepo dev compiles Classes/SDK symlinks directly; published packages
  # omit Classes/SDK (via .pubignore) and depend on the released WeSurvey pod.
  use_published = ENV['WESURVEY_USE_PUBLISHED_SDK'] == 'true' || !File.exist?(File.join(__dir__, 'Classes/SDK/WeSurvey.swift'))
  if use_published
    s.source_files = 'Classes/WeSurveyPlugin.swift'
    s.dependency 'WeSurvey', s.version.to_s
  else
    s.source_files = 'Classes/**/*'
  end
end
