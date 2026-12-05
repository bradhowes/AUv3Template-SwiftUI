#pragma once

#include <AudioToolbox/AUParameters.h>

/**
 The collection of AUParameterAddress values that are being used by runtime parameters in the kernel. Each value must be
 unique, but other than that there is nothing special about their values. Their ordering in the enumeration does not matter,
 nor do their values need to adhere to any sort of ordering or sequencing.

 Within Swift, this will be found as an enum named __NAME___ParameterAddress with a rawValue type of AUParameterAddress.
 */
enum class  __NAME___ParameterAddress: AUParameterAddress {
    gain = 12345
};
