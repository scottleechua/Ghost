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

echo "Applying dark mode changes..."

TOGGLE_DARK="        const isParentDark = window.parent.document.documentElement.getAttribute('data-theme') === 'dark';"

DARK_STYLES=$(cat <<'EOL'
    html.dark {
        --black: #fff;
        --blackrgb: 255,255,255;
        --grey0: #fbfbfb;
        --grey1: #f9f9f9;
        --grey1rgb: 249,249,249;
        --grey2: #eaeaea;
        --grey3: #e1e1e1;
        --grey4: #dcdcdc;
        --grey5: #c5c5c5;
        --grey6: #aeaeae;
        --grey7: #979797;
        --grey8: #7f7f7f;
        --grey9: #686868;
        --grey10: #515151;
        --grey11: #474747;
        --grey12: #3d3d3d;
        --grey13: #333;
        --grey13rgb: 33,33,33;
        --grey14: #1d1d1d;
        --white: #000;
        --whitergb: 0,0,0;
    }
    /* The backdrop tints with --blackrgb, which is white above; keep it a dark tint */
    html.dark .gh-portal-popup-background {
        background: linear-gradient(315deg, rgba(0,0,0,0.4) 0%, rgba(0,0,0,0.3) 100%);
    }
EOL
)

COMPONENTS="$GHOST_ROOT/clients/portal/src/components"

# Edit popup-modal.jsx to add dark mode detection
TOGGLE_DARK="$TOGGLE_DARK" apply_patch "Detect dark mode in popup" "$COMPONENTS/popup-modal.jsx" \
    perl -pi -e 's/(const isMobile = window\.innerWidth < 480;\n)/$1$ENV{TOGGLE_DARK}\n/'
apply_patch "Pass dark mode to popup frame" "$COMPONENTS/popup-modal.jsx" \
    perl -pi -e 's/(dataDir=\{this\.context\.dir\})/$1\n          dataDark={isParentDark}/'

# Edit notification.jsx to add dark mode detection
TOGGLE_DARK="$TOGGLE_DARK" apply_patch "Detect dark mode in notification" "$COMPONENTS/notification.jsx" \
    perl -pi -e 's/(const \{ type, status, message, autoHide, duration, notificationCount \} = this\.state;\n)/$1$ENV{TOGGLE_DARK}\n/'
apply_patch "Pass dark mode to notification frame" "$COMPONENTS/notification.jsx" \
    perl -pi -e 's/(data-testid="portal-notification-frame")/$1\n          dataDark={isParentDark}/'

# Edit frame.tsx to accept dataDark and add dark/light class
apply_patch "Add dataDark prop type to frame" "$COMPONENTS/frame.tsx" \
    perl -pi -e 's/(dataDir\?: string \| undefined;)/$1\n  dataDark?: boolean;/'
apply_patch "Destructure dataDark in frame render" "$COMPONENTS/frame.tsx" \
    perl -pi -e "s/(dataDir = 'ltr',)/\$1\n      dataDark: _dataDark,/"
apply_patch "Add dark/light class to frame" "$COMPONENTS/frame.tsx" \
    perl -pi -e "s/(this\.forceUpdate\(\);)/this.iframeHtml.classList.add(this.props.dataDark ? 'dark' : 'light');\n      \$1/"

# Edit global.styles.ts to add dark mode styles before the body rule
DARK_STYLES="$DARK_STYLES" apply_patch "Add dark mode palette" "$COMPONENTS/global.styles.ts" \
    perl -0pi -e 's/^([ \t]*body \{)$/$ENV{DARK_STYLES}\n$1/m'