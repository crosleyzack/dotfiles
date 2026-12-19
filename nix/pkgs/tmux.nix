{ config, pkgs, ... }:

{
  home.shellAliases = {
    # easy command to create main tmux session
    tmuxnew = "${pkgs.tmux}/bin/tmux new-session -d -A -s main";
    # easy command to attach to main tmux session
    tmuxbind = "${pkgs.tmux}/bin/tmux a -t main";
  };
  programs = {
    tmux = {
      enable = true;
      baseIndex = 0;
      historyLimit = 1000000;
      # The profile path outlives a garbage collection, and a store path does not.
      shell = "${config.home.profileDirectory}/bin/zsh";
      terminal = "tmux-256color";
      # use vi mode with C-w to mirror nvim bindings
      keyMode = "vi";
      prefix = "C-w";
      plugins = with pkgs; [
        {
          # save out tmux state
          plugin = tmuxPlugins.resurrect;
          extraConfig = ''
            set -g @resurrect-strategy-vim 'session'
            set -g @resurrect-capture-pane-contents 'on'
            set -g @resurrect-save '!'
            set -g @resurrect-restore '@'
            set -g @resurrect-dir '$HOME/.config/tmux/resurrect'
            # A save holds the command of each pane, and the Nix wrappers run
            # store paths, e.g. vim-full/bin/vim -u <store>-vimrc. Reduce each to
            # its bare name, so a restore finds it on PATH after garbage
            # collection, and "vim" matches the restore list again.
            set -g @resurrect-hook-post-save-layout 'sed -i -E "s, -u /nix/store/[^ ]*-vimrc,,g; s,/nix/store/[a-z0-9]{32}-[^/ ]*/bin/,,g"'
          '';
        }
        {
          # reload tmux state automatically on launch
          plugin = tmuxPlugins.continuum;
          extraConfig = ''
            set -g @continuum-restore 'on'
            # Off: the plugin writes its systemd unit once, outside home-manager,
            # and that unit keeps a store path that garbage collection deletes.
            # startup/startup_program.sh starts the "main" session at login.
            set -g @continuum-boot 'off'
            set -g @continuum-save-interval '10'
          '';
        }
        {
          # block copy from tmux
          plugin = tmuxPlugins.yank;
          extraConfig = ''
            bind -T copy-mode-vi v send -X begin-selection
            bind-key -T copy-mode-vi y send -X copy-selection-and-cancel
            # same as the yank plugin's y and Y, but join lines, for pasting wrapped output as one line
            bind-key -T copy-mode-vi c send -X copy-pipe-and-cancel "tr -d '\r\n' | ${pkgs.xsel}/bin/xsel -i --clipboard"
            bind-key -T copy-mode-vi C send -X copy-pipe-and-cancel "tr -d '\r\n' | tmux load-buffer - ; tmux paste-buffer -p"
          '';
        }
        {
          plugin = tmuxPlugins.sessionist;
        }
        # TODO add tmux open
        # plugin = tmuxPlugins.open;
        {
          # color scheme
          plugin = tmuxPlugins.tmux-nova;
          extraConfig = ''
            set -g @plugin 'o0th/tmux-nova'
            set -g @nova-nerdfonts true
            set -g @nova-segment-zoomed "#{?window_zoomed_flag,🔍︎,}"
            set -g @nova-segments-0-right "zoomed"
            # keep the left side free for the command prompt
            set -g @nova-pane-justify "right"
          '';
        }
      ];
      extraConfig = ''
        set -g history-file "$HOME/.config/tmux/history"
        # narrow the prompt so the right-justified window list stays visible; overrides nova's message styles
        set -g message-style "bg=#282a36,fg=#f8f8f2,align=left,width=70%"
        set -g message-command-style "bg=#44475a,fg=#f8f8f2,align=left,width=70%"
        # nova only draws right-pointing separators, so flip them to match the right-justified window list
        set -g window-status-current-format "#[fg=#6272a4,bg=#44475a]#[fg=#f8f8f2,bg=#6272a4] #S:#I:#W #[fg=#44475a,bg=#6272a4]"
        # add useful aliases
        set -s command-alias[6] "aliases=show-options command-alias"
        set -s command-alias[7] ns='new -s'
        set -s command-alias[8] rename='rename-session -t'
        set -s command-alias[9] default='attach -c'
        set -s command-alias[10] kill='kill-session -t'
        set -s command-alias[11] clean='run-shell "tmux list-sessions -F \"##S\" | grep -E \"^[[:digit:]]\" | xargs -I{} tmux kill-session -t {}"'
        # remove delay reading command characters while awaiting escape sequence
        set -s escape-time 1
        # set vim style bindings
        bind ` source-file "$HOME/.config/tmux/tmux.conf" \; display "tmux reloaded"
        bind h select-pane -L
        bind j select-pane -D
        bind k select-pane -U
        bind l select-pane -R
        bind s split-window -v
        bind S split-window -v
        bind v split-window -h
        bind \; last-pane
        bind q kill-pane
        bind w select-pane -t :.+
        bind W select-pane -t :.-
        bind r swap-pane -U
        bind R swap-pane -D
        bind $ command-prompt -I'#W' { rename-session -- '%%' }
        bind , command-prompt -I'#W' { rename-window -- '%%' }
        bind - resize-pane -D 5
        bind + resize-pane -U 5
        bind \% resize-pane -y "50%"
        bind _ resize-pane -Z
        bind < resize-pane -L 5
        bind > resize-pane -R 5
        bind ^ resize-pane -x "50%"
        bind | resize-pane -x "100%"
        bind = select-layout -E
        bind H swap-pane -s 0 \; select-pane -t 0 \; select-layout main-vertical
        bind J swap-pane -s 0 \; select-pane -t 0 \; select-layout main-horizontal-mirrored
        bind K swap-pane -s 0 \; select-pane -t 0 \; select-layout main-horizontal
        bind L swap-pane -s 0 \; select-pane -t 0 \; select-layout main-vertical-mirrored
        bind ? previous-layout
        bind o kill-pane -a
        bind x swap-pane -D
        bind t select-pane -t "{top-left}"
        bind b select-pane -t "{bottom-right}"
        bind p last-pane
        bind P switch-client -l
        bind \\ choose-session -Z
        bind " " set-option status
        bind-key * choose-window -F "#{window_index}: #{window_name}" "join-pane -v -t %%"
        bind [ copy-mode
        bind ] copy-mode -q
      '';
    };
  };
}
