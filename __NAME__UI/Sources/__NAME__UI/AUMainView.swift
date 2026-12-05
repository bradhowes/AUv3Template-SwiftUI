import AUv3Controls
import AudioToolbox
import ComposableArchitecture
import SwiftUI

/**
 The SwiftUI view for the audio unit controls.
 */
public struct AUMainView: View {
  let gainStore: StoreOf<KnobFeature>
  let knobWidth: CGFloat = 160
  @Environment(\.colorScheme) var colorScheme

  /**
   Create the view.

   - parameter gain: the gain parameter to control
   - parameter userChangedValue: closure to invoke when the user changes a parameter value with a control
   */
  public init(gain: AUParameter, userChangedValue: @escaping () -> Void) {
    // The knob only invokes the closure for edits made by the user, not for changes from presets or host automation.
    self.gainStore = Store(initialState: KnobFeature.State(parameter: gain)) {
      KnobFeature { _ in userChangedValue() }
    }
  }

  public var body: some View {
    Group {
      VStack {
        KnobView(store: gainStore)
          .frame(maxWidth: knobWidth)
      }
      .knobValueEditor()
      .auv3ControlsTheme(Theme(colorScheme: colorScheme))
    }
  }
}

#if DEBUG

/// Stand-in for the audio unit's parameter tree so that the view can be rendered in an Xcode preview. The tree is held
/// here so that it outlives the preview's view.
@MainActor
private enum PreviewParameters {
  static let tree = AUParameterTree.createTree(withChildren: [
    AUParameterTree.createFloat(withIdentifier: "gain", name: "Gain", address: 0, range: 0.0...1.0)
  ])
  static var gain: AUParameter {
    guard let parameter = tree.parameter(withAddress: 0) else { fatalError("missing gain parameter") }
    return parameter
  }
}

#Preview {
  AUMainView(gain: PreviewParameters.gain) {}
    .padding()
}

#endif // DEBUG
