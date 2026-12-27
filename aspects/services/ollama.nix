{
  flake.aspects.ollama = {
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
        cfg = config.modules.ollama;
      in
      {
        imports = [ finix.nixosModules.ollama ];

        options.modules.ollama = {
          enable = mkEnableOption "Ollama LLM server";

          package = mkOption {
            type = types.package;
            default = pkgs.ollama-vulkan;
            defaultText = literalExpression "pkgs.ollama-vulkan";
            description = "The Ollama package to use.";
          };

          host = mkOption {
            type = types.str;
            default = "127.0.0.1";
            description = "Address Ollama listens on.";
          };

          port = mkOption {
            type = types.port;
            default = 11434;
            description = "Port Ollama listens on.";
          };

          modelsDir = mkOption {
            type = types.path;
            default = "/var/lib/ollama";
            description = "Directory for Ollama models and state.";
          };

          environment = mkOption {
            type = types.attrsOf types.str;
            default = { };
            example = literalExpression ''
              {
                OLLAMA_DEBUG = "1";
              }
            '';
            description = "Extra environment variables passed to the Ollama service.";
          };
        };

        config = mkIf cfg.enable {
          services.ollama = {
            enable = true;
            package = cfg.package;
            settings = {
              OLLAMA_HOST = "${cfg.host}:${toString cfg.port}";
              OLLAMA_MODELS = cfg.modelsDir;
            }
            // cfg.environment;
          };

          finit.services.ollama.cgroup.background = { };
        };
      };
  };
}
