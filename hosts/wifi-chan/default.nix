{
  flake.finixModules.host-wifi-chan =
    { self, ... }:
    let
      finixModules = self.finixModules;
    in
    {
      imports = [
        ./_boot.nix
        ./_hardware.nix

        finixModules.base
        finixModules.cron
        finixModules.locale
        finixModules.udev
        finixModules.network
        finixModules.performance
        finixModules.ssh
        finixModules.zram

        finixModules.firewall
        finixModules.installer

        finixModules.fwupd
        finixModules.pihole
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
