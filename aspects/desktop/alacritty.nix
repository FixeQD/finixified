{
  flake.aspects.alacritty = {
    hjem =
    {
      rum.programs.alacritty = {
        enable = true;
        settings = {
          window = {
            opacity = 0.82;
            blur = true;
            padding = {
              x = 14;
              y = 10;
            };
            decorations = "none";
            title = "Alacritty";
          };

          scrolling.history = 10000;

          font = {
            normal = {
              family = "JetBrainsMono Nerd Font";
              style = "Regular";
            };
            bold.style = "Bold";
            italic.style = "Italic";
            bold_italic.style = "Bold Italic";
            size = 13.0;
          };

          cursor.style = {
            shape = "Block";
            blinking = "Always";
          };

          mouse.hide_when_typing = true;

          colors = {
            primary = {
              background = "#1a1b26";
              foreground = "#c0caf5";
            };
            cursor = {
              text = "#1a1b26";
              cursor = "#c0caf5";
            };
            selection = {
              background = "#33467c";
              text = "#c0caf5";
            };
            normal = {
              black = "#15161e";
              red = "#f7768e";
              green = "#9ece6a";
              yellow = "#e0af68";
              blue = "#7aa2f7";
              magenta = "#bb9af7";
              cyan = "#7dcfff";
              white = "#a9b1d6";
            };
            bright = {
              black = "#414868";
              red = "#f7768e";
              green = "#9ece6a";
              yellow = "#e0af68";
              blue = "#7aa2f7";
              magenta = "#bb9af7";
              cyan = "#7dcfff";
              white = "#c0caf5";
            };
          };

          keyboard.bindings = [
            {
              key = "C";
              mods = "Control|Shift";
              action = "Copy";
            }
            {
              key = "V";
              mods = "Control|Shift";
              action = "Paste";
            }
          ];
        };
      };
    };
  };
}
