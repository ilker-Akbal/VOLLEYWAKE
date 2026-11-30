# Exercise the publisher project postprocessor without a signing identity or Apple SDK.
# bundle exec ruby tests/ios_project_contract.rb
require 'xcodeproj'
require 'tmpdir'
require 'json'
require 'fileutils'
require 'rbconfig'
require 'rexml/document'

root = File.expand_path('..', __dir__)
Dir.mktmpdir do |tmp|
  ['simulator', 'sandbox', 'distribution'].each do |mode|
    dir = File.join(tmp, mode)
    shared = File.join(dir, 'PublisherSources')
    FileUtils.mkdir_p(shared)
    project = Xcodeproj::Project.new(File.join(dir, 'Game.xcodeproj'))
    target = project.new_target(:application, 'Game', :ios, '16.0')
    group = project.main_group.new_group('Supporting Files', 'Game')
    localized = project.new(Xcodeproj::Project::Object::PBXVariantGroup)
    localized.name = 'InfoPlist.strings'
    localized.source_tree = '<group>'
    group.children << localized
    localized.new_file('en.lproj/InfoPlist.strings').name = 'en'
    target.resources_build_phase.add_file_reference(localized)
    project.save
    ['en', 'tr'].each { |lang| FileUtils.cp_r(File.join(root, 'tools/ios', "#{lang}.lproj"), shared) }
    settings = File.join(dir, 'settings.json')
    File.write(settings, JSON.generate({'enable_ads'=> mode != 'sandbox', 'enable_billing'=>true,
                                        'bundle_id'=>'invalid.fixture.contract','team_id'=>'','build_number'=>13}))
    system(RbConfig.ruby, File.join(root,'tools/ios/configure.rb'), project.path.to_s, mode, shared, settings, exception: true)
    reopened = Xcodeproj::Project.open(project.path)
    app = reopened.targets.first
    strings = app.resources_build_phase.files_references.select { |ref| ref.name == 'InfoPlist.strings' }
    raise 'Duplicate or missing localization group' unless strings.size == 1
    raise 'Missing localized file' unless strings.first.children.map(&:name).sort == ['en','tr'] && strings.first.children.all? { |f| f.real_path.file? }
    raise 'Package linkage mismatch' unless app.package_product_dependencies.size == (mode == 'sandbox' ? 0 : 2)
    raise 'Archive guard mismatch' unless app.shell_script_build_phases.any? { |p| p.name == 'Development scheme archive guard' } == (mode != 'distribution')
    scheme = REXML::Document.new(File.read(project.path + 'xcshareddata/xcschemes/Game.xcscheme'))
    raise 'Wrong StoreKit scheme' unless !!scheme.elements['Scheme/LaunchAction/StoreKitConfigurationFileReference'] == (mode == 'simulator')
  end
end
puts 'Three Xcode project configuration contracts passed'
