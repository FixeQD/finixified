complete -c nh -n @util.nh_os_action@ -s H -a "@hostList@" -d "Finix host"
complete -c nh -n @util.nh_os_action@ -l hostname -a "@hostList@" -d "Finix host"

complete -c flake -f -n "__fish_seen_subcommand_from build test switch boot repl check search update" -d "Finix action"
complete -c flake -f -n "__fish_seen_subcommand_from build test switch boot repl" -a "@hostList@" -d "Finix host"
complete -c flake -f -n "__fish_seen_subcommand_from check" -a "--all-systems --no-build --show-trace --impure" -d "nix flake check option"
complete -c flake -f -n "__fish_seen_subcommand_from search" -a "nixpkgs" -d "Search nixpkgs only"

function __nix_eval_complete
    set -l tokens (commandline -poc)
    set -l current (commandline -ct)
    if test (count $tokens) -lt 2
        __fish_complete_directories
        printf '%s\n' . nixpkgs
        return
    end
    set -l flake $tokens[2]
    if test -e "$flake"
        set flake (path resolve "$flake")
    end
    # Candidates end with "." so fish does not append a space after them.
    set -l parent (string replace -r '\.[^.]*$' '' -- "$current")
    set -l expr "(builtins.getFlake \"$flake\")"
    if test "$parent" != "$current"
        set expr "$expr.$parent"
    end
    set -l cache_key (printf '%s-v4' "$expr" | md5sum | string split -f1 ' ')
    set -l cache_file "$XDG_RUNTIME_DIR/nix-eval-complete/$cache_key"
    if test -f $cache_file
        cat $cache_file
        return
    end
    set -l names (nix eval --impure --raw --expr "builtins.concatStringsSep \"\\n\" (builtins.attrNames ($expr))" 2>/dev/null)
    if test $status -eq 0
        set -l candidates
        for name in $names
            if test "$parent" != "$current"
                set -a candidates "$parent.$name."
            else
                set -a candidates "$name."
            end
        end
        mkdir -p (path dirname $cache_file)
        printf '%s\n' $candidates > $cache_file
        printf '%s\n' $candidates
    end
end
complete -c nix-eval -f -a '(__nix_eval_complete)'
