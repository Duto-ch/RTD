#!/bin/bash
# 밸런스 봇: tools/balance.sh [프로세스당 경기수=150] [인원=4] [레벨=3]
cd "$(dirname "$0")/.."
for p in 1 2 3 4; do godot --headless --path . -s tools/balance.gd -- ${1:-150} ${2:-4} ${3:-3} $p 2>/dev/null | grep ^JSON & done | python3 -c "
import sys,json
R=[json.loads(l[4:]) for l in sys.stdin]; C={}; L=[]; S={}
for r in R:
    L+=r['len']
    for k,v in r['cls'].items():
        d=C.setdefault(k,[0,0,0,0]); d[0]+=v['n'];d[1]+=v['w'];d[2]+=v['dmg'];d[3]+=v['kill']
    for g in ('stance','aim'):
        for k,v in r[g].items(): e=S.setdefault(g+' '+k,[0,0]); e[0]+=v[0]; e[1]+=v[1]
n=sum(r['n'] for r in R); L.sort(); f=lambda k:100*sum(r[k] for r in R)/n
print(f'{n}판 · 길이 중앙 {L[n//2]:.0f}초 (10% {L[n//10]:.0f} ~ 90% {L[n*9//10]:.0f}) · 접전 {f(\"close\"):.0f}% · 역전 {f(\"turn\"):.0f}% · 모래폭풍 {f(\"storm\"):.0f}% · 호령 {f(\"shout\")/100:.1f}번')
for k,v in sorted(C.items(),key=lambda t:-t[1][1]/t[1][0]): print(f'{k:9s} 승률 {100*v[1]/v[0]:4.0f}%  피해+회복 {v[2]/v[0]:6.0f}  처치 {v[3]/v[0]:.2f}  ({v[0]})')
print(' · '.join(f'{k} {100*v[1]/v[0]:.0f}%' for k,v in S.items()))"
