{
  flake.aspects.oo7 = {
    finix =
      {
        config,
        pkgs,
        lib,
        ...
      }:
      with lib;
      let
        cfg = config.services.oo7;

        pamModule = "${pkgs.oo7-pam}/lib/security/pam_oo7.so";

        # Upstream activation is systemd-only
        oo7Portal = pkgs.oo7-portal.overrideAttrs (old: {
          postInstall = (old.postInstall or "") + ''
            substituteInPlace $out/share/dbus-1/services/org.freedesktop.impl.portal.desktop.oo7.service \
              --replace-fail "Exec=/bin/false" "Exec=$out/libexec/oo7-portal" \
              --replace-fail "SystemdService=dbus-org.freedesktop.impl.portal.desktop.oo7.service" ""
          '';
        });

        # Fallback activation
        oo7SecretsService = pkgs.runCommand "oo7-dbus-activation" { } ''
          mkdir -p $out/share/dbus-1/services
          cp ${
            (pkgs.formats.ini { }).generate "org.freedesktop.secrets.service" {
              "D-BUS Service" = {
                Name = "org.freedesktop.secrets";
                Exec = "/run/wrappers/bin/oo7-daemon";
              };
            }
          } $out/share/dbus-1/services/org.freedesktop.secrets.service
        '';

        # finix greetd/shadow PAM texts + pam_oo7
        daemonStart = pkgs.writeShellScript "oo7-daemon-start" ''
          exec /run/wrappers/bin/oo7-daemon --replace
        '';

        encryptMethod = lib.toLower config.programs.shadow.settings.ENCRYPT_METHOD;

        sessionRundir =
          if config.services.sessiond.enable then
            "session optional ${config.services.sessiond.package}/lib/security/pam_sessiond.so"
          else if config.services.elogind.enable then
            "session optional ${pkgs.elogind}/lib/security/pam_elogind.so"
          else if config.services.seatd.enable then
            "session optional ${pkgs.pam_rundir}/lib/security/pam_rundir.so"
          else
            false;

        greetdText = ''
          # Account management.
          account required pam_unix.so # unix (order 10900)

          # Authentication management.
          auth required pam_unix.so likeauth nullok try_first_pass # unix (order 12800)
          auth optional ${pamModule} # oo7

          # Password management.
          password sufficient pam_unix.so nullok yescrypt # unix (order 10200)

          # Session management.
          session required pam_env.so conffile=/etc/security/pam_env.conf readenv=0 # env (order 10100)
          session required pam_unix.so # unix (order 10200)
          session required pam_loginuid.so # loginuid (order 10300)
          session required pam_limits.so
          session required ${pkgs.util-linux.lastlog}/lib/security/pam_lastlog2.so silent # lastlog (order 10700)

          ${lib.optionalString (sessionRundir != false) sessionRundir}
          session optional ${pamModule} auto_start # oo7
        '';

        loginText = ''
          # Account management.
          account required pam_unix.so # unix (order 10900)

          # Authentication management.
          auth optional pam_unix.so likeauth nullok # unix-early (order 11500)
          auth required pam_unix.so likeauth nullok try_first_pass # unix (order 12800)
          auth optional ${pamModule} # oo7

          # Password management.
          password sufficient pam_unix.so nullok ${encryptMethod} # unix (order 10200)

          # Session management.
          session required pam_env.so conffile=/etc/security/pam_env.conf readenv=0 # env (order 10100)
          session required pam_unix.so # unix (order 10200)
          session required pam_loginuid.so # loginuid (order 10300)
          session required pam_limits.so conf=/etc/security/limits.conf
          session required ${pkgs.util-linux.lastlog}/lib/security/pam_lastlog2.so silent # lastlog (order 10700)

          ${lib.optionalString (sessionRundir != false) sessionRundir}
          session optional ${pamModule} auto_start # oo7
        '';

        passwdText = ''
          # Account management.
          account required pam_unix.so # unix (order 10900)

          # Authentication management.
          auth sufficient pam_unix.so likeauth try_first_pass # unix (order 11500)
          auth required pam_deny.so # deny (order 12300)

          # Password management.
          password required pam_unix.so nullok ${encryptMethod} # unix (order 10200)
          password optional ${pamModule} # oo7

          # Session management.
          session required pam_env.so conffile=/etc/security/pam_env.conf readenv=0 # env (order 10100)
          session required pam_unix.so # unix (order 10200)
        '';
      in
      {
        options.services.oo7.enable = mkEnableOption "oo7 secret service, portal and PAM unlock";

        config = mkMerge [
          (mkIf cfg.enable {
            environment.systemPackages = [
              pkgs.oo7
              pkgs.libsecret
            ];

            services.dbus.packages = [ oo7SecretsService ];

            security.wrappers.oo7-daemon = {
              owner = "root";
              group = "root";
              capabilities = "cap_ipc_lock=ep";
              source = "${pkgs.oo7-server}/libexec/oo7-daemon";
            };

            # Starts with the session, right after pam_sessiond spawns the pam_oo7 helper
            services.sessiond-hooks.hooks.oo7-daemon.settings = {
              on_start = toString daemonStart;
              restart.on = "Failure";
              restart.delay = 5;
            };

            xdg.portal.portals = [ oo7Portal ];

            security.pam.defaultRules = {
              auth.oo7 = {
                order = config.security.pam.defaultRules.auth.unix.order + 10;
                control = "optional";
                modulePath = pamModule;
              };
              session.oo7 = {
                order = config.security.pam.defaultRules.session.unix.order + 10;
                control = "optional";
                modulePath = pamModule;
                settings.auto_start = true;
              };
              password.oo7 = {
                order = config.security.pam.defaultRules.password.unix.order + 10;
                control = "optional";
                modulePath = pamModule;
              };
            };

            security.pam.services = {
              login.text = mkForce loginText;
              passwd.text = mkForce passwdText;
            };
          })

          (mkIf (cfg.enable && config.services.greetd.enable) {
            security.pam.services.greetd.text = mkForce greetdText;
          })

          {
            assertions = [
              {
                assertion = cfg.enable -> config.services.sessiond.enable;
                message = ''
                  services.oo7.enable requires services.sessiond.enable: the
                  daemon is spawned per user by sessiond-hooks.
                '';
              }
              {
                assertion = cfg.enable -> config.services.sessiond-hooks.enable;
                message = ''
                  services.oo7.enable requires services.sessiond-hooks.enable,
                  it is what actually starts the daemon for every logged in user.
                '';
              }
            ];
          }
        ];
      };
    hjem = { };
  };
}
