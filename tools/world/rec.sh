#!/bin/bash
# 원본 저장소에서 배치 기록을 다시 뽑는다 → build/rec_*.json
cd "$(dirname "$0")/../.."; mkdir -p build
SRC=${HEUMUL_SRC:-/home/user/yoonhlee/heumul_delivery}
node tools/world/rec/record.mjs "$SRC" hill build/rec_hill.json
