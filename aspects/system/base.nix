{
  pins = {
    disko = {
      url = "https://github.com/nix-community/disko";
      rev = "b4b178f363e2e301a6137d734414b1c0182690aa";
    };
    finit-src = {
      url = "https://github.com/finit-project/finit";
      rev = "8fc4cf8b4bac636633cceb5980ad3946ea96bc8c";
      flake = false;
    };
  };
  flake.aspects.base = {
    finix =
      {
        pkgs,
        lib,
        config,
        disko,
        community-modules,
        finix,
        inputs,
        flakeDir,
        ...
      }:
      with lib;
      let
        cfg = config.modules.base;
      in
      {
        imports = [
          disko.nixosModules.disko
          community-modules.nixosModules.bootchart
          finix.nixosModules.getty
          finix.nixosModules.fish
          finix.nixosModules.nix-daemon
          finix.nixosModules.nh
          finix.nixosModules.sysklogd
        ];

        options.modules.base.enable = mkEnableOption "core packages and Nix settings";

        config = mkIf cfg.enable {
          programs.nh = {
            enable = true;
            settings.NH_FLAKE = flakeDir;
          };

          hardware.firmware = [ pkgs.linux-firmware ];

          environment = {
            systemPackages = with pkgs; [
              btrfs-progs
              util-linux
              coreutils
              wget
              curl
              git
              neovim
              man-pages
              less
              btop
              iproute2
              inetutils
              usbutils
              pciutils
              lshw
              ripgrep
              fd
              bat
              eza
              tree
              scc
              fwupd
              fish
              starship
              alacritty

              nixd
              nixos-rebuild-ng
              nil

              glib
              pkg-config
              libxkbcommon.dev
              bash

              libfido2
              yubikey-personalization
              yubikey-manager
              yubioath-flutter
            ];
          };

          programs.fish.enable = true;

          users.defaultUserShell = pkgs.fish;

          services.bootchart.enable = true;
          services.bootchart.stop.conditions = [ "service/greetd/ready" ];

          services.getty.enable = true;

          services.sysklogd.enable = true;

          finit.package = pkgs.finit.overrideAttrs (old: {
            src = inputs.finit-src;
            version = "5.0-src";
          });

          services.nix-daemon = {
            enable = true;
            settings = {
              substituters = [ "https://finix.cachix.org" ];
              trusted-public-keys = [ "finix.cachix.org-1:0ejikHDeCp0UErsduUUHcg9IJczY2/h2e5132Z/As/c=" ];
              experimental-features = [
                "nix-command"
                "flakes"
              ];
              auto-optimise-store = true;
              warn-dirty = false;
            };
          };
        };
      };
  };
}
