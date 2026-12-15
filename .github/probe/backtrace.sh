#!/bin/bash
# The unit tests named, each under the debugger: where its process goes down, and what every thread was doing.
#   backtrace.sh <test>...
set -u
. "$(dirname "$0")/lib.sh"
cd "$GITHUB_WORKSPACE/renderer"
bin="$GITHUB_WORKSPACE/$(cat "$GITHUB_WORKSPACE/probe-unit-bin.txt")"
sudo apt-get install -y -qq gdb ubuntu-dbgsym-keyring > /dev/null 2>&1
c=$(lsb_release -cs)
printf 'deb http://ddebs.ubuntu.com %s main restricted universe multiverse\ndeb http://ddebs.ubuntu.com %s-updates main restricted universe multiverse\n' "$c" "$c" | sudo tee /etc/apt/sources.list.d/ddebs.list > /dev/null
sudo apt-get update -qq > /dev/null 2>&1
if sudo apt-get install -y -qq mesa-vulkan-drivers-dbgsym > /dev/null 2>&1; then echo "Mesa's symbols: installed"; info=off; else echo "Mesa's symbols: from debuginfod"; info=on; export DEBUGINFOD_URLS="https://debuginfod.ubuntu.com"; fi
dpkg -s mesa-vulkan-drivers | grep '^Version'
k=0
for t in "$@"; do
  k=$((k + 1))
  log="$res/bt-$k.log"
  tmo 2400 gdb -batch -ex "set pagination off" -ex "set debuginfod enabled $info" -ex "set print thread-events off" -ex run \
    -ex "echo \n=== the thread that went down\n" -ex "bt 40" -ex "x/8i \$pc - 12" -ex "info registers rip rax rbx rcx rdx rsi rdi rbp rsp r8 r9 r10 r11" \
    -ex "echo \n=== every thread\n" -ex "thread apply all bt 30" \
    --args "$bin" "$t" --exact --test-threads=1 --nocapture > "$log" 2>&1
  echo "::group::$t"
  grep -E '^ZZ|test result' "$log" | tail -12
  sed -n '/received signal/,$p' "$log" | cut -c1-260 | head -330
  echo "::endgroup::"
done
exit 0
