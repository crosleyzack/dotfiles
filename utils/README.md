# Utils

Useful tools for managing dotfiles

### devices.sh

Changes device settings, currently just prevents touchpad from "saving power". (TODO make sure this still works)

### update.sh

Updates system including `apt`, `nix`, `python`, and more.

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
