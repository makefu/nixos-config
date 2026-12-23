# audio.cpp speech engine for Home Assistant: the HTTP inference server plus
# the wyoming_audiocpp TTS/ASR bridges, so HA's built-in Wyoming integration
# can use any audio.cpp family as STT/TTS engine.
#
# Three services:
#   * audiocpp-server   — audio.cpp's HTTP inference server (localhost),
#                         serving the configured models on the Vulkan backend
#                         (omo's Intel iGPU) or CPU fallback.
#   * wyoming-audiocpp  — TTS bridge (port 10202): Wyoming to HA, HTTP to the
#                         server.
#   * wyoming-audiocpp-asr — ASR bridge (port 10203): same relay for STT.
#
# The server config is generated from `services.audiocpp.models` — an attrset
# of { family, model (package), task, mode?, voice?, language?, options?,
# load_options? }. Per-model request defaults live in the server config so
# both the bridges and direct HTTP clients get them; the TTS bridge voice
# entries mirror them.
{ config, pkgs, lib, ... }:
let
  cfg = config.services.audiocpp;
  modelsAttr = cfg.models;

  # audio.cpp ships its model specs (model_specs/*.json) in the package's
  # $out, but discovery only searches next to the GGUF and the CWD — the
  # store model derivation has neither. Point the server at the specs dir.
  audioCpp = pkgs.audio-cpp;

  # The server parses `default_request_options` as a FLAT string map
  # (options_from_object); nested keys become literal option names and 400 on
  # families whose spec lacks them. Merge language + options into one flat
  # map, dropping nulls/empties.
  mkServerModel = id: m: {
    inherit id;
    family = m.family;
    path = "${m.model}";
    task = m.task;
    mode = m.mode;
    model_spec_override = "${audioCpp}/model_specs";
    default_request_options =
      lib.filterAttrs (_: v: v != null && v != { }) (
        { language = m.language; } // m.options
      );
  };

  serverJson = pkgs.writeText "audiocpp-server.json" (builtins.toJSON {
    host = "127.0.0.1";
    port = cfg.httpPort;
    backend = cfg.backend;
    lazy_load = true;
    models = lib.mapAttrsToList mkServerModel modelsAttr;
  });

  # Wyoming bridge config: one voice per TTS model (named by the model id);
  # the bridge forwards model/language/options per request to the server.
  asrModels = lib.filterAttrs (_: m: m.task == "asr") modelsAttr;

  bridgeConfig = pkgs.writeText "audiocpp-tts-config.json" (builtins.toJSON {
    audiocpp_uri = "http://127.0.0.1:${toString cfg.httpPort}";
    tts_voices = lib.mapAttrsToList (id: m: {
      model = id;
      name = id;
      language = m.language;
      options = m.options;
    }) (lib.filterAttrs (_: m: m.task == "tts") modelsAttr);
  });

  asrBridgeConfig = pkgs.writeText "audiocpp-asr-config.json" (builtins.toJSON {
    audiocpp_uri = "http://127.0.0.1:${toString cfg.httpPort}";
    asr_model = lib.head (lib.attrNames asrModels);
    asr_language = "de";
  });
