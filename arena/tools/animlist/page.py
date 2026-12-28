"""애니메이션 목록 페이지: build/anim/now(지금 촬영)·prev(이전 촬영) + page.html -> build/anim/index.html
두 촬영을 견줘 달라진 동작에는 이전 모습도 함께 넣는다. 실행은 tools/animlist.sh"""
import json, io, base64, hashlib, math, os, re, subprocess, time
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); A=f'{HERE}/../..'; NOW=f'{A}/build/anim/now'; PREV=f'{A}/build/anim/prev'
M=json.load(open(f'{NOW}/meta.json')); W,H,ids=M['w'],M['h'],M['ids']
SAME=os.path.exists(f'{PREV}/meta.json') and json.load(open(f'{PREV}/meta.json'))==M      # 인원·장면 수가 다르면 견줄 수 없다
def uri(im): b=io.BytesIO(); im.save(b,'PNG',optimize=True); return 'data:image/png;base64,'+base64.b64encode(b.getvalue()).decode()
cls=open(f'{A}/src/data/classes.gd').read(); info={}
for c in ids:
    s=cls[cls.index(f'"{c}": '):]; s=s[:s.index('\n\t"',10)] if '\n\t"' in s[10:] else s
    info[c]={k:re.search(rf'"{k}": "([^"]*)"',s)[1] for k in ('name','skill','weapon')}
