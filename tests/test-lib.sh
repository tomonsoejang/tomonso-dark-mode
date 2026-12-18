#!/usr/bin/env bash
# Plain-bash tests for scripts/lib.sh. Run: tests/test-lib.sh
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../scripts/lib.sh
source "$REPO_ROOT/scripts/lib.sh"

PASSED=0
FAILED=0

# Records one test result.
# @param $1 test name
# @param $2 expected value
# @param $3 actual value
assert_equals() {
    if [[ "$2" == "$3" ]]; then
        PASSED=$((PASSED + 1))
    else
        FAILED=$((FAILED + 1))
        echo "FAIL: $1 (expected '$2', got '$3')"
    fi
}

# Runs a command and prints only its exit status.
exit_status_of() {
    "$@" 2>/dev/null
    echo $?
}

# Writes a temporary config file with the given content and prints its path.
make_config_file() {
    local config_path
    config_path="$(mktemp)"
    printf '%s\n' "$@" >"$config_path"
    echo "$config_path"
}

readonly VALID_TEAM_ID="ABCDE12345"
readonly VALID_BUNDLE_ID="com.example.darkmode"
readonly SUCCESS="0"
readonly FAILURE="1"

# --- validate_team_id ---
assert_equals "test_validate_team_id_with_ten_uppercase_characters_succeeds" \
    "$SUCCESS" "$(exit_status_of validate_team_id "$VALID_TEAM_ID")"
assert_equals "test_validate_team_id_with_empty_value_fails" \
    "$FAILURE" "$(exit_status_of validate_team_id "")"
assert_equals "test_validate_team_id_with_nine_characters_fails" \
    "$FAILURE" "$(exit_status_of validate_team_id "ABCDE1234")"
assert_equals "test_validate_team_id_with_lowercase_characters_fails" \
    "$FAILURE" "$(exit_status_of validate_team_id "abcde12345")"
assert_equals "test_validate_team_id_with_placeholder_text_fails" \
    "$FAILURE" "$(exit_status_of validate_team_id "YOUR_TEAM_ID")"

# --- validate_bundle_id ---
assert_equals "test_validate_bundle_id_with_reverse_dns_succeeds" \
    "$SUCCESS" "$(exit_status_of validate_bundle_id "$VALID_BUNDLE_ID")"
assert_equals "test_validate_bundle_id_with_empty_value_fails" \
    "$FAILURE" "$(exit_status_of validate_bundle_id "")"
assert_equals "test_validate_bundle_id_without_dot_fails" \
    "$FAILURE" "$(exit_status_of validate_bundle_id "darkmode")"
assert_equals "test_validate_bundle_id_with_space_fails" \
    "$FAILURE" "$(exit_status_of validate_bundle_id "com.example.dark mode")"

# --- read_config_value ---
config_with_comment="$(make_config_file "# comment" "BUNDLE_ID=$VALID_BUNDLE_ID # trailing note")"
assert_equals "test_read_config_value_strips_trailing_comment" \
    "$VALID_BUNDLE_ID" "$(read_config_value "$config_with_comment" BUNDLE_ID)"

config_with_quotes="$(make_config_file "DEVELOPMENT_TEAM=\"$VALID_TEAM_ID\"")"
assert_equals "test_read_config_value_strips_quotes" \
    "$VALID_TEAM_ID" "$(read_config_value "$config_with_quotes" DEVELOPMENT_TEAM)"

config_with_repeat="$(make_config_file "DEVELOPMENT_TEAM=AAAAAAAAAA" "DEVELOPMENT_TEAM=$VALID_TEAM_ID")"
assert_equals "test_read_config_value_with_repeated_key_returns_last" \
    "$VALID_TEAM_ID" "$(read_config_value "$config_with_repeat" DEVELOPMENT_TEAM)"

assert_equals "test_read_config_value_with_missing_key_returns_empty" \
    "" "$(read_config_value "$config_with_quotes" BUNDLE_ID)"

# --- load_local_config ---
valid_config="$(make_config_file "DEVELOPMENT_TEAM=$VALID_TEAM_ID" "BUNDLE_ID=$VALID_BUNDLE_ID")"
assert_equals "test_load_local_config_with_valid_file_succeeds" \
    "$SUCCESS" "$(exit_status_of load_local_config "$valid_config")"

load_local_config "$valid_config" 2>/dev/null
assert_equals "test_load_local_config_sets_development_team" \
    "$VALID_TEAM_ID" "$DEVELOPMENT_TEAM"

