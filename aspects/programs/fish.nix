{
  pins = {
    nix-index-database = {
      url = "https://github.com/nix-community/nix-index-database";
      rev = "8b44a868d76dad6f757029e918541b3803a3539d";
      excludeFollow = [ "nixpkgs" ];
    };
  };
  flake.aspects.fish = {
    hjem = import ./fish/_default.nix;
  };
}
