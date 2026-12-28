#!/bin/bash
# 애니메이션 목록 페이지: tools/animlist.sh [new] -> build/anim/index.html
# new = 새 차례. 지금 촬영을 '이전 모습'으로 넘기고 다시 찍는다 (사용자에게 보여 준 뒤 처음 고칠 때 한 번만)
cd "$(dirname "$0")/.."; D=build/anim; mkdir -p $D
if [ "$1" = new ] && [ -d $D/now ]; then rm -rf $D/prev; mv $D/now $D/prev; fi
rm -rf $D/now; mkdir -p $D/now; cp -r assets/fx $D/now/fx; rm -f $D/now/fx/*.import
T=110 bash tests/view.sh shot_anim "$PWD/$D/now" && python3 tools/animlist/page.py
