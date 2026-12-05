import __NAME__UI
import AUv3Component
import AUv3Shared
import Combine
import CoreAudioKit
import os
import SwiftUI

/**
 Custom factory for creating the AUv3 SwifUI view for the audio unit kernel.
 */
@MainActor
struct ViewControllerFactory: HostingControllerFactory {

  /**
   Custom factory for creating the SwiftUI view of the audio unit. Satisfies the `HostingControllerFactory` requirement.

   - parameter audioUnit: the audio unit to install
   - returns: the view controller that is hosting the SwiftUI view of the audio unit
   */
  static func make(audioUnit: AudioUnitAdapter) -> AUv3HostingController<AUMainView> {
    guard let parameterTree = audioUnit.parameterTree,
          let gain = parameterTree.parameter(withAddress: __NAME___ParameterAddress.gain.rawValue)
    else {
      fatalError("failed to get gain parameter")
    }
    let host = AUv3HostingController(rootView: AUMainView(gain: gain) { [weak audioUnit] in
      audioUnit?.clearCurrentPresetIfFactoryPreset()
    })
#if os(macOS)
    // By default the hosting view adds constraints for the ideal size of its content. AUMainView adapts to whatever
    // space it is given, so its ideal size is tiny, and those constraints cause the view to hug its content instead of
    // filling the space offered by the host. Without them, the view fills the host's area and centers its controls.
    host.sizingOptions = []
#endif
    return host
  }
}

/**
 View controller for the AUv3 view. NOTE: this class name *must* match the value found in the `Factory Function` element
 in the AUv3 Info.plist definition. If not, the AUv3 will not render.
 */
@MainActor
class AudioUnitViewController: AudioUnitViewControllerBase<ViewControllerFactory>, AUAudioUnitFactory {

  override func viewDidLoad() {
    super.viewDidLoad()
    // The audio unit can be installed before the view is loaded. Reassigning it lets the base controller configure its
    // SwiftUI view in that case.
    if let audioUnit {
      self.audioUnit = audioUnit
    }
  }

  /**
   Entry point for creating a new AUv3 component. Satisfies `AUAudioUnitFactory` protocol requirement.

   - parameter componentDescription: specification of the AUv3 component to create
   - returns: new AUAudioUnit instance
   */
  nonisolated public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
    let bundle = Bundle(for: Self.self)
    return installAudioUnit(
      try AudioUnitAdapterFactory.create(
        componentDescription: componentDescription,
        parameters: Parameters(),
        kernel: __NAME___Kernel.make(std.string(bundle.auBaseName)),
        viewConfigurationManager: self
      )
    )
  }
}

extension AudioUnitViewController: AudioUnitViewConfigurationManager {}
extension __NAME___Kernel: AudioRenderer {}
