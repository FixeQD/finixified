{
  pins = {
    niri-nix = {
      url = "https://codeberg.org/BANanaD3V/niri-nix";
      rev = "edacee82834f112fa46987780a7d43a77f9579df";
    };
  };
  flake.aspects.niri = {
    hjem =
      {
        config,
        lib,
        pkgs,
        inputs,
        ...
      }:
      let
        terminal = [ "alacritty" ];
        browser = [ "helium" ];
        editor = [ "winc" ];
        fileManager = [ "thunar" ];

        terminalAppId = "Alacritty";
        browserAppId = "Helium";
        discordAppId = "discord";
        obsidianAppId = "md.obsidian.Obsidian";

        binds = {
          "Mod+o" = {
            toggle-overview = [ ];
          };
          "Mod+q" = {
            close-window = [ ];
          };
          "Mod+v" = {
            toggle-window-floating = [ ];
          };
          "Mod+j" = {
            focus-window-down = [ ];
          };
          "Mod+k" = {
            focus-window-up = [ ];
          };
          "Mod+h" = {
            focus-column-left-or-last = [ ];
          };
          "Mod+Shift+j" = {
            move-window-down = [ ];
          };
          "Mod+Shift+k" = {
            move-window-up = [ ];
          };
          "Mod+Shift+h" = {
            move-column-left-or-to-monitor-left = [ ];
          };
          "Mod+Shift+l" = {
            move-column-right-or-to-monitor-right = [ ];
          };
          "Mod+Comma" = {
            consume-window-into-column = [ ];
          };
          "Mod+Period" = {
            expel-window-from-column = [ ];
          };
          "Mod+f" = {
            maximize-column = [ ];
          };
          "Mod+Shift+f" = {
            fullscreen-window = [ ];
          };
          "Mod+Control+l" = {
            set-column-width = "+10%";
          };
          "Mod+Control+h" = {
            set-column-width = "-10%";
          };
          "Mod+Control+k" = {
            set-window-height = "+10%";
          };
          "Mod+Control+j" = {
            set-window-height = "-10%";
          };
          "Print" = {
            screenshot = [ ];
          };
          "Shift+Print" = {
            screenshot-screen = [ ];
          };
          "Ctrl+Print" = {
            screenshot-window = [ ];
          };
          "Mod+WheelScrollDown" = {
            focus-column-right = [ ];
          };
          "Mod+WheelScrollUp" = {
            focus-column-left = [ ];
          };
          "Mod+Ctrl+WheelScrollDown" = {
            focus-workspace-down = [ ];
          };
          "Mod+Ctrl+WheelScrollUp" = {
            focus-workspace-up = [ ];
          };
          "Mod+Shift+WheelScrollDown" = {
            move-column-right = [ ];
          };
          "Mod+Shift+WheelScrollUp" = {
            move-column-left = [ ];
          };
          "Mod+MouseMiddle" = {
            toggle-overview = [ ];
          };
          "Mod+Escape" = {
            quit = [ ];
          };
          "Mod+Return" = {
            spawn = terminal;
          };
          "Mod+e" = {
            spawn = fileManager;
          };
          "Mod+b" = {
            spawn = browser;
          };
          "Mod+c" = {
            spawn = editor;
          };
        }
        // lib.listToAttrs (
          lib.concatMap (n: [
            {
              name = "Mod+${toString n}";
              value = {
                focus-workspace = n;
              };
            }
            {
              name = "Mod+Shift+${toString n}";
              value = {
                move-window-to-workspace = n;
              };
            }
          ]) (lib.range 1 9)
        );

        settings = {
          inherit binds;

          prefer-no-csd = [ ];

          xwayland-satellite.path = "${lib.getExe pkgs.xwayland-satellite}";

          layout = {
            gaps = 6;
            border = {
              width = 2;
              active-gradient._props = {
                from = "#ff0000";
                to = "#ff00ff";
                angle = 45;
                "in" = "oklch longer hue";
              };
              inactive-gradient._props = {
                from = "#7c7f93";
                to = "#45475a";
                angle = 45;
                "in" = "oklch longer hue";
              };
            };
            focus-ring.off = [ ];
            shadow.on = [ ];
            background-color = "#00000000";
            center-focused-column = "never";
            default-column-display = "normal";
            default-column-width.proportion = 1.0;
          };

          overview.workspace-shadow.off = [ ];

          cursor = {
            xcursor-theme = "Bibata-Modern-Classic";
            xcursor-size = 24;
            hide-when-typing = [ ];
            hide-after-inactive-ms = 3000;
          };

          input = {
            keyboard.xkb.layout = "pl";
            focus-follows-mouse = { };
            touchpad = {
              natural-scroll = [ ];
              dwt = [ ];
              tap = [ ];
              middle-emulation = [ ];
              scroll-factor = 1.0;
            };
          };

          window-rule = [
            {
              geometry-corner-radius = 10;
              clip-to-geometry = true;
              draw-border-with-background = false;
              background-effect = {
                xray = false;
                blur = true;
              };
            }
            {
              match._props.is-focused = false;
              opacity = 0.8;
            }
            {
              match._props.is-focused = true;
              opacity = 1.0;
            }
            {
              match._props.app-id = "^${terminalAppId}$";
              default-column-width.proportion = 0.5;
            }
            {
              match._props = {
                app-id = "^${terminalAppId}$";
                is-focused = true;
              };
              opacity = 1.0;
              default-column-width.proportion = 0.5;
            }
            {
              match._props = {
                app-id = "^${terminalAppId}$";
                title = "^termfilechooser$";
              };
              open-floating = true;
              default-column-width.fixed = 1024;
              default-window-height.fixed = 768;
            }
            {
              match._props.app-id = "^${browserAppId}$";
              opacity = 1.0;
            }
            {
              match._props.app-id = "^${obsidianAppId}$";
              opacity = 1.0;
              default-column-width.proportion = 0.65;
              default-window-height.proportion = 1.0;
            }
            {
              match._props = {
                app-id = "^${obsidianAppId}$";
                is-focused = false;
              };
              border.off = [ ];
            }
            {
              match._props.app-id = "^${discordAppId}$";
              geometry-corner-radius = 0;
              border.off = [ ];
            }
          ];

          layer-rule = [
            {
              match._props.namespace = "^launcher$";
              background-effect = {
                xray = false;
                blur = true;
              };
              geometry-corner-radius = 24;
            }
          ];
        };
      in
      {
        rum.desktops.niri = {
          enable = true;

          package = null;
          includes = [ "${config.directory}/.config/niri/exo.kdl" ];

          extraVariables = {
            _JAVA_AWT_WM_NONREPARENTING = "1";
            AWT_TOOLKIT = "MToolkit";
            NIXOS_OZONE_WL = "1";
            MOZ_ENABLE_WAYLAND = "1";
            GDK_BACKEND = "wayland,x11";
            # GTK4 4.24 ngl renderer emits dmabufs with stride 512 for the 25x25 corner surfaces
            # niri/Smithay rejects them -> wl_display.error -> crash.
            GSK_RENDERER = "gl";
            QT_QPA_PLATFORM = "wayland";
            QT_QPA_PLATFORMTHEME = "gtk4";
            QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
            SDL_VIDEODRIVER = "wayland";
            ELECTRON_OZONE_PLATFORM_HINT = "auto";
            XDG_CURRENT_DESKTOP = "niri";
            NVD_BACKEND = "direct";
            DISPLAY = ":0";
            GTK_A11Y = "none";
          };

          spawn-at-startup =
            map
              (cmd: [
                "sh"
                "-c"
                cmd
              ])
              [
                "wd=$(basename $(ls $XDG_RUNTIME_DIR/wayland-* | head -1)); DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus WAYLAND_DISPLAY=$wd DISPLAY=:0 dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY"
                "polkit-kde-authentication-agent-1"
                "pgrep -x kdeconnectd || kdeconnectd"
                "xdg-user-dirs-update && xdg-bookmarks"
              ];

          config = inputs.niri-nix.lib.mkNiriKDL settings;
        };
      };
  };
}
