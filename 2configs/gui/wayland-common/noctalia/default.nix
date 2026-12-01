{
  pkgs,
  config,
  inputs,
  ...
}:
let
  mainUser = "makefu";
  pkg = inputs.noctalia-shell.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  home-manager.users.${mainUser} = {
    imports = [ inputs.noctalia-shell.homeModules.default ];

    programs.noctalia = {
      enable = true;
      package = pkg;
      settings = {
        # Idle actions. hypridle is gone from this host: 2configs/gui/wayland-common/
        # hyprlock.nix (the only importer of autolock.nix, whose listeners did
        # 900s lock / 930s dpms-off / 1800s systemctl suspend) got commented out in
        # f4ed977e when Mod-L moved to `noctalia msg session lock`, so nothing
        # triggered standby anymore. These timers replace hypridle 1:1; noctalia
        # watches ext-idle-notify itself and honors screensaver/logind idle inhibits.
        idle = {
          pre_action_fade_seconds = 2.0;
          behavior_order = [ "lock" "screen-off" "lock-and-suspend" ];
          behavior = {
            lock = { enabled = true; timeout = 900; action = "lock"; };
            screen-off = { enabled = true; timeout = 930; action = "screen_off"; };
            # Locks via the noctalia lockscreen, then `systemctl suspend` once the
            # lock is engaged (same as fn-4 / PrepareForSleep lock-before-suspend).
            lock-and-suspend = {
              enabled = true;
              timeout = 1800;
              action = "lock_and_suspend";
            };
          };
        };
        plugins = {
          # Local plugin dir (xdg.dataDir)/noctalia/plugins, installed by
          # the nostr-chat.nix / ibm-fan.nix snippets.
          enabled = [
            "makefu/nostr-chat"
            "makefu/ibm-fan"
          ];
        };
        # Bar layout; the fan widget from 2configs/.../noctalia/ibm-fan.nix
        # sits before control-center (was hand-edited in config.toml).
        bar.default = {
          start = [
            "launcher"
            "wallpaper"
            "workspaces"
          ];
          center = [ "clock" ];
          end = [
            "media"
            "tray"
            "notifications"
            "clipboard"
            "network"
            "bluetooth"
            "volume"
            "brightness"
            "battery"
            "makefu/ibm-fan:bar"
            "control-center"
            "session"
          ];
        };
        plugin_settings = {
          "makefu/nostr-chat" = {
            # Absolute path: the shell's runStream/runAsync spawn it via
            # sh -c with whatever PATH the unit has.
            daemon_bin = "/run/current-system/sw/bin/nostr-chatd";
            max_history = 200;
          };
        };
      };
    };

    # Manual unit (instead of programs.noctalia.systemd.enable): keeps the
    # ExecStart pinning explicit and lets nostr-chat.nix extend PATH.
    systemd.user.services.noctalia = {
      Unit = {
        Description = "Noctalia - A lightweight Wayland shell and bar";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${pkg}/bin/noctalia";
        Restart = "on-failure";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
