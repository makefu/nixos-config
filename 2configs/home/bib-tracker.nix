{ config, pkgs, lib, inputs, ... }:
let
  port = 8099;
  fqdn = "bibtrack.euer.syntax-fehler.de";
  # wildcard cert issued on gum by the cert-relay server instance
  # (2configs/cert-relay/server-euer.nix -> 3modules/cert-relay.nix)
  certName = "euer-syntax-fehler-wildcard";
  euer = config.makefu.euer-wg.peers.gum;
in {
  imports = [ inputs.bib-tracker.nixosModules.default ];

  sops.secrets."bib-tracker-stuttgart-password" = {};
  sops.secrets."bib-tracker-remseck-password" = {};
  sops.secrets."bib-tracker-bgg-token" = {};
  sops.secrets."bib-tracker-apprise" = {};

  services.bib-tracker = {
    enable = true;
    # nginx proxies from localhost; the UI has no authentication, so the
    # port stays loopback-only and the firewall untouched.
    openFirewall = false;
    package = pkgs.bib-tracker;
    inherit port;
    accounts = {
      stuttgart = {
        libraryType = "stuttgart";
        username = "5980610";
        passwordFile = config.sops.secrets."bib-tracker-stuttgart-password".path;
      };
      remseck = {
        libraryType = "remseck";
        username = "103167";
        passwordFile = config.sops.secrets."bib-tracker-remseck-password".path;
      };
    };
    metadata = {
      enable = true;
      providers = [ "openlibrary" "dnb" "wikidata" "bgg" ];
      apiKeyFiles.bgg = config.sops.secrets."bib-tracker-bgg-token".path;
    };
    # Save loans the OPAC itself refuses to extend before they go late. The
    # /settings card may override these at runtime; this is the floor.
    renewThresholdDays = 3;
    notify = {
      autoRenew = true;
      # Carries the ntfy topic write token, so it stays out of the store and
      # reaches the unit as the "apprise" systemd credential.
      appriseUrlFile = config.sops.secrets."bib-tracker-apprise".path;
    };
  };

  # nginx reads the acme-owned wildcard cert directly on gum (the issuing
  # host), so no cert-relay client is involved here.
  security.acme.certs.${certName}.group = lib.mkDefault "nginx";
  users.users.nginx.extraGroups = [ "acme" ];

  # VPN-only: bind to gum's euer tunnel addresses only (public internet
  # cannot route to them) and serve the LE wildcard cert — no HTTP listener,
  # so no enableACME. Mirrors 2configs/deployment/rss/rss.euer.syntax-fehler.de.nix.
  services.nginx.virtualHosts."${fqdn}" = {
    onlySSL = true;
    useACMEHost = certName;
    listen = [
      { addr = euer.ipv4; port = 443; ssl = true; }
      { addr = "[${euer.ula}]"; port = 443; ssl = true; }
    ];
    locations."/".proxyPass = "http://localhost:${toString port}";
  };

  # nginx binds the euer addresses at startup; wait for the tunnel interface
  systemd.services.nginx = {
    after = [ "sys-subsystem-net-devices-euer.device" ];
    requires = [ "sys-subsystem-net-devices-euer.device" ];
  };
}
