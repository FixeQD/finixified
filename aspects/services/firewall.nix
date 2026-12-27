{
  flake.aspects.firewall = {
    finix =
      {
        pkgs,
        lib,
        config,
        finix,
        ...
      }:
      with lib;
      let
        cfg = config.modules.firewall;

        ruleModule = types.submodule (
          { name, ... }: {
            options = {
              enable = mkOption {
                type = types.bool;
                default = true;
                description = "Whether this rule is active. Set to false from another module to disable it.";
              };

              proto = mkOption {
                type = types.enum [
                  "tcp"
                  "udp"
                  "tcp-udp"
                ];
                default = "tcp";
                description = "Protocol this rule accepts.";
              };

              ports = mkOption {
                type = types.listOf types.port;
                description = "Ports to accept.";
              };

              interfaces = mkOption {
                type = types.listOf types.str;
                default = [ ];
                example = [ "eth0" ];
                description = "Restrict this rule to specific inbound interfaces. Empty = all interfaces.";
              };

              comment = mkOption {
                type = types.str;
                default = name;
                description = "Comment attached to the generated nftables rule.";
              };
            };
          }
        );

        enabledRules = filterAttrs (_: r: r.enable) cfg.rules;
      in
      {
        imports = [ finix.nixosModules.nftables ];

        options.modules.firewall = {
          enable = mkEnableOption "nftables firewall (default deny inbound) with named, composable rules";

          trustedInterfaces = mkOption {
            type = types.listOf types.str;
            default = [ ];
            example = [ "wlan0" ];
            description = "Interfaces whose inbound traffic is fully trusted, bypassing all filtering.";
          };

          rules = mkOption {
            type = types.attrsOf ruleModule;
            default = { };
            description = ''
              Named firewall rules, meant to be defined from per-service files

              Add a rule:    modules.firewall.rules.my-service.ports = [ 8080 ];
              Edit a rule:   set any field again for the same name from another module, it merges.
              Remove a rule: modules.firewall.rules.my-service.enable = false;
            '';
            example = literalExpression ''
              {
                adguardhome-web = { proto = "tcp"; ports = [ 3000 ]; };
                adguardhome-dns = { proto = "tcp-udp"; ports = [ 53 ]; };
              }
            '';
          };
        };

        config = mkIf cfg.enable {
          assertions = [
            {
              assertion = all (r: r.interfaces == [ ]) (attrValues enabledRules);
              message = "modules.firewall: per-rule interfaces are not supported by the nftables provider; use trustedInterfaces for fully trusted interfaces instead.";
            }
          ];

          services.nftables = {
            enable = true;
            trustedInterfaces = cfg.trustedInterfaces;
          };

          providers.firewall = {
            allowPing = true;
            allowedTCPPorts = concatMap (r: if r.proto == "udp" then [ ] else r.ports) (
              attrValues enabledRules
            );
            allowedUDPPorts = concatMap (r: if r.proto == "tcp" then [ ] else r.ports) (
              attrValues enabledRules
            );
          };

          environment.systemPackages = with pkgs; [
            sbctl
            efibootmgr
          ];
        };
      };
  };
}
