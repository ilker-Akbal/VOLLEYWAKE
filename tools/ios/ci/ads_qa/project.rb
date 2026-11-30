require 'xcodeproj'
project = Xcodeproj::Project.new('AdsQA.xcodeproj')
host = project.new_target(:application, 'AdsQA', :ios, '16.0')
%w[Host.mm VolleyAds.mm].each do |name|
  file = host.source_build_phase.add_file_reference(project.main_group.new_file(name))
  file.settings = {'COMPILER_FLAGS' => '-fobjc-arc -DVOLLEY_ADS=1 -DVOLLEY_ADS_QA=1'}
end
host.build_configurations.each do |config|
  config.build_settings.merge!('PRODUCT_BUNDLE_IDENTIFIER' => 'com.gerigonder.arcade.adsqa',
    'INFOPLIST_FILE' => 'Info.plist', 'ENABLE_DEBUG_DYLIB' => 'NO', 'TARGETED_DEVICE_FAMILY' => '1')
end
host.add_system_framework('AppTrackingTransparency')
[['GoogleMobileAds','https://github.com/googleads/swift-package-manager-google-mobile-ads.git','13.13.0'],
 ['GoogleUserMessagingPlatform','https://github.com/googleads/swift-package-manager-google-user-messaging-platform.git','3.1.0']].each do |name,url,version|
  package = project.new(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference)
  package.repositoryURL = url
  package.requirement = {'kind'=>'exactVersion','version'=>version}
  project.root_object.package_references << package
  product = project.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
  product.package = package
  product.product_name = name
  host.package_product_dependencies << product
  build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
  build_file.product_ref = product
  host.frameworks_build_phase.files << build_file
end
tests = project.new_target(:ui_test_bundle, 'AdConsentTests', :ios, '16.0')
tests.add_dependency(host)
tests.source_build_phase.add_file_reference(project.main_group.new_file('ConsentTests.swift'))
tests.build_configurations.each do |config|
  config.build_settings.merge!('PRODUCT_BUNDLE_IDENTIFIER'=>'com.gerigonder.arcade.adsqa.uitests',
    'GENERATE_INFOPLIST_FILE'=>'YES', 'TEST_TARGET_NAME'=>'AdsQA', 'SWIFT_VERSION'=>'5.0',
    'SWIFT_ENABLE_EXPLICIT_MODULES'=>'NO', 'ENABLE_TESTING_SEARCH_PATHS'=>'YES',
    'FRAMEWORK_SEARCH_PATHS'=>['$(SDKROOT)/Developer/Library/Frameworks','$(inherited)',
       '$(PLATFORM_DIR)/Developer/Library/Frameworks','$(PLATFORM_DIR)/Developer/Library/PrivateFrameworks'])
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(host)
scheme.add_test_target(tests)
scheme.set_launch_target(host)
scheme.save_as(project.path, 'AdsQA', true)
