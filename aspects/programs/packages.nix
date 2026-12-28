{
  pins = {
    helium = {
      url = "https://github.com/AlvaroParker/helium-nix";
      rev = "7d4d2483b22cbe150514f392d90eff72b89fca8a";
    };
  };
  flake.aspects.packages = {
    hjem =
      {
        pkgs,
        inputs,
        ...
      }:
      let
        inherit (pkgs) stdenv;
        helium-browser = inputs.helium.packages.${stdenv.hostPlatform.system}.default;
        pnix = pkgs.callPackage "${(import ../../.pnix { }).pnix}/package.nix" { };
        winc = pkgs.callPackage ../../pkgs/Winc { };
      in
      {
        packages = with pkgs; [
          pnix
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
          winc
          mitmproxy
          android-tools
          opencode
          gnumake
          perl
          proton-vpn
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
            exec ${pkgs.alacritty}/bin/alacritty "$@"
          '')
          (pkgs.writeShellScriptBin "www-browser" ''
            exec ${helium-browser}/bin/helium "$@"
          '')
        ];
      };
  };
}
