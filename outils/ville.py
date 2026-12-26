"""Plan de Neo-Boucherie (circuit 2) : circuit a etages, rues, immeubles, objets. Ecrit assets/ville/layout.json, height.bin, walk.bin, pont.bin et tex/splat_ville.png"""
import numpy as np, json, os, math, tempfile
from PIL import Image, ImageDraw
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets'); os.makedirs(D+'/ville',exist_ok=True); rng=np.random.default_rng(2099)
# x, z, hauteur de la chaussee
P=[(4,150,0),(-40,150,0),(-86,149,0),(-128,140,0),(-153,114,0),(-160,78,0),(-159,40,0),(-148,4,0),(-120,-21,0),(-82,-31,0),(-40,-32,0),(4,-32,0),(48,-32,0),(92,-35,0),(130,-48,0),(153,-76,0),(154,-110,0),(136,-140,0),(104,-155,0),(66,-157,0),(28,-157,0),(-4,-150,.4),(-24,-128,2.6),(-24,-98,6.2),(-8,-68,8.8),(8,-40,9.4),(16,-10,9.4),(27,18,9.2),(41,46,7.4),(57,72,1.6),(76,96,0),(88,122,0),(72,145,0),(40,150,0)]
def crom(P,step=2.0):
    P=np.array(P,float); n=len(P); out=[]
    for i in range(n):
        a,b,c,d=P[i-1],P[i],P[(i+1)%n],P[(i+2)%n]; t0=0; t1=t0+np.linalg.norm(b-a)**.5; t2=t1+np.linalg.norm(c-b)**.5; t3=t2+np.linalg.norm(d-c)**.5
        for t in np.linspace(t1,t2,60,endpoint=False):
            A1=(t1-t)/(t1-t0)*a+(t-t0)/(t1-t0)*b;A2=(t2-t)/(t2-t1)*b+(t-t1)/(t2-t1)*c;A3=(t3-t)/(t3-t2)*c+(t-t2)/(t3-t2)*d
            B1=(t2-t)/(t2-t0)*A1+(t-t0)/(t2-t0)*A2;B2=(t3-t)/(t3-t1)*A2+(t-t1)/(t3-t1)*A3; out.append((t2-t)/(t2-t1)*B1+(t-t1)/(t2-t1)*B2)
    o=np.array(out+[out[0]]); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(o[:,:2],axis=0),axis=1))]); m=int(L[-1]/step); s=np.linspace(0,L[-1],m,endpoint=False)
    return np.stack([np.interp(s,L,o[:,k]) for k in range(3)],1),L[-1]
T3,LEN=crom(P); n=len(T3); S=440; HW=7.0
def idx(x,z,lo=0,hi=1): a,b=int(lo*n),int(hi*n); return a+int(np.argmin(np.hypot(T3[a:b,0]-x,T3[a:b,1]-z)))
Y=np.maximum(T3[:,2],0); Y[Y<.03]=0
# pont : de la rampe au saut ; tube antigravite ; vide a sauter ; rampe de reception ; canal
i_p0=idx(2,-153,.6); i_t0=idx(-14,-79,.6); i_t1=idx(18,-4,.6); i_p1=idx(31,26,.6); i_r0=idx(40,44,.6); i_r1=idx(58,74,.6)
k=np.arange(n); Y[(k>=i_t0-4)&(k<=i_p1)]=np.maximum(Y[(k>=i_t0-4)&(k<=i_p1)],0)
y1=Y[i_p1]; Y[i_p1:i_r0+1]=np.interp(k[i_p1:i_r0+1],[i_p1,i_r0],[y1,5.6]); Y[i_r0:i_r1+1]=5.6*(1-np.clip((k[i_r0:i_r1+1]-i_r0)/(i_r1-i_r0),0,1)); Y[i_r1:]=0; Y[:i_p0]=0
u=np.clip((k-(i_p1-5))/5.,0,1); Y[i_p1-5:i_p1+1]+=(1.1*u**1.4)[i_p1-5:i_p1+1] # tremplin au bout du pont
i_c0,i_c1,i_c2=idx(84,-156,.3,.62),idx(66.6,-157,.3,.62),idx(40.2,-157,.3,.66); u=(k[i_c0:i_c1+1]-i_c0)/(i_c1-i_c0); Y[i_c0:i_c1+1]=3.0*u**1.3; Y[i_c1:i_c2+1]=np.linspace(3.0,0,i_c2-i_c1+1) # tremplin du canal
T=T3[:,:2].copy(); print('circuit',round(LEN),'m',n,'points ; pont',i_p0,i_p1,'tube',i_t0,i_t1,'reception',i_r0,i_r1,'haut',Y.max().round(1),'pente max',round(float(np.abs(np.diff(Y[i_p0:i_p1])).max()/2),3))
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def noise(m,sc,seed):
    r=np.random.default_rng(seed).normal(size=(m,m)); f=np.fft.fft2(r); q=np.hypot(np.fft.fftfreq(m)[:,None],np.fft.fftfreq(m)[None])*m; o=np.fft.ifft2(f*np.exp(-(q*sc)**2/2)).real; return (o-o.mean())/o.std()
