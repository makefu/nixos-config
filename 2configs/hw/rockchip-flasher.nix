{ ... }:
{
  # Rockchip SoC in MaskROM (330c) and Loader (330e) mode expose raw-USB
  # endpoints that rkdeveloptool must claim without root.
  # https://github.com/rockchip-linux/rkdeveloptool/blob/master/Documentation/udev_rules.md
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ATTR{idVendor}=="2207", ATTR{idProduct}=="330c", MODE="0666"
    SUBSYSTEM=="usb", ATTR{idVendor}=="2207", ATTR{idProduct}=="330e", MODE="0666"
  '';
}
