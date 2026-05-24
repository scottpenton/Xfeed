#!/bin/bash
set -e

# Change directory to the script's directory to ensure relative paths work
cd "$(dirname "$0")"

echo "=== Building XFeed macOS App ==="

# 1. Compile Swift source
echo "Compiling AppDelegate.swift..."
swiftc -O -o XFeed AppDelegate.swift

# 2. Setup folder structure
echo "Creating application bundle structure..."
mkdir -p XFeed.app/Contents/MacOS
mkdir -p XFeed.app/Contents/Resources

mv XFeed XFeed.app/Contents/MacOS/
cp Info.plist XFeed.app/Contents/

# 3. Process App Icon if it exists
if [ -f "app_icon.png" ]; then
    echo "Generating multi-resolution icon asset..."
    mkdir -p AppIcon.iconset
    
    sips -s format png -z 16 16     app_icon.png --out AppIcon.iconset/icon_16x16.png > /dev/null 2>&1
    sips -s format png -z 32 32     app_icon.png --out AppIcon.iconset/icon_16x16@2x.png > /dev/null 2>&1
    sips -s format png -z 32 32     app_icon.png --out AppIcon.iconset/icon_32x32.png > /dev/null 2>&1
    sips -s format png -z 64 64     app_icon.png --out AppIcon.iconset/icon_32x32@2x.png > /dev/null 2>&1
    sips -s format png -z 128 128   app_icon.png --out AppIcon.iconset/icon_128x128.png > /dev/null 2>&1
    sips -s format png -z 256 256   app_icon.png --out AppIcon.iconset/icon_128x128@2x.png > /dev/null 2>&1
    sips -s format png -z 256 256   app_icon.png --out AppIcon.iconset/icon_256x256.png > /dev/null 2>&1
    sips -s format png -z 512 512   app_icon.png --out AppIcon.iconset/icon_256x256@2x.png > /dev/null 2>&1
    sips -s format png -z 512 512   app_icon.png --out AppIcon.iconset/icon_512x512.png > /dev/null 2>&1
    sips -s format png -z 1024 1024 app_icon.png --out AppIcon.iconset/icon_512x512@2x.png > /dev/null 2>&1
    
    iconutil -c icns AppIcon.iconset
    mv AppIcon.icns XFeed.app/Contents/Resources/
    rm -rf AppIcon.iconset
    echo "App Icon added successfully."
else
    echo "Warning: app_icon.png not found. App will use default generic executable icon."
fi

# 4. Ad-hoc codesigning (necessary for local execution on modern macOS)
echo "Ad-hoc signing the application bundle..."
codesign --force --deep --sign - XFeed.app

echo "=== Build Complete: XFeed.app created successfully ==="