in
{
  options.services.audiocpp = {
    enable = lib.mkEnableOption "audio.cpp Wyoming TTS/ASR server";

    port = lib.mkOption {
      type = lib.types.port;
      default = 10202;
      description = "Wyoming TTS bridge TCP port (HA connects here).";
    };

    asrPort = lib.mkOption {
      type = lib.types.port;
      default = 10203;
      description = "Wyoming ASR bridge TCP port (HA connects here).";
    };

    httpPort = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "audio.cpp HTTP server port (localhost only).";
    };

    backend = lib.mkOption {
      type = lib.types.enum [ "vulkan" "cpu" ];
      default = "vulkan";
      description = ''
        ggml backend for inference. omo's Kaby Lake iGPU supports Vulkan;
        QEMU VM tests must use "cpu" (no Vulkan ICD in the guest).
      '';
    };

    models = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          family = lib.mkOption { type = lib.types.str; };
          model = lib.mkOption { type = lib.types.package; };
          task = lib.mkOption {
            type = lib.types.enum [ "tts" "asr" ];
            description = "Wyoming service the model feeds.";
          };
          mode = lib.mkOption {
            type = lib.types.nullOr (lib.types.enum [ "offline" "streaming" ]);
            default = null;
            description = "Server run mode; null = server default (offline).";
          };
          language = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Default language passed to the model per request.";
          };
          options = lib.mkOption {
            type = lib.types.attrsOf lib.types.anything;
            default = { };
            description = "Default request options (e.g. voice_id).";
          };
          load_options = lib.mkOption {
            type = lib.types.attrsOf lib.types.anything;
            default = { };
            description = "Load options (e.g. pocket_tts.language).";
          };
        };
      });
      default = { };
      example = lib.literalExpression ''
        {
          supertonic-3 = {
            family = "supertonic";
            model = pkgs.audio-cpp-models.supertonic-3-q8;
            task = "tts";
            language = "de";
            options = { voice_id = "M1"; };
          };
        }
      '';
      description = ''
        Models served by audiocpp-server, keyed by the model id the Wyoming
        bridges and HTTP clients use.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.audiocpp-server = {
      description = "audio.cpp HTTP inference server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      path = [ pkgs.vulkan-loader ];
      environment.LD_LIBRARY_PATH = lib.makeLibraryPath [
        pkgs.vulkan-loader
        pkgs.mesa
      ];
      # mesa ships every ICD json in its $out/share/vulkan/icd.d; point
      # ggml-vulkan at the intel one (gen9 = Kaby Lake HD 610).
      environment.VK_ICD_FILENAMES =
        "${pkgs.mesa}/share/vulkan/icd.d/intel_icd.x86_64.json";
      serviceConfig = {
        ExecStart = "${pkgs.audio-cpp}/bin/audiocpp_server --config ${serverJson}";
        StateDirectory = "audiocpp";
        WorkingDirectory = "/var/lib/audiocpp";
        Restart = "on-failure";
        RestartSec = "10";
        TimeoutStartSec = "900";
      };
    };

    systemd.services.wyoming-audiocpp = {
      description = "Wyoming TTS bridge for audio.cpp";
      wantedBy = [ "multi-user.target" ];
      after = [ "audiocpp-server.service" "network-online.target" ];
      wants = [ "network-online.target" ];
      requires = [ "audiocpp-server.service" ];
      serviceConfig = {
        ExecStart = "${pkgs.wyoming-audiocpp}/bin/wyoming-audiocpp-tts"
          + " --config ${bridgeConfig}"
          + " --tts-uri tcp://0.0.0.0:${toString cfg.port}"
          + " --audiocpp-uri http://127.0.0.1:${toString cfg.httpPort}";
        DynamicUser = true;
        StateDirectory = "wyoming-audiocpp";
        WorkingDirectory = "/var/lib/wyoming-audiocpp";
        Restart = "on-failure";
        RestartSec = "10";
        TimeoutStartSec = "300";
      };
    };

    systemd.services.wyoming-audiocpp-asr = lib.mkIf (asrModels != { }) {
      description = "Wyoming ASR bridge for audio.cpp";
      wantedBy = [ "multi-user.target" ];
      after = [ "audiocpp-server.service" "network-online.target" ];
      wants = [ "network-online.target" ];
      requires = [ "audiocpp-server.service" ];
      serviceConfig = {
        ExecStart = "${pkgs.wyoming-audiocpp}/bin/wyoming-audiocpp-asr"
          + " --config ${asrBridgeConfig}"
          + " --asr-uri tcp://0.0.0.0:${toString cfg.asrPort}"
          + " --audiocpp-uri http://127.0.0.1:${toString cfg.httpPort}";
        DynamicUser = true;
        StateDirectory = "wyoming-audiocpp-asr";
        WorkingDirectory = "/var/lib/wyoming-audiocpp-asr";
        Restart = "on-failure";
        RestartSec = "10";
        TimeoutStartSec = "300";
      };
    };

    # expose the Wyoming bridges to euer peers only (HA lives there)
    networking.firewall.interfaces.euer.allowedTCPPorts =
      [ cfg.port ] ++ lib.optionals (asrModels != { }) [ cfg.asrPort ];
  };
}