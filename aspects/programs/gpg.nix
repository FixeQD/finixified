{
  flake.aspects.gpg = {
    hjem =
      {
        lib,
        pkgs,
        ...
      }:
      let
        render = (import ../../lib/render.nix { inherit lib; }).renderKv " ";
      in
      {
        packages = [
          pkgs.openssh
          pkgs.gnupg
        ];
        files.".gnupg" = {
          type = "directory";
          permissions = "0700";
        };
        files.".gnupg/gpg.conf".text = render {
          personal-digest-preferences = "SHA256";
          cert-digest-algo = "SHA256";
          default-preference-list = "SHA256 SHA1 MD5";
          keyid-format = "0xlong";
          with-fingerprint = true;
        };
        files.".gnupg/gpg-agent.conf".text = render {
          pinentry-program = lib.getExe pkgs.pinentry-qt;
          enable-ssh-support = true;
          default-cache-ttl = 3600;
          max-cache-ttl = 7200;
        };
      };
  };
}
