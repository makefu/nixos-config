# Wyoming-protocol ASR/TTS bridges for audio.cpp, vendored recipe because
# upstream (dev branch) ships no flake. Shape follows 5pkgs/wyoming-neutts.
{ lib
, python313
, makeWrapper
, fetchgit
, fetchurl
, srcPath ? null
}:
let
  py = python313;
  ps = py.pkgs;

  # pyproject requires setuptools>=78,<81; nixpkgs ships 83. Two problems
  # with plain 80.9.0:
  #  1. nixpkgs' pythonMetadataCheckPhase compares the derivation version
  #     against METADATA; 80.9.0's dist_info command appends a date tag
  #     ("80.9.0.post<YYYYMMDD>", build-date dependent) -> mismatch.
  #  2. the v80.9.0 tarball itself is fine, so pin version+src.
  # Fix: gate the date tag behind SETUPTOOLS_NO_DATE_TAG (patch below) and
  # set the env in the build; METADATA then reads "80.9.0.post0", which the
  # derivation version matches.
  setuptools80 = ps.setuptools.overridePythonAttrs (old: rec {
    version = "80.9.0.post0";
    src = fetchurl {
      url = "https://github.com/pypa/setuptools/archive/refs/tags/v80.9.0.tar.gz";
      hash = "sha256-BpIe8YwQloqzURZgNkXG5kzehR/ziGg42cRI21Mp/jU=";
    };
    patches = (old.patches or [ ]) ++ [ ./no-date-tag.patch ];
    # dist_info/egg_info tag_date defaults -> "80.9.0.post0" in METADATA
    env.SETUPTOOLS_NO_DATE_TAG = "1";
  });

  # UPSTREAM BUG: dev pyproject [tool.setuptools.packages.find] include lists
  # only wyoming_audiocpp_asr*/tts*, dropping wyoming_audiocpp_common which
  # both bridges import. Fix: add common to the find-include list before
  # setuptools runs (prePatch edits the unpacked source).
  wyomingAudiocpp = ps.buildPythonPackage rec {
    pname = "wyoming-audiocpp";
    version = "0.2.1";
    # The 5pkgs/default.nix subdirs auto-scan calls this recipe with no args
    # (flip callPackage { }); the explicit overlay entry passes the cleaned
    # flake-input source. Self-fetch fallback keeps the no-arg instantiation
    # working (tracks upstream dev tip, like the flake input).
    src =
      if srcPath != null then srcPath
      else fetchgit {
        url = "https://github.com/m-abs/wyoming_audiocpp";
        rev = "refs/heads/dev";
        hash = "sha256-a30NDbUfwZ55uDf3sdQb35smHgWs/8sW2FC91LC7TDw=";
      };
    pyproject = true;
    nativeBuildInputs = [ setuptools80 ];
    propagatedBuildInputs = with ps; [ wyoming requests ];
    prePatch = ""
      + "sed -i 's/\"wyoming_audiocpp_tts\\*\",/\"wyoming_audiocpp_tts*\",\\n    \"wyoming_audiocpp_common*\",/' pyproject.toml";
    pythonImportsCheck = [
      "wyoming_audiocpp_tts"
      "wyoming_audiocpp_common"
    ];
    meta = with lib; {
      description = "Wyoming protocol ASR/TTS bridges for audio.cpp";
      homepage = "https://github.com/m-abs/wyoming_audiocpp";
      license = licenses.mit;
      mainProgram = "wyoming-audiocpp-tts";
    };
  };

  pythonEnv = py.buildEnv.override {
    extraLibs = [ wyomingAudiocpp ];
    ignoreCollisions = true;
  };
in
ps.stdenv.mkDerivation {
  pname = "wyoming-audiocpp-bin";
  inherit (wyomingAudiocpp) version;
  dontUnpack = true;
  nativeBuildInputs = [ makeWrapper ];
  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    makeWrapper ${pythonEnv}/bin/python3 $out/bin/wyoming-audiocpp-tts \
      --add-flags "-m wyoming_audiocpp_tts"
    makeWrapper ${pythonEnv}/bin/python3 $out/bin/wyoming-audiocpp-asr \
      --add-flags "-m wyoming_audiocpp_asr"
    runHook postInstall
  '';
  meta = with lib; {
    description = "Wyoming protocol bridge for the audio.cpp HTTP server";
    homepage = "https://github.com/m-abs/wyoming_audiocpp";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "wyoming-audiocpp-tts";
  };
}