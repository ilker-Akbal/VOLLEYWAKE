# Attach application source and the official pinned SwiftPM products to the exported target.
require 'xcodeproj'
require 'json'
require 'pathname'

project_path, mode, shared_path, settings_path = ARGV
settings = JSON.parse(File.read(settings_path))
project = Xcodeproj::Project.open(project_path)
target = project.targets.find { |item| item.product_type == 'com.apple.product-type.application' } or abort 'No application target'
objects = Xcodeproj::Project::Object
group = project.main_group.new_group('VOLLEYWAKE Publisher', 'PublisherSources')
ads = settings.fetch('enable_ads')
shared = Pathname.new(shared_path)
ads_source = group.new_file('VolleyAds.mm')
file = target.source_build_phase.add_file_reference(ads_source)
file.settings = {'COMPILER_FLAGS' => ads ? '-fobjc-arc -DVOLLEY_ADS=1' : '-fobjc-arc'}
target.source_build_phase.add_file_reference(group.new_file('Runtime.swift'))
# Godot already links InfoPlist.strings. Reuse that variant group, including
# its real path in the generated app, to avoid duplicate resource outputs.
localized = target.resources_build_phase.files_references.find do |ref|
  ref.is_a?(objects::PBXVariantGroup) && ref.name == 'InfoPlist.strings'
end
abort 'Godot localization resource missing' unless localized
['en','tr'].each do |lang|
  ref = localized.children.find { |child| child.name == lang }
  ref ||= localized.new_file("#{lang}.lproj/InfoPlist.strings")
  ref.name = lang
  ref.real_path.dirname.mkpath
  ref.real_path.binwrite((shared + "#{lang}.lproj/InfoPlist.strings").binread)
  project.root_object.known_regions << lang unless project.root_object.known_regions.include?(lang)
end
packages = [['FirebaseAuth','https://github.com/firebase/firebase-ios-sdk.git','12.12.0'],
            ['GoogleSignIn','https://github.com/google/GoogleSignIn-iOS.git','9.1.0']]
if (shared + 'GoogleService-Info.plist').file?
  target.resources_build_phase.add_file_reference(group.new_file('GoogleService-Info.plist'))
end
if ads
  packages += [['GoogleMobileAds','https://github.com/googleads/swift-package-manager-google-mobile-ads.git','13.13.0'],
   ['GoogleUserMessagingPlatform','https://github.com/googleads/swift-package-manager-google-user-messaging-platform.git','3.1.0']]
end
packages.each do |name,url,version|
    package = project.new(objects::XCRemoteSwiftPackageReference)
    package.repositoryURL = url
    package.requirement = {'kind' => 'exactVersion','version' => version}
    project.root_object.package_references << package
    dep = project.new(objects::XCSwiftPackageProductDependency)
    dep.package = package
    dep.product_name = name
    target.package_product_dependencies << dep
    linked = project.new(objects::PBXBuildFile)
    linked.product_ref = dep
    target.frameworks_build_phase.files << linked
end
target.add_system_framework('AppTrackingTransparency') if ads
target.add_system_framework('AuthenticationServices')
target.build_configurations.each do |config|
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
  if (shared + 'Account.entitlements').file?
    config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'PublisherSources/Account.entitlements'
  end
  config.build_settings['SWIFT_VERSION'] = '5.0'
  config.build_settings['CLANG_ENABLE_MODULES'] = 'YES'
  config.build_settings['ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES'] = 'YES'
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = settings.fetch('bundle_id')
  config.build_settings['DEVELOPMENT_TEAM'] = settings.fetch('team_id','')
  config.build_settings['MARKETING_VERSION'] = '1.0.0'
  config.build_settings['CURRENT_PROJECT_VERSION'] = settings.fetch('build_number').to_s
  if mode == 'unsigned-device'
    config.build_settings['CODE_SIGNING_ALLOWED'] = 'NO'
  elsif mode == 'distribution' && settings.key?('signing_profile_name')
    config.build_settings['CODE_SIGN_STYLE'] = 'Manual'
    config.build_settings['CODE_SIGN_IDENTITY'] = settings.fetch('signing_certificate')
    config.build_settings.delete('PROVISIONING_PROFILE')
    config.build_settings['PROVISIONING_PROFILE_SPECIFIER'] = settings.fetch('signing_profile_name')
  else
    config.build_settings['CODE_SIGN_STYLE'] = 'Automatic'
  end
end
if ['simulator','sandbox'].include?(mode)
  check = target.new_shell_script_build_phase('Development scheme archive guard')
  check.shell_script = 'if [ "$ACTION" = install ] || [ "$CONFIGURATION" = Release ]; then echo "Use the distribution project for archiving" >&2; exit 1; fi'
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(target)
scheme.set_launch_target(target)
scheme.save_as(project.path, target.name, true)
if mode == 'simulator' && settings.fetch('enable_billing')
  require 'rexml/document'
  path = project.path + "xcshareddata/xcschemes/#{target.name}.xcscheme"
  doc = REXML::Document.new(File.read(path))
  doc.elements['Scheme/LaunchAction'].add_element('StoreKitConfigurationFileReference', {'identifier'=>'../../PublisherSources/VolleyWake.storekit'})
  File.open(path,'w') { |f| doc.write(f) }
end
puts target.name
