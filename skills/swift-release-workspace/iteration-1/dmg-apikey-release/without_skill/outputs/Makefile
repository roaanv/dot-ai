# FlowNote -- macOS Native Quick-Capture Task Manager (SwiftUI)
# Build, sign, package, and notarize targets for CI/CD and local development.

.PHONY: setup build run clean test release sign dmg notarize deploy lint

PROJECT_NAME = FlowNote
SCHEME = FlowNote
BUILD_DIR = .build
DERIVED_DATA = $(BUILD_DIR)/DerivedData
APP_PATH = $(DERIVED_DATA)/Build/Products/Release/$(PROJECT_NAME).app
ENTITLEMENTS = FlowNote/FlowNote.entitlements

SIGN_FLAGS = CODE_SIGN_IDENTITY="-" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO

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

deploy: build
	@echo "Deploying $(PROJECT_NAME) to ~/Applications..."
	@mkdir -p ~/Applications
	@rm -rf ~/Applications/$(PROJECT_NAME).app
	@cp -R "$(DERIVED_DATA)/Build/Products/Debug/$(PROJECT_NAME).app" ~/Applications/
	@echo "Deployed to ~/Applications/$(PROJECT_NAME).app"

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

notarize:
	@if [ -z "$(DMG_PATH)" ]; then echo "Error: DMG_PATH is required"; exit 1; fi
	@if [ -z "$(API_KEY_PATH)" ]; then echo "Error: API_KEY_PATH is required"; exit 1; fi
	@if [ -z "$(API_KEY_ID)" ]; then echo "Error: API_KEY_ID is required"; exit 1; fi
	@if [ -z "$(API_ISSUER_ID)" ]; then echo "Error: API_ISSUER_ID is required"; exit 1; fi
	@echo "Submitting $(DMG_PATH) for notarization..."
	xcrun notarytool submit "$(DMG_PATH)" \
		--key "$(API_KEY_PATH)" \
		--key-id "$(API_KEY_ID)" \
		--issuer "$(API_ISSUER_ID)" \
		--wait
	@echo "Stapling notarization ticket..."
	xcrun stapler staple "$(DMG_PATH)"
	@echo "Verifying notarization..."
	xcrun stapler validate "$(DMG_PATH)"
	@echo "Notarization complete."

lint:
	@echo "Linting Swift files..."
	@command -v swiftlint >/dev/null 2>&1 && swiftlint lint --quiet || echo "swiftlint not installed, skipping."
