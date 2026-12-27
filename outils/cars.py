import sys,os; sys.path.insert(0,os.path.dirname(__file__))
from common import *
from boss import DECO
from scipy.interpolate import PchipInterpolator as PI
# stations: y, zb, zw, zs, zc, wb, ww, ws   (avant = +y)
CARS={
'faucheuse':dict(st=[(-2.45,.42,.62,.86,.88,.78,.86,.74),(-2.3,.30,.62,.93,.97,.86,.95,.82),(-1.4,.24,.62,.98,1.0,.88,1.02,.88),(-.6,.22,.58,.90,.93,.86,.96,.86),(.4,.22,.58,.88,.92,.86,.95,.85),(1.3,.24,.60,.88,.95,.88,1.0,.86),(2.1,.28,.58,.80,.88,.86,.96,.82),(2.42,.36,.56,.72,.78,.78,.88,.74)],
  cab=dict(y0=.55,y1=-1.35,ry0=-.12,ry1=-.95,w=.84,rw=.62,z=.89,zr=1.33,split=[.0,1.0]),wheels=(1.42,-1.45,.86,.36,.38),wt='muscle',w=(.29,.36),deco='muscle'),
'corbillard':dict(st=[(-2.95,.45,.70,.98,1.0,.80,.86,.80),(-2.8,.32,.70,1.04,1.06,.86,.94,.86),(-1.6,.26,.68,1.04,1.06,.88,.97,.88),(0,.24,.66,1.0,1.03,.88,.96,.88),(1.0,.25,.66,.98,1.04,.88,.97,.84),(2.2,.30,.66,.94,1.02,.86,.95,.76),(2.65,.40,.64,.84,.90,.76,.86,.66)],
  cab=dict(y0=.95,y1=-2.75,ry0=.35,ry1=-2.6,w=.86,rw=.70,z=1.02,zr=1.72,split=[0,.33,.38,1.0]),wheels=(1.75,-1.75,.84,.38,.38),wt='classic',w=(.24,.24),deco='hearse'),
'glacier':dict(st=[(-2.4,.45,.75,1.10,1.10,.95,1.0,.97),(-2.3,.35,.75,1.12,1.12,.97,1.02,.99),(-.5,.32,.75,1.12,1.12,.98,1.02,.99),(.9,.32,.75,1.08,1.12,.97,1.02,.96),(1.7,.34,.72,1.0,1.08,.93,1.0,.88),(2.15,.42,.68,.88,.94,.82,.90,.74)],
  cab=dict(y0=1.45,y1=-2.35,ry0=.95,ry1=-2.3,w=.96,rw=.88,z=1.09,zr=2.25,split=[0,.26,.36,.86]),wheels=(1.35,-1.45,.88,.38,.38),wt='classic',w=(.25,.25),deco='icecream'),
'tamponneuse':dict(st=[(-1.75,.34,.55,.80,.86,.60,.72,.55),(-1.6,.26,.55,.90,.98,.82,.95,.76),(-.9,.24,.55,.95,1.05,.94,1.08,.90),(0,.24,.55,.88,.92,.98,1.10,.94),(.9,.24,.55,.86,.98,.92,1.06,.84),(1.5,.28,.52,.74,.86,.74,.88,.62),(1.72,.36,.50,.62,.70,.52,.66,.42)],
  cab=dict(y0=.35,y1=-1.1,ry0=.05,ry1=-.85,w=.80,rw=.62,z=.90,zr=1.42,split=[0,1]),wheels=(1.02,-1.05,.86,.34,.34),wt='muscle',w=(.28,.30),deco='bumper'),
'barbapapa':dict(st=[(-2.5,.95,1.25,1.55,1.55,.86,.94,.90),(-2.4,.88,1.25,1.58,1.58,.90,.98,.93),(-.6,.85,1.25,1.55,1.56,.90,.98,.93),(.7,.85,1.25,1.55,1.60,.90,.98,.90),(1.9,.90,1.22,1.50,1.58,.88,.97,.84),(2.35,.98,1.2,1.40,1.46,.80,.88,.74)],
  cab=dict(y0=.80,y1=-.85,ry0=.25,ry1=-.75,w=.88,rw=.70,z=1.55,zr=2.12,split=[0,1]),wheels=(1.55,-1.55,1.02,.68,.68),wt='monster',w=(.52,.52),deco='monster',haut=.95),
'bolide':dict(st=[(-1.95,.40,.60,.72,.74,.60,.70,.55),(-1.75,.30,.62,.92,1.02,.76,.88,.68),(-1.0,.24,.62,1.02,1.22,.84,.96,.78),(-.2,.22,.6,.94,1.04,.84,.94,.80),(.6,.22,.6,.90,1.0,.84,.94,.74),(1.4,.26,.58,.84,.98,.78,.88,.58),(1.85,.36,.56,.68,.76,.6,.70,.42)],
  cab=dict(y0=.55,y1=-1.15,ry0=.10,ry1=-.60,w=.78,rw=.60,z=.98,zr=1.52,split=[0,.62,.68,1]),wheels=(1.2,-1.2,.82,.34,.40),wt='classic',w=(.22,.34),deco='clown'),
# vehicules des boss : sol = hauteur du plancher, haut = caisse au-dessus des roues, boite = volume solide en plus (y0,y1,demi-largeur,z0,z1)
'bus':dict(st=[(-3.15,.50,.85,1.24,1.26,.95,1.06,1.02),(-3.05,.42,.85,1.30,1.31,1.02,1.12,1.06),(-1.0,.40,.85,1.30,1.31,1.03,1.13,1.07),(1.2,.40,.85,1.30,1.32,1.02,1.13,1.06),(2.0,.42,.85,1.26,1.40,.98,1.10,.94),(2.75,.46,.82,1.20,1.36,.92,1.03,.80),(3.05,.54,.80,1.08,1.22,.84,.94,.70)],
  cab=dict(y0=1.95,y1=-3.02,ry0=1.72,ry1=-2.96,w=1.07,rw=.99,z=1.29,zr=2.55,split=[0,.13,.155,.27,.295,.41,.435,.55,.575,.69,.715,.83,.855,1.0]),wheels=(2.18,-1.85,.96,.47,.47),wt='camion',w=(.30,.34),deco='bus',sol=.80),
'eboueur':dict(st=[(-2.95,.62,.80,.98,1.00,.70,.80,.74),(-2.85,.56,.80,1.00,1.02,.78,.88,.80),(.70,.54,.80,1.00,1.02,.86,.96,.84),(1.05,.50,.90,1.36,1.38,1.00,1.10,1.04),(1.6,.48,.90,1.42,1.43,1.02,1.13,1.07),(2.75,.48,.88,1.38,1.40,1.00,1.11,1.02),(2.95,.56,.86,1.28,1.32,.92,1.03,.94)],
  cab=dict(y0=2.80,y1=1.10,ry0=2.62,ry1=1.14,w=1.08,rw=1.00,z=1.40,zr=2.46,split=[.03,.60,.68,1]),wheels=(1.86,-1.75,.96,.50,.50),wt='camion',w=(.32,.44),deco='benne',sol=.86,boite=(.92,-3.05,1.13,1.02,2.84)),
'depanneur':dict(st=[(-3.05,1.02,1.20,1.38,1.40,.88,.96,.92),(-2.95,.94,1.20,1.42,1.43,.94,1.02,.97),(-.95,.90,1.22,1.44,1.45,.95,1.03,.97),(-.6,.88,1.25,1.60,1.62,.96,1.05,.99),(.9,.88,1.25,1.60,1.63,.96,1.05,.96),(2.2,.92,1.24,1.56,1.66,.94,1.02,.86),(2.70,1.0,1.22,1.44,1.52,.84,.92,.76)],
  cab=dict(y0=1.02,y1=-.72,ry0=.58,ry1=-.66,w=.95,rw=.80,z=1.60,zr=2.36,split=[0,.70,.76,1]),wheels=(1.78,-1.78,1.10,.72,.72),wt='monster',w=(.56,.60),deco='crane',haut=1.02,boite=(-1.55,-3.0,.30,1.45,2.9)),
'friteuse':dict(st=[(-2.95,.62,.80,.98,1.00,.70,.80,.74),(-2.85,.56,.80,1.00,1.02,.78,.88,.80),(.70,.54,.80,1.00,1.02,.86,.96,.84),(1.05,.50,.90,1.36,1.38,1.00,1.10,1.04),(1.6,.48,.90,1.42,1.43,1.02,1.13,1.07),(2.75,.48,.88,1.38,1.40,1.00,1.11,1.02),(2.95,.56,.86,1.28,1.32,.92,1.03,.94)],
  cab=dict(y0=2.80,y1=1.10,ry0=2.62,ry1=1.14,w=1.08,rw=1.00,z=1.40,zr=2.46,split=[.03,.60,.68,1]),wheels=(1.86,-1.75,.96,.50,.50),wt='camion',w=(.32,.44),deco='friteuse',sol=.86,boite=(.92,-3.05,1.13,1.02,2.90)),
}
def loft(c,ny=72):
    S=np.array(c['st']); ys=np.unique(np.concatenate([np.linspace(S[0,0],S[-1,0],ny),S[:,0]])); F=[PI(S[:,0],S[:,k]) for k in range(1,8)]
    cnt=[4,5,6,6,5]; sec=[]
    for y in ys:
        zb,zw,zs,zc,wb,ww,ws=[f(y) for f in F]
        K=[(0,zb),(wb,zb),(ww,zw),(ws,zs),(ws*.6,zs+(zc-zs)*.8),(0,zc)]
        p=[K[0]]
        for a,b,n in zip(K,K[1:],cnt): p+=[(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n) for i in range(1,n+1)]
        p=np.array(p,float)
        for _ in range(3): q=p.copy(); q[1:-1]=.25*p[:-2]+.5*p[1:-1]+.25*p[2:]; p=q
        sec.append(p)
    return ys,np.array(sec),np.cumsum([0]+cnt),F
