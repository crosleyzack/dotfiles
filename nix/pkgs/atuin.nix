{ pkgs, ... }:

{
  programs = {
      atuin = {
          enable = true;
          enableZshIntegration = true;
          settings = {
              style = "compact";
              search_mode = "fuzzy";
              # Atuin drops a command that matches any of these, so it never
              # stores or syncs it. secrets_filter covers known key formats.
              history_filter = [
                  "(?i)token"
                  "(?i)password"
                  "(?i)secret"
                  "(?i)api.?key"
              ];
          };
      };
  };
}

