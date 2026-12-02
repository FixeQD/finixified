{
  flake.finixModules.udev =
    {
      self,
      lib,
      config,
      ...
    }:
    let
      cfg = config.modules.udev;
    in
    {
      imports = [ self.finixModules.udev-rules ];

      options.modules.udev.enable = lib.mkEnableOption "eudev device manager";

      config = lib.mkIf cfg.enable {
        services.udev.enable = true;
      };
    };
}
