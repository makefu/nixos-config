# herdr-eternal transport for `herdr --remote`: the WebSocket daemon that
# replaces ssh, so herdr sessions survive network changes and suspends.
#
# Every host importing this runs the server (binds :7433, reachable over the
# euer overlay as <host>.i) AND gets the client side: herdr-eternal-ssh as
# herdr's remote.ssh_command plus a ~/.config/herdr-eternal/config.toml
# target pointing at this host. The pre-shared token lives in the clan
# secret herdr-eternal-token (gum + omo + makefu decrypt) and is embedded
# in the client config so herdr-eternal-ssh authenticates non-interactively.
{ config, pkgs, lib, inputs, ... }:
let
  host = config.clan.core.settings.machine.name;
  herdrEt = inputs.herdr-eternal;
  # Same token as the sops secret herdr-eternal-token.
  token = "b532b55dc9b76093f5efc904bd17d60e6918446ce8b99045ce241523cf67acd5";
in
{
  imports = [ herdrEt.nixosModules.default ];

  services.herdr-eternal-server = {
    enable = true;
    user = "makefu";
    tokenFile = config.sops.secrets.herdr-eternal-token.path;
    listenAddress = "0.0.0.0:7433";
  };

  sops.secrets.herdr-eternal-token = { };

  environment.systemPackages = [
    herdrEt.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # Upstream bug: services.nginx.virtualHosts.${cfg.nginx.hostName} is keyed
  # even when nginx.enable = false, and hostName has no default — any eval of
  # this module fails without it.
  services.herdr-eternal-server.nginx.hostName = lib.mkDefault host;

  home-manager.users.makefu = {
    xdg.configFile."herdr/config.toml".text = lib.mkAfter ''
      [remote]
      ssh_command = "herdr-eternal-ssh"
      manage_ssh_config = false
    '';

    xdg.configFile."herdr-eternal/config.toml".text = ''
      [targets.${host}]
      url = "ws://${host}.i:7433/herdr-eternal"
      token = "${token}"
    '';
  };
}