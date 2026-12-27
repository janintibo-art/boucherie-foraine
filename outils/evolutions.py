"""Pieces d'evolution montees sur les six vehicules : jeu/assets/cars/evo_<vehicule>.glb
Noms : evo_<piece>_<niveau>, visible a partir de ce niveau. Repere Blender : x droite, y avant, z haut.
usage : evolutions.py [vehicules]"""
import sys,os
A=[a for a in sys.argv[1:]]; sys.argv=['cars.py','json']; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from cars import *
OUTC=OUT
# reacteurs : positions, rayon, longueur ; cornes : position ; echappements : x, y du premier, pas, bas, haut
REG={
'faucheuse':dict(rea=[(0,-2.02,1.36)],r=.30,l=1.15,cor=(0,-.42,1.52),pot=(.74,-1.52,.20,.86,1.72)),
'corbillard':dict(rea=[(-.34,-3.12,.88),(.34,-3.12,.88)],r=.25,l=.85,cor=(0,.12,1.88),pot=(1.05,-.95,.21,.62,2.02)),
'glacier':dict(rea=[(-.42,-2.62,.92),(.42,-2.62,.92)],r=.26,l=.85,cor=(0,.42,2.43),pot=(1.12,.98,-.21,.80,2.55)),
'tamponneuse':dict(rea=[(-.40,-1.62,1.22),(.40,-1.62,1.22)],r=.22,l=.90,cor=(0,-.30,1.60),pot=(.86,-1.02,.18,.80,1.70)),
'barbapapa':dict(rea=[(-.60,-2.42,1.86),(.60,-2.42,1.86)],r=.25,l=1.0,cor=(0,-.18,2.30),pot=(.86,-1.02,.21,1.50,2.62)),
'bolide':dict(rea=[(-.32,-1.62,1.42)],r=.24,l=.95,cor=(0,-.16,1.70),pot=(.86,-.98,.17,.86,1.74)),
'bus':dict(rea=[(-.42,-3.42,.88),(.42,-3.42,.88)],r=.27,l=.90,cor=(0,1.18,2.82),pot=(1.20,1.40,.20,.86,2.72)),
'eboueur':dict(rea=[(-.45,-3.30,.78),(.45,-3.30,.78)],r=.26,l=.85,cor=(0,1.52,2.70),pot=(1.28,.74,.20,.92,3.02)),
'friteuse':dict(rea=[(-.36,-3.34,.80),(.36,-3.34,.80)],r=.24,l=.85,cor=(0,2.42,2.62),pot=(1.30,.74,.20,.92,3.02)),
'depanneur':dict(rea=[(-.64,-3.22,1.24),(.64,-3.22,1.24)],r=.27,l=.90,cor=(0,.36,2.60),pot=(1.13,-1.12,.20,1.80,3.04)),
}
def pique(b,p,d,L,r,m='chrome',n=10):
    p=Vector(p); d=Vector(d).normalized(); b.cyl(p-d*.05,p+d*.04,r*1.45,'dark',n=n); b.cyl(p,p+d*L,r,m,r2=.002,n=n)
