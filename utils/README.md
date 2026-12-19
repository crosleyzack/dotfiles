# Utils

Useful tools for managing dotfiles

### av.sh

Sets the default microphone and camera to the first PipeWire sources whose name holds `DEVICE_NAME`.
The match ignores case, and the default is `C920`.
Use it to switch between the laptop devices and an external USB device:
`DEVICE_NAME=laptop ./av.sh`.
It needs `wpctl` from WirePlumber.

### security.sh

Hardens the system and then reports its security status.
It turns on `ufw`, which denies incoming connections and allows outgoing ones,
and it sets the `sudo` password timeout to 1 minute in `/etc/sudoers.d/timeout`.
It then checks AppArmor or SELinux, LUKS disk encryption, Secure Boot, and the TPM,
and prints a warning for each one that is off.
It changes only those two settings, and it needs `sudo`.

### devices.sh

Changes device settings, currently just prevents touchpad from "saving power". (TODO make sure this still works)

### update.sh

Updates system including `apt`, `nix` and home manager, `rustup`, `uv` tools, and more.

### clean.sh

Frees disk space held by `nix`, `apt`, `snap`, `pre-commit`, `go`, container tools, scanner databases, and more.
The script cleans only the tools that are installed.
It keeps the Go module cache and tagged container images, because a download of them again is slow.
It deletes all kind clusters, and their state is lost.

### sysctl.sh

Sets kernel parameters that home-manager cannot set, because they apply to the whole system.
It writes `/etc/sysctl.d/60-dotfiles.conf` and loads it without a reboot.
It raises the inotify limits, so a rootless kind cluster does not leave GNOME Shell extensions and editors unable to watch files.

### rootless_docker.sh

Switches Docker to rootless mode, so the daemon runs as the current user instead of root.
Debian and Ubuntu only.
Exits early if podman is installed, because podman is already rootless.
Uncomment `DOCKER_HOST` in [nix/pkgs/docker.nix](../nix/pkgs/docker.nix) afterwards.
