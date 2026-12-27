{
  flake.finixModules.games =
    {
      pkgs,
      lib,
      config,
      community-modules,
      finix,
      ...
    }:
    with lib;
    let
      cfg = config.modules.games;
    in
    {
      imports = [
        community-modules.nixosModules.gamescope
        community-modules.nixosModules.steam

        finix.nixosModules.gamemode
      ];

      options.modules.games.enable = mkEnableOption "Steam and gaming tools";

      config = mkIf cfg.enable {
        environment.systemPackages = with pkgs; [
          mangohud
          prismlauncher
        ];

        environment.etc."MangoHud.conf".text = ''
          cpu_stats
          cpu_temp
          gpu_stats
          gpu_temp
          throttling_status
          ram
          vram
          fps
          frame_timing
          show_fps_limit
          position = top-left
          font_size = 20
          text_outline
          round_corners = 10
          background_alpha = 0.6
          toggle_hud = Shift_R+F12
          toggle_logging = Shift_L+F2
        '';

        programs.gamemode.enable = true;

        programs.gamescope.enable = true;

        programs.steam = {
          enable = true;
          hardware.enable = true;
          extest.enable = true;
          protontricks.enable = true;
          remotePlay.openFirewall = true;
          dedicatedServer.openFirewall = true;
          localNetworkGameTransfers.openFirewall = true;
          extraCompatPackages = with pkgs; [
            proton-ge-bin
            dwproton-bin
          ];
          gamescopeSession.enable = true;
          gameWrappers = [
            "${lib.getExe pkgs.mangohud}"
            "${lib.getExe pkgs.gamemode}"
          ];
        };
      };
    };
}
