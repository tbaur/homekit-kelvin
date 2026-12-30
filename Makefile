# Copyright (c) 2026 tbaur
#
# Licensed under the Apache License, Version 2.0
# See LICENSE file for full license text

# Checks and builds the app. `make help` lists the targets.

PROJECT := HomekitKelvin.xcodeproj
SOURCES := App Core Tests Package.swift

# The app that `make install` puts in ~/Applications. macOS opens an iPad app only from inside a Mac-style wrapper: the
# iPad app goes in Wrapper/, and a WrappedBundle link points to it.
SIGNED := .build/signed/Build/Products/Release-iphoneos/HomekitKelvin.app
STAGED := .build/install/Homekit Kelvin.app
INSTALL_DIR := $(HOME)/Applications
INSTALLED := $(INSTALL_DIR)/Homekit Kelvin.app

# `make demo` compiles the sources straight for Mac Catalyst. That needs no signing team, because the made-up home does not
# use HomeKit.
DEMO := .build/demo/Homekit Kelvin Demo.app
DEMO_TARGET := arm64-apple-ios18.0-macabi

.DEFAULT_GOAL := help
.PHONY: help check lint format test build demo install open clean

help: ## List the targets
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "  %-8s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

check: lint test build ## Run lint, test and build. Do this before every push

lint: ## Check the Swift, and that your team ID is not in the project
	swift format lint --strict --recursive $(SOURCES)
	@! grep -rnE 'DEVELOPMENT_TEAM' $(PROJECT)/project.pbxproj Config/App.xcconfig || \
		{ echo 'Move DEVELOPMENT_TEAM to Config/Local.xcconfig'; exit 1; }

format: ## Format the Swift
	swift format format --in-place --recursive $(SOURCES)

test: ## Run the unit tests
	swift test -Xswiftc -warnings-as-errors

build: ## Compile the app without signing it
	xcodebuild -project $(PROJECT) -scheme HomekitKelvin -destination 'generic/platform=iOS' \
		-derivedDataPath .build/xcode -quiet CODE_SIGNING_ALLOWED=NO build

demo: ## Open the app with made-up lights. No home or account needed
	mkdir -p "$(DEMO)/Contents/MacOS"
	sdk=$$(xcrun --sdk macosx --show-sdk-path) && xcrun swiftc -target $(DEMO_TARGET) -sdk "$$sdk" \
		-Fsystem "$$sdk/System/iOSSupport/System/Library/Frameworks" -swift-version 6 -warnings-as-errors \
		-parse-as-library -D DEBUG -D DEMO -module-name HomekitKelvin App/*.swift Core/*.swift \
		-o "$(DEMO)/Contents/MacOS/HomekitKelvinDemo"
	plutil -create xml1 "$(DEMO)/Contents/Info.plist"
	plutil -insert CFBundleExecutable -string HomekitKelvinDemo "$(DEMO)/Contents/Info.plist"
	plutil -insert CFBundleIdentifier -string com.example.HomekitKelvinDemo "$(DEMO)/Contents/Info.plist"
	plutil -insert CFBundleName -string 'Homekit Kelvin Demo' "$(DEMO)/Contents/Info.plist"
	plutil -insert CFBundlePackageType -string APPL "$(DEMO)/Contents/Info.plist"
	plutil -insert UIDeviceFamily -json '[2]' "$(DEMO)/Contents/Info.plist"
	codesign --force --sign - "$(DEMO)"
	open -n "$(DEMO)"

install: Config/Local.xcconfig ## Build the signed app and put it in ~/Applications
	xcodebuild -project $(PROJECT) -scheme HomekitKelvin -configuration Release \
		-destination 'platform=macOS,arch=arm64,variant=Designed for iPad' \
		-derivedDataPath .build/signed -allowProvisioningUpdates -allowProvisioningDeviceRegistration -quiet build
	rm -rf .build/install
	mkdir -p "$(STAGED)/Wrapper" "$(INSTALL_DIR)"
	ditto $(SIGNED) "$(STAGED)/Wrapper/HomekitKelvin.app"
	ln -s Wrapper/HomekitKelvin.app "$(STAGED)/WrappedBundle"
	codesign --verify --deep --strict "$(STAGED)/Wrapper/HomekitKelvin.app"
	rm -rf "$(INSTALLED)"
	mv "$(STAGED)" "$(INSTALLED)"
	@echo 'Installed $(INSTALLED)'

open: Config/Local.xcconfig ## Open the project in Xcode
	open -a Xcode $(PROJECT)

# Runs only when the file is missing.
Config/Local.xcconfig:
	@echo 'First copy Config/Local.xcconfig.example to Config/Local.xcconfig and fill it in'; exit 1

clean: ## Delete everything that was built
	rm -rf .build
