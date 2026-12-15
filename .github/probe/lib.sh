# Shared by the probe's scripts (bash on Linux and macOS runners).
now() { perl -MTime::HiRes=time -e 'printf "%.2f", time'; }
# tmo <seconds> <command...>: the command, ended after that long (exit 142).
tmo() { perl -e 'alarm shift; exec @ARGV' "$@"; }
res="${RUNNER_TEMP:-/tmp}/probe-results"
mkdir -p "$res"
