"""AI '도트풍' 그림 -> 진짜 1px 격자. 격자가 고르지 않아서 기울기 봉우리를 따라 격자선을 한 줄씩 맞춘다."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
OUT=np.array([0x2b,0x1d,0x2f])
def comps(im,minpx=3000,merge=14):
    a=np.array(im)[...,3]>140
    lab,n=nd.label(nd.binary_dilation(a,iterations=merge))
    r=[]
    for i,s in enumerate(nd.find_objects(lab),1):
        m=(lab[s]==i)&a[s]
        if m.sum()<minpx: continue
        ys,xs=np.where(m); r.append((s[1].start+xs.min(),s[0].start+ys.min(),s[1].start+xs.max()+1,s[0].start+ys.max()+1))
    return r
def order(bs,rows):
    bs=sorted(bs,key=lambda b:(b[1]+b[3])/2); n=len(bs)//rows
    return [b for i in range(rows) for b in sorted(bs[i*n:(i+1)*n],key=lambda b:b[0]+b[2])]
def lines(p,step):
    """격자선 = 시작점 + k*step 근처(±0.45칸)에서 기울기가 가장 큰 곳. 폭이 밀리지 않아 그림이 눌리지 않는다"""
    n=len(p); q=np.concatenate([p,np.zeros(int(step*3))]); P=q.max()+1e-9; best=(-1,None)
    for ph in np.arange(0,step,.5):
        K=int((n-ph)//step)+2; band=int(np.ceil(step*.45)); offs=np.arange(-band,band+1)
        cost=.35*(offs/step*2)**2; sc=np.full((K,len(offs)),-1e9); bk=np.zeros((K,len(offs)),int)
        for k in range(K):
            pos=np.round(ph+k*step).astype(int)+offs; val=np.where((pos>=0)&(pos<len(q)),q[np.clip(pos,0,len(q)-1)]/P,-9)-cost*.25
            if k==0: sc[0]=val; continue
            pp=np.round(ph+(k-1)*step).astype(int)+offs; gap=pos[:,None]-pp[None]
            t=sc[k-1][None]-np.where((gap<step*.6)|(gap>step*1.45),1e6,.5*((gap-step)/step)**2)
            bk[k]=t.argmax(1); sc[k]=val+t.max(1)
        e=int(sc[-1].argmax())
        if sc[-1][e]>best[0]:
            r=[];x=e
            for k in range(K-1,-1,-1): r.append(int(round(ph+k*step))+int(offs[x])); x=bk[k][x]
            best=(sc[-1][e],r[::-1])
    return [v for v in best[1] if 0<=v<=n]
def snap(im,step):
    a=np.array(im.convert('RGBA')).astype(float); pad=int(step*2); a=np.pad(a,((pad,pad),(pad,pad),(0,0)))
    al=a[...,3]>140; rgb=np.where(al[...,None],a[...,:3],[255,0,255])
    gx=np.zeros(a.shape[1]); gx[1:]=np.minimum(np.abs(np.diff(rgb,axis=1)).sum(2),200).sum(0)
    gy=np.zeros(a.shape[0]); gy[1:]=np.minimum(np.abs(np.diff(rgb,axis=0)).sum(2),200).sum(1)
    X,Y=lines(gx,step),lines(gy,step)
    o=np.zeros((len(Y)-1,len(X)-1,4),np.uint8)
    for j in range(len(Y)-1):
        for i in range(len(X)-1):
            y0,y1,x0,x1=Y[j],Y[j+1],X[i],X[i+1]; m=max(1,int((x1-x0)*.22)); k=max(1,int((y1-y0)*.22))
            c=a[y0+k:max(y1-k,y0+k+1),x0+m:max(x1-m,x0+m+1)].reshape(-1,4)
            if not len(c): continue
            op=c[:,3]>140
            if op.mean()<.5: continue
            v=c[op][:,:3]; med=np.median(v,0); o[j,i,:3]=v[np.argmin(np.abs(v-med).sum(1))]; o[j,i,3]=255
    ys,xs=np.where(o[...,3]>0); return o[ys.min():ys.max()+1,xs.min():xs.max()+1]
def lab(rgb):
    c=np.asarray(rgb,float)/255; c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
    l=np.cbrt(c@np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]]).T)
    return l@np.array([[.2104542553,.793617785,-.0040720468],[1.9779984951,-2.428592205,.4505937099],[.0259040371,.7827717662,-.808675766]]).T
def palettize(o,maxc=18,th=.035):
    """가까운 색끼리 합치기 (많이 쓰인 색이 이긴다). 아주 어두운 색은 외곽선 색 하나로."""
    m=o[...,3]>0; c=o[m][:,:3].astype(int); L=lab(c); c[L[:,0]<.31]=OUT
    if len(np.unique(c,axis=0))>160:  # 비슷한 색을 먼저 묶어 합치기를 빠르게
        k=(lab(c)*[45,70,70]).round().astype(int); _,g=np.unique(k,axis=0,return_inverse=True); g=g.ravel()
        s_=np.stack([np.bincount(g,c[:,q]) for q in range(3)],1)/np.bincount(g)[:,None]
        c=np.where((c==OUT).all(1)[:,None],OUT,s_[g].round().astype(int))
    u,inv,cnt=np.unique(c,axis=0,return_inverse=True,return_counts=True); inv=inv.ravel(); ul=lab(u); w=cnt.astype(float); grp=np.arange(len(u)); cen=ul.copy(); alive=np.ones(len(u),bool)
    outi=np.where((u==OUT).all(1))[0]
    while True:
        ix=np.where(alive)[0]
        if len(ix)<=2: break
        P=cen[ix]*[1,1.6,1.6]; D=np.sqrt(((P[:,None]-P[None])**2).sum(2)); D*= (1+0*D); np.fill_diagonal(D,9)
        cost=D*np.minimum(1,.35+np.minimum.outer(w[ix],w[ix])/25)
        i,j=np.unravel_index(np.argmin(cost),D.shape)
        if len(ix)<=maxc and cost[i,j]>th: break
        a_,b_=ix[i],ix[j]
        if w[a_]<w[b_]: a_,b_=b_,a_
        if len(outi) and b_==outi[0]: a_,b_=b_,a_
        if not(len(outi) and a_==outi[0]): cen[a_]=(cen[a_]*w[a_]+cen[b_]*w[b_])/(w[a_]+w[b_])
        w[a_]+=w[b_]; alive[b_]=False; grp[grp==b_]=a_
    out=o.copy(); rep={}
    for g in np.unique(grp):
        mem=np.where(grp==g)[0]; rep[g]=u[mem[np.argmin((np.abs(ul[mem]-cen[g])).sum(1)-.0005*cnt[mem])]] if not(len(outi) and g==outi[0]) else OUT
    cc=np.array([rep[grp[k]] for k in inv]); out[m,:3]=cc
    return out,len(rep)
