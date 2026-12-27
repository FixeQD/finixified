{ lib }:
let
  inherit (lib)
    concatMapStringsSep
    concatStringsSep
    mapAttrsToList
    ;

  # Flat key/value lines, `true` renders as a bare flag.
  renderKv =
    sep: attrs:
    concatStringsSep "\n" (
      mapAttrsToList (k: v: if v == true then k else "${k}${sep}${toString v}") attrs
    )
    + "\n";

  renderSshConfig =
    hosts:
    "Include /etc/ssh/ssh_config.d/*.conf\n\n"
    + concatStringsSep "\n\n" (
      mapAttrsToList (
        host: opts:
        "Host ${host}\n"
        + concatMapStringsSep "\n" (o: "  ${o}") (mapAttrsToList (k: v: "${k} ${toString v}") opts)
      ) hosts
    )
    + "\n";
in
{
  inherit renderKv renderSshConfig;
}
