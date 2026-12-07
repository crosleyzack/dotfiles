{ pkgs, ... }:

let
  gdbus = "${pkgs.glib.bin}/bin/gdbus";
  # power-profiles-daemon cannot pick a profile by power source. Its battery
  #  aware mode only tunes the energy preference within the profile. This
  #  sets the profile at login and at each AC change; a manual choice holds
  #  until the next change.
  power-profile-switch = pkgs.writeShellScript "power-profile-switch" ''
    set -eu
    apply() {
      case "$(${gdbus} call --system --dest org.freedesktop.UPower \
          --object-path /org/freedesktop/UPower \
          --method org.freedesktop.DBus.Properties.Get org.freedesktop.UPower OnBattery)" in
        *true*) profile=power-saver ;;
        *) profile=performance ;;
      esac
      ${gdbus} call --system --dest org.freedesktop.UPower.PowerProfiles \
        --object-path /org/freedesktop/UPower/PowerProfiles \
        --method org.freedesktop.DBus.Properties.Set \
        org.freedesktop.UPower.PowerProfiles ActiveProfile "<'$profile'>" >/dev/null
    }
    apply
    ${gdbus} monitor --system --dest org.freedesktop.UPower --object-path /org/freedesktop/UPower |
      while read -r line; do
        case "$line" in *OnBattery*) apply ;; esac
      done
  '';
in
{
  systemd.user.services.power-profile-switch = {
    Unit.Description = "Power profile by power source";
    Service = {
      ExecStart = "${power-profile-switch}";
      # the monitor ends when UPower restarts
      Restart = "always";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # home-manager cannot write logind.conf, so a block inhibitor stops logind
  #  acting on the lid, as gsd-power does when an external monitor is attached.
  systemd.user.services.lid-switch-inhibit = {
    Unit.Description = "Ignore lid close";
    Service = {
      ExecStart = "${pkgs.systemd}/bin/systemd-inhibit --what=handle-lid-switch --mode=block --who=home-manager --why=\"Lid close does not suspend\" ${pkgs.coreutils}/bin/sleep infinity";
      Restart = "always";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