def boulon(b,p,d,r=.022): p=Vector(p); d=Vector(d).normalized(); b.cyl(p,p+d*.022,r,'chrome',n=6,smooth=False)
def belier(c,F):
    S=c['st'][-1]; yf=S[0]; W=S[6]; zb=S[1]; H=S[3]-S[1]; out=[]; av=.92 if c['deco'] in('muscle','monster') else .74; ec=W+.20
    if c['deco']=='bumper': av=.86; ec=W+.42
    if c['deco']=='crane': av=1.16; ec=W+.52
    if c['deco'] in('benne','friteuse'): av=.96; ec=W+.32
    b=MB(); zz=[zb+.02,zb+H*.62]
    A=lambda s,t,z,dy=0: Vector((s*ec*t,yf+av-(av-.12)*t**1.25+dy,z))
    for z in zz: # deux longerons epais, en etrave
        for s in(-1,1): b.tube([A(s,t,z) for t in np.linspace(0,1,9)],.070,'dark',n=8)
    for s in(-1,1): # tole epaisse entre les longerons
        n=10; vs=[]; fs=[]
        for i in range(n+1):
            for z in(zz[0]-.04,zz[1]+.04):
                for dy in(.045,-.005): vs.append(A(s,i/n,z,dy))
        for i in range(n):
            a=i*4; q=a+4
            fs+=[[a,q,q+2,a+2],[a+1,a+3,q+3,q+1],[a+2,q+2,q+3,a+3],[a,a+1,q+1,q]]
        fs+=[[0,2,3,1],[n*4,n*4+1,n*4+3,n*4+2]]; b.add(vs,fs,'metal',False)
        for t in(.10,.32,.54,.76,.95):
            p=A(s,t,0,.03); b.box((p.x,p.y,(zz[0]+zz[1])/2),(.055,.11,zz[1]-zz[0]+.13),'dark',bev=.01)
            for z in zz: boulon(b,(p.x,p.y+.06,z),(0,1,0),.026)
        for z in(zz[0]+.05,zz[1]-.03): b.cyl((s*W*.52,yf-.18,z),(s*W*.52,yf+av*.62,z),.045,'dark')
    b.box((0,yf+av+.02,(zz[0]+zz[1])/2),(.14,.10,zz[1]-zz[0]+.20),'chrome',bev=.03)
    out.append(b.obj('evo_belier_1')); b=MB()
    for s in(-1,1):
        for t in(.20,.44,.68,.90):
            n=Vector((s*(.35+.35*t),1,0)).normalized(); pique(b,A(s,t,zz[1],.05),n+Vector((0,0,.10)),.34,.050)
            pique(b,A(s,min(1,t+.05),zz[0],.05),n-Vector((0,0,.04)),.24,.042)
    out.append(b.obj('evo_belier_1b')); b=MB()
    for s in(-1,1): # niveau 2 : cornes laterales et rang de dents
        P=[Vector((s*ec*1.0,yf+.16,zz[1]+.02)),Vector((s*(ec+.22),yf+.30,zz[1]+.10)),Vector((s*(ec+.24),yf+.62,zz[1]+.18)),Vector((s*(ec+.08),yf+.98,zz[1]+.20))]
        b.tube([P[0].lerp(P[1],t) if k==0 else (P[1].lerp(P[2],t) if k==1 else P[2].lerp(P[3],t)) for k in range(3) for t in(0,.34,.67)]+[P[3]],np.linspace(.085,.006,10),'bone',n=12)
        for i in range(6): p=A(s,.12+.15*i,zz[1]+.05,.03); b.cyl(p,p+Vector((0,.02,.17)),.040,'bone',r2=.003,n=8)
    out.append(b.obj('evo_belier_2')); b=MB()
    P=[Vector((0,yf+av-.05,zz[1]+.05)),Vector((0,yf+av+.18,zz[1]+.10)),Vector((0,yf+av+.44,zz[1]+.26)),Vector((0,yf+av+.62,zz[1]+.56))] # niveau 3 : la grande corne
    b.tube([P[0].lerp(P[1],t) if k==0 else (P[1].lerp(P[2],t) if k==1 else P[2].lerp(P[3],t)) for k in range(3) for t in(0,.34,.67)]+[P[3]],np.linspace(.135,.006,10),'gold',n=16)
    for s in(-1,1): b.tube([A(s,t,(zz[0]+zz[1])/2,.075) for t in np.linspace(.06,.97,9)],.017,'neon2',n=8)
    out.append(b.obj('evo_belier_3')); return out
def lame_scie(R,n=28):
    """disque dente, axe z"""
    b=MB(); vs=[];fs=[]
    for i in range(n):
        a0=2*math.pi*i/n; a1=2*math.pi*(i+.72)/n
        for a,r in((a0,R*.86),(a1,R)): vs+= [(r*math.cos(a),r*math.sin(a),.012),(r*math.cos(a),r*math.sin(a),-.012)]
    m=2*n
    for i in range(m): a=i*2; q=((i+1)%m)*2; fs.append([a,a+1,q+1,q])
    b.add(vs,fs,'chrome',False); b.add([v for v in vs[::2]],[list(range(m))],'chrome',False); b.add([v for v in vs[1::2]],[list(range(m))[::-1]],'chrome',False)
    for z in(.013,-.013): b.lathe([(R*.30,0),(R*.62,0)],'gore' if False else 'red',36,'Z',c=(0,0,z))
    b.lathe([(0,.06),(.09,.055),(.11,.03),(.11,-.03),(.09,-.055),(0,-.06)],'metal',20,'Z')
    for i in range(5): R0=rot('Z',72*i); b.cyl(R0@Vector((.075,0,.03)),R0@Vector((.075,0,.065)),.014,'dark',n=6)
    return b
