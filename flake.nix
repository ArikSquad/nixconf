{
  description = "Small NixOS Hyprland/Caelestia starter config";

  inputs = {
    caelestia-shell = {
      url = "github:caelestia-dots/shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hytale-launcher = {
      url = "github:JPyke3/hytale-launcher-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      username = "ari";
      hostname = "nixbox";
      overlay = final: prev: {
        chatgpt = final.callPackage ./pkgs/chatgpt.nix { };
        epic-games-launcher = final.callPackage ./pkgs/epic-games-launcher.nix { };
        mojangles = final.callPackage ./pkgs/mojangles.nix { };
        t3code = final.callPackage ./pkgs/t3code.nix { };
      };
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [ overlay ];
      };
      kahviDevelopmentInputs = with pkgs; [
        vulkan-headers
        vulkan-loader
        wayland
        wayland-protocols
        libxkbcommon
        libffi
        xorgproto
        libx11
        libxcursor
        libxext
        libxfixes
        libxi
        libxinerama
        libxrandr
        libxrender
      ];
      caelestiaCli =
        inputs.caelestia-shell.inputs.caelestia-cli.packages.${system}.default.overridePythonAttrs
          (old: {
            # The upstream top-level variable is not exported with structured attrs.
            preBuild = (old.preBuild or "") + ''
              export SETUPTOOLS_SCM_PRETEND_VERSION=1
            '';
          });
      caelestiaShell = inputs.caelestia-shell.packages.${system}.with-cli.override {
        caelestia-cli = caelestiaCli;
        extraRuntimeDeps = [ pkgs.libnotify ];
      };
    in
    {
      overlays.default = overlay;

      packages.${system} = {
        caelestia-cli = caelestiaCli;
        caelestia-island = import ./pkgs/caelestia-island.nix {
          upstream = caelestiaShell;
          design = ./config/caelestia/island;
          # Inter is the packaged fallback for Apple's SF Pro UI metrics.
          font = "${pkgs.inter}/share/fonts/truetype/InterVariable.ttf";
        };
        chatgpt = pkgs.chatgpt;
        mojangles = pkgs.mojangles;
        t3code = pkgs.t3code;
        default = pkgs.t3code;
      };

      devShells.${system}.kahvi = pkgs.mkShell {
        packages = with pkgs; [
          cmake
          directx-shader-compiler
          gcc
          ninja
          pkg-config
          wayland-scanner
        ];
        buildInputs = kahviDevelopmentInputs;
        shellHook = ''
          export CMAKE_PREFIX_PATH="${pkgs.lib.concatStringsSep ":" [
            (pkgs.lib.makeSearchPathOutput "dev" "" kahviDevelopmentInputs)
            (pkgs.lib.makeSearchPathOutput "out" "" kahviDevelopmentInputs)
          ]}''${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}"
          export PKG_CONFIG_PATH="${pkgs.lib.concatStringsSep ":" [
            (pkgs.lib.makeSearchPathOutput "dev" "lib/pkgconfig" kahviDevelopmentInputs)
            (pkgs.lib.makeSearchPathOutput "out" "lib/pkgconfig" kahviDevelopmentInputs)
            (pkgs.lib.makeSearchPathOutput "dev" "share/pkgconfig" kahviDevelopmentInputs)
            (pkgs.lib.makeSearchPathOutput "out" "share/pkgconfig" kahviDevelopmentInputs)
          ]}''${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
        '';
      };

      nixosConfigurations.${hostname} = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          inherit inputs username hostname;
        };
        modules = [
          ./hosts/${hostname}/configuration.nix
          inputs.chaotic.nixosModules.default
          home-manager.nixosModules.home-manager
          {
            nixpkgs.overlays = [ overlay ];
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = {
              inherit inputs username hostname;
            };
            home-manager.users.${username} = import ./home/${username}.nix;
          }
        ];
      };
    };
}