def region_obj(ys,sec,faces,name,thick=.03,gap=0,m='paint'):
    used={};vs=[];fs=[]
    def vid(i,j,s):
        if j in(0,sec.shape[1]-1): s=1
        k=(i,j,s)
        if k not in used: used[k]=len(vs); vs.append((sec[i,j,0]*s,ys[i],sec[i,j,1]))
        return used[k]
    for i,j,s in faces:
        q=[vid(i,j,s),vid(i,j+1,s),vid(i+1,j+1,s),vid(i+1,j,s)]; fs.append(q if s>0 else q[::-1])
    b=MB(); b.add(vs,fs,m); o=b.obj(name,recalc=False)
    bm=bmesh.new(); bm.from_mesh(o.data)
    if gap:
        r=bmesh.ops.inset_region(bm,faces=bm.faces[:],thickness=gap,use_boundary=True); bmesh.ops.delete(bm,geom=r['faces'],context='FACES')
    bm.to_mesh(o.data); bm.free()
    mod(o,'SOLIDIFY',thickness=thick,offset=-1); return o
def boolcut(o,cutters):
    for c in cutters: 
        m=mod(o,'BOOLEAN',operation='DIFFERENCE',solver='EXACT'); m.object=c
def finish(o,bev=.006):
    mod(o,'BEVEL',width=bev,segments=2,limit_method='ANGLE',angle_limit=math.radians(40)); apply(o); autosmooth(o,50); return o
