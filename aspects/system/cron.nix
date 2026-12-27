{
  flake.aspects.cron = {
    finix =
      {
        pkgs,
        lib,
        config,
        finix,
        ...
      }:
      with lib;
      let
        cfg = config.modules.cron;
      in
      {
        imports = [ finix.nixosModules.cron ];

        options.modules.cron.enable = mkEnableOption "Cron daemon with periodic tasks";

        config = mkIf cfg.enable {
          services.cron.enable = true;
          services.cron.systab = [
            "@monthly root ${pkgs.util-linux}/bin/fstrim -av"
            "0 4 1 * * root ${config.services.nix-daemon.package}/bin/nix-collect-garbage --delete-older-than 30d"
          ];
        };
      };
  };
}
