require 'xcodeproj'

project = Xcodeproj::Project.open(ARGV.fetch(0))
host = project.targets.find { |t| t.product_type == 'com.apple.product-type.application' }
group = project.main_group.groups.find { |g| g.path == 'PublisherSources' }
host.resources_build_phase.add_file_reference(group.new_file('VolleyWake.storekit'))
tests = project.new_target(:unit_test_bundle, 'ReviewStoreTests', :ios, '16.0')
tests.add_dependency(host)
tests.source_build_phase.add_file_reference(group.new_file('ReviewStoreTests.swift'))
tests.build_configurations.each do |c|
  c.build_settings.merge!(
    'PRODUCT_BUNDLE_IDENTIFIER'=>'com.gerigonder.arcade.verification.reviewtests',
    'GENERATE_INFOPLIST_FILE'=>'YES','PRODUCT_NAME'=>'ReviewStoreTests','SWIFT_VERSION'=>'5.0',
    'SWIFT_ENABLE_EXPLICIT_MODULES'=>'NO','ENABLE_TESTING_SEARCH_PATHS'=>'YES',
    'FRAMEWORK_SEARCH_PATHS'=>['$(inherited)','$(PLATFORM_DIR)/Developer/Library/Frameworks','$(PLATFORM_DIR)/Developer/Library/PrivateFrameworks'],
    'TEST_HOST'=>"$(BUILT_PRODUCTS_DIR)/#{host.product_reference.path}/#{host.product_reference.path.delete_suffix('.app')}",
    'BUNDLE_LOADER'=>'$(TEST_HOST)')
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(host)
scheme.add_test_target(tests)
scheme.set_launch_target(host)
scheme.save_as(project.path, 'ReviewStoreTests', true)
