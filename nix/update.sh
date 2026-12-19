#!/bin/bash
set -e

################################################################################
# Nix Home Manager Update Script
#
# Purpose:
#   Updates the flake inputs and applies the latest home-manager configuration.
#
# Behavior:
#   1. Runs nix flake update to get the latest nixpkgs revision
#   2. Dry-runs the build; reverts flake.lock if it fails, or if a large package is not in the binary cache
#   3. Switches to the updated home-manager configuration using the flake
#   4. Creates a backup of the previous configuration before switching
#   5. Expires generations older than 10 days and collects garbage
#
# Environment Variables:
#   None
#
# Prerequisites:
#   - home-manager must be installed
#   - flake.nix must hold a configuration under the id of this machine
################################################################################

FILE_PATH=$(realpath $BASH_SOURCE)
DIR_PATH=$(dirname $FILE_PATH)

# The id names the configuration of flake.nix. install.sh wrote the file, and
# home manager sets the variable in every login shell. Either one serves.
SYSTEM_ID_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/nix-system-id"
NIX_SYSTEM_ID="${NIX_SYSTEM_ID:-}"
if [ -z "$NIX_SYSTEM_ID" ] && [ -r "$SYSTEM_ID_FILE" ]; then
    NIX_SYSTEM_ID="$(cat "$SYSTEM_ID_FILE")"
fi
if [ -z "$NIX_SYSTEM_ID" ] || [ ! -d "$DIR_PATH/$NIX_SYSTEM_ID" ]; then
    printf "Error: no configuration for system '%s'.\nRun install.sh, or set NIX_SYSTEM_ID to 'framework', 'lenovo', or 'google'.\n" "$NIX_SYSTEM_ID" >&2
    exit 1
fi
echo "updating $NIX_SYSTEM_ID system"

# Update flake inputs to get the latest nixpkgs revision
nix flake update --flake $DIR_PATH

# Packages that should never be built from source (e.g. they take hours to compile).
# If any of these are not in the binary cache, revert flake.lock and wait for the cache to catch up.
# Each name is the start of a derivation name, before its version.
PACKAGES_TO_NEVER_BUILD=(
    chromium # bazecor (electron app), vhs (uses playwright for rendering)
    dotnet-sdk # azure-cli
    vscode
    mysql
    postgresql
    gcc
)

# A dry run of the activation package lists what the switch below would build:
# the real closure, with unfree, the unstable overlay, and the substituters of
# nix.conf. A failed dry run stops the update, because it proves nothing.
FLAKE_OUTPUT="$DIR_PATH#homeConfigurations.$NIX_SYSTEM_ID.activationPackage"
if ! DRY_RUN=$(nix build "$FLAKE_OUTPUT" --dry-run 2>&1); then
    echo "$DRY_RUN" >&2
    echo "ERROR: the dry run of $FLAKE_OUTPUT failed. Reverting flake.lock."
    git -C $DIR_PATH checkout -- flake.lock
    exit 1
fi
# The paths to build come after "will be built:", and end at the next header.
TO_BUILD=$(echo "$DRY_RUN" | sed -n '/will be built:/,/will be fetched/p' | grep '/nix/store/' || true)
NAMES=$(IFS='|'; echo "${PACKAGES_TO_NEVER_BUILD[*]}")
if BLOCKED=$(echo "$TO_BUILD" | grep -E "/nix/store/[a-z0-9]{32}-($NAMES)(-unwrapped|-wrapped)?-[0-9]"); then
    echo "ERROR: these packages are not in the binary cache and would be built from source:"
    echo "$BLOCKED"
    echo "Reverting flake.lock. Try again in a few hours once the cache has caught up."
    git -C $DIR_PATH checkout -- flake.lock
    exit 1
fi

# home-manager switch. The text after "#" names the configuration of flake.nix,
# which holds one for each machine under the id of that machine.
cd $DIR_PATH && home-manager switch -b backup --flake ".#$NIX_SYSTEM_ID"

# delete older generations. 10 days arbitrary to balance having generations
# to revert to while minimizing storage
home-manager expire-generations "-10 days"
nix-collect-garbage
