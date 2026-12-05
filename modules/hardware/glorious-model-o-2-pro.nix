{
  config,
  lib,
  pkgs,
  ...
}: {
  options.hardware.gloriousModelO2Pro.ignorePowerKeys = lib.mkEnableOption "ignoring system power keys from the Glorious Model O 2 Pro";

  config = lib.mkIf config.hardware.gloriousModelO2Pro.ignorePowerKeys {
    services.udev.packages = [
      (pkgs.writeTextDir "lib/udev/rules.d/69-glorious-power-keys.rules" ''
        SUBSYSTEM=="input", KERNEL=="event*", ATTRS{idVendor}=="258a", ATTRS{idProduct}=="2019|2033", ENV{ID_INPUT_KEY}="0"
      '')
    ];
  };
}