def patch(b,P,wins,vr,nu=14,nv=6,frame='paint',glass=None):
    """wins: [(u0,u1)], vr=(v0,v1)"""
    us=np.unique(np.round(np.concatenate([np.linspace(0,1,nu)]+[np.array(w) for w in wins]),4)); vv=np.unique(np.round(np.concatenate([np.linspace(0,1,nv),vr]),4))
    for tgt,want in((b,False),(glass,True)):
        if tgt is None: continue
        vs=[P(u,v) for u in us for v in vv]; n=len(vv); fs=[]
        for i in range(len(us)-1):
            for j in range(n-1):
                uc=(us[i]+us[i+1])/2;vc=(vv[j]+vv[j+1])/2
                inn=vr[0]<vc<vr[1] and any(w[0]<uc<w[1] for w in wins)
                if inn==want: fs.append([i*n+j,(i+1)*n+j,(i+1)*n+j+1,i*n+j+1])
        if fs: tgt.add(vs,fs,'glass' if want else frame)
def lerp(a,b,t): return Vector(a)*(1-t)+Vector(b)*t
def greenhouse(c,F):
    k=c['cab']; w,rw,z,zr=k['w'],k['rw'],k['z'],k['zr']; y0,y1,r0,r1=k['y0'],k['y1'],k['ry0'],k['ry1']
    zb=lambda y:float(F[2](y))-.02
    B={'fl':(-w*.92,y0,zb(y0)),'fr':(w*.92,y0,zb(y0)),'rl':(-w*.92,y1,zb(y1)),'rr':(w*.92,y1,zb(y1))}
    T={'fl':(-rw*.96,r0,zr-.03),'fr':(rw*.96,r0,zr-.03),'rl':(-rw*.94,r1,zr-.04),'rr':(rw*.94,r1,zr-.04)}
    b=MB();gl=[]
    def P(a,d,bulge):
        def f(u,v):
            p=lerp(lerp(B[a],B[d],u),lerp(T[a],T[d],u),v); e=4*u*(1-u); return p+Vector(bulge)*e*(1-.4*v)
        return f
    walls=[('fr','fl',(0,.12,0),[(.07,.93)],(.10,.92),'glass_front'),('rl','rr',(0,-.10,0),[(.10,.90)],(.16,.88),'glass_rear')]
    s=k['split']; side=[(max(.09,s[i]) ,min(.90,s[i+1])) for i in range(0,len(s),2)]
    walls+=[('rr','fr',(.05,0,.0),[(1-q,1-p) for p,q in side],(.10,.88),'glass_right'),('fl','rl',(-.05,0,.0),side,(.10,.88),'glass_left')]
    for a,d,bu,wi,vr,n in walls:
        g=MB(); patch(b,P(a,d,bu),wi,vr,glass=g); 
        if g.f: o=g.obj(n,weld=True,recalc=False); mod(o,'SOLIDIFY',thickness=.008,offset=0); apply(o); autosmooth(o,40); gl.append(o)
    # toit
    nu=14
    edge=lambda t,a,d,bu:P(a,d,bu)(t,1)
    vs=[];fs=[]
    for i in range(nu+1):
        for j in range(nu+1):
            u,v=i/nu,j/nu
            f=edge(1-u,'fr','fl',(0,.12,0)); r=edge(u,'rl','rr',(0,-.10,0)); l=edge(v,'fl','rl',(-.05,0,0)); q=edge(1-v,'rr','fr',(.05,0,0))
            p=f*(1-v)+r*v+l*(1-u)+q*u-(Vector(T['fl'])*(1-u)*(1-v)+Vector(T['fr'])*u*(1-v)+Vector(T['rl'])*(1-u)*v+Vector(T['rr'])*u*v)
            p.z+=.07*(16*u*(1-u)*v*(1-v))**.6; vs.append(p)
    for i in range(nu):
        for j in range(nu): a=i*(nu+1)+j; fs.append([a,a+1,a+nu+2,a+nu+1][::-1])
    b.add(vs,fs,'paint')
    o=b.obj('cabin',weld=True); mod(o,'SOLIDIFY',thickness=.035,offset=-1); finish(o,.012)
    return [o]+gl