WN=dict(shortsword='짧은 검',greatsword='대검',axe='도끼',spear='창',warhammer='전투 망치',dagger='단검 두 자루',rapier='레이피어',bow='활',crossbow='석궁',bomb='폭탄',hook='갈고리',firestaff='불 지팡이',icestaff='얼음 지팡이',stormrod='번개 지팡이',sunscepter='태양 지팡이',lute='류트',bonestaff='뼈 지팡이',bossblade='톱니바퀴 대검',bossaxe='쌍날 도끼',frostscepter='얼음 왕관 지팡이',lionhammer='황금 사자 망치'); WN['']='너클'
# 스킬 때 몸이 실제로 하는 동작 (unit_view.gd _channel · skills.gd)
OWN=dict(sword='빙글빙글 돌며 벰',puppet='빙글빙글 돌며 벰',hammer='뛰어올라 내리침',monk='주먹 연타',bomber='폭탄을 연달아 던짐',storm='지팡이를 들고 번개를 부름',spear='창을 앞세워 돌진',beast='도끼를 앞세워 돌진',duelist='칼을 세우고 받아칠 자세',rogue='순간이동하며 세 번 벰')
chars=[]
J=json.load(open(f'{A}/assets/chars/chars.json')); F=J['frames']
def cutin(c):
    z=J['chars'][c]['size']; im=Image.open(f'{A}/assets/chars/{c}.png').convert('RGBA'); i=F.index('cast'); im=im.crop((i*z,0,i*z+z,z)); px=im.load()
    for y in range(z):
        for x in range(z):
            r,g,b,a=px[x,y]
            if 100<a<240: px[x,y]=(min(255,31*r//92),min(255,90*r//92),min(255,96*r//92),255)
    o=Image.new('RGBA',(W,H)); o.paste(im,(88-z//2,H-44+4-z)); return o
strip=Image.new('RGBA',(W*len(ids),H))
for i,c in enumerate(ids): strip.paste(cutin(c),(i*W,0))
strip.save(f'{NOW}/cutin_00.png'); M['acts']['cutin']=dict(fps=1,n=1)
def shots(d): return {a:[Image.open(f'{d}/{a}_{f:02d}.png').convert('RGBA') for f in range(v['n'])] for a,v in M['acts'].items() if os.path.exists(f"{d}/{a}_{v['n']-1:02d}.png")}
frames,past=shots(NOW),shots(PREV) if SAME else {}
for i,c in enumerate(ids):
    bb=[S[a][f].crop((i*W,0,i*W+W,H)).getbbox() for S in (frames,past) for a in S for f in range(len(S[a])) if not(a in('skill','cutin') and c=='skeleton')]; bb=[b for b in bb if b]
    x0,x1=min(b[0] for b in bb)-3,max(b[2] for b in bb)+3; p=max(0,54-(x1-x0)); box=(x0-p//2,min(b[1] for b in bb)-3,x1+p-p//2,max(b[3] for b in bb)+3); w,h=box[2]-box[0],box[3]-box[1]; uniq={}; tiles=[]; seq={}; old={}
    def add(im):
        k=hashlib.md5(im.tobytes()).digest()
        if k not in uniq: uniq[k]=len(tiles); tiles.append(im)
        return uniq[k]
    for act,v in M['acts'].items():
        if act in('skill','cutin') and c=='skeleton': continue
        def tile(S): return [v['fps'],[add(im.crop((i*W+box[0],box[1],i*W+box[2],box[3]))) for im in S[act]]]
        seq[act]=tile(frames)
        if act in past and (o:=tile(past))!=seq[act]: old[act]=o
    n=len(tiles); cols=math.ceil(math.sqrt(n)); at=Image.new('RGBA',(cols*w,-(-n//cols)*h))
    for k,t in enumerate(tiles): at.paste(t,(k%cols*w,k//cols*h))
    chars.append(dict(id=c,name=info[c]['name'],skill=info[c]['skill'],weapon=WN[info[c]['weapon']],own=OWN.get(c,''),w=w,h=h,cols=cols,seq=seq,old=old,src=uri(at)))
X=json.load(open(f'{A}/assets/fx/fx.json'))
FX=[('베기와 찌르기','근접 무기가 닿는 순간. 방향마다 따로 그려 16방향',[('slash','벰','대검, 망치, 갈고리'),('slash_red','붉은 벰','광전사'),('slash_small','짧은 벰','짧은 검, 단검, 그림자 도약'),('slash_big','큰 벰','태엽 기사, 사자왕'),('slash_dark','검은 벰','뿔가면'),('thrust','찌르기','창, 레이피어, 되받아치기')]),
('맞는 순간','',[('hit','명중','대부분의 공격'),('block','막기','방패로 막을 때'),('hit_ice','얼음 명중','서리술사, 서리여왕'),('hit_soul','혼 명중','강령술사'),('hit_song','노래 명중','음유시인'),('hit_holy','빛 명중','사제'),('crit','치명타','치명타, 쓰러뜨릴 때'),('parry','받아치기','펜서, 불굴, 고르기 창')]),
('폭발과 마법','',[('boom','폭발','폭탄'),('boom_fire','불 폭발','화염구'),('boom_big','큰 폭발','운석'),('boom_ice','얼음 폭발','얼음 조각'),('nova_ice','얼음 솟구침','눈보라 시작'),('meteor','운석','화염술사 스킬'),('bolt','낙뢰','번개술사 스킬'),('spike','얼음 가시','서리여왕 스킬'),('quake','땅 갈라짐','대지 강타, 운석'),('whirl','회오리','검사, 태엽 기사 스킬'),('blink','순간이동','도적 스킬')]),
('날아가는 것','',[('orb_fire','불덩이','화염술사'),('orb_ice','얼음 조각','서리술사, 서리여왕'),('orb_soul','혼불','강령술사'),('orb_holy','빛의 창','사제'),('note','음표','음유시인')]),
('바닥에 깔리는 것','',[('lava','불바다','운석이 떨어진 자리'),('snow','얼음 바닥','서리술사 눈보라'),('bless','축복의 원','사제 스킬')]),
('몸에 붙는 상태','',[('heal','회복','사제'),('shield','보호막','도발의 함성, 불굴'),('stun','기절 별','기절한 동안'),('aura','분노 기운','피의 포효'),('burn','불붙음','화상을 입은 동안'),('frozen','얼어붙음','얼음 기술에 느려진 동안'),('up','강화','돌격 외침'),('spark','반짝임','스킬 준비됨, 시전')]),
('먼지와 연기','',[('dust','먼지','구르기, 쓰러짐'),('dust_big','큰 먼지','돌진'),('poof','연기','순간이동, 쓰러짐'),('poof_dark','검은 연기','소환한 해골이 사라질 때'),('grave','무덤 손','해골 소환')]),
('배경','',[('brazier','화로 불꽃','경기장, 제목, 본부'),('torch','지팡이 불꽃','화염술사 지팡이')])]
assert sorted(k for g in FX for k,_,_ in g[2])==sorted(X), set(X)^{k for g in FX for k,_,_ in g[2]}
fx=[]; OLD=json.load(open(f'{PREV}/fx/fx.json')) if os.path.exists(f'{PREV}/fx') else X
def strip1(d,k,v): return uri(Image.open(f'{d}/{k}.png').convert('RGBA').crop((0,0,v['w']*v['n'],v['h'])))
for g,d,L in FX:
    R=[]
    for k,n,u in L:
        v=X[k]; r=dict(id=k,name=n,use=u,w=v['w'],h=v['h'],n=v['n'],fps=v['fps'],loop=v['loop'],src=strip1(f'{A}/assets/fx',k,v)); R.append(r)
        if k not in OLD: r['fresh']=1
        elif OLD is not X and (s:=strip1(f'{PREV}/fx',k,OLD[k]))!=r['src']: r['old']={**{q:OLD[k][q] for q in('w','h','n','fps')},'src':s}
    fx.append(dict(name=g,note=d,list=R))
ACT=[('idle','대기'),('walk','걷기'),('attack','공격'),('skill','스킬'),('hurt','맞음'),('stun','기절'),('death','쓰러짐'),('win','승리'),('cutin','컷인')]
data=json.dumps(dict(chars=chars,fx=fx,acts=ACT,at=int(time.time()*1000)),ensure_ascii=False).replace('</','<\\/')
html=open(f'{HERE}/page.html').read()
glyph=''.join(sorted(set(html+''.join(c['name'] for c in chars)+''.join(g['name'] for g in fx)+''.join(n for _,n in ACT))))
subprocess.run(['pyftsubset',f'{A}/assets/fonts/Galmuri11-Bold.woff',f'--text={glyph}','--flavor=woff2',f'--output-file={A}/build/anim/g.woff2'],check=True)
html=html.replace('@@FONT@@',base64.b64encode(open(f'{A}/build/anim/g.woff2','rb').read()).decode()).replace('@@DATA@@',data)
open(f'{A}/build/anim/index.html','w').write(html); print(len(html)//1024,'KB',len(chars),'명',sum(len(g['list']) for g in fx),'이펙트, 바뀐 동작',sum(len(c['old']) for c in chars)+sum('old' in x or 'fresh' in x for g in fx for x in g['list']))
