# Build XCTest outside the exported project's recursive SwiftPM framework paths.
require 'xcodeproj'
project_path, app_name, bundle = ARGV
project = Xcodeproj::Project.new(project_path)
host = project.new_target(:application, app_name, :ios, '16.0')
host.source_build_phase.add_file_reference(project.main_group.new_file('Host.swift'))
host.resources_build_phase.add_file_reference(project.main_group.new_file('VolleyWake.storekit'))
host.build_configurations.each do |c|
  c.build_settings.merge!('PRODUCT_NAME'=>app_name, 'PRODUCT_BUNDLE_IDENTIFIER'=>bundle,
                          'GENERATE_INFOPLIST_FILE'=>'YES', 'SWIFT_VERSION'=>'5.0', 'ENABLE_DEBUG_DYLIB'=>'NO')
end
tests = project.new_target(:unit_test_bundle, 'ReviewStoreTests', :ios, '16.0')
tests.add_dependency(host)
tests.source_build_phase.add_file_reference(project.main_group.new_file('ReviewStoreTests.swift'))
tests.build_configurations.each do |c|
  c.build_settings.merge!(
    'PRODUCT_BUNDLE_IDENTIFIER'=>bundle+'.reviewtests', 'GENERATE_INFOPLIST_FILE'=>'YES',
    'PRODUCT_NAME'=>'ReviewStoreTests', 'SWIFT_VERSION'=>'5.0', 'SWIFT_ENABLE_EXPLICIT_MODULES'=>'NO',
    'ENABLE_TESTING_SEARCH_PATHS'=>'YES',
    'FRAMEWORK_SEARCH_PATHS'=>['$(SDKROOT)/Developer/Library/Frameworks','$(inherited)',
                               '$(PLATFORM_DIR)/Developer/Library/Frameworks','$(PLATFORM_DIR)/Developer/Library/PrivateFrameworks'],
    'TEST_HOST'=>"$(BUILT_PRODUCTS_DIR)/#{app_name}.app/#{app_name}", 'BUNDLE_LOADER'=>'$(TEST_HOST)')
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(host)
scheme.add_test_target(tests)
scheme.set_launch_target(host)
scheme.save_as(project.path, 'ReviewStoreTests', true)