def wheel(kind,r,w):
    b=MB(); h=w/2; rr=r*(.62 if kind!='monster' else .52); N=48 if kind!='monster' else 32
    prof=[(rr,-h*.8),(rr+.02,-h*.95),(r*.88,-h),(r*.965,-h*.86),(r,-h*.6),(r,-h*.2),(r,h*.2),(r,h*.6),(r*.965,h*.86),(r*.88,h),(rr+.02,h*.95),(rr,h*.8)]
    b.lathe(prof,'rubber',N,'X')
    tb=.018 if kind!='monster' else .075
    n=40 if kind!='monster' else 20
    for i in range(n):
        for s in(-1,1):
            a=360*(i+(.5 if s>0 else 0))/n; R=rot('X',a)
            ww=h*(.72 if kind!='monster' else .95); d=2*math.pi*r/n*(.62 if kind!='monster' else .5)
            b.box(R@Vector((s*ww*.52,0,r+tb*.2)),(ww*.95,d,tb),'rubber',R=R@rot('Z',18*s))
    s=1 # face externe +x
    m='chrome' if kind!='monster' else 'neon2'
    b.lathe([(rr,-h*.8),(rr*.97,-h*.6),(rr*.9,-h*.2),(rr*.9,h*.3),(rr*.96,h*.75),(rr+.01,h*.9),(rr+.02,h*.8)],'metal',N,'X')
    b.lathe([(rr*.92,h*.25),(rr*.5,h*.1),(.0,h*.1)],'dark',N,'X')
    ns={'muscle':5,'classic':16,'monster':8,'camion':10}[kind]
    for i in range(ns):
        R=rot('X',360*i/ns)
        if kind=='classic': b.cyl(R@Vector((h*.75,0,rr*.22)),R@Vector((h*.62,.02,rr*.93)),.009,'chrome',n=6)
        else: b.box(R@Vector((h*.52,0,rr*.56)),(h*.35,rr*.26,rr*.78),'chrome',R=R@rot('Y',-8),bev=.012)
    b.lathe([(rr*.30,h*.5),(rr*.30,h*.78),(rr*.2,h*.9),(0,h*.92)],m,24,'X')
    b.lathe([(rr*.93,h*.6),(rr*.99,h*.92),(rr*1.03,h*.92)],'chrome',N,'X')
    for i in range(5):
        R=rot('X',72*i+36); b.cyl(R@Vector((h*.5,0,rr*.2)),R@Vector((h*.72,0,rr*.2)),.014,'metal',n=6)
    if kind=='muscle':
        b.cyl((h*.9,0,0),(h*.9+.16,0,0),.035,'metal',r2=.0,n=10)
    o=b.obj('wheel'); autosmooth(o,40); return o
def interior(c):
    k=c['cab']; z=k['z']; y0=k['y0']; zf=float(PI([s[0] for s in c['st']],[s[1] for s in c['st']])(0))+.06; zf=c.get('sol',zf); b=MB()
    wi=k['w']-.10; yb=max(k['y1'],y0-1.95); seat_y=y0-1.18
    b.box((0,(y0+yb)/2+.1,zf),(wi*2,y0-yb+.25,.03),'dark'); 
    for s in(-1,1): b.box((s*(wi+.02),(y0+yb)/2,(zf+z)/2-.02),(.03,y0-yb,z-zf-.08),'leather',bev=.01)
    b.box((0,yb+.04,(zf+z)/2),(wi*2,.04,z-zf),'dark')
    # planche de bord
    b.box((0,y0-.20,z-.12),(wi*2,.34,.22),'dark',bev=.05); b.box((0,y0-.375,z-.15),(wi*1.9,.02,.10),'metal',bev=.006)
    dx=-.36
    b.box((dx,y0-.36,z-.02),(.46,.20,.14),'dark',bev=.05,R=rot('X',-12))
    # tunnel, levier, pedales
    b.box((0,y0-.8,zf+.12),(.2,1.3,.2),'dark',bev=.04); b.cyl((0,y0-.72,zf+.2),(0,y0-.76,zf+.42),.010,'chrome'); b.sph((0,y0-.76,zf+.44),(.032,.032,.04),'bone')
    for i in range(3): b.box((dx-.13+.12*i,y0-.22,zf+.14),(.07,.02,.11),'metal',R=rot('X',-25),bev=.004)
    for sx in(-.36,.36):
        b.box((sx,seat_y+.02,zf+.18),(.46,.5,.16),'leather',bev=.05); b.box((sx,seat_y-.27,zf+.50),(.46,.13,.62),'leather',R=rot('X',-12),bev=.05); b.box((sx,seat_y-.35,zf+.86),(.24,.09,.15),'leather',R=rot('X',-10),bev=.035)
    # arceau
    rw=k['rw']-.07; zr=k['zr']-.10; ya=seat_y-.42; ya=max(ya,k['ry1']+.05)
    b.tube([(-wi+.04,ya,zf),(-wi+.06,ya,z),(-rw,ya,zr-.05),(-rw+.08,ya,zr),(rw-.08,ya,zr),(rw,ya,zr-.05),(wi-.06,ya,z),(wi-.04,ya,zf)],.021,'metal',n=10)
    b.box((0,k['ry0']+.04,k['zr']-.12),(.26,.02,.07),'dark',bev=.01); b.box((0,k['ry0']+.028,k['zr']-.12),(.235,.004,.055),'chrome')
    o=b.obj('interior'); autosmooth(o,40)
    # volant (pivot au centre, axe z local = vers le conducteur)
    s=MB(); R=.185
    s.tube([(R*math.cos(a),R*math.sin(a),0) for a in np.linspace(0,2*math.pi,33)[:-1]],.017,'leather',n=10,closed=True)
    for a in(0,180,270): q=rot('Z',a); s.box(q@Vector((R*.5,0,-.012)),(R,.028,.010),'metal',R=q,bev=.003)
    s.lathe([(.05,-.02),(.05,.008),(.035,.02),(0,.022)],'dark',20); s.sph((0,0,.02),(.026,.026,.016),'bone',12)
    sw=s.obj('steering'); autosmooth(sw,40); sw.location=(dx,y0-.60,z-.06); sw.rotation_euler=(math.radians(68),0,0)
    g=MB(); g.add([(-.19,0,-.055),(.19,0,-.055),(.19,0,.055),(-.19,0,.055)],[[0,1,2,3]],'gauge'); gg=g.obj('gauges',recalc=False); gg.location=(dx,y0-.468,z-.015); gg.rotation_euler=(math.radians(-12),0,0)
    e=bpy.data.objects.new('eye',None); e.location=(dx,seat_y-.06,min(k['zr']-.13,zf+1.02)); bpy.context.collection.objects.link(e)
    return [o,sw,gg,e]
