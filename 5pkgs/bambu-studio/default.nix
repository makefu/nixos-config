{pkgs, ... }:
pkgs.appimageTools.wrapType2 rec

{
    name = "BambuStudio";
    pname = "bambu-studio";
    version = "02.09.02.62";
    build_id = "20261124164959";
    
    src = pkgs.fetchurl {
      url = "https://github.com/bambulab/BambuStudio/releases/download/v${version}/BambuStudio_ubu24-v${version}-${build_id}.AppImage";
      sha256 = "sha256:01a9d25179df6495ecb3d402628232b31a10cff1f8991f052988383adf680eea";
    };
  
    profile = ''
      export SSL_CERT_FILE="${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
      export GIO_MODULE_DIR="${pkgs.glib-networking}/lib/gio/modules/"
    '';
    
    extraPkgs = pkgs: with pkgs; [
      cacert
      glib
      glib-networking
      glibcLocales
      gst_all_1.gst-plugins-bad
      gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-good
      webkitgtk_4_1
    ];
  }
