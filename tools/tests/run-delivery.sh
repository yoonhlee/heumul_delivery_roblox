#!/bin/bash
# 네 동네 × 네 난이도 × 1·2인을 코어마다 나눠 돌린다: tools/tests/run-delivery.sh <시도> [걸러내기…]
cd "$(dirname "$0")/../.." || exit 1
EMU=${EMU:-tools/emu/target/release/emu}; T=${1:-6}; shift
MAPS=${MAPS:-hill snow neon canyon}; DS=${DS:-1 2 3 4}; PS=${PS:-1 2}
for m in $MAPS; do for d in $DS; do for p in $PS; do for a in slightly quite vigorously very crazy; do echo "$m $d $p $a"; done; done; done; done |
  EMU_ROOT=$PWD xargs -P "$(nproc)" -L1 bash -c "$EMU run tools/tests/delivery.luau \$2 $T map=\$0 diff=\$1 adv=\$3 $*" | grep --line-buffered -v 'ms/틱'
