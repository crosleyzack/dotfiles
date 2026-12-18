{ config, pkgs, lib, ... }:

# One link for each skill plugin, straight to its source in the store.
#
# The folder loads as "<name>@skills-dir": no install step, and no write to
# the read-only settings file. It needs a plugin.json.
let
  skillPlugins = {
    mattpocock-skills = pkgs.fetchFromGitHub {
      owner = "mattpocock";
      repo = "skills";
      rev = "959a8e9f1edc3adbe2f7e3054bb6fbefa6696260"; # v1.2.3
      hash = "sha256-AbIlPEE0VWJq+NJpa56SDzhM8o7vXDBtlJHS5FCTElE=";
    };
    cc-skills-golang = pkgs.fetchFromGitHub {
      owner = "samber";
      repo = "cc-skills-golang";
      rev = "053894c088317d7ba2038cffcbf5fd57b5494fa6"; # v2.0.0
      hash = "sha256-d7HZ+oxuEgLIM6tXFLxT1JrXBbNsvIVMOprbqdlrOWs=";
    };
  };

  crosleyzackSkills = pkgs.fetchFromGitHub {
    owner = "crosleyzack";
    repo = "skills";
    rev = "cc1610f77d9d7da6deb1f205de0b3965974b06f8"; # main, add notify-when skill
    hash = "sha256-2zsZoOafBJ7woADREK/4thfSV+xWQmSPztseVFrzA/U=";
  };

  # This repo has no plugin.json, so each skill folder gets its own link.
  skills = {
    bot-implement = "${crosleyzackSkills}/skills/bot-implement";
    bot-plan = "${crosleyzackSkills}/skills/bot-plan";
    bot-review = "${crosleyzackSkills}/skills/bot-review";
    golang-deslop = "${crosleyzackSkills}/skills/golang-deslop";
    notify-when = "${crosleyzackSkills}/skills/notify-when";
    progressive-implement = "${crosleyzackSkills}/skills/progressive-implement";
    slop-review = "${crosleyzackSkills}/skills/slop-review";
  };
in
{
  home.file = lib.mapAttrs'
    (name: src: lib.nameValuePair "claude_skill_${name}" {
      enable = true;
      target = "${config.home.homeDirectory}/.claude/skills/${name}";
      source = src;
    })
    (skillPlugins // skills);
}
