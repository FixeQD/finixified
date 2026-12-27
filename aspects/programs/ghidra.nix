{
  flake.aspects.ghidra = {
    hjem =
    {
      config,
      pkgs,
      ...
    }:
    let
      ghidraSettings = "ghidra_${pkgs.ghidra.version}_${pkgs.ghidra.releaseName}";

      # Ghidra 12.2 renamed TaskMonitor.checkCanceled() to checkCancelled() but ghidra-firmware-utils 2026.08.31 still calls the old name
      ghidra-firmware-utils = pkgs.ghidra-extensions.ghidra-firmware-utils.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          find src -name '*.java' -exec sed -i 's/checkCanceled/checkCancelled/g' {} +
        '';
      });

      # The 7.1.0 release wheel still targets the MCP 1.x API (FastMCP) while nixpkgs ships MCP 2.3.0
      ghidra-mcp-src = pkgs.fetchFromGitHub {
        owner = "bethington";
        repo = "ghidra-mcp";
        rev = "1a93e25c74bd6a0258c6a12104971c4f21ec3824";
        hash = "sha256-25OJTELEUvj7ve3MvWSCXW0S7HckkpW0IEcBBmUEIs4=";
      };

      ghidra-mcp = pkgs.ghidra-extensions.buildGhidraExtension {
        pname = "ghidra-mcp";
        version = "7.1.0-unstable-2026-12-11";
        src = ghidra-mcp-src;

        # The upstream Gradle build writes to build/distributions, not dist/.
        installPhase = ''
          runHook preInstall

          mkdir -p $out/lib/ghidra/Ghidra/Extensions
          unzip -q -d $out/lib/ghidra/Ghidra/Extensions build/distributions/*.zip

          # Prevent attempted creation of plugin lock files in the Nix store.
          for i in $out/lib/ghidra/Ghidra/Extensions/*; do
            touch "$i/.dbDirLock"
          done

          runHook postInstall
        '';
      };

      bridge-mcp-ghidra = pkgs.python3Packages.buildPythonApplication {
        pname = "ghidra-mcp-bridge";
        version = "7.1.0-unstable-2026-12-11";
        pyproject = true;

        src = ghidra-mcp-src;

        build-system = [ pkgs.python3Packages.hatchling ];
        dependencies = with pkgs.python3Packages; [
          mcp
          mcp-types
          pydantic
        ];

        doCheck = false;

        meta.mainProgram = "bridge-mcp-ghidra";
      };

      theme = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/lr-m/ghidra-themes/9c4ad7ed2c02afa5cb9ee8898e38451b24c8b00d/personal_themes/apple.theme";
        hash = "sha256-dknGC5WNyNZEB3ZceaES9zwkbG3yoQXJvbBtzhuPJ6A=";
      };

      themePath = "${config.xdg.config.directory}/ghidra/${ghidraSettings}/themes/apple.theme";
    in
    {
      packages = [
        (pkgs.ghidra.withExtensions (_: [
          ghidra-firmware-utils
          ghidra-mcp
        ]))
        bridge-mcp-ghidra
      ];

      xdg.config.files."ghidra/${ghidraSettings}/themes/apple.theme".source = theme;

      environment.sessionVariables.GHIDRA_GUI_JAVA_OPTIONS = "-DTheme=File:${themePath}";
    };
  };
}
