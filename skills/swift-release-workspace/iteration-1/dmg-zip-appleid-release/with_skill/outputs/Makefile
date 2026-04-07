# Makefile for FlowNote — macOS SwiftUI app release pipeline
#
# Targets:
#   make setup          # Install xcodegen, generate project
#   make build          # Debug build
#   make test           # Run unit tests
#   make release        # Release build (universal binary)
#   make sign           # Code sign with Developer ID
#   make dmg TAG=v1.0.0 # Create DMG
#   make archive TAG=v1.0.0 # Create ZIP
#   make notarize-appleid NOTARIZE_PATH=... APPLE_ID=... APPLE_PASSWORD=... APPLE_TEAM_ID=...

.PHONY: setup build run test clean lint release sign dmg archive notarize notarize-appleid

PROJECT_NAME = FlowNote
SCHEME = FlowNote
BUILD_DIR = .build
DERIVED_DATA = $(BUILD_DIR)/DerivedData
APP_PATH = $(DERIVED_DATA)/Build/Products/Release/$(PROJECT_NAME).app
ENTITLEMENTS = FlowNote/FlowNote.entitlements

# ── Setup ──────────────────────────────────────────────

setup:
	@echo "Installing dependencies..."
	@command -v xcodegen >/dev/null 2>&1 || { echo "Installing xcodegen..."; brew install xcodegen; }
	@echo "Generating Xcode project..."
	xcodegen generate
	@echo "Setup complete."

# ── Build ──────────────────────────────────────────────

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
	@open "$(DERIVED_DATA)/Build/Products/Debug/$(PROJECT_NAME).app"

# ── Test ───────────────────────────────────────────────

test: setup
	@echo "Running tests..."
	xcodebuild test \
		-project $(PROJECT_NAME).xcodeproj \
		-scheme $(SCHEME) \
		-derivedDataPath $(DERIVED_DATA) \
		-configuration Debug \
		CODE_SIGNING_ALLOWED=NO \
		| tail -40

# ── Release Build ─────────────────────────────────────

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

# ── Code Signing ──────────────────────────────────────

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

# ── DMG Packaging ─────────────────────────────────────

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

# ── ZIP Packaging ─────────────────────────────────────

archive:
	@if [ -z "$(TAG)" ]; then echo "Error: TAG is required (e.g., make archive TAG=v1.0.0)"; exit 1; fi
	@echo "Archiving $(PROJECT_NAME)-$(TAG)-universal.zip..."
	ditto -c -k --sequesterRsrc --keepParent \
		"$(APP_PATH)" \
		"$(BUILD_DIR)/$(PROJECT_NAME)-$(TAG)-universal.zip"
	@echo "Created $(BUILD_DIR)/$(PROJECT_NAME)-$(TAG)-universal.zip"

# ── Notarization (Apple ID) ──────────────────────────
# Uses Apple ID + app-specific password for notarization.
# Requires:
#   NOTARIZE_PATH  - Path to .dmg or .zip
#   APPLE_ID       - Your Apple ID email
#   APPLE_PASSWORD - App-specific password
#   APPLE_TEAM_ID  - Your team ID

notarize-appleid:
	@if [ -z "$(NOTARIZE_PATH)" ]; then echo "Error: NOTARIZE_PATH is required"; exit 1; fi
	@if [ -z "$(APPLE_ID)" ]; then echo "Error: APPLE_ID is required"; exit 1; fi
	@if [ -z "$(APPLE_PASSWORD)" ]; then echo "Error: APPLE_PASSWORD is required"; exit 1; fi
	@if [ -z "$(APPLE_TEAM_ID)" ]; then echo "Error: APPLE_TEAM_ID is required"; exit 1; fi
	@echo "Submitting $(NOTARIZE_PATH) for notarization..."
	xcrun notarytool submit "$(NOTARIZE_PATH)" \
		--apple-id "$(APPLE_ID)" \
		--password "$(APPLE_PASSWORD)" \
		--team-id "$(APPLE_TEAM_ID)" \
		--wait
	@echo "Stapling notarization ticket..."
	xcrun stapler staple "$(NOTARIZE_PATH)"
	@echo "Verifying notarization..."
	xcrun stapler validate "$(NOTARIZE_PATH)"
	@echo "Notarization complete."

# ── Notarization (App Store Connect API Key) ──────────
# Alternative method using API key. Uncomment and use instead if preferred.
# Requires:
#   NOTARIZE_PATH - Path to .dmg or .zip
#   API_KEY_PATH  - Path to the .p8 key file
#   API_KEY_ID    - Key ID from App Store Connect
#   API_ISSUER_ID - Issuer ID from App Store Connect

# notarize:
# 	@if [ -z "$(NOTARIZE_PATH)" ]; then echo "Error: NOTARIZE_PATH is required (path to .dmg or .zip)"; exit 1; fi
# 	@if [ -z "$(API_KEY_PATH)" ]; then echo "Error: API_KEY_PATH is required"; exit 1; fi
# 	@if [ -z "$(API_KEY_ID)" ]; then echo "Error: API_KEY_ID is required"; exit 1; fi
# 	@if [ -z "$(API_ISSUER_ID)" ]; then echo "Error: API_ISSUER_ID is required"; exit 1; fi
# 	@echo "Submitting $(NOTARIZE_PATH) for notarization..."
# 	xcrun notarytool submit "$(NOTARIZE_PATH)" \
# 		--key "$(API_KEY_PATH)" \
# 		--key-id "$(API_KEY_ID)" \
# 		--issuer "$(API_ISSUER_ID)" \
# 		--wait
# 	@echo "Stapling notarization ticket..."
# 	xcrun stapler staple "$(NOTARIZE_PATH)"
# 	@echo "Verifying notarization..."
# 	xcrun stapler validate "$(NOTARIZE_PATH)"
# 	@echo "Notarization complete."

# ── Cleanup ───────────────────────────────────────────

clean:
	@echo "Cleaning..."
	rm -rf $(BUILD_DIR)
	rm -rf $(PROJECT_NAME).xcodeproj
	@echo "Clean complete."

# ── Lint ──────────────────────────────────────────────

lint:
	@echo "Linting Swift files..."
	@command -v swiftlint >/dev/null 2>&1 && swiftlint lint --quiet || echo "swiftlint not installed, skipping."
