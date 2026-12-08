# Adobe Experience Platform Campaign Classic SDK

[![SPM](https://img.shields.io/github/v/release/adobe/aepsdk-campaignclassic-ios?color=orange&label=SPM&logo=apple&logoColor=white&sort=semver)](https://github.com/adobe/aepsdk-campaignclassic-ios/releases)
[![CircleCI](https://img.shields.io/circleci/project/github/adobe/aepsdk-campaignclassic-ios/main.svg?logo=circleci&label=Build)](https://circleci.com/gh/adobe/workflows/aepsdk-campaignclassic-ios)
[![Code Coverage](https://img.shields.io/codecov/c/github/adobe/aepsdk-campaignclassic-ios/main.svg?logo=codecov&label=Coverage)](https://codecov.io/gh/adobe/aepsdk-campaignclassic-ios/branch/main)

## About this project

The AEPCampaignClassic extension represents the Campaign Classic Adobe Experience Platform SDK that is required for registering mobile devices and sending push notification click-through feedback to a Campaign Classic marketing server.

## Requirements
- Xcode 15.3 (or newer)
- Swift 5.10 (or newer)
- iOS 15 to 27

## Installation
These are currently the supported installation options. CocoaPods is no longer supported; use Swift Package Manager or the XCFramework.

### [Swift Package Manager](https://github.com/apple/swift-package-manager)

To add the AEPCampaignClassic Package to your application, from the Xcode menu select:

`File > Swift Packages > Add Package Dependency...`

Enter the URL for the AEPCampaignClassic package repository: `https://github.com/adobe/aepsdk-campaignclassic-ios.git`. Click Next

Specify the Version rule for the package options. Click Next and Finish.

Alternatively, if your project has a `Package.swift` file, you can add AEPCampaignClassic directly to your dependencies:

```swift
dependencies: [
    .package(url: "https://github.com/adobe/aepsdk-campaignclassic-ios.git", .upToNextMajor(from: "5.0.0")),
],
targets: [
    .target(name: "YourTarget",
            dependencies: ["AEPCampaignClassic"],
            path: "your/path")
]
```

### Binaries

Download `AEPCampaignClassic.xcframework.zip` from the [GitHub releases](https://github.com/adobe/aepsdk-campaignclassic-ios/releases), or run `make archive` from the root directory to build `AEPCampaignClassic.xcframework` under the `build` folder. Add it to your app target in Xcode together with the AEPCore, AEPServices and AEPRulesEngine XCFrameworks from the [aepsdk-core-ios releases](https://github.com/adobe/aepsdk-core-ios/releases).

## Development

| Project | Purpose |
| --- | --- |
| `Package.swift` | The shipped `AEPCampaignClassic` library (no test targets) |
| `TestApps/AEPCampaignClassicSPMTests/AEPCampaignClassicSPMTests.xcodeproj` | Unit and functional tests. Uses this repository as a local package, and AEPCore and [AEPTestUtils](https://github.com/adobe/aepsdk-testutils-ios) by URL |
| `TestApps/AEPCampaignClassicTestApps.xcodeproj` | Sample apps `TestApp` (SwiftUI) and `TestAppObjC`. Uses this repository as a local package, and AEPCore and AEPAssurance by URL |
| `AEPCampaignClassic.xcodeproj` | Builds the release XCFramework only. Run `make setup-deps` first to download the released core XCFrameworks into `.deps/` |

Common `make` targets:

| Target | What it does |
| --- | --- |
| `make unit-test-ios`, `make functional-test-ios` | Run the tests on the `iPhone 18 Pro` iOS 27.0 simulator (override with `IOS_DEVICE_NAME` and `IOS_VERSION`) |
| `make build-sample-apps` | Build every sample app |
| `make archive` | Build `AEPCampaignClassic.xcframework` |
| `make test-SPM-integration` | Build a consumer package that depends on this repository |
| `make check-test-setup` | Check that `Package.swift` ships no test code, every test file is in the test project and the framework project compiles the same sources as `Package.swift` |
| `make lint`, `make check-format` | SwiftLint and SwiftFormat (install with `brew install swiftlint swiftformat`) |
| `make build-swift6`, `make test-swift6-consumer` | Swift 6 language mode checks |
| `make build-min-toolchain` | Build the package with `swift build` (CI runs it on Xcode 15.4) |

### Kept until aepsdk-commons is fixed

The shared aepsdk-commons workflows still run CocoaPods steps, so these stay until the commons `gha-ios-5.4.0` release:
- `Gemfile` (empty, only for the commons `bundle install` step)
- the no-op `make ci-pod-install` and `make test-podspec` targets

## Documentation

Additional documentation for usage and SDK architecture can be found under the [Documentation](Documentation/README.md) directory.

## Related Projects

| Project                                                      | Description                                                  |
| ------------------------------------------------------------ | ------------------------------------------------------------ |
| [AEPCore Extensions](https://github.com/adobe/aepsdk-core-ios) | The AEPCore extensions provide a common set of functionality and services required by all the Mobile SDK extensions. |

## Contributing

Contributions are welcome! Read the [Contributing Guide](./.github/CONTRIBUTING.md) for more information.

## Licensing

This project is licensed under the Apache V2 License. See [LICENSE](LICENSE) for more information.
