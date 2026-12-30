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

source "$GHOST_ROOT/scottleechua/patch-helpers.zsh" || exit 1

PAGES="$GHOST_ROOT/clients/portal/src/components/pages"

echo "Replacing icon with logo..."

# Replace SiteIcon with SiteLogo in signup-page.jsx and signin-page.jsx
for page in signup-page.jsx signin-page.jsx; do
    apply_patch "Rename SiteIcon to SiteLogo" "$PAGES/$page" perl -pi -e 's/SiteIcon/SiteLogo/g'
    apply_patch "Rename siteIcon to siteLogo" "$PAGES/$page" perl -pi -e 's/siteIcon/siteLogo/g'
    apply_patch "Use site.logo instead of site.icon" "$PAGES/$page" perl -pi -e 's/site\.icon/site.logo/g'
done

# Delete width = 60px
apply_patch "Remove fixed logo width" "$PAGES/signup-page.jsx" perl -ni -e 'print unless /width: 60px;/'

# Replace the mobile media query block for .gh-portal-signup-logo
apply_patch "Replace mobile logo size" "$PAGES/signup-page.jsx" \
    perl -0pi -e 's/(\@media \(max-width: 480px\) \{\n[ \t]*\.gh-portal-signup-logo \{\n)[^}]*\}/$1        height: 80px;\n        margin: 48px auto;\n    }/'
