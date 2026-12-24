{
  inputs = {
    #nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";
    #nixpkgs.url = "github:NixOS/nixpkgs/master";
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.xz";
    # nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-27.05";
    brockman = {
      url = "github:brockman-news/brockman";
      #inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprland.url = "github:hyprwm/Hyprland";

    clan-core = {
      url = "git+https://git.clan.lol/clan/clan-core";
      # Don't do this if your machines are on nixpkgs stable.
      #inputs.nixpkgs.follows = "nixpkgs";
      #inputs.flake-parts.follows = "flake-parts";
    };

    nixos-hardware.url = "github:nixos/nixos-hardware";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";

    #home-manager.url = "github:nix-community/home-manager/release-23.11";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    nix-ld.url = "github:Mic92/nix-ld";
    nix-ld.inputs.nixpkgs.follows = "nixpkgs";

    tincr = {
      url = "github:Mic92/tincr";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    kartei.url = "github:krebs/kartei";
    kartei.inputs.tincr.follows = "tincr";

    #picsender.url = "git+https://cgit.euer.krebsco.de/makefu/citadel_picsender.git";
    #picsender.inputs.nixpkgs.follows = "nixpkgs";

    # used in cybahn now
    # brother_ql_web.url = "github:makefu/brother_ql_web";
    #brother_ql_web.inputs.nixpkgs.follows = "nixpkgs";

    nix-writers.url = "git+https://cgit.krebsco.de/nix-writers";
    nix-writers.inputs.nixpkgs.follows = "nixpkgs";
    poetry2nix = {
      url = "github:nix-community/poetry2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };


    # bam inputs
    #ha-ara-menu.url = "github:kalauerclub/ha_ara_menu";
    #ha-ara-menu.inputs.nixpkgs.follows = "nixpkgs";
    #ha-ara-menu.inputs.poetry2nix.follows = "poetry2nix";

    #inventory4ce.url = "github:kalauerclub/inventory4ce";
    #inventory4ce.inputs.nixpkgs.follows = "nixpkgs";
    #inventory4ce.inputs.poetry2nix.follows = "poetry2nix";

    lanzaboote.url = "github:nix-community/lanzaboote";
    # lanzaboote.inputs.nixpkgs.follows = "nixpkgs";
    #lanzaboote.inputs.flake-parts.follows = "flake-parts";
    #lanzaboote.inputs.pre-commit-hooks-nix.follows = "";

    #vscode-server.url = "github:nix-community/nixos-vscode-server";
    #vscode-server.inputs.nixpkgs.follows = "nixpkgs";

    audio-scripts.url = "github:makefu/audio-scripts";
    audio-scripts.inputs.nixpkgs.follows = "nixpkgs";

    bibchecker.url = "git+https://cgit.euer.krebsco.de/makefu/bibchecker.git";
    bibchecker.inputs.nixpkgs.follows = "nixpkgs";

    bib-tracker.url = "github:makefu/bib-tracker";
    bib-tracker.inputs.nixpkgs.follows = "nixpkgs";
    # Both repos pin the same v1.4.1 tag, so no follows is needed: the
    # package overlay resolves ha-stadtbibliothek from our own input.
    ha-stadtbibliothek.url = "github:makefu/ha_stadtbibliothek";
    ha-stadtbibliothek.inputs.nixpkgs.follows = "nixpkgs";

    rate-everything.url = "git+https://cgit.euer.krebsco.de/makefu/rate-everything.git";
    rate-everything.inputs.nixpkgs.follows = "nixpkgs";

    podfetch.url = "git+https://cgit.euer.krebsco.de/makefu/podfetch.git";
    podfetch.inputs.nixpkgs.follows = "nixpkgs";

    goprocopy.url = "git+https://cgit.euer.krebsco.de/makefu/goprocopy.git";
    goprocopy.inputs.nixpkgs.follows = "nixpkgs";

    datefinder.url = "github:Binaergewitter/datefinder";
    datefinder.inputs.nixpkgs.follows = "nixpkgs";

    #nether = {
    #  url = "github:lassulus/nether";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #  inputs.clan-core.follows = "clan-core";
    #};

    buildbot-nix.url = "github:Mic92/buildbot-nix";
    buildbot-nix.inputs.nixpkgs.follows = "nixpkgs";
    # buildbot-nix.inputs.treefmt-nix.follows = "treefmt-nix";

    nixvim.url = "github:nix-community/nixvim";
    nixvim.inputs.nixpkgs.follows = "nixpkgs";

    mediawiki-matrix-bot.url = "github:makefu/mediawiki-matrix-bot";
    mediawiki-matrix-bot.inputs.nixpkgs.follows = "nixpkgs";

    systems.url = "github:nix-systems/default";

    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";


    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      #inputs.nixpkgs.follows = "nixpkgs";
    };
    mics-skills = {
      url = "github:Mic92/mics-skills";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };

    # OMP (can1357/oh-my-pi): pi fork with its own native config tree
    # (~/.omp/agent). Ships a home-manager module (programs.omp) that writes a
    # writable config.yml; we keep the rest of the pi config tree mirrored next
    # to it in 2configs/tools/home-manager/omp.nix. Follows our nixpkgs so the
    # bun2nix + rust-overlay build shares this repo's package set.
    omp = {
      url = "github:can1357/oh-my-pi";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yamtrack.url = "github:makefu/yamtrack/feature/migration";
    yamtrack.inputs.nixpkgs.follows = "nixpkgs";

    diyhue.url = "github:makefu/diyHue";
    diyhue.inputs.nixpkgs.follows = "nixpkgs";

    noctalia-shell.url = "github:makefu/noctalia/feat/selectable-markdown";
    noctalia-shell.inputs.nixpkgs.follows = "nixpkgs";

    noctalia-plugins.url = "github:makefu/noctalia-plugins";
    noctalia-plugins.inputs.nixpkgs.follows = "nixpkgs";

    # Pi agent extensions (Mic92/dotfiles keeps this as a submodule pinned to
    # 89560ba87c8b; we fetch it with nix instead).
    pi-agent-extensions = {
      url = "github:Mic92/pi-agent-extensions/89560ba87c8bcab773d9f5cbc36f145fb7a7bede";
      flake = false;
    };

    openclaw-nextcloud = {
      url = "github:makefu/openclaw-nextcloud";
      flake = false;
    };

    # opencrow.url = "github:pinpox/opencrow";

    # Matrix/agent framework by NousResearch; replaces opencrow (omp-based)
    # on omo. No follows — hermes pins its own nixpkgs for its uv2nix build.
    hermes-agent.url = "github:NousResearch/hermes-agent";
    #opencrow.inputs.nixpkgs.follows = "nixpkgs";

    # patternbuffer (pfleidi/patternbuffer#264): YouTube subscription
    # downloader with NixOS module. SSH URL + PR branch until the flake/module
    # PR merges into main; switch back to github:... patternbuffer then.
    patternbuffer = {
      url = "git+ssh://git@github.com/pfleidi/patternbuffer?ref=nix-flake-module";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    freshrss-extensions = {
      url = "github:makefu/freshrss-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # OpenClaw plugin for kleinanzeigen.de; no flake upstream. We consume its
    # embedded miniclaw CLI + helper skill for opencrow (the plugin itself
    # targets the OpenClaw plugin SDK, which opencrow cannot load).
    kleinclaw = {
      url = "github:ilyaZar/kleinclaw";
      flake = false;
    };

    # isso fork with the [guard] honeypot-field patch (savarcast comments);
    # branch tip = upstream 0.14.0 + guard honeypot commits.
    isso = {
      url = "github:makefu/isso/guard-honeypot-field";
      flake = false;
    };

    # Roaming transport for `herdr --remote` (QUIC/WebSocket instead of
    # ssh): server on gum + omo, client + patched herdr on x.
    herdr-eternal = {
      url = "github:Mic92/herdr-eternal";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.crane.follows = "crane";
      # Only needed for herdr-eternal's own integration tests.
      inputs.herdr.follows = "";
    };

    crane = { url = "github:ipetkov/crane"; };

    # audio.cpp: pure-C++ ggml audio inference engine. Consumed as a flake
    # input; 5pkgs/audio-cpp overrides its package with vulkanSupport.
    audio-cpp.url = "github:0xShug0/audio.cpp";
    audio-cpp.inputs.nixpkgs.follows = "nixpkgs";

    # Wyoming-protocol bridge in front of audio.cpp's HTTP server. No flake
    # upstream (dev branch); consumed as raw source by 5pkgs/wyoming-audiocpp.
    wyoming-audiocpp = {
      url = "github:m-abs/wyoming_audiocpp";
      flake = false;
    };

    # simple-nixos-mailserver for syntax-fehler.de (runs on gum).
    simple-nixos-mailserver.url = "gitlab:simple-nixos-mailserver/nixos-mailserver/nixos-26.11";
    simple-nixos-mailserver.inputs.nixpkgs.follows = "nixpkgs";
  };

  description = "Flake of makefu";

  outputs = { self, nixpkgs, lanzaboote, nixos-hardware, nix-ld, clan-core,
              home-manager, nix-writers, llm-agents,
              ...}@inputs:
  let
    inherit (nixpkgs) lib pkgs;
    pkgsForSystem = system: (import nixpkgs {
      inherit system;
    });
    #pkgsForSystem = system: nixpkgs.legacyPackages.${system};
    clan = clan-core.lib.clan {
      meta.name = "makefu";
      self = self;
      specialArgs = {
        inherit (inputs) nixos-hardware self nixpkgs kartei;
        inherit inputs;
        # stable uid/gid generator, used all over 2configs/ and 3modules/
        genid = import ./4lib/genid.nix { inherit lib; };
    };
      machines = lib.genAttrs [ "liveiso" "filepimp" "x" "x2" "cake" "tsp" "omo" "gum" "savarcast" ] (host: rec {
        # TODO inject the system somewhere else
        nixpkgs.hostPlatform = if host == "cake" then  "aarch64-linux" else "x86_64-linux";
        # nixpkgs.pkgs = if host == "cake" then pkgsForSystem "aarch64-linux" else pkgsForSystem "x86_64-linux";
        imports = [
          ./2configs/nixpkgs-config.nix
          # ./6hotfix/php.nix
          ./6hotfix/influxdb.nix
          ./6hotfix/lego.nix
          ./6hotfix/posthog.nix
          clan-core.inputs.disko.nixosModules.disko
          # nix-ld.nixosModules.nix-ld
          home-manager.nixosModules.default
          lanzaboote.nixosModules.lanzaboote

          inputs.brockman.nixosModules.default

          self.nixosModules.default
          # Disabled: pulling this module forces flake-utils.eachSystem over
          # defaultSystems (incl. x86_64-darwin) in vscode-server's outputs,
          # which instantiates an Intel-darwin nixpkgs and spams the
          # x86_64-darwin deprecation warning on every eval. Re-enable once
          # upstream drops x86_64-darwin from its systems list.
          #vscode-server.nixosModules.default
          #self.nixosModules.krebs
          (./machines + "/${host}/config.nix")

          inputs.buildbot-nix.nixosModules.buildbot-master
          inputs.buildbot-nix.nixosModules.buildbot-worker

        ];

      });
    };
  in {
    inherit (clan.config) nixosConfigurations clanInternals;
    clan = clan.config;
    checks = let
      a64 = "aarch64-linux";
      x86 = "x86_64-linux";
    in {
      "${a64}" = lib.mapAttrs' (name: config: lib.nameValuePair "nixos-${a64}-${name}" config.config.system.build.toplevel) ((lib.filterAttrs (_: config: config.pkgs.stdenv.hostPlatform.system == a64)) self.nixosConfigurations);
      "${x86}" = (lib.mapAttrs' (name: config: lib.nameValuePair "nixos-${x86}-${name}" config.config.system.build.toplevel) ((lib.filterAttrs (_: config: config.pkgs.stdenv.hostPlatform.system == x86)) self.nixosConfigurations)) // {
        # NeuTTS German Wyoming TTS end-to-end VM test (heavy: ~3.5 GB models).
        neutts-tts = import ./0tests/neutts {
          pkgs = nixpkgs.legacyPackages.${x86};
          inherit self;
        };
        # Parakeet STT Wyoming end-to-end VM test (heavy: model download +
        # CPU transcription).
        parakeet-stt = import ./0tests/parakeet-stt {
          pkgs = nixpkgs.legacyPackages.${x86};
        };
        # audio.cpp supertonic-3 Wyoming TTS end-to-end VM test (CPU backend
        # in QEMU; heavy: ~454 MB model download).
        audiocpp-tts = import ./0tests/audiocpp-tts {
          pkgs = nixpkgs.legacyPackages.${x86};
          inherit self;
        };
        # Sieve eval gate: validate 2configs/mail/syntax-fehler-sieve.sieve
        # syntax so invalid sieve never reaches the mail host. Uses nixpkgs
        # check-sieve (standalone RFC-5228 syntax checker, no dovecot
        # plugin loading needed — unlike sievec, which cannot load the
        # pigeonhole settings plugin outside a full dovecot install).
        sieve-syntax-fehler =
          let
            pkgs = pkgsForSystem x86;
          in
          pkgs.runCommand "sieve-syntax-fehler-check" { nativeBuildInputs = [ pkgs.check-sieve ]; } ''
            mkdir -p $out
            check-sieve ${./2configs/mail/syntax-fehler-sieve.sieve}
            touch $out/ok
          '';
      };
    };
    nixosModules =
    builtins.listToAttrs
      (map
        (name: {name = lib.removeSuffix ".nix" name; value = import (./3modules + "/${name}");})
        (lib.filter
          (name: !lib.hasPrefix "." name)
          (lib.attrNames (builtins.readDir ./3modules))));

    overlays.default = import ./5pkgs/default.nix { inherit inputs; };
    packages.x86_64-linux.liveiso = self.nixosConfigurations.liveiso.config.system.build.isoImage;
    packages.x86_64-linux.nvim = import ./2configs/editor/neovim/package.nix {
      system = "x86_64-linux";
      inherit inputs;
    };
    packages.x86_64-linux.euer-add-device = let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in pkgs.writeShellApplication {
      name = "euer-add-device";
      runtimeInputs = [
        inputs.clan-core.packages.x86_64-linux.clan-cli
        pkgs.wireguard-tools
        pkgs.qrencode
        pkgs.gnused
        pkgs.gnugrep
      ];
      text = builtins.readFile ./2configs/wireguard/euer/add-device.sh;
    };
    packages.x86_64-linux.netcup-dns = let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in pkgs.writeShellApplication {
      name = "netcup-dns";
      runtimeInputs = [ pkgs.python3 ];
      text = ''exec ${pkgs.python3.interpreter} ${./2configs/tools/netcup-dns.py} "$@"'';
    };
    # Standalone home-manager configuration exposing the ai.nix module.
    # Lets us build just the ai bits without rebuilding a full machine, e.g.
    # `nix build .#homeConfigurations.ai-makefu.activationPackage` and then
    # inspect result/home-files/.config/opencode/ to confirm the generated
    # config landed.
    homeConfigurations.ai-makefu = home-manager.lib.homeManagerConfiguration {
      pkgs = pkgsForSystem "x86_64-linux";
      extraSpecialArgs = { inherit inputs; };
      modules = [
        ./2configs/tools/home-manager/ai.nix
        {
          home.username = "makefu";
          home.homeDirectory = "/home/makefu";
          home.stateVersion = "25.05";
        }
      ];
    };
    packages.x86_64-linux.ai-makefu = self.homeConfigurations.ai-makefu.activationPackage;
    # packages.x86_64-linux.default = self.packages.x86_64-linux.liveiso;
    devShells.x86_64-linux.default = let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in pkgs.mkShell {
          packages = [
              inputs.clan-core.packages.x86_64-linux.clan-cli
              pkgs.nixos-rebuild-ng
            pkgs.age
            self.packages.x86_64-linux.euer-add-device
            self.packages.x86_64-linux.netcup-dns
          ];
    };
  };

}
