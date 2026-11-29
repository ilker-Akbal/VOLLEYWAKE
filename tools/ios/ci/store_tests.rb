# Add an XCTest target to the generated Simulator verification project only.
require 'xcodeproj'
project_path, host_path, executable = ARGV
project = Xcodeproj::Project.open(project_path)
host = project.targets.find { |target| target.product_type == 'com.apple.product-type.application' }
tests = project.new_target(:unit_test_bundle, 'VolleyStoreTests', :ios, '16.0')
tests.add_dependency(host)
group = project.main_group.new_group('Store tests', 'StoreTests')
tests.source_build_phase.add_file_reference(group.new_file('StoreLifecycleTests.swift'))
tests.resources_build_phase.add_file_reference(group.new_file('VolleyWake.storekit'))
tests.build_configurations.each do |config|
  config.build_settings.merge!(
    'SWIFT_VERSION' => '5.0', 'GENERATE_INFOPLIST_FILE' => 'YES',
    'PRODUCT_NAME' => 'VolleyStoreTests', 'PRODUCT_MODULE_NAME' => 'VolleyStoreTests',
    'EXECUTABLE_NAME' => 'VolleyStoreTests', 'WRAPPER_EXTENSION' => 'xctest',
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.gerigonder.arcade.verification.storetests',
    'TEST_HOST' => "$(BUILT_PRODUCTS_DIR)/#{host_path}/#{executable}",
    'BUNDLE_LOADER' => '$(TEST_HOST)'
  )
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(host)
scheme.add_test_target(tests)
scheme.set_launch_target(host)
scheme.save_as(project.path, 'VolleyStoreTests', true)
