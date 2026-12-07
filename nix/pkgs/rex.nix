{ pkgs, lib, ... }:

let
  # Upstream publishes only prebuilt binaries. The "stable/latest" URL
  # redirects to a commit-pinned path, so we pin that path for a fixed hash.
  # To update, follow the redirect of stable/latest/rex-linux-amd64.tar.gz.
  rev = "fd6318a2a8b1aeb29f554dc25d55aaaa8febbdb0";

  sources = {
    x86_64-linux = {
      arch = "amd64";
      hash = "sha256-XtvQI+g3uIzDdrVHrAyECAkZMLphy5QeW0KdoeIqGaw=";
    };
    aarch64-linux = {
      arch = "arm64";
      hash = "sha256-hmj5qJXEROGMbfgwlOKQzbkgxa58vJLrTT4S/BDQXOo=";
    };
  };

  source = sources.${pkgs.stdenv.hostPlatform.system};

  rex = pkgs.stdenv.mkDerivation {
    pname = "rex";
    version = "0-unstable-${builtins.substring 0 7 rev}";

    src = pkgs.fetchurl {
      url = "https://dl.superlogical.com/releases/rex/stable/${rev}/rex-linux-${source.arch}.tar.gz";
      inherit (source) hash;
    };

    sourceRoot = ".";

    nativeBuildInputs = [ pkgs.autoPatchelfHook ];

    installPhase = ''
      runHook preInstall
      install -Dm755 rex $out/bin/rex
      runHook postInstall
    '';

    meta = with lib; {
      description = "Terminal session server built on libghostty";
      homepage = "https://www.superlogical.com/rex";
      license = licenses.unfree;
      sourceProvenance = [ sourceTypes.binaryNativeCode ];
      platforms = builtins.attrNames sources;
      mainProgram = "rex";
    };
  };
in
{
  home.packages = [ rex ];

  # Mirrors tmux.nix. A tmux window is a Rex tab. The server reads this file,
  # so it applies to every client of this machine's server. Copy mode keys
  # cannot be rebound; the built-in v and y already match tmux.nix.
  xdg.configFile."rex/init.lua".text = ''
    local function prefix(key, action, args)
      rex.bind("ctrl+w>" .. key, action, args)
    end

    -- Press the prefix twice to send it, for vim window commands.
    prefix("ctrl+w", "pane.send_key", { key = "ctrl+w" })
    prefix("`", "client.config.reload")

    -- tmux defaults
    prefix("c", "client.tab.new")
    prefix("n", "client.tab.next")
    prefix("shift+7", "client.tab.close")
    prefix("z", "pane.zoom")
    -- baseIndex is 0 in tmux, but Rex counts tabs from 1.
    for i = 0, 9 do
      prefix(tostring(i), "client.tab.goto", { index = i + 1 })
    end

    -- sessionist
    prefix("g", "session.switch")
    prefix("shift+c", "session.new")
    prefix("shift+x", "session.close")

    prefix("h", "pane.focus", { direction = "left" })
    prefix("j", "pane.focus", { direction = "down" })
    prefix("k", "pane.focus", { direction = "up" })
    prefix("l", "pane.focus", { direction = "right" })
    prefix("s", "pane.split", { direction = "down" })
    prefix("shift+s", "pane.split", { direction = "down" })
    prefix("v", "pane.split", { direction = "right" })
    prefix(";", "client.navigate.back")
    prefix("p", "client.navigate.back")
    prefix("q", "pane.close")
    prefix("w", "pane.focus_next")
    prefix("shift+w", "pane.focus_previous")
    prefix("shift+4", "session.rename")
    prefix(",", "client.tab.rename")
    prefix("-", "pane.resize", { direction = "down", amount = 5 })
    prefix("shift+=", "pane.resize", { direction = "up", amount = 5 })
    prefix("shift+,", "pane.resize", { direction = "left", amount = 5 })
    prefix("shift+.", "pane.resize", { direction = "right", amount = 5 })
    prefix("shift+-", "pane.zoom")
    prefix("=", "pane.balance")
    -- Rex has no main-pane layouts; move the pane to that edge instead.
    prefix("shift+h", "pane.move", { direction = "left" })
    prefix("shift+j", "pane.move", { direction = "down" })
    prefix("shift+k", "pane.move", { direction = "up" })
    prefix("shift+l", "pane.move", { direction = "right" })
    prefix("o", "pane.close_others")
    prefix("shift+p", "session.previous")
    prefix("\\", "session.switch")
    prefix("space", "client.sidebar.toggle")
    prefix("shift+8", "pane.move_to_tab")
    prefix("[", "pane.copy_mode.enter")
    prefix("]", "pane.paste")
  '';
}
