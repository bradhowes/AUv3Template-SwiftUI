#pragma once

#import <Accelerate/Accelerate.h>
#import <AudioToolbox/AudioToolbox.h>
#import <string>
#import <vector>
#import <swift/bridging>

#import <DSPHeaders/EventProcessor.hpp>
#import <DSPHeaders/IntrusiveReferenceCounted.hpp>
#import "DSPHeaders/Parameters/Float.hpp"
#import <DSPHeaders/TypeErasedKernel.hpp>

#import "__NAME___ParameterAddress.h"

/**
 The audio processing kernel that generates a "gain" effect by scaling the samples of an audio signal.

 Most of the plumbing and state management is handle by the `EventProcessor` template base class. However, due to
 current limitations in Swift/C++ interoperability, public base class methods are not visible to Swift, so there are
 several methods in this class that just call to the base class even though this is not necessary in C++-only code.

 An additional base class `IntrusiveReferenceCounted` injects an atomic reference counter that Swift/C++ interop uses to
 manage the lifetime of an instance of this class. When the reference count goes to zero, the instance will be
 automatically freed. We treat the kernel as a reference type in order to allow it to be created outside of the
 audio unit and passed into it during construction, and Swift will handle its destruction when the audio unit no longer
 exists.
 */
class SWIFT_SHARED_REFERENCE(___NAME___Kernel_retain, ___NAME___Kernel_release) __NAME___Kernel :
public DSPHeaders::EventProcessor<__NAME___Kernel>,
public DSPHeaders::IntrusiveReferenceCounted<__NAME___Kernel>
{
public:
  using super = DSPHeaders::EventProcessor<__NAME___Kernel>;
  using refcount = DSPHeaders::IntrusiveReferenceCounted<__NAME___Kernel>;
  friend super;

  /**
   Factory method to cread a new Kernel instance. Done this way to make a reference-counted 'class' instance in Swift.

   @param name the name to use for logging inside the kernel
   */
  SWIFT_RETURNS_UNRETAINED static __NAME___Kernel* _Nonnull make(std::string name) noexcept {
    // DSPHeaders::ValidatedKernel<__NAME___Kernel> _;
    return new __NAME___Kernel(name);
  }

  /**
   Update kernel and buffers to support the given format and channel count. Part of the `AudioRenderer` prototype API.

   @param busCount the number of busses to support
   @param format the audio format to render
   @param maxFramesToRender the maximum number of samples we will be asked to render in one go
   */
  inline void setRenderingFormat(NSInteger busCount, AVAudioFormat* _Nonnull format,
                                 AUAudioFrameCount maxFramesToRender) {
    super::setRenderingFormat(busCount, format, maxFramesToRender, 0.050);
    gainValues_.resize(maxFramesToRender);
  }

  /**
   Rendering is stopped. Free any allocated render resources.

   Part of the `AudioRenderer` prototype API. Replicated here due to Swift/C++ interop limitation.
   */
  inline void deallocateRenderResources() { super::deallocateRenderResources(); }

  /**
   @return the bypass state.

   Part of the `AudioRenderer` prototype API. Attempt to satisfy it via `SWIFT_COMPUTED_PROPERTY` generates a Swift
   compiler crash.
   */
  inline bool getBypass() const noexcept { return super::isBypassed(); }

  /**
   Set the bypass state.

   Part of the `AudioRenderer` prototype API. Attempt to satisfy it via `SWIFT_COMPUTED_PROPERTY` generates a Swift
   compiler crash.

   @param value new bypass value
   */
  inline void setBypass(bool value) noexcept { super::setBypass(value); }

  /**
   Create a type-erased value used to connect our `processAndRender` to the `AUAudioUnit::internalRenderBlock`
   attribute.

   Part of the `AudioRenderer` prototype API. Attempts to satisfy it via a routine like `getParameterValueObserverBlock`
   below fail due to type mismatch between Swift and C++ that I was unable to overcome. This workaround type erases this
   kernel while still providing access to our `processAndRender` method and its typed parameters. Another C++ class
   takes this value and uses it inside the block returned in the `AUInternalRenderBlock` block obtained from the
   `FilterAudioUnit::internalRenderBlock` attribute.

   @returns `TypeErasedKernel` instance
   */
  inline DSPHeaders::TypeErasedKernel bridge() {
    using namespace std::placeholders;
    return DSPHeaders::TypeErasedKernel(std::bind(&__NAME___Kernel::processAndRender, this, _1, _2, _3, _4, _5, _6));
  }

  /**
   Entry point for rendering processing of this kernel.

   When enabled, parameters can ramp in `EventProcessor` to eliminate audio glitches or "pops'. When ramping, each
   `gain_.rampingFrameValue()` is meant to be used for all channels at the same frame index. One could increment a frame
   index over the frameCount range and then inside the loop iterate over the channels in order to use the same gain value.
   Here, we instead fill an array with the results from `gain_.rampingFrameValue()` and then do a vectored multiply of the
   input samples with the gain array to generate the output samples.

   When the host renders without a `pullInputBlock`, `EventProcessor` passes input buffers whose pointers are all null.
   There is nothing to scale in that case, so the output is silence.
   */
  void doRendering(DSPHeaders::BusBuffers ins, DSPHeaders::BusBuffers outs, AUAudioFrameCount frameCount) noexcept {
    if (ins.size() == 0 || ins[0] == nullptr) [[unlikely]] {
      outs.clear(frameCount);
      return;
    }

    for (auto frameIndex = 0; frameIndex < frameCount; ++frameIndex) {
      gainValues_[frameIndex] = gain_.rampingFrameValue();
    }

    for (auto channelIndex = 0; channelIndex < ins.size(); ++channelIndex) {
      vDSP_vmul(ins[channelIndex], 1,
                gainValues_.data(), 1,
                outs[channelIndex], 1,
                frameCount);
    }
  }

  /**
   Get the AUParameterTree observer block for updating values in the tree.

   Part of the `AudioRenderer` prototype API.

   @returns AUImplementorValueObserver block
   */
  inline AUImplementorValueObserver _Nonnull getParameterValueObserverBlock() {
    return ^(AUParameter* parameter, AUValue value) {
      os_log_info(log_, "setParameterValue - %d %f", int(parameter.address), value);
      setParameterValue(parameter.address, value);
    };
  }

  /**
   Get the AUParameterTree provider block for fetching parameter values from the tree.

   Part of the `AudioRenderer` prototype API.

   @returns AUImplementorValueProvider block
   */
  inline AUImplementorValueProvider _Nonnull getParameterValueProviderBlock() {
    return ^AUValue(AUParameter* parameter) {
      os_log_info(log_, "getParameterValue - %d", int(parameter.address));
      return getParameterValue(parameter.address);
    };
  }

private:

  /**
   Constructor for new instance. Creation is restricted to the `make` factory method above.

   Set runtime constants and register runtime parameters.

   @param name the name to use for logging inside the kernel
   */
  inline __NAME___Kernel(std::string name) noexcept
  : super(name), refcount(), name_{name}
  {
    os_log_debug(log_, "constructor");
    registerParameters({gain_});
  }

  __NAME___Kernel(const __NAME___Kernel&) = delete;

  DSPHeaders::Parameters::Float gain_{__NAME___ParameterAddress::gain};
  std::vector<AUValue> gainValues_{};

  std::string name_;
};

void ___NAME___Kernel_retain(__NAME___Kernel* _Nonnull obj) noexcept;
void ___NAME___Kernel_release(__NAME___Kernel* _Nonnull obj) noexcept;
