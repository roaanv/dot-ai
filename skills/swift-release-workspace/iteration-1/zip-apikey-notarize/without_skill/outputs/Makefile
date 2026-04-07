.PHONY: setup build run clean test release archive sign notarize

# FlowNote — macOS Native Quick-Capture Task Manager (SwiftUI)

APP_NAME = FlowNote
SCHEME = FlowNote
PROJECT = FlowNote.xcodeproj
BUNDLE_ID = com.flownote.app
CONFIGURATION = Release
BUILD_DIR = $(shell pwd)/build
ARCHIVE_PATH = $(BUILD_DIR)/$(APP_NAME).xcarchive
EXPORT_PATH = $(BUILD_DIR)/export
APP_PATH = $(EXPORT_PATH)/$(APP_NAME).app
ZIP_PATH = $(BUILD_DIR)/$(APP_NAME).zip
VERSION ?= $(shell sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' project.yml)

SIGN_FLAGS = CODE_SIGN_IDENTITY="-" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO

# ── Development targets ──────────────────────────────────────────────────

setup:
	xcodegen generate
	@echo "Project generated. Run 'make run' to build and launch."

build:
	xcodegen generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Release $(SIGN_FLAGS) build

run:
	xcodegen generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug $(SIGN_FLAGS) build
	@BUILD_DIR=$$(xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug -showBuildSettings 2>/dev/null | grep ' BUILT_PRODUCTS_DIR' | head -1 | awk '{print $$NF}'); \
	pkill -f "$(APP_NAME).app/Contents/MacOS/$(APP_NAME)" 2>/dev/null; sleep 0.5; true; \
	open "$$BUILD_DIR/$(APP_NAME).app"

clean:
	rm -rf $(PROJECT)
	rm -rf $(BUILD_DIR)
	rm -rf ~/Library/Developer/Xcode/DerivedData/$(APP_NAME)-*

test:
	xcodegen generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug $(SIGN_FLAGS) test

# ── Release targets ──────────────────────────────────────────────────────

# Build a signed release archive
# Requires: TEAM_ID environment variable
archive: setup
	@if [ -z "$(TEAM_ID)" ]; then echo "Error: TEAM_ID is required. Export TEAM_ID=<your-team-id>"; exit 1; fi
	mkdir -p $(BUILD_DIR)
	xcodebuild archive \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-configuration $(CONFIGURATION) \
		-archivePath $(ARCHIVE_PATH) \
		CODE_SIGN_STYLE=Manual \
		CODE_SIGN_IDENTITY="Developer ID Application" \
		DEVELOPMENT_TEAM="$(TEAM_ID)" \
		PRODUCT_BUNDLE_IDENTIFIER="$(BUNDLE_ID)" \
		MARKETING_VERSION="$(VERSION)" \
		OTHER_CODE_SIGN_FLAGS="--timestamp"

# Export the app from the archive
# Requires: TEAM_ID environment variable
export: archive
	@cat > $(BUILD_DIR)/ExportOptions.plist <<'PLIST'
	<?xml version="1.0" encoding="UTF-8"?>
	<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
	<plist version="1.0">
	<dict>
		<key>method</key>
		<string>developer-id</string>
		<key>teamID</key>
		<string>$(TEAM_ID)</string>
		<key>signingStyle</key>
		<string>manual</string>
		<key>signingCertificate</key>
		<string>Developer ID Application</string>
	</dict>
	</plist>
	PLIST
	xcodebuild -exportArchive \
		-archivePath $(ARCHIVE_PATH) \
		-exportOptionsPlist $(BUILD_DIR)/ExportOptions.plist \
		-exportPath $(EXPORT_PATH)

# Sign, zip, and verify the app
sign: export
	@echo "Verifying code signature..."
	codesign --verify --deep --strict --verbose=2 $(APP_PATH)

# Create a ZIP archive of the signed app
zip: sign
	cd $(EXPORT_PATH) && ditto -c -k --keepParent $(APP_NAME).app $(ZIP_PATH)
	@echo "ZIP archive created at $(ZIP_PATH)"
	@ls -lh $(ZIP_PATH)

# Notarize the app using App Store Connect API key
# Requires: NOTARY_API_KEY_ID, NOTARY_API_KEY_ISSUER_ID, NOTARY_API_KEY_PATH
notarize: zip
	@if [ -z "$(NOTARY_API_KEY_ID)" ]; then echo "Error: NOTARY_API_KEY_ID is required"; exit 1; fi
	@if [ -z "$(NOTARY_API_KEY_ISSUER_ID)" ]; then echo "Error: NOTARY_API_KEY_ISSUER_ID is required"; exit 1; fi
	@if [ -z "$(NOTARY_API_KEY_PATH)" ]; then echo "Error: NOTARY_API_KEY_PATH is required (path to AuthKey_<ID>.p8)"; exit 1; fi
	@echo "Submitting for notarization..."
	xcrun notarytool submit $(ZIP_PATH) \
		--key "$(NOTARY_API_KEY_PATH)" \
		--key-id "$(NOTARY_API_KEY_ID)" \
		--issuer "$(NOTARY_API_KEY_ISSUER_ID)" \
		--wait \
		--timeout 30m
	@echo "Stapling notarization ticket..."
	xcrun stapler staple $(APP_PATH)
	@echo "Re-creating ZIP with stapled ticket..."
	cd $(EXPORT_PATH) && ditto -c -k --keepParent $(APP_NAME).app $(ZIP_PATH)
	@echo "Notarized ZIP archive ready at $(ZIP_PATH)"

# Full release pipeline: build, sign, notarize
# Requires: TEAM_ID, NOTARY_API_KEY_ID, NOTARY_API_KEY_ISSUER_ID, NOTARY_API_KEY_PATH
release: notarize
	@echo "Release build complete: $(ZIP_PATH)"

deploy: release
