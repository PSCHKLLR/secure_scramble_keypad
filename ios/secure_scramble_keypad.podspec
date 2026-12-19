#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint secure_scramble_keypad.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'secure_scramble_keypad'
  s.version          = '0.1.0-beta.1'
  s.summary          = 'A secure, randomized PIN keypad plugin for Flutter with native screen-privacy protection.'
  s.description      = <<-DESC
A secure, randomized PIN keypad plugin for Flutter with native screen-privacy protection.
                       DESC
  s.homepage = 'https://github.com/PSCHKLLR/secure_scramble_keypad'
  s.license = { :type => 'MIT', :file => '../LICENSE' }
  s.author = 'Muhammad Ridwan (PSCHKLLR)'
  s.source           = { :path => '.' }
  s.source_files = 'secure_scramble_keypad/Sources/secure_scramble_keypad/**/*.swift'
  s.resource_bundles = {
    'secure_scramble_keypad_privacy' => [
      'secure_scramble_keypad/Sources/secure_scramble_keypad/PrivacyInfo.xcprivacy'
    ]
  }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'secure_scramble_keypad_privacy' => ['secure_scramble_keypad/Sources/secure_scramble_keypad/PrivacyInfo.xcprivacy']}
end
