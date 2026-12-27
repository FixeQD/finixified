{
  flake.aspects.zword = {
    hjem =
    {
      inputs,
      pkgs,
      ...
    }:
    {
      packages = [
        inputs.zword.packages.${pkgs.stdenv.hostPlatform.system}.zword
      ];

      files.".agents/skills/zword".source = "${inputs.zword.outPath}/skills/zword";
    };
  };
}
