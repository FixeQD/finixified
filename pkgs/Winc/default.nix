{
  lib,
  rustPlatform,
  fetchFromGitHub,
  makeWrapper,
  pkg-config,
  fontconfig,
  libX11,
  libXcursor,
  libXi,
  libXrandr,
  libxcb,
  libxkbcommon,
  wayland,
}:
let
  runtimeLibs = [
    fontconfig
    libX11
    libXcursor
    libXi
    libXrandr
    libxcb
    libxkbcommon
    wayland
  ];
in
rustPlatform.buildRustPackage {
  pname = "winc";
  version = "0.4.0";

  src = fetchFromGitHub {
    owner = "DEEIX-AI";
    repo = "Winc";
    rev = "v0.4.0";
    hash = "sha256-yCkFiALm3iGvB7GG5dlf8RMY2lcgfH0nTsPxO094qr8=";
  };

  cargoHash = "sha256-Eal0iMIriIaRwnosZFB9OmPf2dy3eSiCvDaMnOD8grU=";

  cargoBuildFlags = [
    "-p"
    "winc"
    "-p"
    "winc-pty"
  ];

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = runtimeLibs;

  postInstall = ''
    wrapProgram $out/bin/winc \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}

    install -Dm644 release/linux/winc.desktop \
      $out/share/applications/winc.desktop
    install -Dm644 release/linux/winc-url-handler.desktop \
      $out/share/applications/winc-url-handler.desktop
    install -Dm644 crates/winc-app/assets/icon.svg \
      $out/share/icons/hicolor/scalable/apps/winc.svg
    install -Dm644 release/linux/winc.xml \
      $out/share/mime/packages/winc.xml
    install -Dm644 crates/winc-app/assets/file-icons/project.svg \
      $out/share/icons/hicolor/scalable/mimetypes/application-x-winc-project.svg
    install -Dm644 LICENSE NOTICE -t $out/share/doc/winc
  '';

  meta = {
    description = "A lighter, faster desktop code editor";
    homepage = "https://winc.si";
    license = lib.licenses.gpl3Plus;
    mainProgram = "winc";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
  };
}