sol=np.ones(n,bool); sol[i_p0+14:i_r0]=False # points ou la chaussee touche le sol
def dtrack(X,Z,sel=None):
    d=np.full(X.shape,1e9)
    for p in (T if sel is None else T[sel]): d=np.minimum(d,np.hypot(X-p[0],Z-p[1]))
    return d
CAN=(40,64,-200,-128) # canal toxique x0 x1 z0 z1
N=221; ax=np.linspace(-220,220,N); X,Z=np.meshgrid(ax,ax)
H=np.zeros((N,N)); H-=6.6*((X>=CAN[0])&(X<=CAN[1])&(Z<=CAN[3])&(Z>=CAN[2])); H.astype('<f4').tofile(D+'/ville/height.bin')
# rues pietonnes et places : x0 z0 x1 z1 demi-largeur
AL=[(-60,-4,-60,140,6.5),(-150,70,-18,70,6.5),(-18,70,44,58,7),(100,-30,100,104,6),(-100,-24,-100,66,4.5),(66,-34,66,28,5),(66,-96,66,-34,5),(-18,70,-18,140,5),(-18,-20,-18,66,4.5),(-120,-24,-120,-110,5),(-120,-110,-30,-104,5),(100,40,150,40,5),(66,20,100,20,5)]
PL=[(-60,-31,27),(-18,70,17),(-60,70,12),(100,40,13),(-120,-104,15),(100,-90,16),(-100,66,10)]
def seg(a,b,c,d,X,Z):
    v=np.array([c-a,d-b],float); t=np.clip(((X-a)*v[0]+(Z-b)*v[1])/(v@v),0,1); return np.hypot(X-a-t*v[0],Z-b-t*v[1])
def dplace(X,Z):
    d=np.full(X.shape,1e9)
    for a in AL: d=np.minimum(d,seg(*a[:4],X,Z)-a[4])
    for x,z,r in PL: d=np.minimum(d,np.hypot(X-x,Z-z)-r)
    return d
AL.append((100,-90,100,-35,5)); AL.append((66,-90,100,-90,5))
# sol : R chaussee, G trottoir et places, B grille metallique, A flaques
M=1024; a2=(np.arange(M)+.5)/M*S-S/2; X2,Z2=np.meshgrid(a2,a2); dr=dtrack(X2,Z2,sol); road=1-smooth(HW+.05,HW+.35,dr); sousp=1-smooth(HW+1,HW+2,dtrack(X2,Z2,~sol))
rues=1-smooth(3.0,3.3,np.minimum(np.minimum(seg(100,-30,100,104,X2,Z2),seg(100,40,150,40,X2,Z2)),seg(-120,-24,-120,-110,X2,Z2))); road=np.maximum(road,rues); road*=~((X2>CAN[0]-1)&(X2<CAN[1]+1)&(Z2<CAN[3]))
met=np.clip((np.hypot(X2+60,Z2+31)<24)*(dr>HW+.4)*1.+(np.hypot(X2+18,Z2-70)<13)*1.+sousp*.0,0,1); pud=smooth(.35,1.15,noise(M,.012,21)*.8+noise(M,.004,22)*.35+.30*road+.25)
Image.fromarray((np.stack([road,1-road,met,pud],-1)*255).astype('u1')).save(D+'/tex/splat_ville.png')
# occupation, 1 m
gx,gz=np.meshgrid(np.arange(S)+.5-S/2,np.arange(S)+.5-S/2); dt=dtrack(gx,gz,sol); dv=dtrack(gx,gz,~sol); dp=dplace(gx,gz)
TRO=5.2; libre=(dt>HW+TRO)&(dv>HW+3.0)&(dp>.2)&~((gx>CAN[0]-7)&(gx<CAN[1]+7)&(gz<CAN[3]+7)); bord=np.maximum(np.abs(gx),np.abs(gz)); libre&=bord<206
occ=~libre # interdit aux immeubles
bat=np.zeros((S,S),bool)
B=[] # x z rot l p h style graine vitrine
def rect(x,z,a,w,d,marge=0.):
    c,s=math.cos(a),math.sin(a); r=math.hypot(w,d)/2+marge+1; i0,i1=int(max(0,z-r+S/2)),int(min(S,z+r+S/2+1)); j0,j1=int(max(0,x-r+S/2)),int(min(S,x+r+S/2+1))
    qx,qz=gx[i0:i1,j0:j1]-x,gz[i0:i1,j0:j1]-z; u=qx*c-qz*s; v=qx*s+qz*c; return (slice(i0,i1),slice(j0,j1)),(np.abs(u)<w/2+marge)&(np.abs(v)<d/2+marge)
