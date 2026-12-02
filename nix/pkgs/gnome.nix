{ config, pkgs, ... }:

let
  window-calls = pkgs.gnomeExtensions.window-calls;
in
{
  # startup/position_windows.sh moves the windows over the D-Bus interface of
  # this extension. The environment of GNOME Shell holds no ~/.nix-profile/share
  # in XDG_DATA_DIRS. Thus home.packages is not sufficient, and the link goes
  # to the directory of user extensions.
  home.file.".local/share/gnome-shell/extensions/${window-calls.extensionUuid}".source =
    "${window-calls}/share/gnome-shell/extensions/${window-calls.extensionUuid}";

  # This sets up the gnome environment to preferred settings, a
  #  pseudo-i3 environment with fixed desktops and shortcuts to
  #  move between them
  dconf.settings = {
      # fractional scaling for modern display environment
      "org/gnome/mutter" = {
        experimental-features = [
            "scale-monitor-framebuffer"
        ];
        edge-tiling = false;
      };
      # turn off animations for performance
      "org/gnome/desktop/interface" = {
        enable-animations = false;
        color-scheme      = "prefer-dark";
      };
      # fixed 10 workspaces like i3 environment
      "org/gnome/desktop/wm/preferences" = {
        num-workspaces = 10;
      };
      "org/gnome/desktop/wm/keybindings" = {
        # super-# goes to that virtual desktop
        switch-to-workspace-1  = ["<Super>1"];
        switch-to-workspace-2  = ["<Super>2"];
        switch-to-workspace-3  = ["<Super>3"];
        switch-to-workspace-4  = ["<Super>4"];
        switch-to-workspace-5  = ["<Super>5"];
        switch-to-workspace-6  = ["<Super>6"];
        switch-to-workspace-7  = ["<Super>7"];
        switch-to-workspace-8  = ["<Super>8"];
        switch-to-workspace-9  = ["<Super>9"];
        switch-to-workspace-10 = ["<Super>0"];
        # super-shift-# moves window to that virtual desktop
        move-to-workspace-1  = ["<Super><Shift>1"];
        move-to-workspace-2  = ["<Super><Shift>2"];
        move-to-workspace-3  = ["<Super><Shift>3"];
        move-to-workspace-4  = ["<Super><Shift>4"];
        move-to-workspace-5  = ["<Super><Shift>5"];
        move-to-workspace-6  = ["<Super><Shift>6"];
        move-to-workspace-7  = ["<Super><Shift>7"];
        move-to-workspace-8  = ["<Super><Shift>8"];
        move-to-workspace-9  = ["<Super><Shift>9"];
        move-to-workspace-10 = ["<Super><Shift>0"];
        # cycle through workspaces
        cycle-windows          = ["<Super>Tab"];
        cycle-windows-backward = ["<Super><Shift>Tab"];
        cycle-group            = ["<Super>a"];
        cycle-group-backward   = ["<Super><Shift>a"];
        # move windows to location within workspace
        move-to-side-e        = ["<Super><Shift>l"];
        move-to-side-n        = ["<Super><Shift>k"];
        move-to-side-s        = ["<Super><Shift>j"];
        move-to-side-w        = ["<Super><Shift>h"];
        maximize-horizontally = ["<Super>s"];
        maximize-vertically   = ["<Super>v"];
        maximize              = ["<Super>Up" "<Super><Shift>minus" "<Super>underscore"];
        unmaximize            = ["<Super>Down"];
        toggle-fullscreen     = ["<Super>f"];
        close                 = ["<Super>q" "<Alt>F4"];
      };
      # Mutter reads the tiling commands. The window manager path holds none
      # of them.
      "org/gnome/mutter/keybindings" = {
        toggle-tiled-left  = ["<Super>Left"];
        toggle-tiled-right = ["<Super>Right"];
      };
      # remove ubuntu sidebar dock
      "org/gnome/shell" = {
        disabled-extensions = [ "ubuntu-dock@ubuntu.com" ];
        enabled-extensions = [
          "auto-move-windows@gnome-shell-extensions.gcampax.github.com"
          window-calls.extensionUuid
        ];
      };
      "org/gnome/shell/extensions/dash-to-dock" = {
        dock-fixed  = false;
        intellihide = true;
      };
      "org/gnome/settings-daemon/plugins/media-keys" = {
        terminal    = ["<Super>Return"];
        screensaver = ["<Super><Shift>l"];
      };
      # disable location services
      "org/gnome/system/location" = {
        enabled = false;
      };
      # disable automatic problem reporting and telemetry
      "org/gnome/desktop/privacy" = {
        report-technical-problems = false;
        send-software-usage-stats = false;
        remember-recent-files = false;
        remember-app-usage = false;
        remove-old-temp-files = true;
        remove-old-trash-files = true;
        old-files-age = 7;
      };
      # disable gnome software telemetry
      "org/gnome/software" = {
        allow-updates = false;
        download-updates = false;
        download-updates-notify = false;
      };
      # never suspend on AC; ac-idle-inhibit covers the lock
      "org/gnome/settings-daemon/plugins/power" = {
        sleep-inactive-ac-type    = "nothing";
        sleep-inactive-ac-timeout = 0;
      };
      # screen lock settings
      "org/gnome/desktop/session" = {
        idle-delay = 300;
      };
      "org/gnome/desktop/screensaver" = {
        lock-enabled = true;
        lock-delay = 0;
        idle-activation-enabled = true;
      };
      # keep the file indexer out of caches and bulk data; the first four
      #  entries are the upstream defaults. The Tracker3 schema still uses the
      #  tracker (not tracker3) dconf path. Entries must be folder names, because
      #  localsearch rejects absolute paths; these match at any depth.
      "org/freedesktop/tracker/miner/files" = {
        ignored-directories = [
          "po"
          "CVS"
          "core-dumps"
          "lost+found"
          "tmp"
          "go"
          "snap"
        ];
      };
  };
}
