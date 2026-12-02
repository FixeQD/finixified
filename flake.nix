{
  description = "finix config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";

    finix.url = "github:finix-community/finix";

    finit-src = {
      url = "github:finit-project/finit";
      flake = false;
    };

    community-modules.url = "github:finix-community/community-modules";

    nixcord.url = "github:4evy/nixcord";
    nix-index-database.url = "github:nix-community/nix-index-database";

    vscode-server.url = "github:nix-community/nixos-vscode-server";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:FixeQD/sops-nix/feat/non-systemd-activation";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hjem = {
      url = "github:feel-co/hjem";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hjem-rum = {
      url = "github:snugnug/hjem-rum";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.hjem.follows = "hjem";
    };

    helium = {
      url = "github:AlvaroParker/helium-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    exo = {
      url = "git+https://tangled.org/fixeq.dev/Exo";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      flake-parts,
      nixpkgs,
      finix,
      disko,
      community-modules,
      nixcord,
      sops-nix,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } (
      { self, ... }:
      let
        inherit (nixpkgs) lib;

        flakeDir = "/etc/finix";

        hostNames = lib.attrNames (
          lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts)
        );

        mkHost =
          {
            name,
            system ? "x86_64-linux",
            extraModules ? [ ],
          }:
          let
            pkgs = import nixpkgs {
              inherit system;
              config.allowUnfree = true;
              overlays = [ sops-nix.overlays.default ];
            };
          in
          finix.lib.finixSystem {
            inherit (pkgs) lib;
            specialArgs = {
              inherit
                self
                inputs
                flakeDir
                finix
                disko
                community-modules
                nixcord
                sops-nix
                ;
            };
            modules = [
              { nixpkgs.pkgs = lib.mkDefault pkgs; }
              (
                { config, ... }:
                let
                  user = config.modules.user.name;
                in
                {
                  system.activation.scripts.ensure-flake-dir = {
                    deps = [ "users" ];
                    text = ''
                      install -d -o ${user} -g ${config.users.users.${user}.group} -m 0775 ${flakeDir}
                    '';
                  };
                }
              )
              self.finixModules."host-${name}"
            ]
            ++ extraModules;
          };

        mkInstallApp =
          {
            config,
            resume ? false,
          }:
          let
            installer = if resume then config.system.build.resumeInstaller else config.system.build.installer;
          in
          {
            type = "app";
            program = lib.getExe installer;
            meta.description = installer.meta.description;
          };

        moduleOption =
          prefix: description:
          lib.mkOption {
            type = lib.types.lazyAttrsOf lib.types.deferredModule;
            default = { };
            apply = lib.mapAttrs (
              name: module: {
                key = "${prefix}.${name}";
                imports = [ module ];
              }
            );
            inherit description;
          };
      in
      {
        # every file below is a flake-parts module registering itself in flake.finixModules
        imports = [
          ./modules/minimal/base.nix
          ./modules/minimal/cron.nix
          ./modules/minimal/locale.nix
          ./modules/minimal/network.nix
          ./modules/minimal/performance.nix
          ./modules/minimal/ssh.nix
          ./modules/minimal/udev.nix
          ./modules/minimal/user.nix
          ./modules/minimal/zram.nix
          ./modules/desktop/audio.nix
          ./modules/desktop/bluetooth.nix
          ./modules/desktop/dconf.nix
          ./modules/desktop/desktop.nix
          ./modules/desktop/fonts.nix
          ./modules/desktop/nixcord.nix
          ./modules/desktop/virt.nix
          ./modules/firewall/default.nix
          ./modules/firewall/cockpit.nix
          ./modules/firewall/pihole.nix
          ./modules/services/cloudflared.nix
          ./modules/services/cockpit.nix
          ./modules/services/dbus-session.nix
          ./modules/services/fwupd.nix
          ./modules/services/netbird
          ./modules/services/ollama.nix
          ./modules/services/pihole.nix
          ./modules/services/secrets.nix
          ./modules/services/vnc-server.nix
          ./modules/installer.nix
          ./modules/udev
        ]
        ++ map (name: ./hosts + "/${name}") hostNames;

        options.flake = flake-parts.lib.mkSubmoduleOptions {
          finixModules = moduleOption "finixModules" "finix modules and hosts, importable as `self.finixModules.<name>`";
          hjemModules = moduleOption "hjemModules" "hjem modules, importable as `self.hjemModules.<name>`";
        };

        config = {
          systems = [ "x86_64-linux" ];

          flake.hjemModules.default = ./hjem;

          flake.nixosConfigurations = lib.genAttrs hostNames (name: mkHost { inherit name; });

          perSystem =
            { pkgs, ... }:
            {
              formatter = pkgs.nixfmt-tree;

              apps = lib.concatMapAttrs (name: host: {
                "install-${name}" = mkInstallApp { inherit (host) config; };
                "resume-install-${name}" = mkInstallApp {
                  inherit (host) config;
                  resume = true;
                };
              }) self.nixosConfigurations;
            };
        };
      }
    );
}
