export EXTENSION_NAME = AEPCampaignClassic
PROJECT_NAME = $(EXTENSION_NAME)
TARGET_NAME_XCFRAMEWORK = $(EXTENSION_NAME).xcframework
SCHEME_NAME_XCFRAMEWORK = AEPCampaignClassic

# Tests run from the SPM test project. AEPCampaignClassic is the local package; AEPCore and
# AEPTestUtils are resolved by URL.
TEST_PROJECT = TestApps/AEPCampaignClassicSPMTests/AEPCampaignClassicSPMTests.xcodeproj
# All sample apps live in one SPM project (AEPCampaignClassic local, other AEP packages by URL).
SAMPLE_APPS_PROJECT = TestApps/AEPCampaignClassicTestApps.xcodeproj
SAMPLE_APP_SCHEMES = TestApp TestAppObjC
TEST_DERIVED_DATA ?= build/out

CURR_DIR := ${CURDIR}

# AEPCampaignClassic.xcodeproj builds the release XCFramework against the released core XCFrameworks.
# `make setup-deps` downloads them from the aepsdk-core-ios GitHub release into $(DEPS_DIR) (gitignored).
# They are linked with "Do Not Embed", so AEPCampaignClassic.xcframework only references them through @rpath.
AEPCORE_VERSION ?= 5.13.0
DEPS_DIR = .deps
DEPS_XCFRAMEWORKS = AEPCore AEPServices AEPRulesEngine
DEPS_RELEASE_URL = https://github.com/adobe/aepsdk-core-ios/releases/download/$(AEPCORE_VERSION)

SIMULATOR_ARCHIVE_PATH = $(CURR_DIR)/build/ios_simulator.xcarchive/Products/Library/Frameworks/
SIMULATOR_ARCHIVE_DSYM_PATH = $(CURR_DIR)/build/ios_simulator.xcarchive/dSYMs/
IOS_ARCHIVE_PATH = $(CURR_DIR)/build/ios.xcarchive/Products/Library/Frameworks/
IOS_ARCHIVE_DSYM_PATH = $(CURR_DIR)/build/ios.xcarchive/dSYMs/

# Values with defaults
IOS_DEVICE_NAME ?= iPhone 18 Pro
# If OS version is set to empty, uses the first device name match in the list of available simulators
IOS_VERSION ?= 27.0
ifeq ($(strip $(IOS_VERSION)),)
    IOS_DESTINATION = "platform=iOS Simulator,name=$(IOS_DEVICE_NAME)"
else
    IOS_DESTINATION = "platform=iOS Simulator,name=$(IOS_DEVICE_NAME),OS=$(IOS_VERSION)"
endif

setup: setup-deps

# Downloads the pinned core release XCFrameworks into $(DEPS_DIR). Re-downloads when AEPCORE_VERSION changes.
setup-deps:
	@if [ "$$(cat "$(DEPS_DIR)/.version" 2>/dev/null)" = "$(AEPCORE_VERSION)" ]; then \
		echo "Core XCFrameworks $(AEPCORE_VERSION) already in $(DEPS_DIR)"; \
	else \
		set -e; \
		rm -rf "$(DEPS_DIR)" && mkdir -p "$(DEPS_DIR)"; \
		for f in $(DEPS_XCFRAMEWORKS); do \
			echo "Downloading $$f.xcframework $(AEPCORE_VERSION)"; \
			curl -sSfL -o "$(DEPS_DIR)/$$f.xcframework.zip" "$(DEPS_RELEASE_URL)/$$f.xcframework.zip"; \
			unzip -q -o "$(DEPS_DIR)/$$f.xcframework.zip" -d "$(DEPS_DIR)"; \
			rm "$(DEPS_DIR)/$$f.xcframework.zip"; \
		done; \
		echo "$(AEPCORE_VERSION)" > "$(DEPS_DIR)/.version"; \
	fi

clean-deps:
	rm -rf "$(DEPS_DIR)"

clean:
	rm -rf build

open: setup-deps
	open $(PROJECT_NAME).xcodeproj

open-tests:
	open $(TEST_PROJECT)

open-app:
	open $(SAMPLE_APPS_PROJECT)

lint-autocorrect:
	swiftlint --fix

# .swiftlint.yml limits linting to AEPCampaignClassic/Sources.
lint:
	swiftlint lint

check-format:
	swiftformat --lint AEPCampaignClassic/Sources --swiftversion 5.10

format:
	swiftformat AEPCampaignClassic/Sources --swiftversion 5.10

install-swiftformat:
	HOMEBREW_NO_AUTO_UPDATE=1 brew install swiftformat && brew cleanup swiftformat

# AEPCampaignClassic supports iOS only (Package.swift declares no tvOS platform).
test: unit-test-ios functional-test-ios

unit-test-ios:
	@echo "######################################################################"
	@echo "### Unit Testing iOS"
	@echo "######################################################################"
	rm -rf build/UnitTests.xcresult
	xcodebuild -test-iterations 3 -retry-tests-on-failure test -project $(TEST_PROJECT) -scheme "UnitTests" -destination $(IOS_DESTINATION) -derivedDataPath "$(TEST_DERIVED_DATA)" -resultBundlePath build/UnitTests.xcresult -enableCodeCoverage YES

