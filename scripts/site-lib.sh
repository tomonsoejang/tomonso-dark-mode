#!/usr/bin/env bash
# Helpers that check the static website in site/public. Pure functions:
# inputs come from arguments, results from exit status and stdout.

# Checks that a site path such as "/help/#install" is served by a file in the
# public directory, and that its #anchor, if any, exists on that page.
# @param $1 path to the public directory
# @param $2 site path, starting with "/"
# @returns 0 when the page (and anchor) exist, 1 otherwise
resolve_site_path() {
    local public_dir="$1" site_path="$2"
    local path_part="${site_path%%#*}" anchor=""
    [[ "$site_path" == *"#"* ]] && anchor="${site_path#*#}"

    local file
    if [[ "$path_part" == */ ]]; then
        file="$public_dir${path_part}index.html"
    else
        file="$public_dir$path_part"
    fi
    [[ -f "$file" ]] || return 1
    if [[ -n "$anchor" ]]; then
        grep -q "id=\"$anchor\"" "$file" || return 1
    fi
}

# Prints the internal links (href or src starting with "/") of one HTML file,
# one per line. A bare "#anchor" link is printed relative to the page itself.
# @param $1 path to the HTML file
# @param $2 the file's own site path, such as "/help/"
# @returns the links on stdout
list_internal_links() {
    local html_file="$1" own_path="$2"
    grep -oE '(href|src)="[/#][^"]*"' "$html_file" \
        | sed -E 's/^(href|src)="//; s/"$//' \
        | sed "s|^#|${own_path}#|"
}

# Prints the site path of an HTML file in the public directory.
# @param $1 path to the public directory
# @param $2 path to the HTML file
# @returns the site path on stdout, e.g. "/" or "/help/" or "/404.html"
site_path_of() {
    local public_dir="$1" html_file="$2"
    local relative="${html_file#"$public_dir"}"
    if [[ "$relative" == */index.html ]]; then
        echo "${relative%index.html}"
    else
        echo "$relative"
    fi
}

# Lists broken internal links across every HTML page in the public directory.
# @param $1 path to the public directory
# @returns 0 when every link resolves, 1 otherwise ("page -> link" lines on stdout)
find_broken_links() {
    local public_dir="$1" broken=0 html_file own_path link
    while IFS= read -r html_file; do
        own_path="$(site_path_of "$public_dir" "$html_file")"
        while IFS= read -r link; do
            [[ -z "$link" ]] && continue
            if ! resolve_site_path "$public_dir" "$link"; then
                echo "$own_path -> $link"
                broken=1
            fi
        done < <(list_internal_links "$html_file" "$own_path")
    done < <(find "$public_dir" -name '*.html' | sort)
    return "$broken"
}
