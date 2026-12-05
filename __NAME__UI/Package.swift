// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "__NAME__UI",
  platforms: [
    .iOS(.v18),
    .macOS(.v15)
  ],
  products: [
    .library(
      name: "__NAME__UI",
      targets: ["__NAME__UI"]
    )
  ],
  dependencies: [
    .package(url: "https://github.com/bradhowes/AUv3Controls", from: "1.0.0"),
    .package(url: "https://github.com/pointfreeco/swift-composable-architecture", from: "1.25.4")
  ],
  targets: [
    .target(
      name: "__NAME__UI",
      dependencies: [
        .product(name: "AUv3Controls", package: "AUv3Controls"),
        .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
      ],
      swiftSettings: [
        .swiftLanguageMode(.v6)
      ]
    )
  ]
)
