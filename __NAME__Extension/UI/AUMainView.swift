import AUv3Controls
import ComposableArchitecture
import SwiftUI

/**
 The SwiftUI view for the audio unit controls.
 */
struct AUMainView: View {
  let gainStore: StoreOf<KnobFeature>
  let knobWidth: CGFloat = 160
  @Environment(\.colorScheme) var colorScheme

  /**
   Create the view.

   - parameter gain: the gain parameter to control
   - parameter userChangedValue: closure to invoke when the user changes a parameter value with a control
   */
  init(gain: AUParameter, userChangedValue: @escaping () -> Void) {
    // The knob only invokes the closure for edits made by the user, not for changes from presets or host automation.
    self.gainStore = Store(initialState: KnobFeature.State(parameter: gain)) {
      KnobFeature { _ in userChangedValue() }
    }
  }

  var body: some View {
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
