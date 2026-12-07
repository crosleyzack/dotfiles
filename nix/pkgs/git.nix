{ config, pkgs, lib, ... }:

let
  cfg = config.my.git.identity;
  # The google VM makes no commit or tag signature. The DCO sign-off stays.
  sign = config.home.sessionVariables.NIX_SYSTEM_ID != "google";
  # The google VM has no SSH key: it pushes over HTTPS through gh's credential helper.
  ssh = config.home.sessionVariables.NIX_SYSTEM_ID != "google";

  # DCO sign-off hook, written as a plain #!/bin/sh script with no /nix/store
  # references. It is installed into git's init.templateDir (see below) as a
  # REAL file, so when git copies it into each repo's .git/hooks at init/clone
  # time the copy is self-contained and survives `nix-collect-garbage`.
  signoffHook = pkgs.writeText "prepare-commit-msg" ''
    #!/bin/sh
    set -eu

    COMMIT_MSG_FILE="$1"

    NAME=$(git config user.name)
    EMAIL=$(git config user.email)
    SIGNOFF="Signed-off-by: $NAME <$EMAIL>"

    if ! grep -qxF "$SIGNOFF" "$COMMIT_MSG_FILE"; then
        git interpret-trailers --in-place --trailer "$SIGNOFF" "$COMMIT_MSG_FILE"
    fi
  '';
in {
  options.my.git.identity = {
    name = lib.mkOption {
      type = lib.types.str;
      description = "git user.name for this device";
    };
    email = lib.mkOption {
      type = lib.types.str;
      description = "git user.email for this device";
    };
  };

  config = {
  home.packages = with pkgs; [
    cosign
    jujutsu
    gitsign
    pre-commit
  ];
  # prepare-commit-msg hook: auto-append Signed-off-by trailer.
  # Covers `commit`, `merge`, `cherry-pick`, `revert`, `rebase`, and IDE-driven
  # commits — anything that goes through the prepare-commit-msg lifecycle.
  #
  # Seeded into every repo's own .git/hooks via git's init.templateDir (see the
  # init.templateDir setting below) instead of a global core.hooksPath. This
  # keeps each repo's .git/hooks directory available for `pre-commit`, which
  # refuses to install while core.hooksPath is set. Installed as a real file
  # (not a nix-store symlink) so the copied hook survives garbage collection.
  # Existing repos need a re-run of `git init` to pick up the hook.
  home.activation.gitSignoffTemplate =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run install -Dm755 ${signoffHook} "$HOME/.config/git/template/hooks/prepare-commit-msg"
    '';
  programs = {
      git = {
          enable = true;
          # allow large git files
          lfs = {
              enable = true;
              skipSmudge = false;
          };
          settings = {
              user = { inherit (cfg) name email; };
              init = {
                defaultBranch = "main";
                # Seed each repo's own .git/hooks from this template dir (real
                # files copied in at git init/clone) instead of pointing every
                # repo at one global core.hooksPath.
                templateDir = "${config.home.homeDirectory}/.config/git/template";
              };
              core = {
                editor = "vim";
              };
              color.ui = true;
              url = lib.optionalAttrs ssh {
                  "ssh://git@github.com" = {
                      insteadOf = "https://github.com";
                  };
              };
              commit = {
                gpgsign = sign;
                signoff = true;
                status = true;
              };
              tag = {
                gpgsign = sign;
                forceSignAnnotated = sign;
              };
              gitsign.connectorID = "https://accounts.google.com";
              gpg = {
                format = "x509";
                x509.program = "gitsign";
              };
              http = {
                sslVerify = true;
              };
              # setup aliases for convenience
              alias = {
                  unstage = "reset HEAD --";
                  staged = "diff --staged";
                  uncommit = "reset --soft HEAD^";
                  aliases = "config --get-regexp '^alias\\.'";
                  yolo = "push --force-with-lease";
                  store = "stash push --keep-index --include-untracked";
                  by = "!f() { git log --author=$1; }; f";
                  # files which changed the most in the last year, defaults to 20
                  volatile = "!git log --format=format: --name-only --since='1 year ago' | sort | uniq -c | sort -nr | head -\${@-20}";
                  # files which have had the most commits reporting bugs, defaults to 20
                  bugs = "!git log -i -E --grep='fix|bug|broken' --name-only --format='' | sort | uniq -c | sort -nr | head -\${@-20}";
                  # contributors to this directory ordered by descending
                  author = "shortlog -sn --no-merges .";
                  # changes to this code per month
                  per-month = "!git log --format='%ad' --date=format:'%Y-%m' | sort | uniq -c";
                  # get reversion commits which have occurred here in the last year
                  reversions = "!git log --oneline --since='1 year ago' . | grep -iE 'revert|hotfix|emergency|rollback'";
                  # show the most recent N branches, defaults to 10
                  recent = "!git for-each-ref --count=\${@-10} --sort=-committerdate refs/heads/ --format='%(HEAD) %(color:yellow)%(refname:short)%(color:reset) - %(contents:subject) (%(color:green)%(committerdate:short)%(color:reset))' #";
                  # create a new branch upstream and push to it
                  upstream = "push -u origin HEAD";
                  wash = "clean -fdx";
                  # remove clean linked worktrees, prune refs and branches with a gone upstream, then gc
                  # dirty or locked worktrees and unmerged branches are kept because no step forces removal
                  scrub = "!f() { " + lib.concatStringsSep "; " [
                    "top=$(git rev-parse --show-toplevel)"
                    "git worktree list --porcelain | awk '/^worktree /{print substr($0, 10)}' | tail -n +2 | while read -r wt; do [ \"$wt\" = \"$top\" ] && continue; git worktree remove \"$wt\" || echo \"kept worktree: $wt\"; done"
                    "git worktree prune --verbose"
                    "git fetch --all --prune"
                    "git for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads | awk '$2 == \"[gone]\" {print $1}' | xargs -r git branch -d"
                    "git gc --aggressive"
                  ] + "; }; f";
                  # get last N commits, defaults to 1
                  last = "!git log -\${@-1} HEAD #";
                  # show all changes from main
                  changes = "!git diff $(git main) -- .";
                  # get detailed version of last N commits, defaults to 1
                  details = "!git log -\${@-1} -p --format=fuller #";
                  tree = "log --all --graph --oneline --decorate --simplify-by-decoration --abbrev-commit";
                  main = "!git symbolic-ref refs/remotes/origin/HEAD | cut -d'/' -f4";
                  # return upstream main branch, or main if no upstream exists
                  upstream-branch = "!git remote | grep -q '^upstream$' && echo upstream || echo $(git main)";
                  # synchronize local main with upstream main and return to the current branch
                  sync = "!BRANCH=$(git branch --show-current) && UPSTREAM=$(git upstream-branch) && git checkout $(git main) && git fetch $UPSTREAM && git rebase $UPSTREAM && git checkout $BRANCH #";
              };
          };
      };
  };
  };
}