def driver(c):
    k=c['cab']; y=k['y0']-1.22; dx=-.36; zf=float(PI([s[0] for s in c['st']],[s[1] for s in c['st']])(0))+.06; zf=c.get('sol',zf); b=MB(); top=min(k['zr']-.2,zf+1.0)
    b.sph((dx,y,zf+.5),(.21,.15,.32),'yellow',18); b.sph((dx,y+.01,top),(.115,.13,.14),'white',18); b.sph((dx,y+.135,top-.01),.032,'red',10)
    for s in(-1,1):
        b.sph((dx+s*.045,y+.115,top+.04),.024,'black',8); b.sph((dx+s*.12,y-.03,top+.03),.085,'red',10)
        b.tube([(dx+s*.2,y,zf+.70),(dx+s*.25,y+.2,zf+.55),(dx+s*.14,k['y0']-.62,k['z']-.03)],.045,'yellow'); b.sph((dx+s*.14,k['y0']-.62,k['z']-.03),.055,'white',10)
    b.lathe([(.14,top-.19),(.24,top-.21),(.25,top-.18),(.14,top-.15)],'white',20,c=(dx,y,0))
    o=b.obj('driver'); autosmooth(o,60); return o
def lights(b,bt,c,F):
    S=c['st']; yf=S[-1][0]; yr=S[0][0]; wf=S[-1][7]; zf=(S[-1][2]+S[-1][3])/2+.03; big=.125 if c['deco'] in('hearse','clown','icecream','bus','crane') else .095
    for s in(-1,1):
        x=s*(S[-1][6]-big-.05)
        b.lathe([(big+.03,-.08),(big+.03,.05),(big+.012,.065),(big,.05)],'chrome',24,'Y',c=(x,yf,zf)); b.lathe([(big,.05),(big*.6,.075),(0,.085)],'headlight',20,'Y',c=(x,yf,zf))
    zr=(S[0][2]+S[0][3])/2+.03
    for s in(-1,1): b.box((s*(S[0][6]-.20),yr-.015,zr),(.30,.05,.11),'taillight',bev=.02); b.box((s*(S[0][6]-.20),yr-.005,zr),(.34,.05,.15),'chrome',bev=.02)
    g=S[-1][6]-big*2-.14
    b.box((0,yf+.0,zf),(g*2,.05,.20),'dark',bev=.01)
    for i in range(7): b.box((0,yf+.03,zf-.085+i*.0283),(g*2,.02,.008),'chrome')
