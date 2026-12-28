let
  sshKeys = {
    "github.com" = {
      file = "id_ed25519_github";
      pem = ''
        -----BEGIN OPENSSH PRIVATE KEY-----
        b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAUAAAABpzay1zc2
        gtZWQyNTUxOUBvcGVuc3NoLmNvbQAAACB2w8YLp5lOEQMKZiVpLx0pGiPNj6EeaOhEqFPA
        cxVh6AAAAApzc2g6Z2l0aHViAAAAoA3y6ygN8usoAAAAGnNrLXNzaC1lZDI1NTE5QG9wZW
        5zc2guY29tAAAAIHbDxgunmU4RAwpmJWkvHSkaI82PoR5o6ESoU8BzFWHoAAAACnNzaDpn
        aXRodWIlAAAAMHbDxgunmU4RAwpmJWkzxcHQnM3g+6KipkzdUF+cACN0xVCP0FXI19DDuo
        ncDmhCXwAAAAAAAAAKc3NoOmdpdGh1YgE=
        -----END OPENSSH PRIVATE KEY-----
      '';
    };
    "tangled.org" = {
      file = "id_ed25519_tangled";
      pem = ''
        -----BEGIN OPENSSH PRIVATE KEY-----
        b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAUQAAABpzay1zc2
        gtZWQyNTUxOUBvcGVuc3NoLmNvbQAAACAhMCeh7llYcSkaEpjK3TKOrRZ8KkPNR3GUONUt
        xH20eQAAAAtzc2g6dGFuZ2xlZAAAAKgXRjnoF0Y56AAAABpzay1zc2gtZWQyNTUxOUBvcG
        Vuc3NoLmNvbQAAACAhMCeh7llYcSkaEpjK3TKOrRZ8KkPNR3GUONUtxH20eQAAAAtzc2g6
        dGFuZ2xlZCUAAAAwITAnoe5ZWHEpGhKYyhIXgByYdLs9oFwCEcmGRi34PcTopEhWoqSrpp
        XT5i+WPnJDAAAAAAAAAAtzc2g6dGFuZ2xlZAECAwQFBgc=
        -----END OPENSSH PRIVATE KEY-----
      '';
    };
  };
in
{
  flake.aspects.git = {
    finix =
      {
        config,
        pkgs,
        lib,
        ...
      }:
      {
        finit.tmpfiles.rules =
          let
            userName = config.modules.user.name;
            groupName = config.users.users.${userName}.group;
            keyPkgs = lib.mapAttrs (
              _host: key: pkgs.writeText key.file key.pem
            ) sshKeys;
          in
          lib.mapAttrsToList (
            host: key:
            "C /home/${userName}/.ssh/${key.file} 0600 ${userName} ${groupName} - ${keyPkgs.${host}}"
          ) sshKeys;
      };

    hjem =
    {
      pkgs,
      lib,
      ...
    }:
    {
      rum.programs.git = {
        enable = true;
        settings = {
          init.defaultBranch = "main";
          pull.rebase = false;

          "depot-tools" = {
            useNewAuthStack = true;
          };

          user = {
            name = "Paweł";
            email = "oss@fixeq.dev";
            signingKey = "key::sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIAwS91Ild0iX3vtM81mXpwtT31TPh7SrPKdRUiDSDoZeAAAAD3NzaDpnaXQtc2lnbmluZw== Paweł (FIDO OSS Signing) <oss@fixeq.dev>";
          };
          gpg.format = "ssh";
          commit.gpgsign = true;
          tag.gpgsign = true;
          credential = {
            "https://github.com".helper = [
              ""
              "${pkgs.gh}/bin/gh auth git-credential"
            ];
            "https://gist.github.com".helper = [
              ""
              "${pkgs.gh}/bin/gh auth git-credential"
            ];
          };
        };
      };

      files.".ssh/config".text = lib.concatStringsSep "\n" (
        lib.mapAttrsToList (
          host: key:
          lib.concatStringsSep "\n" [
            "Host ${host}"
            "    User git"
            "    IdentitiesOnly yes"
            "    IdentityFile ~/.ssh/${key.file}"
            ""
          ]
        ) sshKeys
      );
    };
  };
}
