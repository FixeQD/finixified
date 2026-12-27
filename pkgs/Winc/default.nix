{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  zstd,
  libgcc,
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
  version = "0.3.1030";

  runtimeLibs = [
    libgcc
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
stdenv.mkDerivation {
  pname = "winc";
  inherit version;

  src = fetchurl {
    url = "https://github.com/DEEIX-AI/Winc/releases/download/v${version}/winc-${version}-1-x86_64.pkg.tar.zst";
    hash = "sha256-p2CrKjxIzEHvJvZXyKi9KkP076Jl81DiuBFlU/gcXgs=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    zstd
  ];

  buildInputs = runtimeLibs;

  unpackPhase = ''
    runHook preUnpack
    zstd -d $src -o pkg.tar
    tar -xf pkg.tar
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    install -d $out
    cp -a usr/. $out/
    runHook postInstall
  '';

  postInstall = ''
    wrapProgram $out/bin/winc \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
  '';

  meta = {
    description = "A lighter, faster desktop code editor";
    homepage = "https://winc.si";
    license = lib.licenses.gpl3Plus;
    mainProgram = "winc";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