def deco(c,F):
    d=c['deco']; S=c['st']; yf=S[-1][0]; yr=S[0][0]; k=c['cab']; out=[]
    b=MB(); lights(b,None,c,F)
    ww=lambda y:float(F[5](y)); zc=lambda y:float(F[3](y))
    wf,wr,tx,rf,rr=c['wheels']
    # bas de caisse : pots lateraux + pointes
    for s in(-1,1):
        zb=float(F[0](0))+.03
        b.tube([(s*(ww(0)-.05),wf-rf-.18,zb+.02),(s*(ww(0)+.05),wf-rf-.3,zb+.02),(s*(ww(0)+.05),wr+rr+.32,zb+.02),(s*(ww(0)+.13),wr+rr+.16,zb+.05)],.05,'chrome',n=12)
    fb=MB(); rb=MB()
    zb=S[-1][1]; W=S[-1][6]
    if d in DECO: out+=DECO[d](c,b,fb,rb,k,yf,yr,ww,zc)
    elif d in('muscle','monster'):
        # lame de chasse-victimes en V
        z0=zb-(.14 if d=='muscle' else .35); H=.42 if d=='muscle' else .62
        for s in(-1,1):
            A=Vector((0,yf+.62,z0));B=Vector((s*(W+.12),yf+.16,z0)); up=Vector((0,-.10,H)); n=8;vs=[];fs=[]
            for i in range(n+1):
                p=A.lerp(B,i/n)
                for j in range(5): t=j/4; vs.append(p+up*t+Vector((0,-.16*math.sin(t*math.pi)+.05*t,0)))
            for i in range(n):
                for j in range(4): a=i*5+j; fs.append([a,a+5,a+6,a+1])
            tmp=MB(); tmp.add(vs,fs,'metal'); o=tmp.obj('tmp'); mod(o,'SOLIDIFY',thickness=.025); apply(o)
            fb.add([v.co for v in o.data.vertices],[list(p.vertices) for p in o.data.polygons],'metal',False); bpy.data.objects.remove(o)
            for i in range(7):
                p=A.lerp(B,(i+.4)/7.2)+up*.93; q=(B-A).normalized().cross(Vector((0,0,1)))*(1 if s<0 else -1); q=q if q.y>0 else -q
                fb.cyl(p-q*.03,p+q*.2+Vector((0,0,.03)),.030,'bone' if d=='monster' else 'chrome',r2=.001,n=8)
            fb.cyl((s*.5,yf-.1,zb+.12),(s*.42,yf+.33,zb+.06),.035,'dark')
    else:
        pts=[(x*W*1.04,yf+.16-.20*abs(x)**3,zb+.10) for x in np.linspace(-1,1,17)]
        fb.tube(pts,.085 if d!='bumper' else .16,'chrome' if d!='bumper' else 'rubber',n=12)
        for s in(-1,1): fb.cyl((s*.4,yf-.1,zb+.1),(s*.4,yf+.16,zb+.1),.04,'dark')
        for i in range(9):
            x=(i-4)/4*.92; fb.cyl((x*W,yf+.20-.2*abs(x)**3,zb+.10),(x*W*1.05,yf+.45-.2*abs(x)**3,zb+.12),.032,'metal',r2=.001,n=8)
    W=S[0][6]; zb=S[0][1]
    rb.tube([(x*W*1.04,yr-.14+.18*abs(x)**3,zb+.08) for x in np.linspace(-1,1,17)],.075 if d!='bumper' else .16,'chrome' if d!='bumper' else 'rubber',n=12)
    for s in(-1,1): rb.cyl((s*.4,yr+.1,zb+.08),(s*.4,yr-.14,zb+.08),.04,'dark'); 
    # calandre moteur + compresseur
    if d in('muscle','clown','monster'):
        y=(k['y0']+yf)/2+.12; z=zc(y)
        e=MB()
        e.box((0,y,z+.06),(.44,.62,.16),'metal',bev=.02); e.box((0,y,z+.22),(.30,.56,.20),'chrome',bev=.05)
        for i in range(6): e.box((0,y-.22+i*.088,z+.24),(.325,.018,.19),'metal',bev=.006)
        e.box((0,y,z+.37),(.24,.42,.07),'dark',bev=.015); e.box((0,y+.03,z+.47),(.34,.46,.15),'chrome',bev=.05)
        for i in(-1,0,1): e.lathe([(.040,.02),(.052,.03),(.044,.02)],'dark',14,'Y',c=(i*.095,y+.235,z+.48)); e.cyl((i*.095,y+.2,z+.48),(i*.095,y+.268,z+.48),.040,'red',n=14)
        e.cyl((0,y+.36,z+.23),(0,y+.40,z+.23),.10,'metal',n=24); e.cyl((0,y+.36,z+.02),(0,y+.40,z+.02),.07,'metal',n=24); e.box((.085,y+.38,z+.12),(.012,.03,.22),'dark'); e.box((-.085,y+.38,z+.12),(.012,.03,.22),'dark')
        for s in(-1,1):
            for i in range(4):
                yy=y-.21+i*.14; e.tube([(s*.2,yy,z+.04),(s*.34,yy,z+.14),(s*.42,yy-.04,z+.30),(s*.44,yy-.12,z+.42)],.030,'chrome',n=10)
        o=e.obj('engine'); autosmooth(o,40); out.append(o)
    if d=='muscle':
        for s in(-1,1): b.box((s*.55,yr+.28,1.10),(.03,.16,.24),'dark',bev=.008)
        b.box((0,yr+.24,1.24),(1.72,.34,.035),'paint2',R=rot('X',8),bev=.014)
        for s in(-1,1): b.box((s*.87,yr+.24,1.25),(.03,.42,.18),'paint2',bev=.01)
    if d=='hearse':
        zr=k['zr']
        for s in(-1,1):
            b.tube([(s*.6,-.2,zr+.02),(s*.6,-.3,zr+.14),(s*.6,-2.2,zr+.14),(s*.6,-2.3,zr+.0)],.02,'chrome')
            for i in range(9): y=.1-i*.33; b.cyl((s*.68,y,zr-.01),(s*.72,y,zr+.16),.022,'gold',r2=.001,n=6)
        # cercueil sur le toit
        P=[(-.18,-2.1),(.18,-2.1),(.34,-.95),(.22,-.45),(-.22,-.45),(-.34,-.95)]
        for zz,h,sc,m in((zr+.10,.24,1,'wood'),(zr+.34,.05,1.06,'wood')):
            b.add([(x*sc,(y+1.2)*sc-1.2,zz) for x,y in P]+[(x*sc,(y+1.2)*sc-1.2,zz+h) for x,y in P],[[5,4,3,2,1,0],[6,7,8,9,10,11]]+[[i,(i+1)%6,6+(i+1)%6,6+i] for i in range(6)],m,False)
        b.box((0,-1.2,zr+.40),(.06,.9,.025),'gold'); b.box((0,-.95,zr+.40),(.32,.06,.025),'gold')
        b.lathe([(.0,.0),(.04,.02),(.015,.06),(.05,.12),(0,.24)],'chrome',12,c=(0,yf-.25,zc(yf-.25)))
    if d=='icecream':
        zr=k['zr']
        b.lathe([(.02,0),(.08,.05),(.26,.62),(.30,.64),(.30,.70)],'wood',24,c=(0,-.7,zr-.02))
        for i in range(4): r=.34*(1-i*.23); b.lathe([(r*.6,0),(r,.10),(r*.85,.2),(r*.4,.24)],'pink' if i%2==0 else 'white',24,c=(.02*i,-.7,zr+.64+i*.17))
        b.sph((.06,-.7,zr+1.36),.085,'red',14)
        for s in(-1,1): b.lathe([(.0,0),(.06,.0),(.05,.1),(.16,.32),(.17,.32),(.05,.08)],'metal',18,'Y',c=(s*.5,.55,zr+.12))
        for s in(-1,1):
            for i in range(8): b.box((s*1.10,.0-i*.25,1.98),(.36,.25,.02),'canvas_r' if i%2 else 'canvas_w',R=rot('Y',s*28))
            b.box((s*1.0,-.88,1.24),(.22,1.95,.04),'wood',bev=.01)
    if d=='bumper':
        n=40; L=[]
        for i in range(n):
            a=2*math.pi*i/n; cx,sy=math.cos(a),math.sin(a); L.append((1.16*abs(cx)**.7*np.sign(cx),1.90*abs(sy)**.7*np.sign(sy),.44))
        fb.tube(L,.115,'rubber',n=12,closed=True); fb.tube([(x*1.055,y*1.035,.44) for x,y,_ in L],.022,'neon2',n=8,closed=True)
        b.cyl((0,-1.25,1.0),(0,-1.45,3.1),.022,'chrome'); b.tube([(0,-1.45,3.1),(0,-1.2,3.28),(0,-.95,3.2)],.018,'metal'); b.sph((0,-1.45,3.1),.05,'neon',10)
        for s in(-1,1):
            for i in range(3): b.sph((s*1.02,.7-i*.6,.76),.05,'bulb',10)
    if d=='monster':
        for s in(-1,1):
            for y in(wf,wr): b.cyl((s*.3,y*.8,1.0),(s*.82,y,.70),.045,'yellow'); b.cyl((s*.5,y*.75,1.25),(s*.62,y,.72),.05,'chrome')
        for y in(wf,wr): b.cyl((-.95,y,.68),(.95,y,.68),.075,'dark'); b.sph((0,y,.68),.17,'dark',14)
        b.box((0,0,.82),(.7,3.8,.12),'dark',bev=.02)
        b.tube([(-.8,-1.0,1.5),(-.72,-1.0,2.3),(.72,-1.0,2.3),(.8,-1.0,1.5)],.04,'chrome')
        for i in range(4): x=-.48+.32*i; b.cyl((x,-1.03,2.4),(x,-.93,2.4),.105,'dark'); b.cyl((x,-.935,2.4),(x,-.92,2.4),.09,'headlight')
        # barbe a papa geante dans la benne
        rng=np.random.default_rng(3)
        for i in range(26):
            p=rng.normal(size=3); p/=np.linalg.norm(p); b.sph((p[0]*.42,-1.75+p[1]*.42,2.45+p[2]*.5),.30,'pink',10)
        b.cyl((0,-1.75,1.2),(0,-1.75,2.2),.05,'white')
    if d=='clown':
        b.sph((0,yf+.10,S[-1][3]+.10),.17,'red',20)
        for s in(-1,1):
            for i in range(3): b.sph((s*(.62+.02*i),-.45-.18*i,1.38-.16*i),.17,'green',12)
        kx=(.35,-1.7,.85); b.cyl(kx,(.35,-2.25,.95),.05,'gold'); 
        for i in range(4):
            a=i*90; R=rot('Y',a); b.box(Vector((.35,-2.28,.95))+R@Vector((0,0,.12)),(.05,.03,.2),'gold',R=R,bev=.01)
    # pointes de toit / flancs
    if d in('muscle','bumper','clown'):
        for s in(-1,1):
            for i in range(6): y=.35-i*.2; x=ww(y); z=float(F[1](y)); b.cyl((s*(x-.02),y,z),(s*(x+.13),y,z+.01),.024,'chrome',r2=.001,n=8)
    # bas de caisse neon
    for s in(-1,1): b.box((s*.6,(wf+wr)/2,float(F[0](0))-.015),(.03,wf-wr-2*rf-.3,.02),'neon')
    for q,n in((b,'deco'),(fb,'bumper_front'),(rb,'bumper_rear')): o=q.obj(n); autosmooth(o,40); out.append(o)
    return out
