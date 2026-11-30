#!/bin/bash

################################################################################
# Kernel Settings
#
# Purpose:
#   Sets the kernel parameters that the dotfiles need. Home-manager cannot
#   set them, because they apply to the whole system.
#
# Behavior:
#   1. Writes /etc/sysctl.d/60-dotfiles.conf, and replaces an earlier copy
#   2. Loads all sysctl.d files again, so the values apply without a reboot
#   3. Prints the values that are in effect
#
# Environment Variables:
#   None
#
# Prerequisites:
#   - Sudo privileges (required to write /etc/sysctl.d)
#
# Note:
#   A later file wins. The 60 prefix overrides the 65536 watches that
#   /usr/lib/sysctl.d/30-localsearch.conf sets.
################################################################################

set -euo pipefail

sudo tee /etc/sysctl.d/60-dotfiles.conf >/dev/null <<'EOF'
# Written by dotfiles/utils/sysctl.sh. Edit that script, not this file.

# A rootless kind cluster runs as this user and holds about 40 instances.
# At the default of 128, GNOME Shell extensions and editors cannot watch files.
fs.inotify.max_user_instances = 512
# The file indexer and editors on large repos need more than 65536 watches.
fs.inotify.max_user_watches = 524288
EOF

sudo sysctl --system >/dev/null
sysctl fs.inotify.max_user_instances fs.inotify.max_user_watches
