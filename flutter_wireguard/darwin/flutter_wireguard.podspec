Pod::Spec.new do |s|
  s.name             = 'flutter_wireguard'
  s.version          = '0.2.2'
  s.summary          = 'Native WireGuard tunnel lifecycle and DēGlitch underlay probe bridge.'
  s.description      = 'Shared iOS/macOS Network Extension manager bridge for the DēGlitch WireGuard plugin.'
  s.homepage         = 'https://github.com/pedramktb/flutter-wireguard'
  s.license          = { :type => 'MIT' }
  s.author           = { 'DēGlitch' => 'support@deglitch.app' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'
  s.ios.deployment_target = '13.0'
  s.osx.deployment_target = '10.15'
  s.swift_version = '5.9'
  s.frameworks = 'Network', 'NetworkExtension', 'Security'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
