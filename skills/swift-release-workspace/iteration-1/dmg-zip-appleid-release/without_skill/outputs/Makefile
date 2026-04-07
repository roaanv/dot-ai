.PHONY: setup build run clean test release sign dmg zip notarize

# FlowNote — macOS Native Quick-Capture Task Manager (SwiftUI)

PROJECT_NAME = FlowNote
SCHEME = FlowNote
BUILD_DIR = .build
DERIVED_DATA = $(BUILD_DIR)/DerivedData
APP_PATH = $(DERIVED_DATA)/Build/Products/Release/$(PROJECT_NAME).app
ENTITLEMENTS = FlowNote/FlowNote.entitlements

setup:
	@echo "Installing dependencies..."
	@command -v xcodegen >/dev/null 2>&1 || { echo "Installing xcodegen..."; brew install xcodegen; }
	@echo "Generating Xcode project..."
	xcodegen generate
	@echo "Setup complete."

build: setup
	@echo "Building $(PROJECT_NAME)..."
	xcodebuild build \
		-project $(PROJECT_NAME).xcodeproj \
		-scheme $(SCHEME) \
		-derivedDataPath $(DERIVED_DATA) \
		-configuration Debug \
		CODE_SIGNING_ALLOWED=NO \
		| tail -20

run: build
	@echo "Running $(PROJECT_NAME)..."
	@pkill -f "$(PROJECT_NAME).app/Contents/MacOS/$(PROJECT_NAME)" 2>/dev/null; sleep 0.5; true
	@open "$(DERIVED_DATA)/Build/Products/Debug/$(PROJECT_NAME).app"

test: setup
	@echo "Running tests..."
	xcodebuild test \
		-project $(PROJECT_NAME).xcodeproj \
		-scheme $(SCHEME) \
		-derivedDataPath $(DERIVED_DATA) \
		-configuration Debug \
		CODE_SIGNING_ALLOWED=NO \
		| tail -40

clean:
	@echo "Cleaning..."
	rm -rf $(BUILD_DIR)
	rm -rf $(PROJECT_NAME).xcodeproj
	@echo "Clean complete."

release: setup
	@echo "Building $(PROJECT_NAME) (Release, universal binary)..."
	xcodebuild build \
		-project $(PROJECT_NAME).xcodeproj \
		-scheme $(SCHEME) \
		-derivedDataPath $(DERIVED_DATA) \
		-configuration Release \
		ARCHS="arm64 x86_64" \
		ONLY_ACTIVE_ARCH=NO \
		CODE_SIGNING_ALLOWED=NO \
		| tail -20

sign:
	@if [ -z "$(SIGNING_IDENTITY)" ]; then echo "Error: SIGNING_IDENTITY is required"; exit 1; fi
	@echo "Signing $(PROJECT_NAME).app..."
	codesign --force --sign "$(SIGNING_IDENTITY)" \
		--entitlements "$(ENTITLEMENTS)" \
		--options runtime \
		--timestamp \
		"$(APP_PATH)"
	@echo "Verifying signature..."
	codesign --verify --deep --strict --verbose=2 "$(APP_PATH)"

dmg:
	@if [ -z "$(TAG)" ]; then echo "Error: TAG is required (e.g., make dmg TAG=v1.0.0)"; exit 1; fi
	@echo "Creating DMG..."
	@rm -rf "$(BUILD_DIR)/dmg-staging"
	@mkdir -p "$(BUILD_DIR)/dmg-staging"
	@cp -R "$(APP_PATH)" "$(BUILD_DIR)/dmg-staging/"
	@ln -s /Applications "$(BUILD_DIR)/dmg-staging/Applications"
	hdiutil create \
		-volname "$(PROJECT_NAME)" \
		-srcfolder "$(BUILD_DIR)/dmg-staging" \
		-ov -format UDZO \
		"$(BUILD_DIR)/$(PROJECT_NAME)-$(TAG)-universal.dmg"
	@rm -rf "$(BUILD_DIR)/dmg-staging"
	@echo "Created $(BUILD_DIR)/$(PROJECT_NAME)-$(TAG)-universal.dmg"

zip:
	@if [ -z "$(TAG)" ]; then echo "Error: TAG is required (e.g., make zip TAG=v1.0.0)"; exit 1; fi
	@echo "Creating ZIP archive..."
	ditto -c -k --sequesterRsrc --keepParent \
		"$(APP_PATH)" \
		"$(BUILD_DIR)/$(PROJECT_NAME)-$(TAG)-universal.zip"
	@echo "Created $(BUILD_DIR)/$(PROJECT_NAME)-$(TAG)-universal.zip"

notarize:
	@if [ -z "$(ARTIFACT_PATH)" ]; then echo "Error: ARTIFACT_PATH is required"; exit 1; fi
	@if [ -z "$(APPLE_ID)" ]; then echo "Error: APPLE_ID is required"; exit 1; fi
	@if [ -z "$(TEAM_ID)" ]; then echo "Error: TEAM_ID is required"; exit 1; fi
	@if [ -z "$(APP_SPECIFIC_PASSWORD)" ]; then echo "Error: APP_SPECIFIC_PASSWORD is required"; exit 1; fi
	@echo "Submitting $(ARTIFACT_PATH) for notarization..."
	xcrun notarytool submit "$(ARTIFACT_PATH)" \
		--apple-id "$(APPLE_ID)" \
		--team-id "$(TEAM_ID)" \
		--password "$(APP_SPECIFIC_PASSWORD)" \
		--wait
	@echo "Stapling notarization ticket to $(ARTIFACT_PATH)..."
	xcrun stapler staple "$(ARTIFACT_PATH)"
	@echo "Verifying notarization..."
	xcrun stapler validate "$(ARTIFACT_PATH)"
	@echo "Notarization complete for $(ARTIFACT_PATH)."
