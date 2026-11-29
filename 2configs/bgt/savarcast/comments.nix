{ config, pkgs, inputs, lib, ... }:
let
  configFile = config.sops.secrets."bgt-isso.conf".path;
  #pkg = inputs.nixpkgs-stable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.isso;
  pkg = pkgs.isso;
in {

  sops.secrets."bgt-isso.conf" = {
    owner = "isso";
    group = "isso";
  };

  users.users.isso = {
    group = "isso";
    isSystemUser = true;
  };

  users.groups.isso = {};

  services.isso.enable = true;
  # override the startup to allow secrets in the configFile
  # following relevant config is inside:
  # [general]
  # dbpath = /var/lib/comments.db
  # host = https://blog.binaergewitter.de
  # listen = http://localhost:9292
  # public-endpoint = https://comments.binaergewitter.de
  systemd.services.isso.serviceConfig.ExecStart = lib.mkForce "${pkg}/bin/isso -c ${configFile}" ;
  systemd.services.isso.serviceConfig.DynamicUser = lib.mkForce false;

  # savarcast is behind traefik, do not configure tls
  services.nginx.appendHttpConfig = ''
    map $request_method $bgt_isso_write_key {
      default "";
      POST    "bgt-isso";
    }
    limit_req_zone $bgt_isso_write_key zone=bgt_isso_write:1m rate=12r/m;
  '';
  services.nginx.virtualHosts."comments.binaergewitter.de" = {
    locations."/".proxyPass = "http://localhost:9292";
    locations."= /new" = {
      proxyPass = "http://localhost:9292";
      extraConfig = ''
        # Observe aggregate bursts first; do not trust unverified client IP headers.
        limit_req zone=bgt_isso_write burst=5 nodelay;
        limit_req_dry_run on;
        limit_req_log_level warn;
        limit_req_status 429;
      '';
    };
  };

}
