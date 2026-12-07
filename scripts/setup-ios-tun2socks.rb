#!/usr/bin/env ruby
# Add the MIT-licensed Tun2SocksKit Swift package to the Packet Tunnel target.
# This is an experimental iOS packet adapter, not an already tested VPN.
require 'xcodeproj'

project_path = File.expand_path('../app/ios/Runner.xcodeproj', __dir__)
project = Xcodeproj::Project.open(project_path)
extension = project.targets.find { |target| target.name == 'AkadPacketTunnel' }
abort('Run setup-ios-packet-tunnel.rb first') unless extension

url = 'https://github.com/EbrahimTahernejad/Tun2SocksKit.git'
package = project.root_object.package_references.find do |reference|
  reference.is_a?(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference) && reference.repositoryURL == url
end
unless package
  package = project.new(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference)
  package.repositoryURL = url
  package.requirement = { 'kind' => 'branch', 'branch' => 'main' }
  project.root_object.package_references << package
end

dependency = extension.package_product_dependencies.find do |item|
  item.product_name == 'Tun2SocksKit'
end
unless dependency
  dependency = project.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
  dependency.package = package
  dependency.product_name = 'Tun2SocksKit'
  extension.package_product_dependencies << dependency
end

unless extension.frameworks_build_phase.files.any? { |file| file.product_ref == dependency }
  item = project.new(Xcodeproj::Project::Object::PBXBuildFile)
  item.product_ref = dependency
  extension.frameworks_build_phase.files << item
end

group = project.main_group.find_subpath('AkadPacketTunnel', true)
group.path = 'AkadPacketTunnel'
source = group.files.find { |file| file.path == 'Tun2SocksAdapter.swift' } ||
         group.new_file('Tun2SocksAdapter.swift')
unless extension.source_build_phase.files_references.include?(source)
  extension.source_build_phase.add_file_reference(source)
end

project.save
puts 'Tun2SocksKit Swift package is linked to AkadPacketTunnel.'
