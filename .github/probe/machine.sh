#!/bin/bash
# What the runner is, and the device the renderer finds on it.
set -u
if [ "$(uname)" = Linux ]; then
  lscpu | grep -E 'Model name|^CPU\(s\)|Flags' | sed 's/Flags.*avx512f.*/Flags: ... avx512f .../; s/Flags.*avx2.*/Flags: ... avx2 .../'
  free -g | sed -n 2p
  vulkaninfo --summary 2>&1 | grep -E 'deviceName|deviceType|apiVersion|driverInfo'
  vulkaninfo 2>/dev/null | grep -E 'VK_KHR_ray_query|VK_KHR_acceleration_structure' | sort -u
else
  sw_vers
  sysctl -n machdep.cpu.brand_string hw.ncpu hw.memsize
  system_profiler SPDisplaysDataType 2>/dev/null | grep -E 'Chipset|Metal|Vendor|Type' || true
fi
"$GITHUB_WORKSPACE/renderer/target/release/threert-render" info 2>&1 | tail -3
exit 0