def scies(c,F):
    S=c['st'][-1]; yf=S[0]; W=S[6]; zb=S[1]; H=S[3]-S[1]; out=[]; z=zb+H*.40; b=MB(); dx=max(.60,W*.86); dy=yf+(.60 if c['deco'] in('muscle','monster') else {'crane':1.0,'benne':.84,'friteuse':1.0}.get(c['deco'],.52))
    for s in(-1,1):
        b.box((s*dx,yf+.24,z-.10),(.16,.72,.09),'dark',bev=.015); b.box((s*dx*.72,yf-.02,z-.10),(.10,.40,.14),'metal',bev=.01,R=rot('Z',-s*28)); b.cyl((s*dx,dy,z-.16),(s*dx,dy,z+.09),.055,'metal',n=14)
        b.box((s*dx,dy-.30,z+.10),(.30,.10,.05),'yellow',bev=.01); b.tube([(s*dx,yf-.05,z-.02),(s*dx*1.05,yf+.1,z+.10),(s*dx,dy-.16,z+.02)],.022,'rubber',n=8)
        b.lathe([(.0,.0),(.13,.0),(.13,.10),(.10,.13),(0,.13)],'dark',16,'Z',c=(s*dx,dy,z-.24))
    b.box((0,yf+.12,z-.10),(dx*2,.12,.10),'dark',bev=.015); out.append(b.obj('evo_scies_1'))
    for s,n in((-1,'g'),(1,'d')): o=lame_scie(.46).obj('evo_scies_1_tourne_'+n); o.location=(s*dx,dy,z+.03); out.append(o)
    o=lame_scie(.36,22).obj('evo_scies_2_tourne_c'); o.location=(0,dy+.22,z-.05); out.append(o)
    b=MB(); b.box((0,yf+.40,z-.13),(.14,.70,.07),'dark',bev=.012); b.cyl((0,dy+.22,z-.17),(0,dy+.22,z),.05,'metal',n=14); out.append(b.obj('evo_scies_2'))
    b=MB()
    for s in(-1,1):
        o=lame_scie(.34,22).obj('evo_scies_3_tourne_'+('g' if s<0 else 'd')); o.location=(s*(dx+.30),dy-.52,z+.34); o.rotation_euler=(0,math.radians(s*62),0); out.append(o)
        b.tube([(s*dx*.9,yf-.20,z+.02),(s*(dx+.12),dy-.52,z+.24),(s*(dx+.30),dy-.52,z+.34)],.035,'metal',n=10); b.tube([(s*(dx-.12),yf+.0,z-.05),(s*(dx-.04),dy-.12,z-.05)],.016,'neon2',n=8)
    out.append(b.obj('evo_scies_3')); return out
def lames(c,F):
    """fixees au moyeu, axe x vers l'exterieur ; tournent avec la roue"""
    out=[]; r=c['wheels'][3]; h=max(c['w'])*.5
    for niv,(n,L,m) in enumerate(((3,.40,'chrome'),(3,.30,'chrome'),(1,.62,'gold')),1):
        b=MB()
        if niv==1: b.lathe([(r*.42,h*.80),(r*.40,h+.07),(r*.20,h+.13),(0,h+.14)],'dark',20,'X')
        for i in range(n):
            R=rot('X',360*i/n+(60 if niv==2 else 0))
            if niv==3: b.cyl((h+.08,0,0),(h+.08+L,0,0),.075,m,r2=.002,n=14); b.lathe([(.12,h+.10),(.12,h+.16),(.09,h+.19)],'neon2',18,'X'); continue
            # lame courbe : plate, tranchante, inclinee vers l'avant
            P=[(h+.05,.0,r*.24),(h+.05+L*.45,.05,r*.40),(h+.05+L*.80,.15,r*.44),(h+.05+L,.30,r*.40)]; w=[.10,.095,.062,.002]; vs=[];fs=[]
            for k,(p,q) in enumerate(zip(P,w)):
                for d,t in((-q,0),(0,.016),(q,0),(0,-.016)): vs.append(R@Vector((p[0],p[1]+d,p[2]+t)))
            for k in range(3):
                for j in range(4): a=k*4+j; e=k*4+(j+1)%4; fs.append([a,e,e+4,a+4])
            b.add(vs,fs,m,False)
        out.append(b.obj(f'evo_lames_{niv}_roue'))
    return out
