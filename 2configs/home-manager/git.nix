{ ... }:
{
  home-manager.users.makefu.programs.git = {
    enable = true;
    # Typo guards: common misspellings of frequent subcommands.
    aliases = {
      stauts = "status";
      statu = "status";
      commti = "commit";
      grpe = "grep";
    };
  };
}