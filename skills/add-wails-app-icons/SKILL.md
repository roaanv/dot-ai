---
name: adding-wails-app-icons
description: Use when adding a custom application icon to a Wails v2 project, when the app shows a default or missing icon, when setting up icon generation in a Makefile for a Wails app, or when troubleshooting why a Wails app icon is not appearing
---

# Adding App Icons to Wails v2

## Overview

Wails uses **convention-based discovery** of `build/appicon.png` — no configuration in `wails.json` is needed. `wails init` creates a default one. The simplest approach is replacing it directly with your own 1024x1024 PNG.

**Do NOT manually create `.icns`, `.ico`, or iconsets.** Wails handles all platform conversion automatically.

## Two Approaches

| Approach | When to use |
|----------|-------------|
| **Quick**: Replace `build/appicon.png` with a 1024x1024 PNG directly | Have a PNG ready |
| **SVG workflow**: Maintain `assets/appicon.svg`, convert via Makefile | Want a scalable source icon |

For the quick approach, just place a 1024x1024 PNG at `build/appicon.png` and run `wails build`. No other steps needed.

## Prerequisites (SVG workflow only)

```bash
# macOS
brew install librsvg
# Ubuntu/Debian
sudo apt-get install librsvg2-bin
```

No other tools needed — no ImageMagick, no iconutil.

## Step-by-Step: SVG Workflow

### Step 1: Create the Icon Source File

Create your icon as an SVG and place it in an `assets` directory at the project root:

```
your-app/
├── assets/
│   └── appicon.svg    # Your source icon (vector format)
├── build/
├── frontend/
├── main.go
└── wails.json
```

The `assets/` directory is a recommended project convention — it is not a Wails requirement. SVG is recommended because it scales cleanly to any resolution.

### Step 2: Verify the build Directory

Wails expects icons in the `build/` directory. This directory should already exist from `wails init`. It contains:

```
build/
├── appicon.png              # Default icon (replace with your own)
├── darwin/
│   ├── Info.plist
│   └── Info.dev.plist
├── windows/
│   ├── icon.ico             # optional: for Windows builds
│   ├── info.json
│   ├── installer/           # NSIS installer assets
│   └── wails.exe.manifest
└── README.md
```

### Step 3: Add Icon Generation to the Makefile

Add an `icon` target and make `build` depend on it:

```makefile
.PHONY: icon build

WAILS := $(shell go env GOPATH)/bin/wails

## icon: Generate app icon from SVG source
icon:
	@echo "Generating app icon..."
	@rsvg-convert -w 1024 -h 1024 assets/appicon.svg -o build/appicon.png

## build: Build the production binary
build: icon
	@echo "Building production binary..."
	@$(WAILS) build
```

The output file **must** be named `build/appicon.png` — this exact path is a Wails convention.

### Step 4: Verify the macOS Info.plist Configuration

Check that `build/darwin/Info.plist` contains this icon reference (it should by default):

```xml
<key>CFBundleIconFile</key>
<string>iconfile</string>
```

Do not add the `.icns` extension — macOS resolves it automatically. This is the default Wails template, so you likely don't need to change it.

### Step 5: Build and Verify

Run the build:

```bash
make build
```

After building, verify the icon was generated and bundled:

```bash
# Check the PNG was generated
ls -la build/appicon.png

# Check the .icns was created in the app bundle (macOS)
ls -la build/bin/your-app.app/Contents/Resources/iconfile.icns
```

## How Wails Icon Processing Works

1. **Convention over configuration:** Wails automatically looks for `build/appicon.png` during the build process — no explicit configuration in `wails.json` is needed.

2. **Automatic conversion:** When `wails build` runs, it converts `build/appicon.png` into platform-specific formats:
   - macOS: Creates `iconfile.icns` with multiple resolutions
   - Windows: Uses `build/windows/icon.ico` if present, or generates from PNG
   - Linux: No icon packaging is performed by Wails. Linux desktop icon integration requires additional setup (e.g., `.desktop` files)

3. **App bundle placement:** The final `.icns` file is placed at `build/bin/your-app.app/Contents/Resources/iconfile.icns`

4. **Info.plist reference:** The `CFBundleIconFile` key in Info.plist references `iconfile` (without extension), and macOS automatically finds `iconfile.icns` in the Resources directory.

## Troubleshooting

### Icon Not Appearing

1. **Check the PNG exists:** Ensure `build/appicon.png` exists before running `wails build`
2. **Check PNG dimensions:** 1024x1024 pixels is recommended for best quality across all icon sizes
3. **Rebuild from scratch:** Run `wails build -clean` to clean the output directory (`build/bin`) and rebuild. This forces the `.icns` file to be regenerated from `build/appicon.png`, but does not affect build assets themselves
4. **Check icns was created:** Look for `iconfile.icns` in the app bundle's Resources folder

### rsvg-convert Not Found

Install librsvg:

```bash
# macOS
brew install librsvg
# Ubuntu/Debian
sudo apt-get install librsvg2-bin
```

## Common Mistakes

- Using wrong filename (must be exactly `build/appicon.png`)
- Manually creating `.icns`/`.ico` files (Wails does this automatically)
- Adding `.icns` extension in `Info.plist` (`CFBundleIconFile` should be `iconfile`, no extension)
- Using `//go:embed` for the icon (not how Wails v2 discovers icons)
- Expecting Linux icon packaging (Wails doesn't do this)
