{
  pins = {
    sops-nix = {
      url = "https://github.com/Mic92/sops-nix";
      rev = "c60841d57ffe90c58b845298e873b63cca15afdd";
    };
  };
  flake.aspects.secrets = {
    finix =
      {
        config,
        pkgs,
        sops-nix,
        ...
      }:
      let
        user = config.modules.user.name;
      in
      {
        imports = [ sops-nix.finixModules.sops ];

        # the installer puts both keys here by decrypting secrets/age/*.age
        # keys.txt contains both the host and infra identities
        sops.age.keyFile = "/persist/sops/age/keys.txt";
        sops.age.sshKeyPaths = [ ];
        sops.gnupg.sshKeyPaths = [ ];
        sops.defaultSopsFile = ../../secrets/secrets.yaml;

        environment.systemPackages = [ pkgs.sops ];

        sops.secrets = {
          gownobook_cloudflared_token = {
            owner = user;
            mode = "0400";
          };
          netbird_key = {
            sopsFile = ../../secrets/infra.yaml;
            mode = "0400";
          };
        };
      };
  };
}
