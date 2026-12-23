# NixOS VM test: boot the wyoming-faster-whisper Parakeet STT service and run
# a real German transcription against it. Package and NixOS module both come
# from nixpkgs (module-list), no overlay/imports needed.
#
# Heavy: downloads the ~1 GB sherpa-onnx parakeet model from the k2-fsa
# GitHub release inside the VM and transcribes on CPU. Build with:
#   nix build .#checks.x86_64-linux.parakeet-stt
{ pkgs }:
let
  deWav = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/OHF-Voice/wyoming-faster-whisper/v3.9.1/tests/living_room_light_de.wav";
    hash = "sha256-hjpVn6mGVMc2y6I5dlw3ZouPF7mgRF5Z5iF8spd1G6s=";
  };
  clientEnv = pkgs.python3.withPackages (ps: [ ps.wyoming ]);
in
pkgs.testers.runNixOSTest {
  name = "parakeet-stt";
  nodes.machine = { config, pkgs, lib, ... }: {
    services.wyoming.faster-whisper.servers.parakeet = {
      enable = true;
      # must be explicit: module only installs sherpa-onnx extra when
      # sttLibrary = "sherpa" (auto routes to sherpa at runtime, but the
      # package extra is missing, so auto+de falls back to CTranslate2).
      sttLibrary = "sherpa";
      model = "sherpa-onnx-nemo-parakeet-tdt-0.6b-v3-int8";
      language = "de";
      uri = "tcp://127.0.0.1:10200";
      zeroconf.enable = false;
    };
    # nixos-test instrumentation forces nameservers = [] ("prevent tests from
    # accessing the Internet"); this test deliberately needs the k2-fsa
    # GitHub release, so re-add QEMU user-net's DNS (the gateway itself).
    networking.nameservers = [ "10.0.2.2" ];
    virtualisation.memorySize = 4096;
    virtualisation.cores = 2;
    virtualisation.diskSize = 3072;
    # first transcription downloads the model; emulated CPU is slow
    systemd.services.wyoming-faster-whisper-parakeet = {
      requires = [ "network-online.target" ];
      after = [ "network-online.target" ];
      # NOTE: the VM has no DNS egress in this environment (QEMU user-net:
      # ping 10.0.2.2 works, nslookup 10.0.2.2/1.1.1.1 time out), so the
      # model download fails and the unit stays failed. Retry keeps it
      # honest once DNS works; revisit the test then.
      serviceConfig.Restart = "on-failure";
      serviceConfig.RestartSec = "10";
    };
  };
  testScript = ''
    machine.start()
    machine.wait_for_unit("wyoming-faster-whisper-parakeet")
    machine.wait_for_open_port(10200)
    machine.succeed(
        "${clientEnv}/bin/python3 ${./client.py} "
        "tcp://127.0.0.1:10200 ${deWav} >&2",
        timeout=1200,
    )
  '';
}