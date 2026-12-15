#!/bin/bash
# Each of the renderer's unit tests in a process of its own (one that takes its process down does not take the rest):
# every <of>-th test from <shard>, its status and seconds a line.   unit-each.sh <shard> <of> <label>
set -u
. "$(dirname "$0")/lib.sh"
shard=$1 of=$2 label=$3
cd "$GITHUB_WORKSPACE/renderer"
bin="$GITHUB_WORKSPACE/$(cat "$GITHUB_WORKSPACE/probe-unit-bin.txt")"
out="$res/unit-$label-$shard.txt"
: > "$out"
"$bin" --list 2>/dev/null | sed -n 's/: test$//p' | awk -v s="$shard" -v n="$of" '(NR - 1) % n == s' > "$res/unit-list-$shard.txt"
echo "$(wc -l < "$res/unit-list-$shard.txt") tests"
while read -r t; do
  s=$(now)
  log=$(tmo 1200 "$bin" "$t" --exact --test-threads=1 --nocapture 2>&1); rc=$?
  e=$(now)
  if [ $rc -eq 142 ]; then st=timeout
  elif [ $rc -ge 128 ]; then st=signal$((rc - 128))
  elif [ $rc -ne 0 ]; then st=fail
  elif grep -q '\.\.\. ignored' <<< "$log"; then st=ignored
  elif grep -q 'skipped' <<< "$log"; then st=skipped
  else st=ok; fi
  line="$st $(awk -v a="$s" -v b="$e" 'BEGIN { printf "%.1f", b - a }') $t"
  echo "$line" | tee -a "$out"
  case $st in ok|skipped|ignored) ;; *) echo "::group::$t: $st"; tail -40 <<< "$log"; echo "::endgroup::";; esac
done < "$res/unit-list-$shard.txt"
{
  echo "### unit tests, $label, shard $shard of $of"
  echo '```'
  awk '{ c[$1]++; s[$1] += $2 } END { for (k in c) printf "%-10s %4d tests %8.0f s\n", k, c[k], s[k] }' "$out" | sort
  echo "-- not ok:"; grep -v -E '^(ok|skipped|ignored) ' "$out" || echo "(none)"
  echo "-- skipped:"; grep -c '^skipped ' "$out" || true
  echo "-- slowest:"; sort -k2 -n -r "$out" | head -12
  echo '```'
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
exit 0
