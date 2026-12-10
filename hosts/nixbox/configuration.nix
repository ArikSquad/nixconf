{
  config,
  inputs,
  lib,
  username,
  hostname,
  pkgs,
  ...
}: let
  cachyosEacPackages = pkgs.linuxPackages_cachyos-eac-bin;
  cachyosEacKernelConfig = cachyosEacKernel.config;
  cachyosEacKernel = cachyosEacPackages.kernel.overrideAttrs (old: {
    version = "7.3.7";
    src = pkgs.fetchurl {
      urls = [
        "https://archive.cachyos.org/archive/cachyos/linux-cachyos-eac-7.3.7-2-x86_64.pkg.tar.zst"
        "https://mirror.cachyos.org/repo/x86_64/cachyos/linux-cachyos-eac-7.3.7-2-x86_64.pkg.tar.zst"
      ];
      hash = "sha256-F0tSYYjsobYz0JxiVoXHLpS7inQElZCSAFJGyK2CUT8=";
    };
    passthru =
      old.passthru
      // {
        modDirVersion = "7.3.7-2-cachyos-eac";
        baseVersion = "7.3.7";
        kernelAtLeast = version: lib.versionAtLeast "7.3.7" version;
        kernelOlder = version: lib.versionOlder "7.3.7" version;
      };
    unpackPhase = ''
      tar --zstd -xf "$src"
      grep -Fx 'pkgver = 7.3.7-2' .PKGINFO
      test -d usr/lib/modules/7.3.7-2-cachyos-eac
      test "$(printf '%s\n' usr/lib/modules/*)" = usr/lib/modules/7.3.7-2-cachyos-eac
    '';
    installPhase = ''
      runHook preInstall
      sbverify --cert ${cachyosEacPackages.signedBootloader.certificate} usr/lib/modules/7.3.7-2-cachyos-eac/vmlinuz
      mkdir -p "$out" "$modules/lib/modules"
      mv usr/lib/modules/7.3.7-2-cachyos-eac/vmlinuz "$out/bzImage"
      touch usr/lib/modules/7.3.7-2-cachyos-eac/modules.cer
      mv usr/lib/modules/7.3.7-2-cachyos-eac "$modules/lib/modules/"
      ${pkgs.kmod}/bin/depmod -b "$modules" 7.3.7-2-cachyos-eac
      runHook postInstall
    '';
  });
  cachyosEacKernelPackages = pkgs.linuxKernel.packagesFor cachyosEacKernel;
  cachyosEacMissingKernelOptions =
    builtins.filter (
      option: !cachyosEacKernelConfig.isYes option
    ) [
      "EFI_STUB"
      "MODULES"
      "MODULE_SIG"
      "KEXEC_CORE"
      "SECURITYFS"
      "SECURITY_LOCKDOWN_LSM"
      "SECURITY_LANDLOCK"
      "SECURITY_YAMA"
      "INTEGRITY"
      "BPF_LSM"
    ];
  eacReboot = pkgs.writeShellApplication {
    name = "eac-reboot";
    runtimeInputs = [
      pkgs.efibootmgr
      pkgs.gawk
      pkgs.systemd
    ];
    text = ''
      if (( EUID != 0 )); then
        exec /run/wrappers/bin/sudo -- "$0" "$@"
      fi

      boot_entry="$(efibootmgr | awk '$1 ~ /^Boot/ && $2 == "CachyOS" && $3 == "EAC" { entry = substr($1, 5); if (substr(entry, length(entry), 1) == "*") entry = substr(entry, 1, length(entry) - 1); print entry; exit }')"
      if [[ -z "$boot_entry" ]]; then
        printf '%s\n' "CachyOS EAC UEFI entry not found. Rebuild the bootloader first." >&2
        exit 1
      fi

      efibootmgr --bootnext "$boot_entry"
      systemctl reboot
    '';
  };
