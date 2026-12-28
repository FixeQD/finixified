{
  flake.finixModules.host-gownobook =
    {
      pkgs,
      inputs,
      self,
      flakeDir,
      ...
    }:
    let
      userName = "fixeq";
    in
    {
      imports = [
        ./_boot.nix
        ./_hardware.nix
        ./_udev

        self.modules.finix.base
        self.modules.finix.cron
        self.modules.finix.locale
        self.modules.finix.network
        self.modules.finix.performance
        self.modules.finix.ssh
        self.modules.finix.git
        self.modules.finix.udev
        self.modules.finix.zram

        self.modules.finix.audio
        self.modules.finix.bluetooth
        self.modules.finix.dconf
        self.modules.finix.desktop
        self.modules.finix.fonts
        self.modules.finix.games
        self.modules.finix.nixcord
        self.modules.finix.virt

        self.modules.finix.installer
        self.modules.finix.rosec

        self.modules.finix.cloudflared
        self.modules.finix.dbus-session
        self.modules.finix.fwupd
        self.modules.finix.netbird
        self.modules.finix.ollama
        self.modules.finix.secrets

        inputs.hjem.finixModules.default
      ];

      networking.hostName = "gownobook";

      services.rosec.enable = true;

      hardware.powerLimits.enable = true;

      modules = {
        audio.enable = true;
        base.enable = true;
        bluetooth.enable = true;
        dconf.enable = true;
        cron.enable = true;
        desktop.enable = true;
        games.enable = true;
        locale.enable = true;
        udev.enable = true;
        network.enable = true;

        ssh.openssh.enable = true;
        ssh.openssh.permitRootLogin = "no";

        installer.requireSops = true;

        performance.enable = true;
        firewall.enable = true;
        fwupd.enable = true;

        ollama = {
          enable = true;
          environment.OLLAMA_KEEP_ALIVE = "2m";
        };

        netbird = {
          enable = true;
          desktop = true;
          allowServerSsh = true;
          ssh.sftp = true;
        };
        user.enable = true;
        user.name = userName;
        virt.enable = true;
        zram.enable = true;
        cloudflared = {
          enable = true;
          tokenFile = "/run/secrets/gownobook_cloudflared_token";
        };
      };

      hjem = {
        clobberByDefault = true;

        extraModules = [
          inputs.hjem-rum.hjemModules.default
          inputs.spicetify-nix.hjemModules.default
          inputs.exo.hjemModules.default
        ]
        ++ (with self.modules.hjem; [
          alacritty
          exo
          fastfetch
          fish
          gh
          ghidra
          git
          gpg
          niri
          packages
          spicetify
          starship
          theme
          wallpaper
          xdg
          zword
        ]);
        specialArgs = { inherit inputs flakeDir; };

        users.${userName} = {
          enable = true;
        };
      };

      finit.runlevel = 3;

      services.dbus-session.enable = true;
    };
}