def tente(x,z,a,w,d,h,vit,st=None):
    if abs(x)>204 or abs(z)>204: return False
    sl,m=rect(x,z,a,w,d,.35)
    if (occ[sl]&m).any(): return False
    sl,m=rect(x,z,a,w,d,.0); occ[sl]|=m; bat[sl]|=m; B.append([round(float(x),2),round(float(z),2),round(math.degrees(a),2),round(float(w),1),round(float(d),1),round(float(h),1),int(rng.integers(5)) if st is None else st,round(float(rng.random()),4),int(vit)]); return True
def facade(px,pz,tx,tz,dist,vit,hlo,hhi):
    """immeuble dont la facade (cote local -z) regarde la rue"""
    a=math.atan2(-tz,tx)
    for w in (rng.uniform(17,24),rng.uniform(13,17),10.5,7.5):
        for d in (rng.uniform(15,22),12.,8.):
            nx,nz=-tz,tx; x,z=px+nx*(dist+d/2),pz+nz*(dist+d/2)
            # rotation : axe local -z tourne vers la rue
            if tente(x,z,math.atan2(-nx,-nz)+math.pi,w,d,rng.uniform(hlo,hhi)*(1 if w>12 else .75),vit): return w
    return 0
for z in(-110.8,42.8): print('tunnel du tram',tente(66,z,math.pi if z<0 else 0,11,18,34,0,3)) # le tram sort de ces deux immeubles
for i in range(0,n): # premier rang, le long du circuit
    if not sol[i]: continue
    t=T[(i+1)%n]-T[i-1]; t/=np.linalg.norm(t)
    for s in(-1,1): facade(T[i][0],T[i][1],t[0]*s,t[1]*s,HW+TRO+.3,1,16,52)
for a in AL:
    L=math.hypot(a[2]-a[0],a[3]-a[1]); t=((a[2]-a[0])/L,(a[3]-a[1])/L)
    for q in np.arange(2,L-2,1.5):
        for s in(-1,1): facade(a[0]+t[0]*q,a[1]+t[1]*q,t[0]*s,t[1]*s,a[4]+.6,1,14,40)
for q in range(9000): # remplissage : tours
    x,z=rng.uniform(-204,204,2); w,d=rng.uniform(13,27,2)*(1 if q<5000 else .6); j=int(np.argmin(np.hypot(T[:,0]-x,T[:,1]-z))); t=T[(j+1)%n]-T[j-1]; tente(x,z,math.atan2(-t[1],t[0]),w,d,rng.uniform(38,105),0)
print(len(B),'immeubles, dont',sum(b[8] for b in B),'avec vitrine')
# lointain : silhouettes hors du terrain
LO=[]
for q in range(900):
    r=rng.uniform(232,470); a=rng.uniform(0,2*math.pi); x,z=r*math.cos(a),r*math.sin(a)
    if max(abs(x),abs(z))<222 or any(math.hypot(x-b[0],z-b[1])<(w0+b[3])*.62 for b in LO for w0 in(28,)): continue
    w=rng.uniform(22,46); LO.append([round(x,1),round(z,1),round(rng.uniform(0,90),1),round(w,1),round(rng.uniform(20,42),1),round(float(rng.uniform(45,130)+rng.random()**3*150),1),int(rng.integers(5)),round(float(rng.random()),4),0])
