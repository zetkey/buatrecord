#!/bin/bash
set -e

APP_NAME="BuatRecord"
BUILD_DIR=".build/release"

echo "Building ${APP_NAME}..."
swift build -c release --arch arm64
swift build -c release --arch x86_64

create_bundle() {
    local BUNDLE_NAME=$1
    
    local CONTENTS_DIR="${BUNDLE_NAME}/Contents"
    local MACOS_DIR="${CONTENTS_DIR}/MacOS"
    local RESOURCES_DIR="${CONTENTS_DIR}/Resources"

    echo "Creating bundle structure for ${BUNDLE_NAME}..."
    rm -rf "${BUNDLE_NAME}"
    mkdir -p "${MACOS_DIR}"
    mkdir -p "${RESOURCES_DIR}"

    cp "${BUILD_DIR}/BuatRecord" "${MACOS_DIR}/"
    cp "Resources/Info.plist" "${CONTENTS_DIR}/"
    
    # Note: ffmpeg and gifski are NOT bundled - users must install via Homebrew
    echo "Note: ffmpeg and gifski must be installed separately via Homebrew"

    # echo "Signing ${BUNDLE_NAME}..."
    # codesign --force --deep --sign - "${BUNDLE_NAME}"

    # Verify the app bundle was created successfully
    if [ -f "${CONTENTS_DIR}/MacOS/BuatRecord" ]; then
        echo "✓ App binary copied successfully"
    else
        echo "✗ Error: App binary not found"
        exit 1
    fi

    echo "✓ Bundle structure complete for ${BUNDLE_NAME}"
}

# Create standard version
create_bundle "${APP_NAME}.app"

echo "Done!"
echo "${APP_NAME}.app (Standard) - Ready for distribution"