def plaques(c,F):
    S=c['st']; k=c['cab']; wf,wr,tx,rf,rr=c['wheels']; ww=lambda y:float(F[5](y)); zw=lambda y:float(F[1](y)); zs=lambda y:float(F[2](y)); zb=lambda y:float(F[0](y)); out=[]
    b=MB(); y1=wf-rf*1.30; y0=wr+rr*1.30; n=3; d=(y1-y0)/n
    for s in(-1,1):
        for i in range(n):
            y=y0+d*(i+.5); z=(zb(y)+zs(y))/2; h=(zs(y)-zb(y))*.80; x=s*(ww(y)+.045); L=d*.94
            b.box((x,y,z),(.045,L,h),'metal' if i!=1 else 'dark',bev=.012,R=rot('Y',s*3))
            for a in(-1,1):
                for e in(-1,1): boulon(b,(x+s*.02,y+a*(L/2-.06),z+e*(h/2-.06)),(s,0,0))
            b.box((x+s*.03,y,z),(.02,L*.86,.05),'dark',R=rot('X',(18 if i%2 else -18)))
        b.box((s*(ww(0)+.05),(y0+y1)/2,zb(0)+.02),(.07,y1-y0,.09),'dark',bev=.015)
        # grille sur les vitres
        zt=k['zr']-.05; zz=k['z']; m=max(3,int((k['y0']-k['y1'])/.42))
        for i in range(m+1):
            t=(i+.5)/(m+1); yb=k['y0']-.12-(k['y0']-k['y1']-.24)*t; yt=k['ry0']-.04-(k['ry0']-k['ry1']-.08)*t; b.cyl((s*(k['w']*.95+.06),yb,zz-.03),(s*(k['rw']+.05),yt,zt),.014,'dark',n=8)
        for t in(.36,.70):
            f=lambda y0,y1,t:y0+(y1-y0)*t; b.cyl((s*(f(k['w']*.95+.06,k['rw']+.05,t)+.012),f(k['y0']-.1,k['ry0']-.02,t),f(zz,zt,t)),(s*(f(k['w']*.95+.06,k['rw']+.05,t)+.012),f(k['y1']+.1,k['ry1']+.02,t),f(zz,zt,t)),.012,'dark',n=8)
    out.append(b.obj('evo_plaques_1')); b=MB(); yr=S[0][0]
    zr=(S[0][1]+S[0][3])/2; b.box((0,yr-.20,zr),(S[0][6]*1.85,.05,(S[0][3]-S[0][1])*.80),'metal',bev=.015); b.box((0,yr-.235,zr),(S[0][6]*1.6,.03,.07),'yellow',bev=.008)
    for s in(-1,1):
        for e in(-1,1): boulon(b,(s*S[0][6]*.82,yr-.225,zr+e*(S[0][3]-S[0][1])*.30),(0,-1,0),.028)
        b.box((s*S[0][6]*.6,yr-.08,zr),(.08,.26,.10),'dark')
        for i in range(4): y=y0+(y1-y0)*(i+.5)/4; pique(b,(s*(ww(y)+.07),y,zb(y)+(zs(y)-zb(y))*.42),(s,.0,.10),.20,.040)
    out.append(b.obj('evo_plaques_2')); b=MB()
    for s in(-1,1): # niveau 3 : jupes devant les roues, chevrons
        for yc,r in((wf,rf),(wr,rr)):
            x=s*(max(ww(yc),tx+max(c['w'])*.5)+.10); b.box((x,yc,r*1.62),(.045,r*2.3,r*.62),'metal',bev=.014); b.box((x+s*.026,yc,r*1.62),(.012,r*2.0,.06),'neon2',bev=.004)
            for a in(-1,1): boulon(b,(x+s*.02,yc+a*r*.95,r*1.62),(s,0,0),.028); b.box((x-s*.10,yc+a*r*.9,r*1.62),(.20,.05,.05),'dark')
    out.append(b.obj('evo_plaques_3')); return out
