#!/bin/bash
# 광장과 네 동네를 다시 짓는다. bake.sh lobby map:hill …  (아무것도 안 주면 전부)
cd "$(dirname "$0")/../.."
EMU=${EMU:-tools/emu/target/release/emu}
[ $# = 0 ] && set -- lobby scene:lobby scene:hill scene:snow scene:neon scene:canyon
for a in "$@"; do
  ( echo "{\"op\":\"run\",\"file\":\"tools/world/bake.luau\",\"args\":[\"$a\"]}" | EMU_ROOT=$PWD $EMU 2>&1 | tail -n +2 ) &
done
wait
