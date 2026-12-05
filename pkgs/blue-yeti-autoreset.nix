{
  fetchFromGitHub,
  lib,
  libusb1,
  pkg-config,
  stdenv,
}:
stdenv.mkDerivation {
  pname = "blue-yeti-autoreset";
  version = "2026-10-27";

  src = fetchFromGitHub {
    owner = "lbrooney";
    repo = "blue-yeti-autoreset";
    rev = "72719f2da29e92f5532b5f2e8daec27f5a06de90";
    hash = "sha256-zwdjrQsvbAuGzlXUZ5RXJRTN1Xjz48tBXNfnYNwJeZo=";
  };

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ libusb1 ];

  installPhase = ''
    install -Dm0755 build/blue-yeti-reset "$out/bin/blue-yeti-reset"
    install -Dm0755 scripts/blue-yeti-autoreset "$out/libexec/blue-yeti-autoreset"
    install -Dm0644 LICENSE "$out/share/licenses/blue-yeti-autoreset/LICENSE"
  '';

  meta = {
    description = "Reset affected Blue Yeti Classic firmware after boot and resume";
    homepage = "https://github.com/lbrooney/blue-yeti-autoreset";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
