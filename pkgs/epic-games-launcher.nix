{
  lib,
  appimageTools,
  fetchurl,
}:
let
  pname = "epic-games-launcher";
  version = "0.131.0+g4f9ec1e";
  src = fetchurl {
    url = "https://content-download-egs.distro.on.epicgames.com/Builds/EGLv2/${
      lib.replaceStrings [ "+" ] [ "%2B" ] version
    }/Linux/EpicGamesLauncher-x86_64.AppImage";
    hash = "sha256-+5pDoUDrcXd1MKoAfrYYCLF8iLGzSFmlhq8L4T80YWY=";
  };
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # The bundled Proton entry point uses Python and Wine uses GnuTLS.
  extraPkgs = pkgs: [
    pkgs.gnutls
    pkgs.libgpg-error
    pkgs.python3
  ];

  extraInstallCommands = ''
    install -Dm644 ${contents}/epic-games-launcher.desktop "$out/share/applications/epic-games-launcher.desktop"
    substituteInPlace "$out/share/applications/epic-games-launcher.desktop" \
      --replace-fail 'Exec=EpicGamesLauncher' 'Exec=epic-games-launcher'
    cp -r ${contents}/usr/share/icons "$out/share/"
  '';

  meta = {
    description = "Epic Games Launcher for Linux";
    homepage = "https://store.epicgames.com";
    license = lib.licenses.unfree;
    mainProgram = "epic-games-launcher";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
