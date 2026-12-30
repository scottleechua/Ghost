#!/bin/zsh
set -euo pipefail

# Update SHA-pinned GitHub Actions in .github/workflows/portal-sodosearch-sync.yml
# to their latest GitHub release tag and peeled commit SHA.
# Touches only portal-sodosearch-sync.yml so upstream workflows stay conflict-free.

GHOST_ROOT="${0:A:h:h}"
WORKFLOW="$GHOST_ROOT/.github/workflows/portal-sodosearch-sync.yml"

if [ ! -f "$WORKFLOW" ]; then
    echo "Error: $WORKFLOW not found" >&2
    exit 1
fi

# Extract unique owner/repo names from SHA-pinned `uses:` lines (skip local `./` actions)
repos=("${(@f)$(perl -ne 'if (/uses:\s+([A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+)\@[0-9a-f]{40}/) { print "$1\n" }' "$WORKFLOW" | sort -u)}")

if [ -z "${repos[1]:-}" ]; then
    echo "No SHA-pinned actions found in $WORKFLOW"
    exit 0
fi

curl_args=(-sfL -H "Accept: application/vnd.github+json")
if [ -n "${GITHUB_TOKEN:-}" ]; then
    curl_args+=(-H "Authorization: Bearer $GITHUB_TOKEN")
fi

updated=0
for repo in "${repos[@]}"; do
    tag=$(curl "${curl_args[@]}" "https://api.github.com/repos/$repo/releases/latest" | jq -r '.tag_name // empty')
    if [ -z "$tag" ]; then
        echo "Error: could not fetch latest release tag for $repo" >&2
        exit 1
    fi

    # Resolve tag to commit SHA (preferring peeled ^{} for annotated tags)
    refs=$(git ls-remote "https://github.com/$repo.git" "refs/tags/${tag}^{}" "refs/tags/${tag}")
    sha=$(printf '%s\n' "$refs" | awk '$2 ~ /\^\{\}$/ { print $1; found=1; exit } END { if (!found) exit 1 }' || true)
    if [ -z "$sha" ]; then
        sha=$(printf '%s\n' "$refs" | awk 'NR == 1 { print $1 }')
    fi
    if [[ ! "$sha" =~ ^[0-9a-f]{40}$ ]]; then
        echo "Error: could not resolve commit SHA for $repo@$tag" >&2
        exit 1
    fi

    current=$(REPO="$repo" perl -ne 'if (m{uses:\s+\Q$ENV{REPO}\E\@([0-9a-f]{40})(?:\s*#\s*(\S+))?}) { print "$1 $2\n"; exit }' "$WORKFLOW")
    current_sha="${current%% *}"
    current_tag="${current#* }"

    if [ "$current_sha" = "$sha" ] && [ "$current_tag" = "$tag" ]; then
        echo "$repo: up to date ($tag @ ${sha:0:10})"
    else
        REPO="$repo" SHA="$sha" TAG="$tag" perl -pi -e '
            s{(uses:\s+\Q$ENV{REPO}\E\@)[0-9a-f]{40}(\s*#.*)?}{"$1$ENV{SHA} # $ENV{TAG}"}e
        ' "$WORKFLOW"
        echo "$repo: ${current_tag:-${current_sha:0:10}} -> $tag (${sha:0:10})"
        updated=1
    fi
done

if [ "$updated" -eq 1 ]; then
    echo
    echo "Updated .github/workflows/portal-sodosearch-sync.yml. Review with:"
    echo "  git -C $GHOST_ROOT diff .github/workflows/portal-sodosearch-sync.yml"
fi
