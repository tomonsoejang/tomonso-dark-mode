#!/usr/bin/env bash
# Tests for scripts/site-lib.sh, plus checks on the real site in site/public.
# Run: tests/test-site.sh
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../scripts/site-lib.sh
source "$REPO_ROOT/scripts/site-lib.sh"

readonly PUBLIC_DIR="$REPO_ROOT/site/public"
readonly LINKS_FILE="$REPO_ROOT/extension/src/utils/links.ts"
readonly SUCCESS="0"
readonly FAILURE="1"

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
    "$@" >/dev/null 2>&1
    echo $?
}

# Builds a fake public directory: an index page and a help page with one anchor.
make_public_dir() {
    local public_dir
    public_dir="$(mktemp -d)"
    mkdir -p "$public_dir/help"
    printf '%s\n' '<a href="/help/#install">Install</a> <img src="/icon.png">' >"$public_dir/index.html"
    printf '%s\n' '<h2 id="install">Install</h2> <a href="#install">here</a>' >"$public_dir/help/index.html"
    touch "$public_dir/icon.png"
    echo "$public_dir"
}

# --- resolve_site_path ---
fake_dir="$(make_public_dir)"
assert_equals "test_resolve_site_path_with_directory_path_finds_index" \
    "$SUCCESS" "$(exit_status_of resolve_site_path "$fake_dir" "/help/")"
assert_equals "test_resolve_site_path_with_existing_anchor_succeeds" \
    "$SUCCESS" "$(exit_status_of resolve_site_path "$fake_dir" "/help/#install")"
assert_equals "test_resolve_site_path_with_missing_anchor_fails" \
    "$FAILURE" "$(exit_status_of resolve_site_path "$fake_dir" "/help/#uninstall")"
assert_equals "test_resolve_site_path_with_file_path_succeeds" \
    "$SUCCESS" "$(exit_status_of resolve_site_path "$fake_dir" "/icon.png")"
assert_equals "test_resolve_site_path_with_missing_page_fails" \
    "$FAILURE" "$(exit_status_of resolve_site_path "$fake_dir" "/privacy/")"

# --- list_internal_links ---
assert_equals "test_list_internal_links_returns_href_and_src" \
    "/help/#install
/icon.png" "$(list_internal_links "$fake_dir/index.html" "/")"
assert_equals "test_list_internal_links_makes_bare_anchor_page_relative" \
    "/help/#install" "$(list_internal_links "$fake_dir/help/index.html" "/help/")"

# --- site_path_of ---
assert_equals "test_site_path_of_root_index_is_slash" \
    "/" "$(site_path_of "$fake_dir" "$fake_dir/index.html")"
assert_equals "test_site_path_of_nested_index_ends_with_slash" \
    "/help/" "$(site_path_of "$fake_dir" "$fake_dir/help/index.html")"

# --- find_broken_links ---
assert_equals "test_find_broken_links_with_valid_site_succeeds" \
    "$SUCCESS" "$(exit_status_of find_broken_links "$fake_dir")"
printf '%s\n' '<a href="/missing/">x</a>' >>"$fake_dir/index.html"
assert_equals "test_find_broken_links_reports_missing_page" \
    "/ -> /missing/" "$(find_broken_links "$fake_dir")"
rm -rf "$fake_dir"

# --- the real site ---
assert_equals "test_real_site_has_no_broken_internal_links" \
    "" "$(find_broken_links "$PUBLIC_DIR")"

# Pages the extension links to (see extension/src/utils/links.ts).
readonly EXTENSION_LINKED_PATHS=("/help/" "/help/#developer-tools" "/privacy/" "/terms/")
for linked_path in "${EXTENSION_LINKED_PATHS[@]}"; do
    assert_equals "test_real_site_serves_extension_link_${linked_path}" \
        "$SUCCESS" "$(exit_status_of resolve_site_path "$PUBLIC_DIR" "$linked_path")"
done
assert_equals "test_extension_links_point_at_the_site_domain" \
    "$SUCCESS" "$(exit_status_of grep -q "HOMEPAGE_URL = 'https://darkmode.tomonso.com'" "$LINKS_FILE")"
assert_equals "test_extension_developer_tools_link_matches_site_anchor" \
    "$SUCCESS" "$(exit_status_of grep -q '/help/#developer-tools' "$LINKS_FILE")"

assert_equals "test_real_site_pages_have_no_scripts" \
    "" "$(grep -rl '<script' "$PUBLIC_DIR" --include='*.html')"
assert_equals "test_real_site_sets_content_security_policy" \
    "$SUCCESS" "$(exit_status_of grep -q "Content-Security-Policy: default-src 'none'" "$PUBLIC_DIR/_headers")"
assert_equals "test_wrangler_config_routes_the_site_domain" \
    "$SUCCESS" "$(exit_status_of grep -q '"pattern": "darkmode.tomonso.com", "custom_domain": true' "$REPO_ROOT/site/wrangler.jsonc")"

echo "$PASSED passed, $FAILED failed"
[[ "$FAILED" -eq 0 ]]
