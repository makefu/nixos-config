{ inputs }:
final: prev:
with prev.lib;
with builtins;
let
  # This callPackage will try to detect obsolete overrides.
  callPackage =
    path: args:
    let
      override = prev.callPackage path args;
      upstream = optionalAttrs (override ? "name") (prev.${(parseDrvName override.name).name} or { });
    in
    if upstream ? "name" && override ? "name" && compareVersions upstream.name override.name != -1 then
      trace "Upstream `${upstream.name}' gets overridden by `${override.name}'." override
    else
      override;

  eq = x: y: x == y;
  subdirsOf =
    path: mapAttrs (name: _: path + "/${name}") (filterAttrs (_: eq "directory") (readDir path));

in
{
  # NeuTTS German TTS python modules missing from nixpkgs (see file header).
  pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
    (import ./neutts/python-packages.nix final)
    # The neutts extension above changes the python fixed-point fingerprints,
    # so torchao builds locally on each host instead of substituting. Its
    # pt2e pytest suite fails 113/1276 on x230-class CPUs (failing
    # PortNodeMetaForQDQ graph passes, upstream); the pythonImportsCheck
    # still runs, and pytest only exercises code stripped from the output.
    (pyfinal: pyprev: {
      torchao = pyprev.torchao.overridePythonAttrs (_: {
        doCheck = false;
      });
      # (setuptools<81 pin lives in 5pkgs/wyoming-audiocpp/default.nix,
      # scoped to that build only.)
    })
  ];

  # rxvt-unicode 9.31 declares a global lerp() template; GCC 16's <math.h>
  # pulls std::lerp (C++20 <cmath>) into the global namespace, so the calls
  # become ambiguous and the build dies. Rename rxvt's own template.
  rxvt-unicode-unwrapped = prev.rxvt-unicode-unwrapped.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./custom/rxvt-unicode/gcc16-std-lerp-ambiguity.patch ];
  });

  # GCC 16 emits the FastSourceLineResolver::Module vtable reference from the
  # inline ctor even with no key function emitted in that TU; upstream's
  # microdump_stackwalk/minidump_stackwalk link lines lack
  # fast_source_line_resolver.o (it is only in the unittest lists), so the
  # two binaries fail to link. noctalia-qs builds breakpad's full 'all'
  # target, so this blocks it too.
  breakpad = prev.breakpad.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./custom/breakpad/gcc16-missing-fast-resolver-vtable.patch ];
  });

  # strfry 1.0.4 vendors hoytech-cpp headers (hex.h, time.h) that use
  # uint64_t without including <cstdint>; newer GCC no longer leaks the
  # definition through other system headers, so the vendored sources fail
  # to compile.
  strfry = prev.strfry.overrideAttrs (old: {
    postPatch = ''
      ${old.postPatch or ""}
      for h in hex.h time.h; do
        sed -i '1a #include <cstdint>' "golpe/external/hoytech-cpp/hoytech/$h"
      done
    '';
  });

  quodlibet = verrideDerivation prev.quodlibet (old: {
    doCheck = false; # 1 error because of warnings (possibly upstream)
    patches = [
      ./custom/quodlibet/single-digit-discnumber.patch
      ./custom/quodlibet/remove-override-warning.patch
    ];
  });
  #rclone = prev.pkgs.lib.overrideDerivation prev.rclone (old: {
  #  postInstall = old.postInstall + ''

  #        $out/bin/rclone genautocomplete zsh _rclone
  #        install -D -m644 _rclone $out/share/zsh/vendor-completions/_rclone
  #        $out/bin/rclone genautocomplete bash _rclone
  #        install -D -m644 _rclone $out/etc/bash_completion.d/rclone
  #    '';
  #});

  alsa-hdspconf = callPackage ./custom/alsa-tools { alsaToolTarget = "hdspconf"; };
  alsa-hdspmixer = callPackage ./custom/alsa-tools { alsaToolTarget = "hdspmixer"; };
  alsa-hdsploader = callPackage ./custom/alsa-tools { alsaToolTarget = "hdsploader"; };
  qcma = prev.libsForQt5.callPackage ./custom/qcma { };
  inherit (callPackage ./devpi { }) devpi-web;
  nodemcu-uploader = prev.pkgs.callPackage ./nodemcu-uploader { };
  liveproxy = prev.pkgs.python3Packages.callPackage ./custom/liveproxy { };
  pwqgen-ger = prev.pkgs.passwdqc-utils.override {
    wordset-file = prev.pkgs.fetchurl {
      urls = [
        "https://gist.githubusercontent.com/makefu/b56f5554c9ef03fe6e09878962e6fd8d/raw/1f147efec51325bc9f80c823bad8381d5b7252f6/wordset_4k.c"
        "https://archive.org/download/nixos-stockholm-tarballs/pviar5j1gxiqcf3l34b4n2pil06xc8zf-wordset_4k.c"
      ];
      sha256 = "18ddzyh11bywrhzdkzvrl7nvgp5gdb4k1s0zxbz2bkhd14vi72bb";
    };
  };

  # audio.cpp (Vulkan build for omo's Intel iGPU). Uses upstream's own flake
  # package; we only flip vulkanSupport on.
  audio-cpp = inputs.audio-cpp.packages.${prev.stdenv.hostPlatform.system}.vulkan;

  # wyoming_audiocpp bridges; raw source from the flake input, vendored
  # recipe at 5pkgs/wyoming-audiocpp/default.nix.
  # Bypasses the local callPackage shim: its obsolete-override check forces
  # `override ? name`, which drags in the top-level `src` alias (a throw in
  # current nixpkgs). Upstream has no override to check against anyway.
  wyoming-audiocpp = prev.callPackage ./wyoming-audiocpp {
    srcPath = lib.cleanSource inputs.wyoming-audiocpp;
  };

  # audio.cpp benchmark matrix: every model the omo perf report exercises
  # (STT: whisper/parakeet/qwen3-asr; TTS: kitten/qwen3/voxtral/phonon/
  # supertonic). The production supertonic-3-gguf stays separate (orig dtype,
  # different file from the matrix's q8_0).
  audio-cpp-models = prev.callPackage ./audio-cpp-model { };

}

// (mapAttrs (_: flip callPackage { }) (
  filterAttrs (_: dir: pathExists (dir + "/default.nix")) (subdirsOf ./.)
))
