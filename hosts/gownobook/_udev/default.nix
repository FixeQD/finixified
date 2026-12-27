{
  lib,
  pkgs,
  config,
  ...
}:
let
  cfg = config.hardware.powerLimits;

  wattToUw = w: w * 1000000;

  acProfileType =
    defaults:
    lib.types.submodule {
      options = {
        pl1 = lib.mkOption {
          type = lib.types.ints.between 1 65;
          default = defaults.pl1;
          description = "PL1 in W.";
        };
        pl2 = lib.mkOption {
          type = lib.types.ints.between 1 80;
          default = defaults.pl2;
          description = "PL2 in W.";
        };
        pl4 = lib.mkOption {
          type = lib.types.ints.between 1 125;
          default = defaults.pl4;
          description = "PL4 in W.";
        };
        tau = lib.mkOption {
          type = lib.types.ints.between 1 100;
          default = defaults.tau;
          description = "PL1 time window in seconds.";
        };
      };
    };

  batteryProfileType =
    defaults:
    lib.types.submodule {
      options = {
        pl1 = lib.mkOption {
          type = lib.types.ints.between 1 25;
          default = defaults.pl1;
          description = "PL1 in W on battery; PL2 = PL4 = PL1. Capped at 25 W.";
        };
        tau = lib.mkOption {
          type = lib.types.ints.between 1 100;
          default = defaults.tau;
          description = "PL1 time window in seconds.";
        };
      };
    };

  powerLimits = pkgs.writeShellApplication {
    name = "power-limits";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      zone=/sys/class/powercap/${cfg.raplZone}
      no_turbo=/sys/devices/system/cpu/intel_pstate/no_turbo

      ac_pl1_uw=${toString (wattToUw cfg.ac.pl1)}
      ac_pl2_uw=${toString (wattToUw cfg.ac.pl2)}
      ac_pl4_uw=${toString (wattToUw cfg.ac.pl4)}
      ac_tau_us=${toString (cfg.ac.tau * 1000000)}
      battery_pl1_uw=${toString (wattToUw cfg.battery.pl1)}
      battery_tau_us=${toString (cfg.battery.tau * 1000000)}
      battery_max_total_uw=${toString (wattToUw cfg.batteryMaxTotalPowerW)}
      battery_min_pkg_uw=${toString (wattToUw cfg.batteryMinPackagePowerW)}
      no_turbo_on_battery=${if cfg.noTurboOnBattery then "1" else "0"}

      # Ramp step for PL1; PL2=PL4=PL1 throughout.
      step_uw=500000

      poll_interval=${toString cfg.pollInterval}

      read_sysfs() {
          local file=$1
          if [ -r "$file" ]; then
              cat -- "$file" 2>/dev/null || true
          else
              echo 0
          fi
      }

      read_uw() {
          local raw
          raw=$(read_sysfs "$1")
          if [ -z "$raw" ]; then
              echo 0
              return 0
          fi
          case $raw in
              *[!0-9]*) echo 0 ;;
              *) echo "$raw" ;;
          esac
      }

      write_sysfs() {
          local file=$1 value=$2
          [ -w "$file" ] || return 0
          printf '%s\n' "$value" > "$file" 2>/dev/null || true
      }

      clamp() { # value min max
          local v=$1 lo=$2 hi=$3
          if [ "$v" -lt "$lo" ]; then v=$lo; fi
          if [ "$v" -gt "$hi" ]; then v=$hi; fi
          printf '%s\n' "$v"
      }

      ac_online() {
          local supply
          for supply in /sys/class/power_supply/*; do
              [ -f "$supply/online" ] || continue
              [ "$(read_sysfs "$supply/type")" = Mains ] || continue
              if [ "$(read_sysfs "$supply/online")" = 1 ]; then return 0; fi
          done
          return 1
      }

      battery_power_now_uw() {
          local battery=$1 raw
          raw=$(read_uw "$battery/power_now")
          if [ "$raw" -gt 0 ]; then
              printf '%s\n' "$raw"
              return 0
          fi
          # Fallback: current_µA * voltage_µV / 1e6.
          printf '%s\n' "$(( $(read_uw "$battery/current_now") * $(read_uw "$battery/voltage_now") / 1000000 ))"
      }

      # Total machine draw in µW
      total_draw_uw() {
          local battery total=0
          for battery in /sys/class/power_supply/*; do
              [ "$(read_sysfs "$battery/type")" = Battery ] || continue
              [ "$(read_sysfs "$battery/status")" = Discharging ] || continue
              total=$(( total + $(battery_power_now_uw "$battery") ))
          done
          printf '%s\n' "$total"
      }

      # CPU package power in µW, sampled over 100 ms from RAPL energy.
      package_power_uw() {
          local e1 e2 delta
          e1=$(read_uw "$zone/energy_uj")
          sleep 0.1
          e2=$(read_uw "$zone/energy_uj")
          delta=$(( e2 - e1 ))
          if [ "$delta" -lt 0 ]; then delta=0; fi
          printf '%s\n' "$(( delta * 10 ))" # ΔµJ / 1e5 µs * 1e6 = ΔµJ * 10 µW
      }

      apply_limit() { # sysfs-file value
          local current
          current=$(read_uw "$1")
          [ "$current" = "$2" ] || write_sysfs "$1" "$2"
      }

      compute_battery_limits() {
          local non_cpu=$1 hw_max_pl1=$2 pl1

          # Scale PL1 down so total measured draw stays under budget
          local headroom=$(( battery_max_total_uw - non_cpu ))
          pl1=$(clamp "$headroom" "$battery_min_pkg_uw" "$battery_pl1_uw")
          pl1=$(( pl1 / step_uw * step_uw ))
          if [ "$pl1" -lt "$battery_min_pkg_uw" ]; then pl1=$battery_min_pkg_uw; fi
          if [ "$hw_max_pl1" -gt 0 ]; then pl1=$(clamp "$pl1" 1 "$hw_max_pl1"); fi # hw max 0 = unknown

          printf '%s %s %s %s\n' "$pl1" "$pl1" "$pl1" "$battery_tau_us" # no bursts above PL1
      }

      # Restore maxed AC profile
      apply_ac_limits() {
          local pl1=$ac_pl1_uw pl2=$ac_pl2_uw pl4=$ac_pl4_uw m0 m1 m2
          m0=$(read_uw "$zone/constraint_0_max_power_uw")
          m1=$(read_uw "$zone/constraint_1_max_power_uw")
          m2=$(read_uw "$zone/constraint_2_max_power_uw")

          if [ "$m0" -gt 0 ]; then pl1=$(clamp "$pl1" 1 "$m0"); fi
          if [ "$m1" -gt 0 ]; then pl2=$(clamp "$pl2" 1 "$m1"); fi
          if [ "$m2" -gt 0 ]; then pl4=$(clamp "$pl4" 1 "$m2"); fi
          if [ "$pl2" -lt "$pl1" ]; then pl2=$pl1; fi
          if [ "$pl4" -lt "$pl2" ]; then pl4=$pl2; fi

          apply_limit "$zone/constraint_1_power_limit_uw" "$pl2"
          apply_limit "$zone/constraint_2_power_limit_uw" "$pl4"
          apply_limit "$zone/constraint_0_power_limit_uw" "$pl1"
          write_sysfs "$zone/constraint_0_time_window_us" "$ac_tau_us"
      }

      # Ramp PL1 one step toward target
      apply_battery_limits() { # target_pl1
          local target=$1 current next
          current=$(read_uw "$zone/constraint_0_power_limit_uw")

          next=$current
          if [ "$current" -lt "$target" ]; then
              next=$(( current + step_uw ))
              if [ "$next" -gt "$target" ]; then next=$target; fi
          elif [ "$current" -gt "$target" ]; then
              next=$(( current - step_uw ))
              if [ "$next" -lt "$target" ]; then next=$target; fi
          fi

          if [ "$next" -lt "$current" ]; then
              apply_limit "$zone/constraint_1_power_limit_uw" "$next"
              apply_limit "$zone/constraint_2_power_limit_uw" "$next"
              apply_limit "$zone/constraint_0_power_limit_uw" "$next"
          else
              apply_limit "$zone/constraint_0_power_limit_uw" "$next"
              apply_limit "$zone/constraint_1_power_limit_uw" "$next"
              apply_limit "$zone/constraint_2_power_limit_uw" "$next"
          fi
      }

      apply_once() {
          local pkg_uw=0 non_cpu_uw=0 total_uw=0
          local hw_max_pl1 pl1 tau current_pl1 no_turbo_value

          # AC: no_turbo=0 + restore maxed AC profile.
          if ac_online; then
              apply_ac_limits
              write_sysfs "$no_turbo" 0
              return 0
          fi

          pkg_uw=$(package_power_uw)
          total_uw=$(total_draw_uw)
          non_cpu_uw=$(( total_uw - pkg_uw ))
          if [ "$non_cpu_uw" -lt 0 ]; then non_cpu_uw=0; fi

          hw_max_pl1=$(read_uw "$zone/constraint_0_max_power_uw")

          read -r pl1 _ _ tau <<< "$(compute_battery_limits "$non_cpu_uw" "$hw_max_pl1")"

          apply_battery_limits "$pl1"
          write_sysfs "$zone/constraint_0_time_window_us" "$tau" # firmware may round; rewrite

          # no_turbo=1 is itself safe; allow no_turbo=0 to reach caps when CPU pushes past PL1.
          no_turbo_value=$no_turbo_on_battery
          current_pl1=$(read_uw "$zone/constraint_0_power_limit_uw")
          if [ "$pkg_uw" -ge "$current_pl1" ]; then no_turbo_value=0; fi

          write_sysfs "$no_turbo" "$no_turbo_value"
      }

      watch() {
          while :; do
              apply_once
              sleep "$poll_interval"
          done
      }

      case "''${1:-apply}" in
          apply) apply_once ;;
          watch) watch ;;
          *) echo "usage: power-limits [apply|watch]" >&2; exit 2 ;;
      esac
    '';
  };

  rules = pkgs.writeTextDir "lib/udev/rules.d/90-power-limits.rules" ''
    SUBSYSTEM=="power_supply", ATTR{type}=="Mains", RUN+="${powerLimits}/bin/power-limits apply"
  '';
in
{
  options.hardware.powerLimits = {
    enable = lib.mkEnableOption "usage-based RAPL power limits + no_turbo on battery";

    raplZone = lib.mkOption {
      type = lib.types.str;
      default = "intel-rapl:0";
      description = "Package zone under /sys/class/powercap.";
    };

    pollInterval = lib.mkOption {
      type = lib.types.ints.positive;
      default = 2;
      description = "Seconds between re-deriving limits.";
    };

    ac = lib.mkOption {
      type = acProfileType {
        pl1 = 25;
        pl2 = 64;
        pl4 = 120;
        tau = 28;
      };
      default = { };
      description = "AC profile restored on AC; no_turbo=0. 125H firmware values.";
    };

    battery = lib.mkOption {
      type = batteryProfileType {
        pl1 = 25;
        tau = 28;
      };
      default = { };
      description = "Battery limits. PL2 = PL4 = PL1, PL1 ≤ 25 W, ramped gradually, reduced while measured total draw threatens batteryMaxTotalPowerW";
    };

    batteryMaxTotalPowerW = lib.mkOption {
      type = lib.types.ints.positive;
      default = 25;
      description = "Total machine draw cap in W on battery; PL1 scales down with measured non-CPU draw.";
    };

    batteryMinPackagePowerW = lib.mkOption {
      type = lib.types.ints.positive;
      default = 8;
      description = "Floor in W for PL1 on battery.";
    };

    noTurboOnBattery = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "no_turbo=1 on battery (safe base clock)";
    };
  };

  config = lib.mkMerge [
    {
      hardware.powerLimits.enable = true;
    }
    (lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = cfg.ac.pl2 >= cfg.ac.pl1 && cfg.ac.pl4 >= cfg.ac.pl2;
          message = "hardware.powerLimits.ac: need pl1 <= pl2 <= pl4";
        }
        {
          assertion =
            cfg.batteryMinPackagePowerW <= cfg.battery.pl1
            && cfg.batteryMinPackagePowerW <= cfg.batteryMaxTotalPowerW;
          message = "hardware.powerLimits: batteryMinPackagePowerW must not exceed battery.pl1 or batteryMaxTotalPowerW";
        }
      ];

      providers.devices.udev.packages = [ rules ];

      finit.services.power-limits = {
        description = "usage-based power limits";
        conditions = [ "service/udevd/ready" ];
        command = "${powerLimits}/bin/power-limits watch";
        log = { };
        reload-signal = "none";
      };
    })
  ];
}
