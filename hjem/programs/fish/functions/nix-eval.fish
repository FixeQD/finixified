if test (count $argv) -lt 2
    printf 'Usage: nix-eval <flake> <attr.path>\n' >&2
    return 2
end

set -l flake $argv[1]
if test -e $flake
    set flake (path resolve $flake)
end
set -l attr (string join . $argv[2..-1] | string replace -ra '/' '.' | string replace -ra '\.+' '.' | string replace -r '^\.' '' | string replace -r '\.$' '')
set -l output (nix eval --impure --raw --expr "(builtins.getFlake \"$flake\").$attr")
set -l nix_status $status
if test -n "$output" && printf '%s' "$output" | jq -e . >/dev/null 2>&1
    printf '%s' "$output" | jq .
else
    printf '%s' "$output"
end
return $nix_status
