# A minimal hosted StoreKit test project. Godot's editor export has its own
# framework search paths and does not supply an XCTest project template.
require 'xcodeproj'
project = Xcodeproj::Project.new(ARGV.fetch(0))
host = project.new_target(:application, 'StoreTestHost', :ios, '16.0')
host.source_build_phase.add_file_reference(project.main_group.new_file('Host.swift'))
host.build_configurations.each do |config|
  config.build_settings.merge!('PRODUCT_NAME'=>'StoreTestHost', 'SWIFT_VERSION'=>'5.0',
      'GENERATE_INFOPLIST_FILE'=>'YES','PRODUCT_BUNDLE_IDENTIFIER'=>'com.gerigonder.arcade.storetesthost')
end
tests = project.new_target(:unit_test_bundle, 'VolleyStoreTests', :ios, '16.0')
tests.add_dependency(host)
tests.source_build_phase.add_file_reference(project.main_group.new_file('StoreLifecycleTests.swift'))
host.resources_build_phase.add_file_reference(project.main_group.new_file('VolleyWake.storekit'))
tests.build_configurations.each do |config|
  config.build_settings.merge!(
    'SWIFT_VERSION'=>'5.0','GENERATE_INFOPLIST_FILE'=>'YES','PRODUCT_NAME'=>'VolleyStoreTests',
    'PRODUCT_BUNDLE_IDENTIFIER'=>'com.gerigonder.arcade.storetesthost.tests',
    'ENABLE_TESTING_SEARCH_PATHS'=>'YES','SWIFT_ENABLE_EXPLICIT_MODULES'=>'NO',
    'FRAMEWORK_SEARCH_PATHS'=>['$(inherited)','$(PLATFORM_DIR)/Developer/Library/Frameworks','$(PLATFORM_DIR)/Developer/Library/PrivateFrameworks'],
    'TEST_HOST'=>'$(BUILT_PRODUCTS_DIR)/StoreTestHost.app/StoreTestHost','BUNDLE_LOADER'=>'$(TEST_HOST)'
  )
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(host)
scheme.add_test_target(tests)
scheme.set_launch_target(host)
scheme.doc.elements['Scheme/LaunchAction'].add_element('StoreKitConfigurationFileReference', {'identifier'=>'../../VolleyWake.storekit'})
scheme.save_as(project.path, 'VolleyStoreTests', true)