def build(name):
    reset(); c=CARS[name]; ys,sec,cs,F=loft(c); k=c['cab']; nj=sec.shape[1]-1
    wf,wr,tx,rf,rr=c['wheels']; yc=(ys[:-1]+ys[1:])/2; yF,yR=ys[-1],ys[0]
    reg={'shell':[],'hood':[],'trunk':[],'door_left':[],'door_right':[]}
    dy1=max(k['y1']+.35,k['y0']-1.35); topJ=cs[3]+2
    for i,y in enumerate(yc):
        for j in range(nj):
            for s in(1,-1):
                r='shell'; xm=(sec[i,j,0]+sec[i,j+1,0])/2
                if j>=topJ:
                    if y>k['y0']+.03 and y<yF-.18: r='hood'
                    elif y<k['y1']-.05 and y>yR+.12 and yR<k['y1']-.4: r='trunk'
                    elif k['y1']+.06<y<k['y0']-.03 and xm<k['w']*.90: r=None
                elif cs[1]+2<=j<cs[3]-1 and dy1<y<k['y0']-.05: r='door_right' if s>0 else 'door_left'
                if j>=cs[3] and k['y1']+.06<y<k['y0']-.03 and xm<k['w']*.88: r=None
                if r: reg[r].append((i,j,s))
    cut=[]
    for y,r in((wf,rf),(wr,rr)):
        for s in(-1,1):
            q=MB(); q.cyl((s*(tx-.34 if not c.get('haut') else .52),y,r),(s*2,y,r),r*(1.17 if c['wt']!='monster' or name=='barbapapa' else 1.12),'dark',n=40); cut.append(q.obj('cut'))
    parts=[]
    for n,f in reg.items():
        if len(f)<8: continue
        o=region_obj(ys,sec,f,n,.028,0 if n=='shell' else .007,'paint')
        if n=='shell':
            # bouchons avant/arriere
            bm=bmesh.new(); bm.from_mesh(o.data); 
            for yy in(yF,yR):
                e=[e for e in bm.edges if e.is_boundary and all(abs(v.co.y-yy)<1e-4 for v in e.verts)]
                if e: bmesh.ops.contextual_create(bm,geom=e)
            bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()
        if n in('shell','door_left','door_right'):
            src=o.data.copy(); n0=len(o.data.polygons)
            for att in range(6):
                boolcut(o,cut); me=apply(o).data
                ok=len(me.polygons)>n0*1.15
                if ok or n!='shell': break
                # le solveur exact a perdu la coque : on decale tres peu les decoupes et on recommence
                print(name,'boolean retry',att,len(me.polygons),n0)
                o.data=src.copy(); mod(o,'SOLIDIFY',thickness=.028,offset=-1); apply(o)
                for q in cut: q.location=(0,.0037*(att+1),.0021*(att+1)); q.rotation_euler=(0,0,0)
                bpy.context.view_layer.update()
                if att==5: raise SystemExit('coque perdue '+name)
        finish(o); parts.append(o)
    for q in cut: bpy.data.objects.remove(q)
    # elargisseurs d'ailes + passages de roues
    b=MB()
    for y,r,w in((wf,rf,c['w'][0]),(wr,rr,c['w'][1])):
        for s in(-1,1):
            x=c.get('haut') or float(F[5](y))
            b.lathe([(r*1.17,s*(tx-.36)),(r*1.17,s*(x-.02))],'black',24,'X',c=(0,y,r),arc=1)
            A=np.linspace(math.radians(-4),math.radians(184),25); vs=[];fs=[]
            pr=[(1.15,-.10),(1.15,.05),(1.18,.075),(1.24,.06),(1.29,-.04)]
            for a in A:
                for q,dx in pr: vs.append((s*(x+dx),y+math.cos(a)*r*q,r+math.sin(a)*r*q))
            for i in range(24):
                for j in range(4): t=i*5+j; fs.append([t,t+5,t+6,t+1])
            b.add(vs,fs,'paint2')
    o=b.obj('arches'); autosmooth(o,50); parts.append(o)
    parts+=greenhouse(c,F)+interior(c)+[driver(c)]+deco(c,F)
    w=wheel(c['wt'],rf,c['w'][0]); w.name='wheel_front'; w2=wheel(c['wt'],rr,c['w'][1]); w2.name='wheel_rear'
    print(name,sum(len(p.data.loop_triangles) or len(p.data.polygons) for p in parts if p.data),'polys')
    return c,parts,[w,w2]
