#!/usr/bin/env bash
# Shared helpers for build.sh. Pure functions: they read their inputs from
# arguments and report through exit status and stderr, so tests can call them.

readonly TEAM_ID_PATTERN='^[A-Z0-9]{10}$'
readonly BUNDLE_ID_PATTERN='^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$'

# Checks that a value looks like an Apple developer team ID.
# @param $1 team ID
# @returns 0 when valid, 1 otherwise (with a message on stderr)
validate_team_id() {
    local team_id="${1:-}"
    if [[ -z "$team_id" ]]; then
        echo "DEVELOPMENT_TEAM is not set. Copy config/local.env.example to config/local.env and fill it in." >&2
        return 1
    fi
    if [[ ! "$team_id" =~ $TEAM_ID_PATTERN ]]; then
        echo "DEVELOPMENT_TEAM '$team_id' is not a 10-character Apple team ID." >&2
        return 1
    fi
}

# Checks that a value looks like a reverse-DNS bundle identifier.
# @param $1 bundle identifier
# @returns 0 when valid, 1 otherwise (with a message on stderr)
validate_bundle_id() {
    local bundle_id="${1:-}"
    if [[ -z "$bundle_id" ]]; then
        echo "BUNDLE_ID is not set in config/local.env." >&2
        return 1
    fi
    if [[ ! "$bundle_id" =~ $BUNDLE_ID_PATTERN ]]; then
        echo "BUNDLE_ID '$bundle_id' is not a reverse-DNS identifier such as com.example.darkmode." >&2
        return 1
    fi
}

# Loads DEVELOPMENT_TEAM and BUNDLE_ID from a KEY=value file into the
# current shell. Only these two keys are read; the file is never sourced.
# @param $1 path to the config file
# @returns 0 when the file exists and both values are valid, 1 otherwise
load_local_config() {
    local config_path="$1"
    if [[ ! -f "$config_path" ]]; then
        echo "Missing $config_path. Copy config/local.env.example to it and fill it in." >&2
        return 1
    fi
    DEVELOPMENT_TEAM="$(read_config_value "$config_path" DEVELOPMENT_TEAM)"
    BUNDLE_ID="$(read_config_value "$config_path" BUNDLE_ID)"
    validate_team_id "$DEVELOPMENT_TEAM" && validate_bundle_id "$BUNDLE_ID"
}

# Prints the value of one KEY=value line, ignoring comments and quotes.
# @param $1 path to the config file
# @param $2 key name
# @returns the value on stdout (empty when the key is absent)
read_config_value() {
    local config_path="$1" key="$2"
    sed -n "s/^[[:space:]]*${key}[[:space:]]*=[[:space:]]*//p" "$config_path" \
        | tail -1 \
        | sed -e 's/[[:space:]]*#.*$//' -e 's/^["'\'']//' -e 's/["'\'']$//'
}

# Sets the app target's bundle identifier in a generated Xcode project.
# Apple's converter derives the app's ID from the app name, which then no
# longer prefixes the extension's ID; this leaves the extension's line alone.
# @param $1 path to project.pbxproj
# @param $2 app bundle identifier (already validated)
# @returns 0 on success, 1 when the file is missing
set_app_bundle_identifier() {
    local project_file="$1" bundle_id="$2"
    if [[ ! -f "$project_file" ]]; then
        echo "Xcode project file not found: $project_file" >&2
        return 1
    fi
    sed -i '' -E \
        "/\.Extension\"?;/! s/(PRODUCT_BUNDLE_IDENTIFIER = )[^;]*;/\1${bundle_id};/" \
        "$project_file"
}

# Upstream brand text and addresses that must not appear in a built extension.
readonly UPSTREAM_BRAND_PATTERN='dark reader|darkreader\.(org|ltd)|github\.com/darkreader|twitter\.com/darkreaderapp'
# Files allowed to name the upstream project: the required licence notice,
# and the list of websites that are already dark (data, not branding).
readonly BRAND_CHECK_ALLOWED_FILE_NAMES=('licenses.txt' 'dark-sites.config')

# Lists files in a built extension that still show upstream branding.
# @param $1 path to the built extension directory
# @returns 0 when none are found, 1 when any are (paths on stdout),
#          2 when the directory is missing
find_brand_leaks() {
    local extension_dir="$1"
    if [[ ! -d "$extension_dir" ]]; then
        echo "Extension build not found: $extension_dir" >&2
        return 2
    fi
    local exclude_args=()
    local allowed_name
    for allowed_name in "${BRAND_CHECK_ALLOWED_FILE_NAMES[@]}"; do
        exclude_args+=(--exclude "$allowed_name")
    done
    local leaks
    leaks="$(grep -rIl -i -E "${exclude_args[@]}" "$UPSTREAM_BRAND_PATTERN" "$extension_dir" || true)"
    if [[ -n "$leaks" ]]; then
        echo "$leaks"
        return 1
    fi
}

# Fails when a command is not installed.
# @param $1 command name
# @returns 0 when found, 1 otherwise (with a message on stderr)
require_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "'$1' is required but not installed." >&2
        return 1
    fi
}
