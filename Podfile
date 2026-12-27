platform :osx, '12.0'

target 'Magic Drumpad' do
  # Comment the next line if you're not using Swift and don't want to use dynamic frameworks
  use_frameworks!

  # Pods for Magic Drumpad
  pod 'M5MultitouchSupport'

  target 'Magic DrumpadTests' do
    inherit! :search_paths
    # Pods for testing
  end

  target 'Magic DrumpadUITests' do
    inherit! :search_paths
    # Pods for testing
  end

end

# Pods ask for macOS versions that current Xcode no longer supports, so use the platform above.
post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings.delete 'MACOSX_DEPLOYMENT_TARGET'
    end
  end
end