def bloc(c,F,q):
    x,y,dy,z0,z1=q; out=[]
    for niv,idx in((1,(0,1)),(2,(2,)),(3,(3,))):
        b=MB()
        for s in(-1,1):
            for i in idx:
                yy=y-dy*i; H=z1-.07*i; b.tube([(s*(x-.26),yy+.02,z0-.12),(s*(x-.06),yy,z0-.06),(s*x,yy,z0+.10),(s*x,yy,H-.12),(s*(x+.03),yy-.05,H),(s*(x+.07),yy-.14,H+.07)],.062 if i<3 else .080,'chrome' if i<3 else 'gold',n=14,caps=False)
                b.tube([(s*x,yy,z0+.16),(s*x,yy,H-.24)],.082 if i<3 else .10,'dark',n=14)
                for k in range(5): zz=z0+.22+(H-.52-z0)*k/4; b.lathe([(.084,0),(.092,.012),(.084,.024)] if i<3 else [(.102,0),(.112,.014),(.102,.028)],'metal',14,'Z',c=(s*x,yy,zz))
                b.lathe([(.052,0),(0,.0)],'bulb',12,'Z',c=(s*(x+.055),yy-.10,H+.035))
            if niv==1: b.box((s*(x-.02),y-dy*.5,z0+.02),(.20,abs(dy)*2.0,.05),'metal',bev=.012)
        out.append(b.obj(f'evo_bloc_{niv}'))
    return out
def reacteur(c,F,q):
    out=[]
    for j,p in enumerate(q['rea']):
        R=q['r']; L=q['l']; b=MB()
        b.lathe([(R*.80,L*.52),(R*.98,L*.46),(R*1.05,L*.30),(R*1.0,-L*.10),(R*.86,-L*.34),(R*.72,-L*.52)],'metal',32,'Y')
        b.lathe([(R*.80,L*.52),(R*.74,L*.44),(R*.70,L*.30)],'chrome',32,'Y'); b.lathe([(R*.70,L*.30),(0,L*.30)],'dark',32,'Y')
        for i in range(14): r0=rot('Y',360*i/14); b.box(r0@Vector((0,L*.33,R*.40)),(.045,.03,R*.60),'metal',R=r0@rot('Z',32))
        b.sph((0,L*.36,0),(R*.20,R*.34,R*.20),'red',14)
        b.lathe([(R*.72,-L*.52),(R*.66,-L*.50),(R*.60,-L*.20)],'dark',32,'Y'); b.lathe([(R*.60,-L*.22),(0,-L*.22)],'bulb',28,'Y'); b.lathe([(R*.34,-L*.30),(R*.20,-L*.56),(0,-L*.62)],'gold',20,'Y')
        for y in(L*.24,-L*.16): b.lathe([(R*1.05,y-.02),(R*1.10,y),(R*1.05,y+.02)],'dark',32,'Y')
        for a in(40,140): r0=rot('Y',a); b.tube([r0@Vector((0,L*.2,R*1.06)),r0@Vector((0,0,R*1.13)),r0@Vector((0,-L*.25,R*1.0))],.018,'gold',n=8)
        for y in(L*.20,-L*.20): b.box((0,y,-R*1.10),(R*1.1,.07,R*.5),'dark',bev=.01)
        o=b.obj(f'evo_reacteur_1_pivot_{j}'); o.location=p; out.append(o)
    return out
