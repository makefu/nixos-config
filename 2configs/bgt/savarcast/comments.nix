{ config, pkgs, inputs, lib, ... }:
let
  configFile = config.sops.secrets."bgt-isso.conf".path;
  # makefu/isso fork instead of nixpkgs' fetchgit'd 0.14.0 tarball: adds the
  # [guard] honeypot-field bot check. The trap input is rendered by the
  # packaged JS client, so src (and its npm lockfile) must come from the fork.
  issoSrc = inputs.isso;
  pkg = pkgs.isso.overrideAttrs (final: prev: {
    version = "${prev.version}+honeypot";
    src = issoSrc;
    npmDeps = pkgs.fetchNpmDeps {
      src = issoSrc;
      # fork lockfile adds jest-puppeteer/puppeteer over the 0.14.0 tag
      hash = "sha256-TWcjXELBnzHBrYEzmfYH5nIFXv9/MFDwMhLTI5r0Kro=";
    };
    # npmConfigHook installs every lockfile entry incl. the fork's new optional
    # test dep puppeteer, whose postinstall wants to fetch Chromium from
    # storage.googleapis.com. Server build needs neither the browser nor jest.
    # Merge: nixpkgs' isso sets env.NODE_PATH, which overrideAttrs would drop.
    env = (prev.env or { }) // { PUPPETEER_SKIP_DOWNLOAD = "true"; };
    postPatch = ''
      ${prev.postPatch or ""}
      # Enable the honeypot guard: bots fill every visible-ish form field, so
      # a non-empty "organization" submission is rejected with 403 wrong-input.
      # Kept here rather than in the sops config so the policy stays declarative.
      sed -i 's/^honeypot-field =$/honeypot-field = organization/' isso/isso.cfg
      grep -q '^honeypot-field = organization$' isso/isso.cfg
    '';
  });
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
