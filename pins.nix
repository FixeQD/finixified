{
  # Framework pins consumed by flake.nix itself; feature pins live in the files that use them.
  pins.nixpkgs = {
    url = "https://github.com/NixOS/nixpkgs";
    ref = "nixos-unstable";
    rev = "23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";
  };
  pins.pnix = {
    url = "https://github.com/bunny-systems/pnix";
    rev = "5fb9e1f30aee0a924f87bc7201f9e5cb783bac9a";
    flake = false;
  };
  pins.flake-parts = {
    url = "https://github.com/hercules-ci/flake-parts";
    rev = "63bf28d1422cb81de4e64a29cb4c7b92ca5d97fc";
  };
  pins.import-tree = {
    url = "https://github.com/denful/import-tree";
    rev = "eb1b52eaecc57f7c136d07ae8a93e724dfecac46";
  };
  pins.flake-aspects = {
    url = "https://github.com/denful/flake-aspects";
    rev = "e5bbf7be955e8289d545c783673808b18d48c780";
  };
  pins.finix = {
    url = "https://github.com/finix-community/finix";
    rev = "800e6a6de776626684ee6f201e5645a0a5e2869b";
  };
  pins.hjem = {
    url = "https://github.com/feel-co/hjem";
    rev = "1b32026163d76a9a4c7825aaf0f1a350babb21d3";
  };
  pins.hjem-rum = {
    url = "https://github.com/snugnug/hjem-rum";
    rev = "6f21464228a7d1a7349424b6878f5cb85cc6d3c8";
  };
  pins.community-modules = {
    url = "https://github.com/finix-community/community-modules";
    rev = "697bd88de0d6f45609bfae48cd56859a706f43fc";
  };
}
