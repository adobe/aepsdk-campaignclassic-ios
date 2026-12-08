export EXTENSION_NAME = AEPCampaignClassic
PROJECT_NAME = $(EXTENSION_NAME)
TARGET_NAME_XCFRAMEWORK = $(EXTENSION_NAME).xcframework
SCHEME_NAME_XCFRAMEWORK = AEPCampaignClassic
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
IOS_DESTINATION = 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.0'

lint-autocorrect:
	./Pods/SwiftLint/swiftlint --fix

lint:
	./Pods/SwiftLint/swiftlint lint Sources TestApps

check-format:
	swiftformat --lint AEPCampaignClassic/Sources --swiftversion 5.10
	
format:
	swiftformat AEPCampaignClassic/Sources --swiftversion 5.10

pod-install:
	(pod install --repo-update)

ci-pod-install:
	(bundle exec pod install --repo-update)

pod-repo-update:
	(pod repo update)

install-swiftformat:
	HOMEBREW_NO_AUTO_UPDATE=1 brew install swiftformat && brew cleanup swiftformat 

pod-update: pod-repo-update
	(pod update)

open:
	open $(PROJECT_NAME).xcworkspace
	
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

test: clean
	@echo "######################################################################"
	@echo "### Testing iOS"
	@echo "######################################################################"
	xcodebuild -test-iterations 3 -retry-tests-on-failure test -workspace $(PROJECT_NAME).xcworkspace -scheme $(PROJECT_NAME) -destination $(IOS_DESTINATION) -derivedDataPath build/out -resultBundlePath build/$(PROJECT_NAME).xcresult -enableCodeCoverage YES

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

latest-version:
	(which jq)
	(pod spec cat AEPCampaignClassic | jq '.version' | tr -d '"')

version-podspec-local:
	(which jq)
	(pod ipc spec AEPCampaignClassic.podspec | jq '.version' | tr -d '"')

version-source-code:
	(cat ./AEPCampaignClassic/Sources/CampaignClassicConstants.swift | egrep '\s*EXTENSION_VERSION\s*=\s*\"(.*)\"' | ruby -e "puts gets.scan(/\"(.*)\"/)[0] " | tr -d '"')

check-version:
	(sh ./script/version.sh $(VERSION))

test-SPM-integration:
	(sh ./script/test-SPM.sh)

# Verifies Package.swift ships no test code, every test file is in the SPM test project and
# the framework project compiles the same sources as Package.swift.
check-test-setup:
	(sh ./Script/check-test-setup.sh)

build-swift6:
	xcodebuild build -workspace $(PROJECT_NAME).xcworkspace -scheme $(PROJECT_NAME) -destination 'generic/platform=iOS Simulator' AEPCAMPAIGNCLASSIC_SWIFT_VERSION=6.0

test-swift6-consumer:
	(sh ./Script/test-swift6-consumer.sh)

build-min-toolchain:
	xcodebuild build -workspace $(PROJECT_NAME).xcworkspace -scheme $(PROJECT_NAME) -destination 'generic/platform=iOS Simulator'

test-podspec:
	(sh ./script/test-podspec.sh)

pod-lint:
	(pod lib lint --allow-warnings --verbose --swift-version=5.10)