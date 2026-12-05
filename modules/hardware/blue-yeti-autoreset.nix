{
  config,
  lib,
  pkgs,
  ...
}: let
  blueYetiAutoreset = pkgs.callPackage ../../pkgs/blue-yeti-autoreset.nix {};
  blueYetiResetEnvironment = {
    BLUE_YETI_RESET_TOOL = "${blueYetiAutoreset}/bin/blue-yeti-reset";
  };
  blueYetiResetServiceConfig = {
    Type = "oneshot";
    ExecStart = "${blueYetiAutoreset}/libexec/blue-yeti-autoreset";
    TimeoutStartSec = "30s";
    NoNewPrivileges = true;
    PrivateTmp = true;
    ProtectSystem = "strict";
    ProtectHome = true;
    ProtectClock = true;
    ProtectHostname = true;
    ProtectKernelLogs = true;
    ProtectKernelTunables = true;
    ProtectKernelModules = true;
    ProtectControlGroups = true;
    RestrictSUIDSGID = true;
    RestrictNamespaces = true;
    LockPersonality = true;
    MemoryDenyWriteExecute = true;
  };
  resumeTargets = [
    "suspend.target"
    "hibernate.target"
    "hybrid-sleep.target"
    "suspend-then-hibernate.target"
  ];
in {
  options.hardware.blueYetiAutoreset.enable = lib.mkEnableOption "Blue Yeti firmware reset at boot and after resume";

  config = lib.mkIf config.hardware.blueYetiAutoreset.enable {
    systemd.services.blue-yeti-autoreset = {
      description = "Reset affected Blue Yeti once at boot";
      wantedBy = ["multi-user.target"];
      wants = ["systemd-udev-settle.service"];
      after = ["systemd-udev-settle.service"];
      environment = blueYetiResetEnvironment;
      serviceConfig =
        blueYetiResetServiceConfig
        // {
          RemainAfterExit = true;
        };
    };

    systemd.services.blue-yeti-autoreset-resume = {
      description = "Reset affected Blue Yeti after suspend or hibernate";
      wantedBy = resumeTargets;
      after = resumeTargets;
      environment = blueYetiResetEnvironment;
      serviceConfig = blueYetiResetServiceConfig;
    };
  };
}
