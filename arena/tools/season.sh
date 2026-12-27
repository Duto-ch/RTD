#!/bin/bash
# 시즌 봇 여러 판 요약: tools/season.sh <솜씨 0~2> [프로세스당 판 수]
cd "$(dirname "$0")/.."; D=$(mktemp -d)
for s in 1 2 3 4; do T=${T:-100} N=200 tests/headless.sh season_bot ${2:-8} $1 $s >"$D/$s" & done; wait
cat "$D"/* | python3 -c "
import sys,re
from collections import defaultdict
rs=[l for l in sys.stdin if l.startswith('판')]; w=defaultdict(lambda:[0,0]); out=defaultdict(int); sea=[]; mon=[]
for l in rs:
    m=re.match(r'판 \d+ (\w*) 시즌 (\d+) 리그 (\d+) 돈 (-?\d+)',l); out[m[1]]+=1; mon.append(int(m[4]))
    if m[1]=='win': sea.append(int(m[2])-1)
    for g in l.split('|')[1].split():
        k=g[:-1]; w[k][0]+=g[-1]=='o'; w[k][1]+=1
print('솜씨 $1:',len(rs),'판', dict(out),'왕관까지 시즌',sorted(sea),'끝날 때 돈 중앙',sorted(mon)[len(mon)//2])
print('  승률',' '.join(f'{k}:{a/b:.0%}({b})' for k,(a,b) in sorted(w.items())))"
rm -r "$D"
