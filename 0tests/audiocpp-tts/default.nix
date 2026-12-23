# NixOS VM test: boot the audio.cpp server + wyoming-audiocpp TTS bridge and
# run a real Wyoming request against it — Describe must advertise the German
# voice "M1", Synthesize must return audio. The QEMU guest has no Vulkan ICD,
# so the test forces the CPU backend; that still proves the full
# HTTP + bridge + Wyoming path end-to-end.
#
# Heavy: ~454 MB model download + CPU synthesis in the guest. Build with:
#   nix build .#checks.x86_64-linux.audiocpp-tts
{ pkgs, self }:
let
  # apply our overlay so nodes get pkgs.audio-cpp + pkgs.wyoming-audiocpp
  pkgs' = pkgs.extend self.overlays.default;
  clientEnv = pkgs'.python3.withPackages (ps: [ ps.wyoming ]);
in
pkgs'.testers.runNixOSTest {
  name = "audiocpp-tts";

  nodes.machine = { config, pkgs, lib, ... }: {
    imports = [ ../../2configs/tts/audiocpp.nix ];

    services.audiocpp.enable = true;
    services.audiocpp.backend = "cpu";
    # The German M1 voice under test; the QEMU guest has no Vulkan ICD, so
    # this exercises the CPU backend end-to-end.
    services.audiocpp.models.supertonic = {
      family = "supertonic";
      model = pkgs'.audio-cpp-models.supertonic-3-q8;
      task = "tts";
      language = "de";
      options = { voice_id = "M1"; };
    };

    virtualisation.memorySize = 8192;
    virtualisation.cores = 4;
    virtualisation.diskSize = 3072;

    # first synth loads the model; emulated CPU is slow
    systemd.services.audiocpp-server.serviceConfig.TimeoutStartSec =
      lib.mkForce "3600";
  };

  testScript = ''
    machine.start()
    machine.wait_for_unit("audiocpp-server")
    machine.wait_for_unit("wyoming-audiocpp")
    machine.wait_for_open_port(10202)
    machine.succeed(
        "${clientEnv}/bin/python3 ${./client.py} "
        "tcp://127.0.0.1:10202 'Hallo Welt, dies ist ein Test.' >&2",
        timeout=1800,
    )
  '';
}