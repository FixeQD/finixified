{
  pins = {
    rosec = {
      url = "https://github.com/jmylchreest/rosec";
      rev = "d08d4fa8c003decbdc73f404eeecc3bab0f03eda";
    };
  };
  flake.aspects.rosec = {
    finix =
      {
        config,
        pkgs,
        lib,
        inputs,
        ...
      }:
      with lib;
      let
        cfg = config.services.rosec;

        # skip the WASM guests compilation
        rosecPkg = (inputs.rosec.packages.${pkgs.stdenv.hostPlatform.system}.default).overrideAttrs (_old: {
          preBuild = ''
          unset AWS_LC_SYS_USE_SYSTEM
          export ROSEC_PAM_VERIFY_LOGIN_PATH="$out/lib/rosec/rosec-verify-login"
          export ROSEC_PACKAGED_PROVIDERS="$TMPDIR/providers.json"
          printf '[]\n' > "$ROSEC_PACKAGED_PROVIDERS"
          '';
          patches = (_old.patches or [ ]) ++ [ ../../patches/rosec-pam-activation.patch ];
          # upstream tests assume the guests exist
          doCheck = false;
          postInstall = ''
          mkdir -p $out/libexec/rosec $out/lib/security $out/lib/rosec/providers
          mv $out/bin/rosec-pam-unlock $out/libexec/rosec/
          cp contrib/pam/pam_rosec.so $out/lib/security/
          install -Dm755 contrib/pam/rosec-verify-login "$ROSEC_PAM_VERIFY_LOGIN_PATH"
          install -Dm644 LICENSE "$out/share/doc/rosec/LICENSE"
          make -C contrib/pam install-identity PREFIX="$out" \
          	ROSEC_PAM_UNLOCK_PATH="$out/libexec/rosec/rosec-pam-unlock"
          XDG_CONFIG_HOME=$out/lib XDG_DATA_HOME=$out/share $out/bin/rosec enable
          # `rosec enable` above leaks upstream's own systemd-flavoured activation files into the system profile via share/dbus-1
          rm -rf $out/share/dbus-1 $out/share/systemd
          '';
          meta = _old.meta // {
            license = lib.licenses.mit;
          };
        });

        pamModule = "${rosecPkg}/lib/security/pam_rosec.so";

        rosecRule = order: {
          inherit order;
          control = "optional";
          modulePath = pamModule;
        };

        # the flock makes check-and-start atomic and waiting for the session bus keeps rosecd out of private-bus migration mode when activation runs before the session bus env is populated.
        daemonStart = pkgs.writeShellApplication {
          name = "rosec-daemon-start";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.glib
            pkgs.util-linuxMinimal
          ];
          text = ''
            runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
            bus="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=$runtime_dir/bus}"
            exec 9>"$runtime_dir/rosec-daemon.lock"
            if ! flock -n 9; then
              # another starter won the race; wait for it to claim the name
              for _ in $(seq 1 50); do
                if gdbus call --address "$bus" --dest org.freedesktop.DBus \
                     --object-path /org/freedesktop/DBus \
                     --method org.freedesktop.DBus.NameHasOwner org.freedesktop.secrets 2>/dev/null | grep -q true; then
                  break
                fi
                sleep 0.2
              done
              exit 0
            fi
            wait_for_bus() {
              for _ in $(seq 1 50); do
                if gdbus call --address "$bus" --dest org.freedesktop.DBus \
                     --object-path /org/freedesktop/DBus \
                     --method org.freedesktop.DBus.ListNames >/dev/null 2>&1; then
                  return 0
                fi
                sleep 0.2
              done
              return 1
            }
            if ! wait_for_bus; then
              bus="unix:path=$runtime_dir/bus"
              wait_for_bus || true
            fi
            export DBUS_SESSION_BUS_ADDRESS="$bus"
            log="$(mktemp)"
            if ! ${rosecPkg}/bin/rosecd 2>&1 | tee "$log"; then
              if grep -q 'cannot claim' "$log"; then
                exit 0
              fi
              exit 1
            fi
          '';
        };

        # Upstream activation files are systemd-only (SystemdService=)
        iniFile =
          path: lines:
          pkgs.writeTextDir path (lib.concatStringsSep "\n" (lines ++ [ "" ]));

        dbusService =
          dir: name: exec:
          iniFile "share/dbus-1/${dir}/${name}.service" [
            "[D-BUS Service]"
            "Name=${name}"
            "Exec=${exec}"
          ];

        rosecSecretsService = dbusService "services" "org.freedesktop.secrets" "${daemonStart}/bin/rosec-daemon-start";

        rosecPortal = pkgs.symlinkJoin {
          name = "rosec-portal";
          paths = [
            (dbusService "services" "org.freedesktop.impl.portal.desktop.rosec" "${daemonStart}/bin/rosec-daemon-start")
            (iniFile "share/xdg-desktop-portal/portals/rosec.portal" [
              "[portal]"
              "DBusName=org.freedesktop.impl.portal.desktop.rosec"
              "Interfaces=org.freedesktop.impl.portal.Secret"
            ])
          ];
        };

        rosecIdentityService = pkgs.symlinkJoin {
          name = "rosec-pam-identity";
          paths = [
            (iniFile "share/dbus-1/system-services/org.rosec.PamIdentity1.service" [
              "[D-BUS Service]"
              "Name=org.rosec.PamIdentity1"
              "User=root"
              "Exec=${rosecPkg}/libexec/rosec/rosec-pam-unlock --identity-service"
            ])
            (pkgs.writeTextDir "share/dbus-1/system.d/org.rosec.PamIdentity1.conf" (
              ''
              <!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-BUS Bus Configuration 1.0//EN"
               "https://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
              <busconfig>
                <policy user="root">
                  <allow own="org.rosec.PamIdentity1"/>
                </policy>
                <policy context="default">
                  <allow send_destination="org.rosec.PamIdentity1"
                         send_interface="org.rosec.PamIdentity1" send_member="Identify"
                         send_path="/org/rosec/PamIdentity1" min_fds="1" max_fds="1"/>
                </policy>
              </busconfig>
              ''
            ))
          ];
        };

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

        pamAccount = "account required pam_unix.so # unix (order 10900)";

        sessionTail = limitsConf: lastlogOrder: ''
          session required pam_unix.so # unix (order 10200)
          session required pam_loginuid.so # loginuid (order 10300)
          session required pam_limits.so${limitsConf}
          session required ${pkgs.util-linux.lastlog}/lib/security/pam_lastlog2.so silent # lastlog (order ${lastlogOrder})
        '';


        greetdText = ''
          # Account management.
          ${pamAccount}

          # Authentication management.
          auth required pam_unix.so likeauth nullok try_first_pass # unix (order 12800)
          auth optional ${pamModule} # rosec

          # Password management.
          password sufficient pam_unix.so nullok yescrypt # unix (order 10200)

          # Session management.
          session required pam_env.so conffile=/etc/security/pam_env.conf readenv=0 # env (order 10100)
          ${sessionTail "" "10900"}
          ${lib.optionalString (sessionRundir != false) sessionRundir}
          session optional ${pamModule} # rosec
        '';

        loginText = ''
          # Account management.
          ${pamAccount}

          # Authentication management.
          auth optional pam_unix.so likeauth nullok # unix-early (order 11500)
          auth required pam_unix.so likeauth nullok try_first_pass # unix (order 12800)
          auth optional ${pamModule} # rosec

          # Password management.
          password sufficient pam_unix.so nullok ${encryptMethod} # unix (order 10200)

          # Session management.
          session required pam_env.so conffile=/etc/security/pam_env.conf readenv=0 # env (order 10100)
          ${sessionTail " conf=/etc/security/limits.conf" "10700"}
          ${lib.optionalString (sessionRundir != false) sessionRundir}
          session optional ${pamModule} # rosec
        '';

        passwdText = ''
          # Account management.
          ${pamAccount}

          # Authentication management.
          auth sufficient pam_unix.so likeauth try_first_pass # unix (order 11500)
          auth required pam_deny.so # deny (order 12300)

          # Password management.
          password required pam_unix.so nullok ${encryptMethod} # unix (order 10200)
          password optional ${pamModule} # rosec

          # Session management.
          session required pam_env.so conffile=/etc/security/pam_env.conf readenv=0 # env (order 10100)
          ${lib.removeSuffix "\n" (sessionTail " conf=/etc/security/limits.conf" "10700")}
        '';
      in
      {
        options.services.rosec.enable = mkEnableOption "rosec secret service, portal and PAM unlock";

        config = mkMerge [
          (mkIf cfg.enable {
            environment.systemPackages = [
              rosecPkg
              pkgs.libsecret
            ];

            services.dbus.packages = [
              rosecSecretsService
              rosecIdentityService
            ];

            xdg.portal.portals = [ rosecPortal ];

            security.pam.defaultRules = {
              auth.rosec = rosecRule (config.security.pam.defaultRules.auth.unix.order + 10);
              session.rosec = rosecRule (config.security.pam.defaultRules.session.unix.order + 10);
              password.rosec = rosecRule (config.security.pam.defaultRules.password.unix.order + 10);
            };

            security.pam.services = {
              login.text = mkForce loginText;
              passwd.text = mkForce passwdText;
              rosec-enroll.text = builtins.readFile (inputs.rosec.outPath + "/contrib/pam/rosec-enroll");
            };
          })

          (mkIf (cfg.enable && config.services.greetd.enable) {
            security.pam.services.greetd.text = mkForce greetdText;
          })

          {
            assertions = [
              {
                assertion = cfg.enable -> config.services.dbus-session.enable;
                message = ''
                  services.rosec.enable requires services.dbus-session.enable: the
                  daemon is activated by the user session bus.
                '';
              }
            ];
          }
        ];
      };
    hjem = { };
  };
}
