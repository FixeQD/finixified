{
  flake.finixModules.host-wifi-chan =
    { self, ... }:
    {
      imports = [
        ./_boot.nix
        ./_hardware.nix

        self.modules.finix.base
        self.modules.finix.cron
        self.modules.finix.locale
        self.modules.finix.network
        self.modules.finix.performance
        self.modules.finix.ssh
        self.modules.finix.udev
        self.modules.finix.zram

        self.modules.finix.firewall
        self.modules.finix.installer

        self.modules.finix.fwupd
        self.modules.finix.pihole
      ];

      networking.hostName = "wifi-chan";

      modules = {
        base.enable = true;
        locale.enable = true;
        udev.enable = true;

        network.enable = true;
        ssh.openssh.enable = true;
        ssh.openssh.permitRootLogin = "no";

        cron.enable = true;
        performance.enable = true;
        firewall.enable = true;
        fwupd.enable = true;
        installer.requireSops = false;
        zram.enable = true;

        user.enable = true;
        user.name = "fixeq";

        pihole = {
          enable = true;
          port = 2137;
          settings = {
            dns.upstreams = [
              "9.9.9.9"
              "149.112.112.112"
            ];
          };
        };
      };

      finit.runlevel = 3;
    };
}
