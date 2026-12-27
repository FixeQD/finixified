{
  flake.aspects = { aspects, ... }: {
    netbird = {
      includes = with aspects; [ firewall ];
      finix =
        {
          finix,
          ...
        }:
        {
          imports = [
            finix.nixosModules.chronyd
            ./_options.nix
            ./_service.nix
            ./_firewall.nix
          ];
        };
    };
  };
}
