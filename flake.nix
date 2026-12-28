{
  description = "finix config";

  outputs =
    _:
    let
      sources = import ./.pnix {
        allFollow = {
          nixpkgs = "nixpkgs";
          hjem = "hjem";
        };
      };
      inputs = sources // {
        self = {
          inherit inputs;
          outPath = ./.;
        };
      };
      inherit (sources)
        nixpkgs
        finix
        disko
        community-modules
        nixcord
        sops-nix
        flake-parts
        ;
    in
    flake-parts.lib.mkFlake { inherit inputs; } (
      { self, config, ... }:
      let
        inherit (nixpkgs) lib;

        flakeDir = "/etc/finix";

        hostNames = lib.attrNames (
          lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts)
        );

        mkHost =
          {
            name,
            hostModule,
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
                inputs
                flakeDir
                finix
                disko
                community-modules
                nixcord
                sops-nix
                ;
              self = config.flake;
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
              hostModule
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
        # every non-underscore .nix file in aspects/ and hosts/ is a flake-parts module
        imports = [
          inputs.flake-aspects.flakeModule
          (inputs.import-tree [
            ./hosts
            ./aspects
          ])
        ];

        options.flake = flake-parts.lib.mkSubmoduleOptions {
          finixModules = moduleOption "finixModules" "finix host modules, importable as `self.finixModules.host-<name>`";
        };

        options.pins = lib.mkOption {
          type = lib.types.attrsOf lib.types.unspecified;
          default = { };
          internal = true;
        };

        config = {
          systems = [ "x86_64-linux" ];

          flake.nixosConfigurations = lib.genAttrs hostNames (
            name:
            mkHost {
              inherit name;
              hostModule = config.flake.finixModules."host-${name}";
            }
          );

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
              }) config.flake.nixosConfigurations;
            };
        };
      }
    );
}
