#!/bin/zsh

# Get the absolute path of the Ghost root directory
if [ -f "$0" ]; then
    # If script is called directly
    GHOST_ROOT="$(cd "$(dirname "$(dirname "$0")")" && pwd)"
else
    # If script is sourced
    GHOST_ROOT="$(cd "$(dirname "$(dirname "${BASH_SOURCE[0]}")")" && pwd)"
fi

# Verify we're in the correct directory
if [ ! -d "$GHOST_ROOT/clients/portal" ]; then
    echo "Error: Could not find Ghost root directory. Please run this script from the Ghost repository."
    exit 1
fi

# Change to portal directory
cd "$GHOST_ROOT/clients/portal"

source "$GHOST_ROOT/scottleechua/patch-helpers.zsh" || exit 1

echo "Applying custom accents..."

# Check if we have the required arguments
if [ $# -ne 4 ]; then
    echo "Error: This script requires 4 color arguments: primary_light secondary_light primary_dark secondary_dark"
    exit 1
fi

PRIMARY_LIGHT=$1
SECONDARY_LIGHT=$2
PRIMARY_DARK=$3
SECONDARY_DARK=$4

LIGHT_ACCENTS=$(cat <<EOL
        --portal-primary-accent: ${PRIMARY_LIGHT};
        --portal-secondary-accent: ${SECONDARY_LIGHT};
EOL
)

DARK_ACCENTS=$(cat <<EOL
        --portal-primary-accent: ${PRIMARY_DARK};
        --portal-secondary-accent: ${SECONDARY_DARK};
EOL
)

LINK_STYLE=$(cat <<'EOL'
    a {
        color: var(--portal-primary-accent);
    }
EOL
)

COMPONENTS="$GHOST_ROOT/clients/portal/src/components"

# Edit global.styles.ts to add custom accent variables
INSERT="$LIGHT_ACCENTS" apply_patch "Add light accent variables" "$COMPONENTS/global.styles.ts" \
    perl -pi -e 's/(:root \{\n)/$1$ENV{INSERT}\n/'
INSERT="$DARK_ACCENTS" apply_patch "Add dark accent variables" "$COMPONENTS/global.styles.ts" \
    perl -pi -e 's/(html\.dark \{\n)/$1$ENV{INSERT}\n/'

# Delete the brand color from the link buttons ('Sign in' / 'Sign up') on every page that has one
for page in signup-page.jsx signin-page.jsx offer-page.jsx support-success.tsx; do
    apply_patch "Remove brand color from link button" "$COMPONENTS/pages/$page" \
        perl -0pi -e 's/(className="gh-portal-btn gh-portal-btn-link"[^>]*?)\s*style=\{\{ color: brandColor \}\}/$1/g'
done

# Add link style to .gh-portal-signup-terms-content p in signup-page.jsx
INSERT="$LINK_STYLE" apply_patch "Color terms links with primary accent" "$COMPONENTS/pages/signup-page.jsx" \
    perl -pi -e 's/(\.gh-portal-signup-terms-content p \{\n)/$1$ENV{INSERT}\n/'

# Use the accents for primary buttons in action-button.tsx: primary accent as
# background, secondary accent as text color.
apply_patch "Use primary accent as button background" "$COMPONENTS/common/action-button.tsx" \
    perl -pi -e "s/const backgroundColor = brandColor \|\| '#3eb0ef';/const backgroundColor = 'var(--portal-primary-accent)';/"
apply_patch "Use secondary accent as button text color" "$COMPONENTS/common/action-button.tsx" \
    perl -pi -e "s/\.\.\.\(isPrimary \? \{ backgroundColor \} : \{\}\),/...(isPrimary ? { backgroundColor, color: 'var(--portal-secondary-accent)' } : {}),/"

# Modify background in switch.tsx
apply_patch "Use primary accent for switches" "$COMPONENTS/common/switch.tsx" \
    perl -0pi -e 's/(\.gh-portal-for-switch input:checked \+ \.input-toggle-component \{\n[ \t]*)background:[^\n]*;/${1}background: var(--portal-primary-accent);/'