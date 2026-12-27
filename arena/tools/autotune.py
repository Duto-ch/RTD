#!/usr/bin/env python3
"""직업 승률이 50%에 모이도록 classes.gd 의 체력·공격력을 조금씩 옮긴다. 실행: python3 tools/autotune.py [번수] [인원] [레벨] [경기수]"""
import re, subprocess, sys
P = "src/data/classes.gd"; n, size, lv, cnt = (int(v) for v in (sys.argv[1:]+["3", "4", "3", "130"][len(sys.argv)-1:]))
for k in range(n):
    o = subprocess.run(["tools/balance.sh", str(cnt), str(size), str(lv)], capture_output=True, text=True).stdout; s = open(P).read(); W = []
    for c, w in re.findall(r"^(\w+)\s+승률\s+(\d+)%", o, re.M):
        w = int(w); W.append(w); f = 1-max(-12, min(12, w-50))*.0055; i = s.index('"%s": {"name"' % c); j = s.index("\n", i); l = s[i:j]
        l = re.sub(r'"hp": (\d+)', lambda m: '"hp": %d' % (round(int(m[1])*f/5)*5), l)
        l = re.sub(r'"atk": (\d+)', lambda m: '"atk": %d' % round(int(m[1])*f), l); s = s[:i]+l+s[j:]
    print(o.split("\n")[0], "| 승률", min(W), "~", max(W)); open(P, "w").write(s)
print(o)