OUT=os.path.join(os.path.dirname(__file__),'../jeu/assets/cars'); os.makedirs(OUT,exist_ok=True)
import json as _j
_j.dump({n:dict(wheels=c['wheels'],w=c['w'],y=[c['st'][0][0],c['st'][-1][0]],hw=max(s[6] for s in c['st']),zb=min(s[1] for s in c['st']),zs=max(s[3] for s in c['st']),cab=[c['cab']['y0'],c['cab']['y1'],c['cab']['ry0'],c['cab']['ry1'],c['cab']['w'],c['cab']['rw'],c['cab']['zr']],**({'boite':c['boite']} if 'boite' in c else {})) for n,c in CARS.items()},open(OUT+'/cars.json','w'))
names=sys.argv[1].split(',') if len(sys.argv)>1 else list(CARS)
for n in ([] if names==['json'] else names):
    c,parts,(w,w2)=build(n); export(f'{OUT}/{n}.glb')
    if '--render' in sys.argv:
        wf,wr,tx,rf,rr=c['wheels']
        for o,y,r in((w,wf,rf),(w2,wr,rr)):
            for s in(1,-1):
                q=bpy.data.objects.new('i',o.data); q.location=(s*tx,y,r); q.rotation_euler=(0,0,0 if s>0 else math.pi); bpy.context.collection.objects.link(q)
            o.hide_render=True
        g=MB(); g.box((0,0,-.05),(30,30,.1),'concrete'); g.obj('ground')
        for m in bpy.data.materials:
            if m.name=='glass': m.node_tree.nodes; b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Alpha'].default_value=.35
        render(APERCU+f'/r_{n}.png',cam=(4.2,6.2,2.4),tgt=(0,.1,.7),res=(800,450),samples=16)
        if c['deco'] in DECO: render(APERCU+f'/r_{n}2.png',cam=(-5.6,-6.4,3.0),tgt=(0,-.2,1.2),lens=40,res=(800,450),samples=16)
