{
  flake.finixModules.udev =
    {
      self,
      lib,
      config,
      finix,
      ...
    }:
    let
      cfg = config.modules.udev;
    in
    {
      imports = [ self.finixModules.udev-rules finix.nixosModules.eudev ];

      options.modules.udev.enable = lib.mkEnableOption "eudev device manager";

      config = lib.mkIf cfg.enable {
        services.eudev.enable = true;
      };
    };
}
