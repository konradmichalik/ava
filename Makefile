.PHONY: vendor xcode build run test test-core lint clean setup cli

# Auto-detect Xcode, the Command Line Tools cannot build the app or the XCFramework.
ifeq ($(DEVELOPER_DIR),)
ifneq ($(wildcard /Applications/Xcode.app),)
export DEVELOPER_DIR := /Applications/Xcode.app/Contents/Developer
endif
endif

FRAMEWORK := Core/Frameworks/CEncoders.xcframework

# Native encoders (libavif + SVT-AV1 + libaom, libwebp, gifski). Slow the first time, cached afterwards.
vendor:
	./Vendor/build.sh

$(FRAMEWORK):
	./Vendor/build.sh

xcode: $(FRAMEWORK)
	xcodegen generate

build: xcode
	xcodebuild -scheme Ava -configuration Release -derivedDataPath build build

run: build
	@pkill -x Ava 2>/dev/null || true
	@sleep 1
	open build/Build/Products/Release/Ava.app

test: test-core xcode
	xcodebuild -scheme Ava -configuration Debug -derivedDataPath build test

test-core: $(FRAMEWORK)
	cd Core && swift test

# Spike CLI: ava <video> --avif --webp --gif --width 800 --estimate
cli: $(FRAMEWORK)
	cd Core && swift build -c release --product ava
	@echo "Core/.build/release/ava"

lint:
	swiftlint lint --strict

clean:
	rm -rf build/
	rm -rf DerivedData/
	rm -rf Ava.xcodeproj
	rm -rf Core/.build

setup:
	git config core.hooksPath .githooks
	brew install xcodegen swiftlint cmake ninja
