# patternbuffer — subscribed-channel YouTube downloader (pfleidi/patternbuffer).
# Runs the upstream NixOS module from the PR-264 flake input; package +
# scheduler timers come from there, this file only wires host specifics.
{ config, inputs, pkgs, ... }:
let
  port = 8337;
  # Downloads must live under the mergerfs pool. patternbuffer renames
  # finished files atomically from INCOMPLETE_DIR into DOWNLOAD_DIR and
  # aborts if the two are on different devices, so both go under one
  # common parent that is created with mkdir -p in one shot: on mergerfs
  # that lands the whole tree on a single branch.
  storage = "/media/cryptX/youtube/archiva";
  pbLocations = {
    "/" = {
      proxyPass = "http://localhost:${toString port}";
      proxyWebsockets = true;
    };
  };
in
{
  imports = [
    inputs.patternbuffer.nixosModules.patternbuffer
    ../cert-relay/client-euer.nix
    ../cert-relay/client-lan.nix
  ];

  services.patternbuffer = {
    enable = true;
    package = inputs.patternbuffer.packages.${pkgs.system}.patternbuffer;
    # download:20421 group already owns the media dirs samba/jellyfin read
    user = "download";
    group = "download";
    downloadDir = "${storage}/downloads";
    incompleteDir = "${storage}/incomplete";
    api.port = port;
    # API binds 0.0.0.0; keep it off the public firewall. br0 (LAN),
    # wiregrill/euer/retiolum are trusted interfaces -> reachable there.
    api.openFirewall = false;
  };

  # The module's tmpfiles entries run at sys-init, before the crypt disks
  # are up, so the dirs would be baked on the rootfs placeholder (and the
  # mediaGuard chattr +i makes that fail EPERM anyway). Create them in the
  # worker's root phase instead; 0770 group=download keeps samba/jellyfin
  # access via the download group.
  systemd.services.patternbuffer-worker = {
    requires = [ "media-cryptX.mount" ];
    after = [ "media-cryptX.mount" ];
    # `+` -> run as root (ExecStartPre honours User= otherwise)
    serviceConfig.ExecStartPre = "+${pkgs.writeShellScript "patternbuffer-dirs" ''
      set -e
      mkdir -p ${storage}/downloads ${storage}/incomplete ${config.services.patternbuffer.stateDir}
      chown download:download ${storage} ${storage}/downloads ${storage}/incomplete
      chmod 0770 ${storage} ${storage}/downloads ${storage}/incomplete
      # sqlite state is small; recursive fixup is cheap and covers WAL sidecars
      chown -R download:download ${config.services.patternbuffer.stateDir}
      chmod 0770 ${config.services.patternbuffer.stateDir}
    ''}";
  };

  # Relayed HTTPS: 3modules/cert-relay.nix generates pb.<domain> vhosts
  # (onlySSL + the relayed LE wildcard certs pushed from gum).
  # *.lan.syntax-fehler.de is a public wildcard A record at omo's LAN lease;
  # *.euer.syntax-fehler.de is a public wildcard A/AAAA at omo's euer tunnel
  # addresses, so pb.euer is euer-members-only. Neither needs a zone edit.
  makefu.cert-relay.lan.client.nginxVhosts.pb = {
    locations = pbLocations;
  };
  makefu.cert-relay.euer.client.nginxVhosts.pb = {
    locations = pbLocations;
  };

  # Plain HTTP short name for LAN clients without cert pinning concerns.
  services.nginx.virtualHosts."patternbuffer" = {
    serverAliases = [ "pb.lan" ];
    locations = pbLocations;
  };

  # yt-dlp cookie jar for authenticated downloads / Watch Later:
  #   cat cookies.txt | clan secrets set --machine omo --user makefu omo-patternbuffer-cookies
  # then uncomment:
  # sops.secrets."omo-patternbuffer-cookies" = {
  #   owner = "download";
  #   group = "download";
  #   mode = "0660";
  #   path = "${config.services.patternbuffer.stateDir}/cookies.txt";
  # };
}
