{
  flake.aspects.wallpaper = {
    hjem = {
      files.".wallpaper.jpg" = {
        type = "copy";
        source = ./wallpaper.jpg;
      };
    };
  };
}
