fish_add_path --global --path --append /run/wrappers/bin /etc/profiles/per-user/$USER/bin /run/current-system/sw/bin
set -e fish_history
set -gx GPG_TTY (tty)

if set -q XDG_RUNTIME_DIR
    set -gx DBUS_SESSION_BUS_ADDRESS "unix:path=$XDG_RUNTIME_DIR/bus"
else
    set -e DBUS_SESSION_BUS_ADDRESS
end

set -gx SSH_ASKPASS @lib.getExe (pkgs.callPackage (inputs.self.outPath + "/lib/askpass.nix") { })@
set -gx SSH_ASKPASS_REQUIRE force

if test -S "$XDG_RUNTIME_DIR/rosec/agent.sock"
	set -gx SSH_AUTH_SOCK "$XDG_RUNTIME_DIR/rosec/agent.sock"
end
