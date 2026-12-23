# Vendored herdr-app config trees (mods, layouts, theme, keybindings)
# migrated from Mic92/dotfiles home/.config/herdr-app. Copied into the
# home-manager user config; herdr-app reads them read-only except the
# generated files next to each mod (handled in ai.nix via tabs-auto/
# agents-plain and the settings merge).
{ config, lib, ... }:
{
  xdg.configFile."herdr-app/mods" = {
    source = ./herdr-app/mods;
    recursive = true;
  };
  xdg.configFile."herdr-app/layouts".source = ./herdr-app/layouts;
  xdg.configFile."herdr-app/themes".source = ./herdr-app/themes;
  xdg.configFile."herdr-app/keys.json".source = ./herdr-app/keys.json;
}