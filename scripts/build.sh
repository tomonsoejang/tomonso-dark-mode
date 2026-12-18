#!/usr/bin/env bash
# Builds Tomonso Dark Mode: an unofficial Safari build of the open-source
# Dark Reader extension, signed with your own Apple developer team.
#
# Usage: scripts/build.sh [--install]
#   --install  copy the app to ~/Applications and open it once so Safari
#              registers the extension.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib.sh
source "$REPO_ROOT/scripts/lib.sh"

readonly DARK_READER_REPO="https://github.com/darkreader/darkreader.git"
readonly DARK_READER_VERSION="${DARK_READER_VERSION:-v4.9.137}"
readonly APP_NAME="Tomonso Dark Mode"
readonly SOURCE_DIR="$REPO_ROOT/source"
readonly BUILD_DIR="$REPO_ROOT/build"
readonly XCODE_DIR="$BUILD_DIR/xcode"
readonly DERIVED_DATA_DIR="$BUILD_DIR/DerivedData"
readonly EXTENSION_DIR="$SOURCE_DIR/build/release/chrome-mv3"
readonly INSTALL_DIR="$HOME/Applications"
readonly LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

# Clones Dark Reader at the pinned version, or moves an existing clone to it.
fetch_dark_reader() {
    if [[ -d "$SOURCE_DIR/.git" ]]; then
        git -C "$SOURCE_DIR" fetch --quiet --depth 1 origin tag "$DARK_READER_VERSION"
        git -C "$SOURCE_DIR" checkout --quiet "$DARK_READER_VERSION"
    else
        git clone --quiet --depth 1 --branch "$DARK_READER_VERSION" "$DARK_READER_REPO" "$SOURCE_DIR"
    fi
}

# Builds Dark Reader's Manifest V3 extension, which Safari can load, and
# names it after this app so Safari does not list it as "Dark Reader".
build_extension() {
    (cd "$SOURCE_DIR" && npm ci --no-audit --no-fund --silent \
        && node --max-old-space-size=3072 tasks/cli.js build --release --chrome-mv3)
    set_extension_name "$EXTENSION_DIR/manifest.json" "$APP_NAME"
}

# Wraps the extension in a macOS app project with Apple's converter.
generate_xcode_project() {
    xcrun safari-web-extension-converter "$EXTENSION_DIR" \
        --project-location "$XCODE_DIR" \
        --app-name "$APP_NAME" \
        --bundle-identifier "$BUNDLE_ID" \
        --macos-only --swift --copy-resources \
        --no-open --no-prompt --force
    set_app_bundle_identifier \
        "$XCODE_DIR/$APP_NAME/$APP_NAME.xcodeproj/project.pbxproj" "$BUNDLE_ID"
}

# Compiles and signs the app with the local "Apple Development" certificate.
# Manual signing needs no Apple account in Xcode. The team ID is passed on
# the command line, so it is never written into a file inside the repo.
build_app() {
    xcodebuild \
        -project "$XCODE_DIR/$APP_NAME/$APP_NAME.xcodeproj" \
        -scheme "$APP_NAME" \
        -configuration Release \
        -destination "generic/platform=macOS" \
        -derivedDataPath "$DERIVED_DATA_DIR" \
        DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
        CODE_SIGN_STYLE=Manual \
        CODE_SIGN_IDENTITY="Apple Development" \
        PROVISIONING_PROFILE_SPECIFIER="" \
        build
}

# Copies the built app to ~/Applications and opens it once.
install_app() {
    local built_app="$DERIVED_DATA_DIR/Build/Products/Release/$APP_NAME.app"
    mkdir -p "$INSTALL_DIR"
    rm -rf "${INSTALL_DIR:?}/$APP_NAME.app"
    cp -R "$built_app" "$INSTALL_DIR/"
    # Xcode registers the build output with macOS too, which makes Safari
    # list the extension twice. Keep only the installed copy registered.
    "$LSREGISTER" -u "$built_app"
    open "$INSTALL_DIR/$APP_NAME.app"
    echo "Installed to $INSTALL_DIR/$APP_NAME.app"
}

main() {
    local should_install=false
    [[ "${1:-}" == "--install" ]] && should_install=true

    for command_name in git node npm xcrun xcodebuild; do
        require_command "$command_name"
    done
    load_local_config "$REPO_ROOT/config/local.env"

    echo "==> Fetching Dark Reader $DARK_READER_VERSION"
    fetch_dark_reader
    echo "==> Building the extension"
    build_extension
    echo "==> Generating the Xcode project"
    generate_xcode_project
    echo "==> Building $APP_NAME.app"
    build_app
    echo "Built $DERIVED_DATA_DIR/Build/Products/Release/$APP_NAME.app"

    if [[ "$should_install" == true ]]; then
        install_app
    fi
}

main "$@"
