{
  flake.finixModules.udev-rules = {
    imports = [
      ./_android.nix
    ];
  };
}
