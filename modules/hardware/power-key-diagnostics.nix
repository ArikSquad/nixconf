{
  config,
  lib,
  pkgs,
  ...
}: {
  options.hardware.powerKeyDiagnostics.enable = lib.mkEnableOption "logging the device responsible for system power-key events";

  config = lib.mkIf config.hardware.powerKeyDiagnostics.enable {
    systemd.services.power-key-diagnostics = {
      description = "Record power-key events and their originating devices";
      wantedBy = ["multi-user.target"];
      after = ["systemd-udevd.service"];
      serviceConfig = {
        ExecStart = "${pkgs.python3}/bin/python3 -u ${./power-key-diagnostics.py}";
        Restart = "on-failure";
        RestartSec = 1;
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        RestrictAddressFamilies = ["AF_UNIX"];
        StandardOutput = "journal";
        StandardError = "journal";
      };
    };
  };
}
