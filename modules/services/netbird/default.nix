{
  flake.finixModules.netbird =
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
}
