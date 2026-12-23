# Model-file derivations for the audio.cpp benchmark matrix on omo.
# Every family package from audio.cpp's model_specs is a plain fetch of one
# (or two) files from HuggingFace; install them preserving relative paths so
# the server config can point `path` at $out.
{ lib
, stdenvNoCC
, fetchurl
}:
let
  mkModel = name: version: files: stdenvNoCC.mkDerivation {
    pname = name;
    inherit version;
    srcs = lib.mapAttrsToList (rel: f: fetchurl f) files;
    # `srcs` (plural) is not the canonical `src`, so stdenv's unpackPhase
    # still runs and dies on the single gguf; no unpacking needed.
    dontUnpack = true;
    installPhase = ''
      runHook preInstall
      mkdir -p $out
      ${lib.concatStringsSep "\n" (lib.imap0 (i: rel: ''
        install -Dm444 "$(echo $srcs | cut -d' ' -f$(( ${toString i} + 1 )))" "$out/${rel}"
      '') (lib.attrNames files))}
      runHook postInstall
    '';
    meta = with lib; {
      description = "${name} model files for audio.cpp";
      homepage = "https://huggingface.co/audio-cpp/audio.cpp-gguf";
      license = licenses.mit;
    };
  };
in
{
  # STT matrix
  whisper-turbo-q8 = mkModel "whisper-large-v3-turbo-q8_0" "main" {
    "whisper-large-v3-turbo-q8_0.gguf" = {
      url = "https://huggingface.co/amx-community/whisper-large-v3-turbo-GGUF/resolve/f9fa6fb36f38952b8d7fcce6e2272ae7429c78ea/whisper-large-v3-turbo-q8_0.gguf";
      hash = "sha256-Q0ARFA6RmGoZZMpDu6uFaNtA99U//nko2sqU+2UcgrM=";
    };
  };
  parakeet-tdt-q8 = mkModel "parakeet-tdt-0.6b-v3-q8_0" "main" {
    "parakeet-tdt-0.6b-v3-q8_0.gguf" = {
      url = "https://huggingface.co/audio-cpp/audio.cpp-gguf/resolve/main/Parakeet-TDT-0.6B-v3-GGUF/parakeet-tdt-0.6b-v3-q8_0.gguf";
      hash = "sha256-UNSs0Mmbcc0WqFIcP/wUqpX8c2O4Xfjny12uDGxcGwY=";
    };
  };
  qwen3-asr-q8 = mkModel "qwen3-asr-0.6b-q8_0" "main" {
    "qwen3-asr-0.6b-q8_0.gguf" = {
      url = "https://huggingface.co/audio-cpp/audio.cpp-gguf/resolve/main/Qwen3-ASR-0.6B-GGUF/qwen3-asr-0.6b-q8_0.gguf";
      hash = "sha256-XFO7uaayrehcFsKQxWBljKGLeKI8MjN4Uo8flFaD/L4=";
    };
  };

  # TTS matrix
  kitten-tts2-q8 = mkModel "kitten-tts2-q8-v2-multilingual" "main" {
    "kitten-tts2-q8-v2-multilingual.gguf" = {
      url = "https://huggingface.co/dignome/kitten_tts2/resolve/main/kitten-tts2-q8-v2-multilingual.gguf";
      hash = "sha256-qcFAltyarFOsOGWKxB0MKW0LXSTPwmsd1aOOjboOLP4=";
    };
  };
  qwen3-tts-q8 = mkModel "qwen3-tts-1.7b-base-q8_0" "main" {
    "qwen3-tts-12hz-1.7b-base-q8_0_v2.gguf" = {
      url = "https://huggingface.co/audio-cpp/audio.cpp-gguf/resolve/main/Qwen3-TTS-12Hz-1.7B-Base-GGUF/qwen3-tts-12hz-1.7b-base-q8_0_v2.gguf";
      hash = "sha256-kmQagCLVIe/Xml20XpUlibPyt4FoD5q/zybwddN7hsY=";
    };
  };
  voxtral-tts-q8 = mkModel "voxtral-4b-tts-2603-q8_0" "main" {
    "voxtral-4b-tts-2603-q8_0.gguf" = {
      url = "https://huggingface.co/audio-cpp/audio.cpp-gguf/resolve/main/Voxtral-4B-TTS-2603-GGUF/voxtral-4b-tts-2603-q8_0.gguf";
      hash = "sha256-Ruyiv8ZsicQVtmmV01ROkd6jMgyTdl7AWW9cYWNUly0=";
    };
  };
  gradium-phonon-q8 = mkModel "phonon-40m-multilingual-q8_0" "main" {
    "phonon-40m-multilingual-q8_0.gguf" = {
      url = "https://huggingface.co/audio-cpp/audio.cpp-gguf/resolve/main/Gradium-Phonon-GGUF/40m-multilingual/phonon-40m-multilingual-q8_0.gguf";
      hash = "sha256-e0VIeEEJWq3inUi1INlWS2UfCFOPx7MuavqSv7Q6wms=";
    };
    "default-voice.safetensors" = {
      url = "https://huggingface.co/audio-cpp/audio.cpp-gguf/resolve/main/Gradium-Phonon-GGUF/40m-multilingual/default-voice.safetensors";
      hash = "sha256-3FN0eOqtwaUlf82i41AauB4UwRGl2VpYOPNQ2yr9Dxo=";
    };
  };
  supertonic-3-q8 = mkModel "supertonic-3-q8_0" "main" {
    "supertonic-3-q8_0.gguf" = {
      url = "https://huggingface.co/audio-cpp/audio.cpp-gguf/resolve/main/Supertonic-3-GGUF/supertonic-3-q8_0.gguf";
      hash = "sha256-mv5FroKl/6Ck8OxNN1rSgKeiwSbo4dBpnZBRTqvHuRg=";
    };
  };
}