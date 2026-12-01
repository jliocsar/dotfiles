# was base:git-config
{ ... }:
{ pkgs, ... }:
{
  programs.git = {
    enable = true;
    settings = {
      user.name = "jliocsar";
      user.email = "juliocesarmfo@gmail.com";
      init.defaultBranch = "main";
      pull.rebase = false;
      core.pager = "hunk pager";
      merge.conflictStyle = "zdiff3";
    };
  };
}
