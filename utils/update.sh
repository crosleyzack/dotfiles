#!/bin/bash

################################################################################
# Universal System Update Script
#
# Purpose:
#   Performs a comprehensive system update across all installed package
#   managers, programming language toolchains, and application frameworks.
#
# Behavior:
#   Detects and updates all available package managers and tools on the system:
#
#   Package Managers:
#   - apt (Debian/Ubuntu): update, dist-upgrade, autoremove, clean
#   - dnf (Fedora/RHEL): upgrade, distro-sync
#   - snap: refresh all snaps
#   - flatpak: update all flatpaks
#   - homebrew: update formulae and casks
#
#   Development Tools:
#   - rustup: repair and update the stable Rust toolchain
#   - uv: upgrade all uv tools
#
#   Configuration Management:
#   - ansible: run packages playbook
#   - home-manager: switch to latest configuration
#
#   Applications:
#   - vscode: update all extensions
#   - oh-my-zsh: update framework and plugins
#   - atuin: update shell history tool
#
# Environment Variables:
#   None
#
# Prerequisites:
#   - Sudo privileges (required for system package managers)
#   - Individual tools must be installed for their respective updates
#
# Note:
#   This script is safe to run on any system - it only updates tools that
#   are actually installed. Missing tools are silently skipped.
################################################################################

# Script to update machine fully
FILE_PATH=$(realpath $BASH_SOURCE)
DIR_PATH=$(dirname $FILE_PATH)

# home manager update
if [ -x "$(command -v home-manager)" ]; then
    bash $DIR_PATH/../nix/update.sh || echo "home manager update failed"
fi

# Apt packages
if [ -x "$(command -v apt)" ]; then
    sudo apt update
    sudo apt dist-upgrade --yes
    sudo apt autoremove
    sudo apt autoclean
    sudo apt clean
fi

# dnf packages
if [ -x "$(command -v dnf)" ]; then
    sudo dnf upgrade -y
    sudo dnf distro-sync
fi

# ansible
if [ -x "$(command -v ansible)" ]; then
    ansible-playbook -b "$DIR_PATH/../ansible/packages.yaml" --ask-become-pass
fi

# Update rust. Runs after home manager, because its garbage collection can
# delete the glibc that the Nix rustup patched into the toolchain. An install
# of an unchanged toolchain does nothing, so a broken one must be removed first.
if [ -x "$(command -v rustup)" ]; then
    if ! rustup run stable rustc --version >/dev/null 2>&1; then
        rustup toolchain uninstall stable
    fi
    rustup toolchain install stable
    rustup default stable
    rustup update
fi

# Update brew
if [ -x "$(command -v brew)" ]; then
    brew update
    brew upgrade
fi

# Update python tools. Nix manages uv itself, so "uv self update" would fail.
if [ -x "$(command -v uv)" ]; then
    uv tool upgrade --all
fi

# update snap
if [ -x "$(command -v snap)" ]; then
    sudo snap refresh
fi

# update flatpak
if [ -x "$(command -v flatpak)" ]; then
    flatpak update
fi

# update vscode extensions
if [ -x "$(command -v code)" ]; then
    code --update-extensions
fi

# update omz. omz is a zsh function, so bash cannot find or call it directly.
if [ -d "${ZSH:-$HOME/.oh-my-zsh}" ]; then
    zsh -ic "omz update"
fi

# update atuin-update
if [ -x "$(command -v atuin-update)" ]; then
    atuin-update
fi