in {
  imports = [
    ./hardware-configuration.nix
    ../../modules/hardware/blue-yeti-autoreset.nix
    ../../modules/hardware/glorious-model-o-2-pro.nix
    ../../modules/hardware/power-key-diagnostics.nix
    ../../modules/base.nix
    ../../modules/boot/limine.nix
    ../../modules/boot/plymouth.nix
    ../../modules/desktop/sddm.nix
    ../../modules/desktop/hyprland.nix
    ../../modules/programs/fish.nix
    ../../modules/programs/helium.nix
    ../../modules/programs/steam.nix
  ];

  networking = {
    hostName = hostname;
    firewall.allowedTCPPorts = [3773];
    hosts."0.0.0.0" = [
      "paradise-s1.battleye.com"
      "test-s1.battleye.com"
      "paradiseenhanced-s1.battleye.com"
    ];
  };

  services.cloudflare-warp.enable = true;

  boot.loader.limine = {
    secureBoot.enable = true;
    extraInstallCommands = ''
      NIXOS_INSTALL_BOOTLOADER=1 ${config.specialisation.eac.configuration.system.build.installBootLoader} \
        ${config.specialisation.eac.configuration.system.build.toplevel}

      if ! ${pkgs.efibootmgr}/bin/efibootmgr | ${pkgs.gnugrep}/bin/grep -qE '^Boot[[:xdigit:]]{4}\*? CachyOS EAC$'; then
        esp_source="$(${pkgs.util-linux}/bin/findmnt --noheadings --output SOURCE --target ${lib.escapeShellArg config.boot.loader.efi.efiSysMountPoint})"
        esp_parent="$(${pkgs.util-linux}/bin/lsblk --noheadings --output PKNAME "$esp_source")"
        esp_name="$(${pkgs.coreutils}/bin/basename "$esp_source")"
        esp_part="$(${pkgs.coreutils}/bin/cat "/sys/class/block/$esp_name/partition")"
        if [[ -z "$esp_parent" || -z "$esp_part" ]]; then
          echo "Could not determine the EFI System Partition device for the CachyOS EAC entry." >&2
          exit 1
        fi

        ${pkgs.efibootmgr}/bin/efibootmgr --create-only \
          --disk "/dev/$esp_parent" \
          --part "$esp_part" \
          --label "CachyOS EAC" \
          --loader '\EFI\cachyos-eac\systemd-bootx64.efi'
      fi
    '';
  };

  chaotic.cachyos-eac.service.enable = true;

  specialisation.eac.configuration = {
    lib,
    pkgs,
    ...
  }: {
    boot.kernelPackages = lib.mkForce cachyosEacKernelPackages;
    boot.kernelParams = lib.mkAfter [
      "lockdown=integrity"
      "module.sig_enforce=1"
      "intel_iommu=on"
      "iommu.passthrough=0"
      "sysctl.kernel.kexec_load_disabled=1"
    ];
    boot.loader.limine.enable = lib.mkForce false;
    boot.loader.efi.canTouchEfiVariables = lib.mkForce false;
    boot.loader.systemd-boot = {
      enable = lib.mkForce true;
      configurationLimit = 5;
      extraInstallCommands = ''
        ${pkgs.coreutils}/bin/install -Dm644 ${cachyosEacPackages.signedBootloader}/systemd-bootx64.efi.signed \
          "${config.boot.loader.efi.efiSysMountPoint}/EFI/cachyos-eac/systemd-bootx64.efi"
      '';
    };
    security.lsm = lib.mkForce [
      "landlock"
      "lockdown"
      "yama"
      "integrity"
      "bpf"
    ];
    environment.systemPackages = [pkgs.epic-games-launcher];
    assertions = [
      {
        assertion = cachyosEacMissingKernelOptions == [];
        message = "The CachyOS EAC kernel is missing required EAC security options.";
      }
      {
        assertion = cachyosEacKernelConfig.isYes "INTEL_IOMMU" || cachyosEacKernelConfig.isYes "AMD_IOMMU";
        message = "The CachyOS EAC kernel must enable Intel or AMD IOMMU support.";
      }
      {
        assertion = cachyosEacKernelConfig.isEnabled "TCG_TPM";
        message = "The CachyOS EAC kernel must enable TPM 2.0 support.";
      }
    ];
  };

  hardware.blueYetiAutoreset.enable = true;
  hardware.gloriousModelO2Pro.ignorePowerKeys = true;
  hardware.powerKeyDiagnostics.enable = true;

  programs.gamescope.enable = true;
  environment.systemPackages = [
    cachyosEacPackages.kernel.enroll
    eacReboot
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # ???
  };

  hardware.amdgpu.opencl.enable = true;

  services.xserver.videoDrivers = ["amdgpu"];
  environment.sessionVariables.LIBVA_DRIVER_NAME = "radeonsi";

  virtualisation.docker = {
    enable = true;
    autoPrune.enable = true;
  };

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 12 * 1024;
    }
  ];

  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "render"
      "audio"
      "input"
      "docker"
    ];
  };

  system.stateVersion = "26.05";
}