print(len(LO),'silhouettes')
# objets
O=[]; libre2=~bat&(bord<185)&~((gx>CAN[0]-1)&(gx<CAN[1]+1)&(gz<CAN[3]+1)); pris=~libre2
def put(nm,x,z,r=0,s=1.0): O.append([nm,round(float(x),2),round(float(z),2),round(float(r),1),s])
def mark(x,z,r): pris[(np.hypot(gx-x,gz-z)<r)]=True
def dgrid(x,z): return float(np.min(np.hypot(T[sol][:,0]-x,T[sol][:,1]-z)))
def free(x,z,r,dmin=0):
    if dgrid(x,z)<HW+dmin: return False
    i0,i1,j0,j1=int(z-r+S/2),int(z+r+S/2)+1,int(x-r+S/2),int(x+r+S/2)+1; return i0>=0 and j0>=0 and i1<=S and j1<=S and not pris[i0:i1,j0:j1].any()
ROB=(-60,-31.6); [mark(ROB[0],ROB[1]+s*10.6,3.6) for s in(-1,1)]
piliers=[]
for i in range(i_p0+16,i_p1,11):
    if Y[i]>2.2 and dgrid(*T[i])>HW+2.6: piliers.append(i); mark(T[i][0],T[i][1],1.6)
piliers.append(i_p1-1) if dgrid(*T[i_p1-1])>HW+2 else None
tr=lambda i:(lambda t:t/np.linalg.norm(t))(T[(i+1)%n]-T[i-1])
K=['echoppe_ramen','echoppe_organes','echoppe_bras','echoppe_cerveaux']; ke=0
def stand(x,z,r,dmin=1.6):
    global ke
    if free(x,z,2.7,dmin+1.8): put(K[ke%4],x,z,r); ke+=1; mark(x,z,3.3); return True
for i in range(idx(-150,120),idx(-150,8)): # marche de nuit : echoppes des deux cotes de la rue ouest
    for s in(-1,1): t=tr(i); q=T[i]+np.array([-t[1],t[0]])*s*10.1; f=-np.array([-t[1],t[0]])*s; stand(q[0],q[1],math.degrees(math.atan2(-f[0],-f[1])),1.0)
for a in AL[:3]+AL[7:9]:
    L=math.hypot(a[2]-a[0],a[3]-a[1]); t=((a[2]-a[0])/L,(a[3]-a[1])/L)
    for q in np.arange(9,L-6,13):
        s=1 if int(q/13)%2 else -1; x,z=a[0]+t[0]*q-t[1]*s*(a[4]-1.6),a[1]+t[1]*q+t[0]*s*(a[4]-1.6); f=(t[1]*s,-t[0]*s); stand(x,z,math.degrees(math.atan2(-f[0],-f[1])),2)
def lamp(x,z,r):
    if free(x,z,.6,1.0): put('lampe_led',x,z,r); mark(x,z,.8); return True
