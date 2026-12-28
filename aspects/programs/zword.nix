{
  pins = {
    zword = {
      url = "https://github.com/sai2fast/zword";
      rev = "9c1c018516588125ae42fa8869b19bb490ae880b";
    };
  };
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
