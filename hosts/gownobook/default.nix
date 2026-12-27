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
      finixModules = self.finixModules;
      userName = "fixeq";
    in
    {
      imports = [
        ./_boot.nix
        ./_hardware.nix
        ./_udev

        finixModules.base
        finixModules.cron
        finixModules.locale
        finixModules.udev
        finixModules.network
        finixModules.performance
        finixModules.ssh
        finixModules.zram

        finixModules.audio
        finixModules.bluetooth
        finixModules.dconf
        finixModules.desktop
        finixModules.fonts
        finixModules.games
        finixModules.nixcord
        finixModules.virt

        finixModules.firewall
        finixModules.installer
        finixModules.oo7

        finixModules.cloudflared
        finixModules.dbus-session
        finixModules.fwupd
        finixModules.netbird
        finixModules.ollama
        finixModules.secrets

        inputs.hjem.finixModules.default
      ];

      networking.hostName = "gownobook";

      services.oo7.enable = true;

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
          self.hjemModules.default
        ];
        specialArgs = { inherit inputs flakeDir; };

        users.${userName} = {
          enable = true;
        };
      };

      finit.runlevel = 3;

      services.dbus-session.enable = true;
    };
}
