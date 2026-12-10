{
  appimageTools,
  asar,
  fetchurl,
  lib,
  makeDesktopItem,
  makeWrapper,
  symlinkJoin,
}:

let
  pname = "t3code";
  version = "0.1.16-nightly.20261210.6017";

  src = fetchurl {
    url = "https://github.com/pingdotgg/t3code/releases/download/v${version}/T3-Code-Nightly-x86_64.AppImage";
    hash = "sha256-VMRiedcHoQmafd3UEDjZYwzhbVHnG6keghlTpEUkLJw=";
  };

  wallpaper = fetchurl {
    url = "https://images.unsplash.com/photo-1758637689971-fe6124e7cabd?fit=crop&w=3440&h=1440&q=95&fm=jpg";
    hash = "sha256-2EFpmwcwSPO+YUelXOsCJtCEupwN10LcxMyXUkH1rdA=";
  };

  contents = appimageTools.extract {
    inherit pname version src;
    postExtract = ''
      ${asar}/bin/asar extract "$out/resources/app.asar" "$TMPDIR/t3-app"
      assets="$TMPDIR/t3-app/apps/server/dist/client/assets"
      css=("$assets"/main-*.css)
      cp ${wallpaper} "$assets/t3-wallpaper.jpg"
      if [ "''${#css[@]}" -eq 1 ]; then
        cat ${./t3code-wallpaper.css} >> "''${css[0]}"
      else
        test "''${#css[@]}" -eq 0
        client="$TMPDIR/t3-app/apps/server/dist/client"
        cp ${./t3code-wallpaper.css} "$client/t3code-wallpaper.css"
        substituteInPlace "$client/index.html" \
          --replace-fail '</head>' '<link rel="stylesheet" href="/t3code-wallpaper.css"></head>'
      fi
      ${asar}/bin/asar pack "$TMPDIR/t3-app" "$out/resources/app.asar" --unpack-dir node_modules
    '';
  };

  app = appimageTools.wrapAppImage {
    inherit
      pname
      version
      src
      contents
      ;
  };

  desktopItem = makeDesktopItem {
    name = pname;
    desktopName = "T3 Code";
    genericName = "Code Editor";
    comment = "T3 Code desktop app";
    exec = "${pname} %U";
    icon = pname;
    categories = [
      "Development"
      "IDE"
    ];
    startupNotify = true;
  };
in
symlinkJoin {
  inherit pname version;
  nativeBuildInputs = [ makeWrapper ];
  paths = [
    app
    desktopItem
  ];
  postBuild = ''
    wrapProgram $out/bin/t3code \
      --set fish_features no-query-term \
      --set T3CODE_TELEMETRY_ENABLED false

    install -Dm644 ${./t3code.png} \
      $out/share/icons/hicolor/512x512/apps/t3code.png
  '';

  meta = with lib; {
    description = "T3 Code desktop app";
    homepage = "https://github.com/pingdotgg/t3code";
    license = licenses.mit;
    mainProgram = "t3code";
    platforms = [ "x86_64-linux" ];
  };
}