assert_equals "test_load_local_config_with_missing_file_fails" \
    "$FAILURE" "$(exit_status_of load_local_config "/nonexistent/local.env")"

config_without_bundle="$(make_config_file "DEVELOPMENT_TEAM=$VALID_TEAM_ID")"
assert_equals "test_load_local_config_without_bundle_id_fails" \
    "$FAILURE" "$(exit_status_of load_local_config "$config_without_bundle")"

config_with_command="$(make_config_file "DEVELOPMENT_TEAM=\$(touch /tmp/should-not-run)" "BUNDLE_ID=$VALID_BUNDLE_ID")"
assert_equals "test_load_local_config_with_command_substitution_fails_without_running_it" \
    "$FAILURE" "$(exit_status_of load_local_config "$config_with_command")"

# --- set_app_bundle_identifier ---
readonly GENERATED_APP_ID_LINE='PRODUCT_BUNDLE_IDENTIFIER = "com.example.Tomonso-Dark-Mode";'
readonly EXTENSION_ID_LINE="PRODUCT_BUNDLE_IDENTIFIER = $VALID_BUNDLE_ID.Extension;"

project_file="$(make_config_file "$GENERATED_APP_ID_LINE" "$EXTENSION_ID_LINE")"
set_app_bundle_identifier "$project_file" "$VALID_BUNDLE_ID"
assert_equals "test_set_app_bundle_identifier_replaces_app_id" \
    "PRODUCT_BUNDLE_IDENTIFIER = $VALID_BUNDLE_ID;" "$(sed -n 1p "$project_file")"

assert_equals "test_set_app_bundle_identifier_keeps_extension_id" \
    "$EXTENSION_ID_LINE" "$(sed -n 2p "$project_file")"

assert_equals "test_set_app_bundle_identifier_with_missing_file_fails" \
    "$FAILURE" "$(exit_status_of set_app_bundle_identifier "/nonexistent/project.pbxproj" "$VALID_BUNDLE_ID")"
rm -f "$project_file"

# --- set_extension_name ---
readonly DISPLAY_NAME="Tomonso Dark Mode"
readonly ORIGINAL_MANIFEST='{"name": "Dark Reader", "version": "4.9.137", "action": {"default_title": "Dark Reader"}}'

# Prints one field of a JSON file, given as a JavaScript property path.
read_json_field() {
    node -e 'const m = require(process.argv[1]); console.log(eval("m." + process.argv[2]))' "$1" "$2"
}

manifest_file="$(mktemp).json"
echo "$ORIGINAL_MANIFEST" >"$manifest_file"
set_extension_name "$manifest_file" "$DISPLAY_NAME"
assert_equals "test_set_extension_name_sets_name" \
    "$DISPLAY_NAME" "$(read_json_field "$manifest_file" name)"

assert_equals "test_set_extension_name_sets_toolbar_title" \
    "$DISPLAY_NAME" "$(read_json_field "$manifest_file" action.default_title)"

assert_equals "test_set_extension_name_keeps_version" \
    "4.9.137" "$(read_json_field "$manifest_file" version)"

manifest_without_action="$(mktemp).json"
echo '{"name": "Dark Reader"}' >"$manifest_without_action"
assert_equals "test_set_extension_name_without_action_succeeds" \
    "$SUCCESS" "$(exit_status_of set_extension_name "$manifest_without_action" "$DISPLAY_NAME")"

invalid_manifest="$(mktemp).json"
echo 'not json' >"$invalid_manifest"
assert_equals "test_set_extension_name_with_invalid_json_fails" \
    "$FAILURE" "$(exit_status_of set_extension_name "$invalid_manifest" "$DISPLAY_NAME")"

assert_equals "test_set_extension_name_with_missing_file_fails" \
    "$FAILURE" "$(exit_status_of set_extension_name "/nonexistent/manifest.json" "$DISPLAY_NAME")"
rm -f "$manifest_file" "$manifest_without_action" "$invalid_manifest"

# --- require_command ---
assert_equals "test_require_command_with_installed_command_succeeds" \
    "$SUCCESS" "$(exit_status_of require_command bash)"
assert_equals "test_require_command_with_missing_command_fails" \
    "$FAILURE" "$(exit_status_of require_command definitely-not-a-real-command)"

rm -f "$config_with_comment" "$config_with_quotes" "$config_with_repeat" \
    "$valid_config" "$config_without_bundle" "$config_with_command"

echo "$PASSED passed, $FAILED failed"
[[ "$FAILED" -eq 0 ]]
