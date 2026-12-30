#!/bin/zsh

# Shared helpers for the Portal and SodoSearch customization scripts. Source this file; do not run it.

# Run a command that edits a file in place, and fail if the file comes out unchanged.
# Upstream reformats Portal's source from time to time, and a patch whose anchor
# no longer matches would otherwise be skipped silently.
#
# Usage: apply_patch <description> <file> <command> [args...]
# The file path is appended as the last argument of the command.
apply_patch() {
    local description="$1"
    local file="$2"
    shift 2

    if [ ! -f "$file" ]; then
        echo "Error: patch target not found: $description"
        echo "       $file"
        exit 1
    fi

    local before="$(cksum < "$file")"
    "$@" "$file"

    if [ "$(cksum < "$file")" = "$before" ]; then
        echo "Error: patch did not apply: $description"
        echo "       $file"
        exit 1
    fi
}

# Compute the version string for a Ghost client app (<package.json version>+<short commit SHA>).
# Ghost publishes patch releases continuously from CI without bumping package.json in git,
# so appending the latest commit touching the app (or its en i18n files) tracks patch changes.
#
# Usage: app_version <ghost_root> <app_dir> [extra_paths...]
app_version() {
    local ghost_root="$1"
    local app_dir="$2"
    shift 2

    local pkg_ver sha
    pkg_ver=$(jq -r '.version' "$ghost_root/$app_dir/package.json") || return 1
    sha=$(git -C "$ghost_root" log -n 1 --format=%h -- "$app_dir" "$@") || return 1

    if [ -n "$sha" ]; then
        echo "${pkg_ver}+${sha}"
    else
        echo "$pkg_ver"
    fi
}
