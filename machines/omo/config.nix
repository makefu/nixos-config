# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  pkgs,
  lib,
  genid,
  ...
}:
{
  imports = [
    ./hw/omo
    ./networking.nix
    ./hw/force-fsck.nix
    #./hw/tsp.nix
    ../../2configs/default.nix
    # ../../2configs/support-nixos.nix
    ../../2configs/nur.nix
    {
      systemd.coredump.settings.Coredump = {
        Storage = "none";
        ProcessSizeMax = 0;
      };
    }
    # {
    #   services.xserver.enable = true;
    #   services.xserver.displayManager.sddm.enable = true;
    #   services.xserver.desktopManager.plasma6.enable = true;

    #   services.xrdp.enable = true;
    #   services.xrdp.defaultWindowManager = "startplasma-x11";
    #   services.xrdp.openFirewall = true;
    # }

    # x11 forwarding
    # {
    #   services.openssh.settings.X11Forwarding = true;
    #   users.users.makefu.packages = [
    #     pkgs.tinymediamanager
    #   ];
    # }
    {
      environment.systemPackages = [
        pkgs.youtube-dl2kodi
        pkgs.yt-dlp
      ];
    }

    ### systemdUltras ###
    ../../2configs/systemdultras/ircbot.nix

    ../../2configs/zsh
    ../../2configs/home-manager
    ../../2configs/home-manager/cli.nix
    ../../2configs/nix/github-token.nix
    ../../2configs/editor/neovim
    # ../../2configs/storj/client.nix

    #../../2configs/networking/zerotier.nix
    # ../../2configs/networking/netbird/client.nix
    ../../2configs/backup/restic/state.nix

    #{ makefu.backup.server.repo = "/media/cryptX/backup/borg"; }
    #../../2configs/backup/borg/server.nix
    ../../2configs/backup/restic/server.nix
    # ../../2configs/smart-monitor.nix
    ../../2configs/mail-client.nix
    ../../2configs/mosh.nix
    #../../2configs/nix-ld.nix
    ../../2configs/tools/core.nix
    ../../2configs/tools/dev.nix
    ../../2configs/tools/agent.nix
    # ../../2configs/tools/herdr-eternal.nix   # disabled: keep in tree until transport needed
    ../../2configs/tools/desktop.nix
    ../../2configs/tools/mobility.nix
    ../../2configs/tools/consoles.nix
    #../../2configs/graphite-standalone.nix
    #../../2configs/share-user-sftp.nix

    # ../../2configs/legacy_only.nix

    ../../2configs/share
    ../../2configs/share/omo.nix
    ../../2configs/share/hetzner-client.nix
    #../../2configs/share/gum-client.nix
    # syncthing disabled 2026-09-20
    # ../../2configs/sync
    ../../2configs/sync/omo-download-sync.nix
    # ../../2configs/sync/share/omo.nix

    ../../2configs/wireguard/wiregrill-client.nix
    ../../2configs/wireguard/euer/client.nix

    # ../../2configs/ipfs/omo-container.nix

    # radicle-node 1.10.3 is marked insecure upstream (private repos are
    # unauthenticated), which hard-fails the eval; off until updated or permitted.
    # ../../2configs/radicle/omo-container.nix
    # ../../2configs/torrent/omo-container.nix

    #  Community services
    # ../../2configs/nix-community/legacy-mediawiki-matrix-bot.nix

    #{ krebs.airdcpp.dcpp.shares = let
    #    d = path: "/media/cryptX/${path}";
    #  in {
    #    emu.path = d "emu";
    #    audiobooks.path = lib.mkForce (d "audiobooks");
    #    incoming.path = lib.mkForce (d "torrent");
    #    anime.path = d "anime";
    #  };
    #  krebs.airdcpp.dcpp.DownloadDirectory = "/media/cryptX/torrent/dcpp";
    #}
    {
      # copy config from <secrets/sabnzbd.ini> to /var/lib/sabnzbd/
      #services.sabnzbd.enable = true;
      #systemd.services.sabnzbd.environment.SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
    }
    # ../../2configs/share/omo-timemachine.nix
    ../../2configs/tinc/retiolum.nix

    # statistics
    # ../../2configs/stats/client.nix
    ../../2configs/stats/fluentbit-loki.nix
    # Logging
    ../../2configs/logging/volatile-journal.nix
    #influx + grafana
    ../../2configs/stats/server.nix
    # ../../2configs/stats/nodisk-client.nix
    # logs to influx
    ../../2configs/stats/external/aralast.nix
    # ../../2configs/stats/telegraf
    # ../../2configs/stats/telegraf/europastats.nix
    # ../../2configs/stats/telegraf/hamstats.nix
    ../../2configs/hw/cdrip.nix

    # services
    # disable HTTP/2 for all vhosts (nginx module defaults it on per TLS block)
    ../../2configs/nginx/disable-http2.nix
    {
      # firewall ports for nginx (80) + Home Assistant (8123) live in
      # ./networking.nix alongside the rest of the host networking.
      services.nginx.enable = true;
    }
    # ../../2configs/syncthing.nix
    ../../2configs/remote-build/slave.nix
    # TODO:
    ../../2configs/virtualisation/podman.nix
    # ../../2configs/bluetooth-mpd.nix

    ../../2configs/home/llm/agent.nix
    ../../2configs/home/llm/hermes-webapp.nix
		# ../../2configs/home/nostr-relay.nix
		# ../../2configs/home/nostr-files.nix

    # ../../2configs/home/mdrss.nix
    ../../2configs/home/jellyfin.nix
    ../../2configs/home/music.nix
    ../../2configs/home/photoprism.nix
    ../../2configs/home/audiobookshelf.nix
    ../../2configs/home/komga.nix
    # ../../2configs/home/tonie.nix
    #../../2configs/home/ps4srv.nix
    # ../../2configs/home/ham
    ../../2configs/home/ham/container.nix
    ../../2configs/home/zigbee/omo.nix
    ../../2configs/home/streams.nix
    # ../../2configs/home/esphome.nix
    # ../../2configs/home/audio-dl.nix
    ../../2configs/home/podfetch.nix
    ../../2configs/home/karakeep
    ../../2configs/home/hister
    #../../2configs/home/yamtrack.nix
    ../../2configs/home/yamtrack-module.nix
    ../../2configs/home/changedetection.nix
		# ../../2configs/home/hue.nix
    # ../../2configs/home/bibchecker.nix
    ../../2configs/home/rate-everything.nix
    ../../2configs/home/goprocopy.nix
    ../../2configs/home/patternbuffer.nix

		# German TTS server (Wyoming protocol) for Home Assistant
		#../../2configs/tts/neutts.nix

    # audio.cpp speech server (Vulkan on the Intel iGPU) + wyoming bridges
    # for Home Assistant: STT (whisper/parakeet/qwen3-asr) and TTS
    # (supertonic/kitten/qwen3/voxtral/phonon). Benchmark matrix + perf
    # report: ./benchmark.md next to this file.
    ../../2configs/tts/audiocpp.nix
    # Function form: the vhost below reads config.services.audiocpp.httpPort.
    ({ config, pkgs, lib, ... }:
    {
      services.audiocpp.enable = true;
      services.audiocpp.models = {
        # STT
        whisper = {
          family = "crisperwhisper";
          model = pkgs.audio-cpp-models.whisper-turbo-q8;
          task = "asr";
          language = "de";
        };
        parakeet = {
          family = "parakeet_tdt";
          model = pkgs.audio-cpp-models.parakeet-tdt-q8;
          task = "asr";
        };
        qwen3-asr = {
          family = "qwen3_asr";
          model = pkgs.audio-cpp-models.qwen3-asr-q8;
          task = "asr";
          language = "de";
        };
        # TTS
        supertonic = {
          family = "supertonic";
          model = pkgs.audio-cpp-models.supertonic-3-q8;
          task = "tts";
          language = "de";
          options = { voice_id = "M1"; };
        };
        kitten = {
          family = "kitten_tts2";
          model = pkgs.audio-cpp-models.kitten-tts2-q8;
          task = "tts";
        };
        qwen3-tts = {
          family = "qwen3_tts";
          model = pkgs.audio-cpp-models.qwen3-tts-q8;
          task = "tts";
          language = "de";
          options = { voice_id = "aiden"; };
        };
        voxtral = {
          family = "voxtral_tts";
          model = pkgs.audio-cpp-models.voxtral-tts-q8;
          task = "tts";
          options = { voice_id = "de_male"; };
        };
        phonon = {
          family = "gradium_phonon";
          model = pkgs.audio-cpp-models.gradium-phonon-q8;
          task = "tts";
          load_options = { language = "german"; };
        };
      };

      # Relayed HTTPS for the VPN-only audio.cpp endpoint used by
      # chapter-marker STT (audio.euer.syntax-fehler.de -> local httpPort).
      makefu.cert-relay.euer.client.nginxVhosts.audio = {
        locations."/" = {
          proxyPass = "http://127.0.0.1:${toString config.services.audiocpp.httpPort}";
          # chunk WAV uploads up to ~50MB; cold model loads take minutes.
          extraConfig = "client_max_body_size 128m; proxy_read_timeout 600s;";
        };
      };
    })
    # Parakeet STT (Wyoming protocol) for Home Assistant. Module
    # services.wyoming.faster-whisper ships in nixpkgs' module-list, no import.
    {
      services.wyoming.faster-whisper.servers.parakeet = {
        # disabled 2026-12-22 in favour of audio.cpp supertonic TTS; re-enable
        # when needed (audiocpp has no parakeet family wired yet)
        enable = false;
        # Pinned: the NixOS module only installs the sherpa-onnx extra when
        # sttLibrary = "sherpa" (or auto + language en). With auto + de the
        # runtime falls back to FasterWhisperTranscriber (CTranslate2), which
        # cannot run Parakeet — caught by the parakeet-stt VM test.
        sttLibrary = "sherpa";
        model = "sherpa-onnx-nemo-parakeet-tdt-0.6b-v3-int8";
        language = "de";
        uri = "tcp://0.0.0.0:10200";
        zeroconf.enable = false;
        # Module pins HF_HOME to tmpfs /tmp/huggingface and runs DynamicUser.
        # The module already passes --data-dir /var/lib/wyoming/faster-whisper
        # (its StateDirectory); keep that value via mkForce on the UNIT's
        # StateDirectory (the server submodule has NO serviceConfig option --
        # verified by eval) so the downloaded Parakeet model survives reboots.
        # Service runs as root (DynamicUser + User wyoming-faster-whisper),
        # so writing the 0700 StateDirectory succeeds.
        extraArgs = [ ];
      };
      systemd.services.wyoming-faster-whisper-parakeet.serviceConfig.StateDirectory =
        lib.mkForce [ "wyoming/faster-whisper" ];
    }

    # clevis/tang setup
    # ../../2configs/home/tang.nix

    # büroautomatisierung
    # ../../2configs/bam/matrix/server.nix

    # ../../2configs/home/paperless.nix

    #{
    #  hardware.pulseaudio.systemWide = true;
    #  makefu.mpd.musicDirectory = "/media/cryptX/music";
    #}

    # security
    ../../2configs/sshd-totp.nix
    # ../../2configs/logging/central-logging-client.nix

    # ../../2configs/torrent.nix
    {
      #krebs.rtorrent = {
      #  downloadDir = lib.mkForce "/media/cryptX/torrent";
      #  extraConfig = ''
      #    upload_rate = 500
      #  '';
      #};
    }

    # ../../2configs/elchos/search.nix
    # ../../2configs/elchos/log.nix
    # ../../2configs/elchos/irc-token.nix

    ## as long as pyload is not in nixpkgs:
    # docker run -d -v /var/lib/pyload:/opt/pyload/pyload-config -v /media/crypt0/pyload:/opt/pyload/Downloads --name pyload --restart=always -p 8112:8000 -P writl/pyload

    # Temporary:
    # ../../2configs/temp/rst-issue.nix
    # ../../2configs/bgt/social-to-irc.nix
    # ../../2configs/bgt/nextcloud-chaptermark-hook.nix

    #../../2configs/cybahn/wiki-signal-bot.nix

    # prometheus/alertmanager/alertmanager-ntfy alerting stack
    ../../2configs/home/alerting

  ];

  makefu.full-populate = true;
  users.users.share.isNormalUser = true;
  users.groups.share = {
    gid = genid "share";
    members = [
      "makefu"
      "misa"
    ];
  };

  users.users.misa = {
    uid = 9002;
    name = "misa";
    isNormalUser = true;
  };

  zramSwap.enable = true;

  services.postgresql.package = pkgs.postgresql_19;
}
