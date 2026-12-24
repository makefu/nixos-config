{
  config,
  pkgs,
  lib,
  self,
  ...
}:
{
  imports = [
    #./x230
    ./t14
    #{ # congress
    #  nix.settings.substituters = lib.mkForce [ "https://cache.nixos.sh" ];
    #}
    # do not build in tmpfs
    { systemd.services.nix-daemon.environment.TMPDIR = "/var/tmp"; }

    ../../2configs/nix/numtide.nix
    ../../2configs/performance/nix-performance.nix
    ../../2configs/performance/scx.nix
    ../../2configs/networking/nm-profiles/congress.nix
    # ../../2configs/networking/zerotier.nix
    ../../2configs/default.nix
    ## Common Hardware Components
    # (self + "/makefu/2configs/hw/mceusb.nix")
    # (self + "/2configs/hw/rtl8812au.nix")
    ../../2configs/hw/network-manager.nix
    ../../2configs/performance/disable-mitigations.nix
    # ../../2configs/hw/stk1160.nix
    # ../../2configs/hw/irtoy.nix
    # ../../2configs/hw/malduino_elite.nix
    ../../2configs/hw/switch.nix
    # ../../2configs/hw/rad1o.nix
    ../../2configs/hw/cc2531.nix
    # ../../2configs/hw/droidcam.nix
    ../../2configs/hw/smartcard.nix
    ../../2configs/hw/upower.nix
    ../../2configs/hw/cdrip.nix
    ../../2configs/hw/m-flasher.nix
    ../../2configs/hw/rockchip-flasher.nix
    # ../../2configs/audio/raop-discover.nix
    #../../2configs/hw/ps4-compat.nix

    # base
    ../../2configs/nur.nix
    ../../2configs/home-manager
    ../../2configs/home-manager/desktop.nix
    ../../2configs/home-manager/cli.nix
    ../../2configs/nix/github-token.nix
    ../../2configs/home-manager/ssh.nix
    ../../2configs/home-manager/mail.nix
    ../../2configs/home-manager/thunderbird.nix
    # ../../2configs/home-manager/taskwarrior.nix

    # ../../2configs/llm/ollama.nix
    # SmolLM3-3B chat API (llama.cpp, thinking on) on euer :8090
    #../../2configs/llm/smollm3.nix
    # Qwen3.5-4B chat API (llama.cpp, MTP spec-dec, thinking on) on euer :8092
    #../../2configs/llm/qwen35.nix

    ../../2configs/main-laptop.nix
    ../../2configs/zsh/atuin.nix
    # ../../2configs/kdeconnect.nix
    ../../2configs/extra-fonts.nix
    ../../2configs/editor/neovim
    ../../2configs/tools/all.nix

    ../../2configs/stats/fluentbit-loki.nix
    # gui
    ../../2configs/gui/base.nix
    ../../2configs/gui/stl-thumbnail.nix
    ../../2configs/gui/hyprland
    ../../2configs/gui/wayland-common/noctalia
    ../../2configs/gui/wayland-common/noctalia/nostr-chat.nix
    ../../2configs/gui/wayland-common/noctalia/ibm-fan.nix
    # ../../2configs/gui/niri

    # secrets: now deployed once at host provisioning
    { state = [ "/etc/ssh/ssh_host_rsa_key" ]; }
    #{
    #  services.openssh.hostKeys = [
    #    { bits = 4096; path = (toString <secrets/ssh_host_rsa_key>); type = "rsa";}
    #  ];
    #}
    #{
    #  imports = [
    #    ../../2configs/bureautomation/rhasspy.nix
    #  ];
    #  services.pipewire.config.pipewire-pulse = {
    #    "pulse.properties"."server.address" = [ "unix:native" "tcp:4713" ];
    #  };
    #  networking.firewall.allowedTCPPorts = [ 4713 ];

    #}

    #{
    #  users.users.makefu.packages = with pkgs;[ mpc_cli ncmpcpp ];
    #  services.ympd.enable = true;
    #  services.mpd = {
    #    enable = true;
    #    extraConfig = ''
    #      log_level "default"
    #      auto_update "yes"

    #      audio_output {
    #        type "httpd"
    #        name "lassulus radio"
    #        encoder "vorbis" # optional
    #        port "8000"
    #        quality "5.0" # do not define if bitrate is defined
    #        # bitrate "128" # do not define if quality is defined
    #        format "44100:16:2"
    #        always_on "yes" # prevent MPD from disconnecting all listeners when playback is stopped.
    #        tags "yes" # httpd supports sending tags to listening streams.
    #      }
    #    '';
    #  };
    #}

    # { systemd.services.docker.wantedBy = lib.mkForce []; }
    # ../../2configs/dict.nix
    # ../../2configs/legacy_only.nix
    #../../3modules/netboot_server.nix
    #{
    #  netboot_server = {
    #    network.wan = "wlp3s0";
    #    network.lan = "enp0s25";
    #  };
    #}

    # Restore:
    # systemctl cat borgbackup-job-state
    # export BORG_PASSCOMMAND BORG_REPO BORG_RSH
    # borg list "$BORG_REPO"
    # mount newroot somewhere && cd somewhere
    # borg extract  "$BORG_REPO::x-state-2019-04-17T01:41:51"  --progress # < extract to cwd
    #../../2configs/backup/borg/state.nix
    ../../2configs/backup/restic/state.nix

    # ../../2configs/dnscrypt/client.nix
    ../../2configs/avahi.nix
    # ../../2configs/support-nixos.nix

    # Debugging
    # ../../2configs/disable_v6.nix
    # ../../2configs/pyload.nix

    # Testing
    #{
    #  services.nginx = {
    #    enable = true;
    #    recommendedProxySettings = true;
    #    virtualHosts.local = {
    #      default = true;
    #      locations."/".proxyPass= "http://localhost:4567";
    #    };
    #  };
    #  services.gollum = {
    #    enable = true;
    #    extraConfig = ''
    #      Gollum::Hook.register(:post_commit, :hook_id) do |committer, sha1|
    #        File.open('/tmp/lol', 'w') { |file| file.write(self.to_s) }
    #      end
    #    '';
    #  };
    #}
    # ../../2configs/deployment/gitlab.nix
    # ../../2configs/deployment/docker/etherpad.nix
    # ../../2configs/deployment/wiki-irc-bot

    # ../../2configs/torrent.nix
    # ../../2configs/deployment/dirctator.nix
    # ../../2configs/vncserver.nix
    # ../../2configs/deployment/led-fader
    # ../../2configs/deployment/hound
    # ../../2configs/deployment/photostore.krebsco.de.nix
    # ../../2configs/deployment/bureautomation/hass.nix
    # ../../2configs/bureautomation/office-radio

    # Krebs
    ../../2configs/tinc/retiolum.nix
    # ../../2configs/share/anon-ftp.nix
    # ../../2configs/share/anon-sftp.nix
    ../../2configs/share/hetzner-client.nix
    ../../2configs/share
    # ../../2configs/share/temp-share-samba.nix

    # applications
    ../../2configs/mail-client.nix
    ../../2configs/printer.nix
    #../../2configs/sync
    #../../2configs/sync/share/x.nix

    # Virtualization
    ../../2configs/virtualisation/libvirt.nix
    #../../2configs/virtualisation/docker.nix
    ../../2configs/virtualisation/waydroid.nix
    #../../2configs/virtualisation/virtualbox.nix
    #{
    #  networking.firewall.allowedTCPPorts = [ 8080 ];
    #  networking.nat = {
    #    enable = true;
    #    externalInterface = "wlp3s0";
    #    internalInterfaces = [ "vboxnet0" ];
    #  };
    #}
    # Services
    ../../2configs/tor.nix
    # ../../2configs/vpn/vpngate.nix
    # ../../2configs/buildbot-standalone.nix
    ../../2configs/remote-build/aarch64-community.nix
    ../../2configs/remote-build/aarch64-build-box.nix-community.org.nix
    # ../../2configs/remote-build/gum.nix
    # { nixpkgs.overlays = [ (self: super: super.prefer-remote-fetch self super) ]; }

    # ../../2configs/binary-cache/gum.nix
    # ../../2configs/binary-cache/lass.nix

    # Security
    # ../../2configs/sshd-totp.nix

    # temporary
    # { services.redis.enable = true; }
    # citadel exporter
    # { services.mongodb.enable = true; }
    # { services.elasticsearch.enable = true; }
    # ../../2configs/deployment/nixos.wiki
    # ../../2configs/home/photoprism.nix
    # ../../2configs/nginx/rompr.nix
    # ../../2configs/lanparty/lancache.nix
    # ../../2configs/lanparty/lancache-dns.nix
    # ../../2configs/lanparty/samba.nix
    # ../../2configs/lanparty/mumble-server.nix
    ../../2configs/wireguard/wiregrill-client.nix
    ../../2configs/wireguard/euer/client.nix
    # socks5 on 127.0.0.1:23456 for foxyproxy, tunnelled to gum on demand
    ../../2configs/socks-proxy/client.nix
    #../../2configs/home/tang.nix
    #{ users.users.makefu.extraGroups = [ "ipfs" ]; }
    #../../2configs/ipfs/serve.nix
    # ../../2configs/networking/tailscale.nix
    # ../../2configs/networking/netbird/client.nix
    # ../../2configs/cybahn/docker-compose.nix

    #      {
    #        networking.wireguard.interfaces.wg0 = {
    #          ips = [ "10.244.0.2/24" ];
    #          privateKeyFile = (toString <secrets>) + "/wireguard.key";
    #          allowedIPsAsRoutes = true;
    #          peers = [
    #          {
    #            # gum
    #            endpoint = "${config.krebs.hosts.gum.nets.internet.ip4.addr}:51820";
    #            allowedIPs = [ "10.244.0.0/24" ];
    #            publicKey = "yAKvxTvcEVdn+MeKsmptZkR3XSEue+wSyLxwcjBYxxo=";
    #          }
    #          #{
    #          #  # vbob
    #          #  allowedIPs = [ "10.244.0.3/32" ];
    #          #  publicKey = "Lju7EsCu1OWXhkhdNR7c/uiN60nr0TUPHQ+s8ULPQTw=";
    #          #}
    #          ];
    #        };
    #      }
  ];

  # nixpkgs.config.allowUnfree = true;
  # nixpkgs.config.oraclejdk.accept_license = true;

  # configure pulseAudio to provide a HDMI sink as well
  networking.firewall.enable = true;
  networking.firewall.allowedUDPPorts = [
    665
    26061
    1514
  ];
  networking.firewall.trustedInterfaces = [
    "vboxnet0"
    "enp0s25"
  ];
  # rk3399 rig: kiosk-page http.server on 192.168.9.1:8080 (enp0s31f6)
  networking.firewall.interfaces.enp0s31f6.allowedTCPPorts = [ 8080 ];

  #krebs.tinc.retiolum.connectTo = lib.mkForce [ "gum" ];
  #krebs.tinc.retiolum.extraConfig = "AutoConnect = no";

  # environment.variables = { GOROOT = [ "${pkgs.go.out}/share/go" ]; };
  state = [
    "/home/makefu/nixos-config"
    "/home/makefu/.ssh/"
    "/home/makefu/.zsh_history"
    "/home/makefu/.bash_history"
    "/home/makefu/.gnupg"
    "/home/makefu/docs"
    "/home/makefu/notes"
    "/home/makefu/TODO"
    "/home/makefu/.password-store"
    "/home/makefu/.secrets-pass"
    "/home/makefu/.config/syncthing"
    "/home/makefu/.config/sops"
    "/home/makefu/.gitconfig"
  ];
  boot.binfmt.emulatedSystems = [
    "aarch64-linux"
  ];
  # i7-10610U has 4 cores / 8 threads and a power budget exhausted well before
  # all are busy. cores * max-jobs was 8 — pure heat and latency, no throughput.
  nix.settings = {
    cores = 2;
    max-jobs = 2;
  };

  # go/cargo read nproc, not NIX_BUILD_CORES, so nix.settings alone cannot hold
  # them. Kernel-enforced cpuset survives scx_lavd, which ignores cpu.weight.
  # Leaves physical core 0 (cpu0 + SMT sibling cpu4) for the session.
  systemd.slices.nix-build.sliceConfig.AllowedCPUs = "1-3,5-7";

  #security.tpm2 = {
  #  enable = true;
  #  pkcs11.enable = true;
  #  tctiEnvironment.enable = true;
  #  abrmd.enable = true;
  #};
  #users.users.makefu.extraGroups = [ "${config.security.tpm2.tssGroup}" ];
  #environment.systemPackages = with pkgs;[
  #  openssl
  #  tpm2-tss
  #  tpm2-tools
  #  tpm2-pkcs11
  #];
  # services.syncthing.user = lib.mkForce "makefu";
  # services.syncthing.dataDir = lib.mkForce "/home/makefu/.config/syncthing/";
}
