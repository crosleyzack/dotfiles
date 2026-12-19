# Dygma

configuration for [Dygma](https://dygma.com) keyboard config software [Bazecor](https://github.com/Dygmalab/Bazecor)

## Bazecor

[Setup via nix](../nix/pkgs/dygma.nix)

udev on a host that is not NixOS does not read the rules of a Nix package.
Copy them to `/etc` one time, then reload udev:

```bash
sudo cp ~/.nix-profile/lib/udev/rules.d/60-dygma.rules /etc/udev/rules.d/
sudo udevadm control --reload-rules && sudo udevadm trigger
```

## Layers

Stored in json files in this directory
