{
  pkgs,
  inputs,
  ...
}:
let
  inherit (pkgs) stdenv;
  helium-browser = inputs.helium.packages.${stdenv.hostPlatform.system}.default;
  winc = pkgs.callPackage ../pkgs/Winc { };
in
{
  packages = with pkgs; [
    p7zip
    unrar
    unzip
    zip
    easyeffects
    helvum
    calf
    lsp-plugins
    helium-browser
    xdg-utils
    cliphist
    wl-clipboard
    playerctl
    pamixer
    libnotify
    kdePackages.polkit-kde-agent-1
    kdePackages.kdeconnect-kde
    zed-editor
    winc
    mitmproxy
    android-tools
    opencode
    gnumake
    perl
    proton-vpn
    protonplus
    steam
    prismlauncher
    jdk21
    bun
    typescript-language-server
    eslint
    kdePackages.ffmpegthumbs
    kdePackages.filelight
    kdePackages.kdf
    kdePackages.kdialog
    kdePackages.kio-admin
    kdePackages.kompare
    kdePackages.kwallet
    kdePackages.kwayland-integration
    kdePackages.ark
    kdePackages.kservice
    mpv
    yt-dlp
    qview
    uv
    pyright
    python3
    nmap
    strace
    jadx
    xxd
    gamemode
    gamescope
    mangohud
    cargo-nextest
    cargo-machete
    gparted
    ntfs3g
    wireguard-tools
    rust-analyzer

    thunar
    thunar-volman
    thunar-archive-plugin
    thunar-vcs-plugin
    thunar-shares-plugin

    (pkgs.writeShellScriptBin "x-terminal-emulator" ''
      exec ${pkgs.ghostty}/bin/ghostty "$@"
    '')
    (pkgs.writeShellScriptBin "www-browser" ''
      exec ${helium-browser}/bin/helium "$@"
    '')
  ];
}