def cage(c,F):
    k=c['cab']; e=.075; w,rw,z,zr=k['w']+e,k['rw']+e,k['z']-.02,k['zr']+e; y0,y1,r0,r1=k['y0']+.10,k['y1']-.10,k['ry0']+.05,k['ry1']-.05; out=[]; t=.036
    b=MB()
    for s in(-1,1):
        b.tube([(s*w,y0+.06,z-.14),(s*w,y0,z),(s*rw,r0,zr),(s*rw,(r0+r1)/2,zr+.03),(s*rw,r1,zr),(s*w,y1,z),(s*w,y1-.05,z-.14)],t,'dark',n=10)
        ym=(y0+y1)/2; b.tube([(s*w,ym,z-.10),(s*(w+.01),ym,z),(s*rw,ym,zr+.03)],t,'dark',n=10)
        for p in((s*w,y0+.06,z-.14),(s*w,y1-.05,z-.14),(s*w,ym,z-.10)): b.box(p,(.05,.16,.12),'metal',bev=.01)
    for y in(r0,(r0+r1)/2,r1): b.cyl((-rw,y,zr+(.03 if y not in(r0,r1) else 0)),(rw,y,zr+(.03 if y not in(r0,r1) else 0)),t,'dark',n=10)
    for a,q in((-1,1),(1,-1)): b.cyl((a*rw,r1,zr),(q*rw*.0,(r0+r1)/2,zr+.03),t*.8,'dark',n=8)
    out.append(b.obj('evo_cage_1')); b=MB()
    for s in(-1,1):
        n=6
        for i in range(n):
            y=r0+(r1-r0)*(i+.5)/n; pique(b,(s*rw,y,zr+.03),(s*.55,0,1),.24,.036)
        b.cyl((s*w,y0+.02,z-.06),(s*w*.97,(y0+y1)/2,z+(zr-z)*.45),t*.8,'dark',n=8); b.cyl((s*w,y1-.02,z-.06),(s*w*.97,(y0+y1)/2,z+(zr-z)*.45),t*.8,'dark',n=8)
    out.append(b.obj('evo_cage_2')); b=MB()
    for s in(-1,1): b.tube([(s*(w+.035),y0+.02,z),(s*(rw+.04),r0+.02,zr),(s*(rw+.04),r1-.02,zr),(s*(w+.035),y1-.02,z)],.014,'neon2',n=8)
    for x in np.linspace(-.8,.8,5): pique(b,(x*rw,r0+.02,zr+.03),(x*.3,.45,1),.34 if abs(x)<.1 else .27,.045,'gold')
    out.append(b.obj('evo_cage_3')); return out
def pavillon(b,p,R,L,m='gold'):
    p=Vector(p); b.lathe([(R,L*.5),(R*.97,L*.515),(R*.80,L*.40),(R*.46,L*.22),(R*.26,-L*.05),(R*.20,-L*.40),(R*.20,-L*.46)],m,28,'Y',c=p); b.lathe([(R*.97,L*.515),(R*.74,L*.40),(R*.40,L*.22),(R*.20,-L*.05),(0,-L*.06)],'red',28,'Y',c=p)
    b.lathe([(0,-L*.62),(R*.34,-L*.60),(R*.40,-L*.52),(R*.34,-L*.44),(R*.20,-L*.42)],'chrome',20,'Y',c=p)
def corne(c,F,q):
    out=[]; x,y,z=q['cor']; b=MB(); R=.27; pavillon(b,(0,0,.06),R,.95)
    b.box((0,-.05,-.17),(.34,.46,.05),'dark',bev=.012); b.box((0,.12,-.08),(.07,.07,.20),'metal'); b.box((0,-.26,-.08),(.07,.07,.20),'metal')
    o=b.obj('evo_corne_1_pivot'); o.location=(x,y,z); out.append(o)
    b=MB()
    for s in(-1,1): pavillon(b,(s*.36,-.05,-.02),.16,.62,'chrome')
    b.box((0,-.05,-.13),(.92,.10,.04),'dark',bev=.01); o=b.obj('evo_corne_2_pivot'); o.location=(x,y,z); out.append(o)
    b=MB(); b.lathe([(R*1.03,.49),(R*1.09,.475),(R*1.03,.46)],'neon2',28,'Y',c=(0,0,.06))
    for s in(-1,1): pavillon(b,(s*.17,-.10,.36),.13,.50,'gold'); b.lathe([(.165,.26),(.18,.25),(.165,.24)],'neon2',20,'Y',c=(s*.36,-.05,-.02))
    o=b.obj('evo_corne_3_pivot'); o.location=(x,y,z); out.append(o); return out
def tout(name):
    c=CARS[name]; ys,sec,cs,F=loft(c); q=REG[name]
    P=belier(c,F)+scies(c,F)+lames(c,F)+plaques(c,F)+bloc(c,F,q['pot'])+reacteur(c,F,q)+cage(c,F)+corne(c,F,q)
    for o in P: autosmooth(o,40)
    return c,P
if __name__=='__main__':
    L=[a for a in A if not a.startswith('--')]; L=L[0].split(',') if L else list(CARS)
    for n in L:
        reset(); c,P=tout(n); print(n,{o.name:len(o.data.polygons) for o in P}); export(f'{OUTC}/evo_{n}.glb')