for i in range(4,n,10):
    if sol[i]: t=tr(i); s=1 if (i//10)%2 else -1; q=T[i]+np.array([-t[1],t[0]])*s*8.7; f=-np.array([-t[1],t[0]])*s; lamp(q[0],q[1],math.degrees(math.atan2(-f[0],-f[1])))
for a in AL:
    L=math.hypot(a[2]-a[0],a[3]-a[1]); t=((a[2]-a[0])/L,(a[3]-a[1])/L)
    for q in np.arange(7,L-4,18): s=1 if int(q/18)%2 else -1; f=(t[1]*s,-t[0]*s); lamp(a[0]+t[0]*q-t[1]*s*(a[4]-.9),a[1]+t[1]*q+t[0]*s*(a[4]-.9),math.degrees(math.atan2(-f[0],-f[1])))
put('rampe_led',-60,96,0); mark(-60,96,4); put('rampe_led',-104,70,-90); mark(-104,70,4); put('rampe_led',100,8,0); mark(100,8,4); put('rampe_led',-120,-70,180); mark(-120,-70,4)
ANN=[-60,86.5] # anneau laser apres la rampe
def scatter(nm,cnt,fn,r,dmin=1.4,rotf=None):
    c=0
    for _ in range(cnt*40):
        x,z=fn()
        if abs(x)<183 and abs(z)<183 and free(x,z,r,dmin): put(nm,x,z,rng.uniform(0,360) if rotf is None else rotf(x,z)); mark(x,z,r+.1); c+=1
        if c>=cnt: break
def inplaza():
    if rng.random()<.72: a=AL[rng.integers(len(AL))]; t=rng.random(); s=rng.choice([-1,1])*a[4]*rng.uniform(.55,.95); L=math.hypot(a[2]-a[0],a[3]-a[1]); return a[0]+(a[2]-a[0])*t-(a[3]-a[1])/L*s,a[1]+(a[3]-a[1])*t+(a[2]-a[0])/L*s
    p=PL[rng.integers(len(PL))]; a=rng.uniform(0,6.28); q=p[2]*rng.uniform(.55,.95); return p[0]+q*math.cos(a),p[1]+q*math.sin(a)
IS=np.where(sol)[0]
def edge(lo=8.2,hi=11.6):
    def f(): i=int(rng.choice(IS)); t=tr(i); s=rng.choice([-1,1])*rng.uniform(lo,hi); return T[i][0]-t[1]*s,T[i][1]+t[0]*s
    return f
def versrue(x,z): i=int(np.argmin(np.hypot(T[:,0]-x,T[:,1]-z))); v=T[i]-np.array([x,z]); return math.degrees(math.atan2(-v[0],-v[1]))
scatter('distributeur',26,edge(11.2,11.7),.7,3.6,versrue); scatter('distributeur',14,inplaza,.8); scatter('scooter',30,edge(8.6,10.8),1.0,1.2); scatter('scooter',14,inplaza,1.0); scatter('sacs',34,edge(9.5,11.6),.8,2); scatter('sacs',26,inplaza,.8)
scatter('borne',60,edge(7.75,8.0),.3,.4); scatter('baril_tox',36,edge(8,10.5),.5,.9); scatter('baril_tox',16,inplaza,.5); scatter('batterie',18,inplaza,.6); scatter('batterie',14,edge(9,11),.6,1.6); scatter('robot_livreur',18,edge(8.4,11),.6,1.2); scatter('robot_livreur',14,inplaza,.6)
scatter('cabine',12,edge(10.8,11.4),.9,3,versrue); scatter('cone_led',34,edge(7.3,8.1),.3,.2); scatter('parasol',16,inplaza,1.0); scatter('caisse_led',30,inplaza,.7); scatter('caisse_led',16,edge(9,11.5),.7,2)
for j in range(8): # chicanes de police
    i=[40,118,176,232,300,352,388,560][j]%n
    if sol[i]:
        for q in range(4): w=T[(i+q)%n]; t=tr((i+q)%n); s=1 if j%2 else -1; x,z=w[0]-t[1]*8.4*s,w[1]+t[0]*8.4*s; (put('barriere_led',x,z,math.degrees(math.atan2(-t[1],t[0]))),mark(x,z,.8)) if free(x,z,.5,.6) else None
# cadeaux : x z y
CG=[]
for i in range(8,n,16):
    if i_t0-3<=i<=i_t1+3 or i_p1-2<=i<=i_r0+2: continue
    t=tr(i); s=rng.uniform(-4.3,4.3); 
    if CAN[0]-3<T[i][0]<CAN[1]+3 and T[i][1]<CAN[3]: CG.append([round(float(T[i][0]),2),round(float(T[i][1]),2),5.4]); continue
    CG.append([round(float(T[i][0]-t[1]*s),2),round(float(T[i][1]+t[0]*s),2),round(float(Y[i]),2)])
g=0
for _ in range(500):
    x,z=inplaza()
    if free(x,z,1.4,2): CG.append([round(float(x),2),round(float(z),2),0]); mark(x,z,1.5); g+=1
    if g>=30: break
CG+=[[-60,88,4.6],[-96,70,4.4]]
walk=libre2&(bord<183)
for i in piliers: walk&=np.hypot(gx-T[i][0],gz-T[i][1])>1.7
for o in O:
    if o[0].startswith('echoppe'): walk&=np.hypot(gx-o[1],gz-o[2])>2.0
for s in(-1,1): walk&=np.hypot(gx-ROB[0],gz-ROB[1]-s*10.6)>3.2
# tablier du pont : hauteur sur une grille de 1 m, -99 ailleurs
pont=np.full((S,S),-99.,'f4'); best=np.full((S,S),1e9)
haut=np.zeros((S,S),bool)
for i in list(range(i_p0,i_p1+1))+list(range(i_r0,i_r1+1))+list(range(i_c0,i_c1+1)):
    t=tr(i); q=(gx-T[i][0])*t[0]+(gz-T[i][1])*t[1]; d=np.hypot(gx-T[i][0],gz-T[i][1]); j=min(i+1,n-1); m=(d<HW+.9)&(d<best); pont[m]=(Y[i]+(Y[j]-Y[i])*np.clip(q/2,-1,1))[m]; best[m]=d[m]
    if Y[i]>2.4 and not i_t0-3<=i<=i_t1+2 and not i_p1-9<=i<=i_r0+2: haut|=d<5.8 # passants sur le pont, sauf dans le tube et au saut
(walk.astype('u1')+2*haut.astype('u1')).astype('u1').tofile(D+'/ville/walk.bin')
pont.astype('<f4').tofile(D+'/ville/pont.bin')
# ce qui arrete la pluie, 1 m : toits, tablier, tube, echoppes
toit=np.where((gx>CAN[0])&(gx<CAN[1])&(gz<CAN[3]),-3.2,0.).astype('f4')
for b in B: sl,m=rect(b[0],b[1],math.radians(b[2]),b[3],b[4]); toit[sl]=np.where(m,np.maximum(toit[sl],b[5]),toit[sl])
for o in O:
    if o[0].startswith('echoppe'): sl,m=rect(o[1],o[2],math.radians(o[3]),5.7,3.4); toit[sl]=np.where(m,3.4,toit[sl])
toit=np.maximum(toit,pont)
for i in range(i_t0+3,i_t1-2): m=np.hypot(gx-T[i][0],gz-T[i][1])<7; toit[m]=np.maximum(toit[m],Y[i]+14.2)
toit.astype('<f2').tofile(D+'/ville/toit.bin')
cps=[0,idx(-160,60),idx(-104,-27),idx(118,-43),idx(-14,-141,.6),idx(80,103,.6)]; print('reperes',cps)
def zone(x0,x1,z,lo=0): q=[i for i in range(int(lo*n),n) if x0<=T[i][0]<=x1 and abs(T[i][1]-z)<14 and sol[i]]; return [min(q),max(q)]
json.dump(dict(track=[[round(float(x),2),round(float(y),2),round(float(z),2)] for (x,z),y in zip(T,Y)],half_width=HW,objects=O,gifts=CG,checkpoints=cps,alleys=[a[:5] for a in AL],plazas=PL,immeubles=B,lointain=LO,pont=[i_p0,i_p1],tube=[i_t0,i_t1],reception=[i_r0,i_r1],saut=[i_c0,i_c1,i_c2],turbo=[[idx(-24,150),2.2],[idx(-159,56),-2.4],[idx(-104,-27),0],[idx(28,-32,0,.5),-2.5],[idx(101,-155,.3,.62),0],[i_p1-15,0]],piliers=piliers,canal=CAN,sol=[int(q) for q in sol],robot=ROB,anneau=ANN,tram=[66,-96,28]),open(D+'/ville/layout.json','w'))
print(len(O),'objets',len(CG),'cadeaux',{q:sum(o[0]==q for o in O) for q in sorted({o[0] for o in O})}, 'marchable',round(walk.mean(),2))
im=np.zeros((M,M,3),'f4')+[.10,.11,.15]; im=np.where(road[...,None]>.5,[.24,.25,.30],im); u=np.clip(((X2+220)).astype(int),0,439); v=np.clip(((Z2+220)).astype(int),0,439); im=np.where(bat[v,u][...,None],[.36,.30,.46],im); im=np.where((pont[v,u]>-50)[...,None],[.1,.55,.6],im); im=np.where(((X2>CAN[0])&(X2<CAN[1])&(Z2<CAN[3]))[...,None],[.1,.5,.1],im)
q=Image.fromarray((np.clip(im,0,1)*255).astype('u1')); dr_=ImageDraw.Draw(q); f=lambda x,z:((x+220)/440*M,(z+220)/440*M)
for o in O: a,b=f(o[1],o[2]); c=(255,200,40) if 'echoppe' in o[0] else (255,255,200) if o[0]=='lampe_led' else (0,255,255) if 'rampe' in o[0] else (200,120,255); w=3 if 'echoppe' in o[0] else 1; dr_.rectangle([a-w,b-w,a+w,b+w],fill=c)
for b in B:
    if b[8]: a=math.radians(b[2]); fx,fz=b[0]-math.sin(a)*b[4]/2,b[1]-math.cos(a)*b[4]/2; u,v=f(fx,fz); dr_.ellipse([u-2,v-2,u+2,v+2],fill=(255,60,160))
for i,c in enumerate(cps): dr_.text(f(*T[c]),'CP%d'%i,fill=(0,255,0))
for nm,i in(('pont0',i_p0),('tube0',i_t0),('tube1',i_t1),('saut',i_p1),('rec0',i_r0),('rec1',i_r1),('tremplin',i_c0)): dr_.text(f(*T[i]),nm,fill=(255,255,255))
a,b=f(*ROB); dr_.ellipse([a-14,b-14,a+14,b+14],outline=(255,0,0)); q.save(tempfile.gettempdir()+'/plan_ville.png')