functional-test-ios:
	@echo "######################################################################"
	@echo "### Functional Testing iOS"
	@echo "######################################################################"
	rm -rf build/FunctionalTests.xcresult
	xcodebuild -test-iterations 3 -retry-tests-on-failure test -project $(TEST_PROJECT) -scheme "FunctionalTests" -destination $(IOS_DESTINATION) -derivedDataPath "$(TEST_DERIVED_DATA)" -resultBundlePath build/FunctionalTests.xcresult -enableCodeCoverage YES

# Standard target names called by the aepsdk-commons SPM workflow.
integration-test-ios:
	@echo "AEPCampaignClassic has no integration test bundle; skipping $@."

unit-test-tvos functional-test-tvos integration-test-tvos:
	@echo "AEPCampaignClassic supports iOS only; skipping $@."

archive: _archive

ci-archive: archive

_archive: clean setup-deps build
	xcodebuild -create-xcframework -framework "$(SIMULATOR_ARCHIVE_PATH)$(EXTENSION_NAME).framework" -debug-symbols "$(SIMULATOR_ARCHIVE_DSYM_PATH)$(EXTENSION_NAME).framework.dSYM" \
	-framework "$(IOS_ARCHIVE_PATH)$(EXTENSION_NAME).framework" -debug-symbols "$(IOS_ARCHIVE_DSYM_PATH)$(EXTENSION_NAME).framework.dSYM" -output ./build/$(TARGET_NAME_XCFRAMEWORK)

build: setup-deps
	xcodebuild archive -project $(PROJECT_NAME).xcodeproj -scheme $(SCHEME_NAME_XCFRAMEWORK) -archivePath "./build/ios.xcarchive" -sdk iphoneos -destination="iOS" SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES ADB_SKIP_LINT=YES
	xcodebuild archive -project $(PROJECT_NAME).xcodeproj -scheme $(SCHEME_NAME_XCFRAMEWORK) -archivePath "./build/ios_simulator.xcarchive" -sdk iphonesimulator -destination="iOS Simulator" SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES ADB_SKIP_LINT=YES

zip:
	cd build && zip -r -X $(PROJECT_NAME).xcframework.zip $(PROJECT_NAME).xcframework/
	swift package compute-checksum build/$(PROJECT_NAME).xcframework.zip

# Builds every sample app scheme of the sample app project.
build-sample-apps:
	@echo "######################################################################"
	@echo "### Building sample apps (SPM)"
	@echo "######################################################################"
	for scheme in $(SAMPLE_APP_SCHEMES); do \
		xcodebuild build -project $(SAMPLE_APPS_PROJECT) -scheme $$scheme -destination "generic/platform=iOS Simulator" -derivedDataPath "$(TEST_DERIVED_DATA)" CODE_SIGNING_ALLOWED=NO || exit 1; \
	done

build-app: build-sample-apps

version-source-code:
	(cat ./AEPCampaignClassic/Sources/CampaignClassicConstants.swift | egrep '\s*EXTENSION_VERSION\s*=\s*\"(.*)\"' | ruby -e "puts gets.scan(/\"(.*)\"/)[0] " | tr -d '"')

# Usage: make check-version VERSION=1.0.0
check-version:
	(sh ./Script/version.sh $(VERSION))

test-SPM-integration:
	(sh ./Script/test-SPM.sh)

# Verifies Package.swift ships no test code, every test file is in the SPM test project and
# the framework project compiles the same sources as Package.swift.
check-test-setup:
	(sh ./Script/check-test-setup.sh)

# Builds the AEPCampaignClassic framework target in Swift 6 language mode. AEPCAMPAIGNCLASSIC_SWIFT_VERSION
# is only read by that target, so the prebuilt core XCFrameworks keep their own modes.
build-swift6: setup-deps
	xcodebuild build -project $(PROJECT_NAME).xcodeproj -scheme $(PROJECT_NAME) -destination "generic/platform=iOS Simulator" -derivedDataPath "$(TEST_DERIVED_DATA)-swift6" AEPCAMPAIGNCLASSIC_SWIFT_VERSION=6.0 ADB_SKIP_LINT=YES

# Compiles a Swift 6 consumer that calls the public completion-handler APIs with
# plain closures from @MainActor code (protects the @Sendable contract).
test-swift6-consumer:
	(sh ./Script/test-swift6-consumer.sh)

# Verifies the package still builds with the minimum supported toolchain (run on Xcode 15.4 in CI).
# Uses `swift build` because `xcodebuild -scheme` opens AEPCampaignClassic.xcodeproj when it sits next to Package.swift.
build-min-toolchain:
	swift build --scratch-path build/min-toolchain-ios --sdk "$$(xcrun --sdk iphonesimulator --show-sdk-path)" --triple arm64-apple-ios15.0-simulator

# CocoaPods is no longer supported. These no-op targets are kept until aepsdk-commons is fixed:
# the shared workflows (ios-setup-dependencies-action, ios-release.yml) still call them.
ci-pod-install:
	@echo "CocoaPods is no longer supported; skipping pod install."

test-podspec:
	@echo "CocoaPods is no longer supported; skipping podspec verification."
