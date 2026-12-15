#!/bin/bash
# The render tests of one shard, a renderer process a group (one process over the whole suite grows by gigabytes on a
# software device). A group whose renderer went down is run again a file at a time, to name the test.
#   render-groups.sh <shard> <of> <label>
set -u
. "$(dirname "$0")/lib.sh"
shard=$1 of=$2 label=$3
cd "$GITHUB_WORKSPACE"
node .github/probe/groups.ts "$shard" "$of" > "$res/groups-$shard.txt"
echo "groups: $(tr '\n' ' ' < "$res/groups-$shard.txt")"
sum="$res/render-$label-$shard.txt"
: > "$sum"
while read -r g; do
  n=${g%/}
  s=$(now)
  tmo 9000 node tools/test-render.ts "$g" --json "$res/render-$label-$n.json" > "$res/render-$label-$n.log" 2>&1; rc=$?
  e=$(now)
  line=$(grep -E '^[0-9]+ pass, ' "$res/render-$label-$n.log" | tail -1)
  echo "$n rc=$rc $(awk -v a="$s" -v b="$e" 'BEGIN { printf "%.0f", b - a }')s ${line:-NO SUMMARY}" | tee -a "$sum"
  grep -E '^FAIL' "$res/render-$label-$n.log" | cut -c1-160 | tee -a "$res/render-$label-fails-$shard.txt"
  if [ -z "$line" ]; then
    echo "::group::$n: the run's last lines"; tail -15 "$res/render-$label-$n.log"; echo "::endgroup::"
    for f in $(node .github/probe/groups.ts files "$g"); do
      s=$(now)
      tmo 1800 node tools/test-render.ts "$f" > "$res/one.log" 2>&1; rc=$?
      e=$(now)
      l=$(grep -E '^(PASS|FAIL|----)' "$res/one.log" | head -1 | cut -c1-120)
      echo "$f rc=$rc $(awk -v a="$s" -v b="$e" 'BEGIN { printf "%.0f", b - a }')s ${l:-DOWN}" | tee -a "$res/render-$label-down-$shard.txt"
    done
  fi
done < "$res/groups-$shard.txt"
{
  echo "### render tests, $label, shard $shard of $of"
  echo '```'
  cat "$sum"
  echo "-- failed:"; cat "$res/render-$label-fails-$shard.txt" 2>/dev/null || true
  echo "-- groups run a file at a time:"; cat "$res/render-$label-down-$shard.txt" 2>/dev/null || echo "(none)"
  echo '```'
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
exit 0
