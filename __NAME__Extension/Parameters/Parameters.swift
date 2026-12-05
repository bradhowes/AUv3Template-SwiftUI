import AVFoundation
import AUv3Component

/**
 Definitions for the runtime parameters of the DSP kernel.
 */
public final class Parameters: NSObject, ParameterSource {
  public typealias Address = __NAME___ParameterAddress

  /// Array of 2-tuple values that pair a factory preset name and its definition. The order they appear here will be the
  /// order they are seen in the UI. Each one has a unique ID which is their index in this array (see `factoryPresets)
  public let factoryPresetValues: [(name: String, preset: Preset)] = [
    (name: "Default", preset: .init(gain: 0.34)),
    (name: "None", preset: .init(gain: 0.0)),
    (name: "Full", preset: .init(gain: 1.0)),
    (name: "Half", preset: .init(gain: 0.5)),
  ]

  /// Array of `AUAudioUnitPreset` values for the factory presets.
  public var factoryPresets: [AUAudioUnitPreset] {
    factoryPresetValues.enumerated().map { .init(number: $0.0, name: $0.1.name ) }
  }

  /// `AUParameterTree` created with the parameter definitions for the audio unit. Always fetch AUParameter nodes
  /// from this.
  public let parameterTree: AUParameterTree

  /**
   Create a new AUParameterTree for the defined kernel parameters.
   */
  override public init() {
    let definitions: [ParameterDefinition] = [
      .defFloat("gain", localized: "Gain", address: Address.gain, range: 0.0...1.0, unit: .generic)
    ]
    parameterTree = AUParameterTree.createTree(withChildren: definitions.map(\.parameter))
    super.init()
    installParameterValueFormatter()
  }
}

extension Parameters {

  /**
   Obtain the AUParameter entry from the parameter tree for the given

   - parameter address: the unique id for the paramter
   - returns: `AUParamter` for the given index. Note: raises a runtime exception if there is no node for the given address.
   */
  public subscript(_ address: Address) -> AUParameter {
    guard let parameter = parameterTree.parameter(withAddress: address.rawValue) else {
      fatalError("Missing parameter for address \(address.rawValue)")
    }
    return parameter
  }

  /// - returns: the `gain` AUParameter node
  public var gain: AUParameter { self[.gain] }
}

extension Parameters {

  /// Apply a factory preset -- user preset changes are handled by changing AUParameter values through the audio unit's
  /// `fullState` attribute.
  public func useFactoryPreset(_ preset: AUAudioUnitPreset) {
    if preset.number >= 0 {
      setValues(factoryPresetValues[preset.number].preset)
    }
  }

  private func installParameterValueFormatter() {
    parameterTree.implementorStringFromValueCallback = { param, valuePtr in
      let value: AUValue
      if let valuePtr = valuePtr {
        value = valuePtr.pointee
      } else {
        value = param.value
      }
      return param.displayValueFormatter(value)
    }
  }

  /**
   Accept new values for the kernel settings. Uses the AUParameterTree framework for communicating the changes to the
   AudioUnit.
   */
  public func setValues(_ preset: Preset) { gain.value = preset.gain }
}

extension AUParameter: @retroactive AUParameterFormatting {

  /// Obtain string to use to separate a formatted value from its units name
  public var unitSeparator: String { "" }
  public var suffix: String { makeFormattingSuffix(from: unitName) }
  public var stringFormatForDisplayValue: String { "%.2f" }
}

private extension Array where Element == AUParameter {
  subscript(index: __NAME___ParameterAddress) -> AUParameter { self[Int(index.rawValue)] }
}
