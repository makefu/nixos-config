# Declarative Thunderbird profile for makefu on x.
# Account/server prefs and message filters come from the accounts.email.accounts
# declarations in ./mail.nix; this file only holds the profile itself.
{ config, ... }:
{
  home-manager.users.makefu.programs.thunderbird = {
    enable = true;
    profiles.default = {
      isDefault = true;
      settings = {
        # keep biff quiet like the old profile
        "mail.biff.play_sound" = false;
        "mail.biff.show_alert" = false;
      };
      accountsOrder = [ "syntaxfehler" "syntaxfehler-mx" ];
    };
  };
}