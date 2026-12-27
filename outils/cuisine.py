"""Plan de la cuisine geante (circuit 3) : un metre du jeu = un centimetre de cuisine. Plan de travail en anneau autour d'un vide de 85 m, billot au milieu.
Ecrit assets/cuisine/layout.json, height.bin, walk.bin, pont.bin et tex/splat_cuisine.png"""
import numpy as np, json, os, math, tempfile
from PIL import Image, ImageDraw
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets'); os.makedirs(D+'/cuisine',exist_ok=True); rng=np.random.default_rng(1802)
S=440; HW=7.0; R=104. # demi-cote du vide
BIL=(-24,64,-42,50); HB=6.0 # billot : x0 x1 z0 z1, hauteur
EV=(-17,9,-184,-114); FE=-13. # evier : x0 x1 z0 z1, fond
FR=(128,184,-96,-42) # frigo
PLQ=[(-142,50,20),(-148,-34,22),(-170,8,15),(-122,6,14)] # plaques : x z rayon ; la route passe sur les deux premieres
CHEF=(-62,2)
# x, z, hauteur de la chaussee
P=[(4,150,0),(-40,152,0),(-84,148,0),(-120,138,0),(-141,114,0),(-146,82,0),(-141,50,0),(-145,8,0),(-149,-34,0),(-148,-74,0),(-141,-110,0),(-118,-138,0),(-84,-148,0),(-46,-150,0),(-4,-150,0),(40,-150,0),(80,-149,0),(116,-146,0),(143,-130,0),(153,-104,0),(153,-70,0),(152,-42,0),(140,-20,0),(114,-14,0),(84,-14,3),(58,-13,6),(33,-9,6),(16,6,6),(15,25,6),(30,41,6),(48,55,7.4),(64,74,7.4),(75,97,3),(79,122,0),(66,142,0),(38,150,0)]
def crom(P,step=2.0):
    P=np.array(P,float); n=len(P); out=[]
    for i in range(n):
        a,b,c,d=P[i-1],P[i],P[(i+1)%n],P[(i+2)%n]; t0=0; t1=t0+np.linalg.norm(b-a)**.5; t2=t1+np.linalg.norm(c-b)**.5; t3=t2+np.linalg.norm(d-c)**.5
        for t in np.linspace(t1,t2,60,endpoint=False):
            A1=(t1-t)/(t1-t0)*a+(t-t0)/(t1-t0)*b;A2=(t2-t)/(t2-t1)*b+(t-t1)/(t2-t1)*c;A3=(t3-t)/(t3-t2)*c+(t-t2)/(t3-t2)*d
            B1=(t2-t)/(t2-t0)*A1+(t-t0)/(t2-t0)*A2;B2=(t3-t)/(t3-t1)*A2+(t-t1)/(t3-t1)*A3; out.append((t2-t)/(t2-t1)*B1+(t-t1)/(t2-t1)*B2)
    o=np.array(out+[out[0]]); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(o[:,:2],axis=0),axis=1))]); m=int(L[-1]/step); s=np.linspace(0,L[-1],m,endpoint=False)
    return np.stack([np.interp(s,L,o[:,k]) for k in range(3)],1),L[-1]
T3,LEN=crom(P); n=len(T3); T=T3[:,:2].copy(); k=np.arange(n)
def idx(x,z,lo=0,hi=1): a,b=int(lo*n),int(hi*n); return a+int(np.argmin(np.hypot(T[a:b,0]-x,T[a:b,1]-z)))
Y=np.zeros(n)
# couteau : pose en pente du plan de travail au billot
i_k0,i_k1=idx(108,-14,.5),idx(57,-13,.5); u=np.clip((T[i_k0,0]-T[i_k0:i_k1+1,0])/(T[i_k0,0]-67.5),0,1.0); Y[i_k0:i_k1+1]=(HB+.03)*u*(1.0+.5*u*(1-u)) # le talon arrive deja a hauteur du billot (bord a x=64,5)
# macaroni : du billot au plan de travail sud
i_m0,i_m1=idx(38,47,.6),idx(78,112,.6); i_t0,i_t1=i_m0+4,i_m1-9; Y[i_k1:i_m0+1]=HB; u=(k[i_m0:i_m1+1]-i_m0)/(i_m1-i_m0); Y[i_m0:i_m1+1]=HB*(1-u*u*(3-2*u))+2.2*np.sin(np.pi*u)**2
# tremplin de l'evier : une planche a decouper
i_c0,i_c1,i_c2=idx(-42,-150,.3,.7),idx(-18.5,-150,.3,.7),idx(10,-150,.3,.7); u=(k[i_c0:i_c1+1]-i_c0)/(i_c1-i_c0); Y[i_c0:i_c1+1]=3.4*u**1.25; Y[i_c1:i_c2+1]=np.linspace(3.4,0,i_c2-i_c1+1)
print('circuit',round(LEN),'m',n,'points ; tremplin',i_c0,i_c1,i_c2,'couteau',i_k0,i_k1,'macaroni',i_m0,i_m1,'tube',i_t0,i_t1,'pente max',round(float(np.abs(np.diff(Y)).max()/2),3))
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
sol=np.ones(n,bool); sol[i_k0+3:i_k1-2]=False; sol[i_m0+1:i_m1]=False; sol[i_c1:i_c2]=False # points ou la chaussee touche le sol
def dtrack(X,Z,sel=None):
    d=np.full(X.shape,1e9)
    for p in (T if sel is None else T[sel]): d=np.minimum(d,np.hypot(X-p[0],Z-p[1]))
    return d
def boite(X,Z,b,m=0.): return (X>b[0]-m)&(X<b[1]+m)&(Z>b[2]-m)&(Z<b[3]+m)
VI=(-R,R,-R,R)
N=221; ax=np.linspace(-220,220,N); X,Z=np.meshgrid(ax,ax); H=np.zeros((N,N)); H[boite(X,Z,VI,-.5)]=-85.; H[boite(X,Z,BIL,.5)]=HB; H[boite(X,Z,EV,-.5)]=FE; H.astype('<f4').tofile(D+'/cuisine/height.bin')
# sol : R route, G plan de travail, B vide ou evier
M=1024; a2=(np.arange(M)+.5)/M*S-S/2; X2,Z2=np.meshgrid(a2,a2); vide=(boite(X2,Z2,VI)&~boite(X2,Z2,BIL,1))|boite(X2,Z2,EV); road=(1-smooth(HW+.05,HW+.35,dtrack(X2,Z2,sol)))*~vide
Image.fromarray((np.stack([road,(1-road)*~vide,vide*1.,road*0+1],-1)*255).astype('u1')).save(D+'/tex/splat_cuisine.png')
# occupation, 1 m
gx,gz=np.meshgrid(np.arange(S)+.5-S/2,np.arange(S)+.5-S/2); dt=dtrack(gx,gz,sol); dv=dtrack(gx,gz,~sol); bord=np.maximum(np.abs(gx),np.abs(gz))
plan=(bord<184)&~boite(gx,gz,VI,2.2)&~boite(gx,gz,EV,2.0); plan|=boite(gx,gz,BIL,-1.6)
occ=~plan; pris=~plan
O=[]; GR=[] # objets destructibles ; gros objets fixes
def put(nm,x,z,r=0,s=1.0): O.append([nm,round(float(x),2),round(float(z),2),round(float(r),1),s])
def mark(x,z,r): pris[(np.hypot(gx-x,gz-z)<r)]=True
def dgrid(x,z): return float(np.min(np.hypot(T[sol][:,0]-x,T[sol][:,1]-z)))
def free(x,z,r,dmin=0):
    if dgrid(x,z)<HW+dmin: return False
    i0,i1,j0,j1=int(z-r+S/2),int(z+r+S/2)+1,int(x-r+S/2),int(x+r+S/2)+1; return i0>=0 and j0>=0 and i1<=S and j1<=S and not pris[i0:i1,j0:j1].any()
mur=np.zeros((S,S),bool) # ce qui bloque la marche pour de bon
def rect(x,z,rot,w,d,m=.4):
    a=math.radians(rot); c,s=math.cos(a),math.sin(a); u=(gx-x)*c-(gz-z)*s; v=(gx-x)*s+(gz-z)*c; return (np.abs(u)<w/2+m)&(np.abs(v)<d/2+m)
G={ # emprise au sol des gros objets : largeur, profondeur
'grille_pain':(32,20),'mixeur':(20,20),'bouilloire':(24,20),'casserole':(26,26),'poele':(34,34),'essuie_tout':(16,16),'cereales':(21,8),'lait':(8.4,8.4),'huile':(9,9),'vin':(9,9),'bocal':(12,12),'conserve':(9,9),'mug':(14,11),'livres':(22,16),'assiettes':(28,28),'miche':(32,16),'fromage':(26,26),'pasteque':(25,25),'ananas':(13,13),'pot_ustensiles':(15,15),'epices':(7,7),'balance':(24,24),'jambon':(16,34),'moulin':(9,9),'farine':(16,12),'theiere':(24,16)}
def gros(nm,x,z,r=0,s=1.0,force=False,m=.6):
    w,d=G[nm][0]*s,G[nm][1]*s; q=rect(x,z,r,w,d,m)
    if not force and ((pris&(bord<183))[q].any() or bord[q].max()>187 or dgrid(x,z)<HW+min(w,d)/2+1.4 or (dt[q]<HW+1.6).any()): return False
    pris[q]=True; mur[rect(x,z,r,w,d,.3)]=True; GR.append([nm,round(float(x),2),round(float(z),2),round(float(r),1),round(float(s),3)]); return True
# frigo : coque, clayettes ; seule l'allee est libre
fi=boite(gx,gz,FR,1.5); al=np.abs(gx-153)<13; pris[fi]=True; mur[fi&~al]=True; pris[rect(118,-106,0,20,8)]=True; mur[rect(115,-104,18,30,5)]=True
# plaques : la casserole et la poele occupent les deux petites
for x,z,r in PLQ: mark(x,z,r+1)
gros('poele',PLQ[2][0],PLQ[2][1],70,.80,True); gros('casserole',PLQ[3][0],PLQ[3][1],150,.95,True)
# rouleau a patisserie : bande de farine laissee libre
ROU=[58,-150,15.,-176,-116]; pris[rect(ROU[0],-147,0,38,72)]=True
# rampes de fromage et anneau (beignet)
RAMPES=[[126,146,180],[-164,-128,0],[136,64,0]]; ANN=[126,162] # x z rot
for x,z,r in RAMPES: pris[rect(x,z,0,10,30)]=True
pris[rect(126,158,0,14,24)]=True
# gros objets choisis
for q in [('grille_pain',-58,176,0),('mixeur',28,176,0),('cereales',-6,180,6),('lait',-22,178,20),('essuie_tout',-96,176,0),('huile',-118,177,0),('vin',-131,176,0),('pot_ustensiles',-160,164,0),('moulin',-172,146,0),('livres',58,172,-12),('bouilloire',92,174,0),('assiettes',-176,-172,0),('theiere',-96,-176,8),
 ('bocal',-60,-178,0),('conserve',-48,-178,0),('conserve',-36,-179,0),('farine',88,-178,10),('miche',124,-176,-14),('balance',100,-122,0),('pasteque',172,-172,0),('ananas',146,-176,0),('fromage',168,150,30),('jambon',170,96,8),('assiettes',168,46,0),('cereales',182,14,90),('lait',178,-4,70),('mug',126,178,-30),('bocal',148,180,0),
 ('bocal',160,181,0),('epices',-181,112,0),('epices',-181,102,0),('epices',-181,92,0),('huile',-112,-110,0),('mug',-112,108,40),('livres',118,112,40),('conserve',112,60,0),('conserve',119,52,0),('vin',112,20,0),('miche',52,-32,8),('epices',-18,-34,0),('epices',-18,42,0),('pasteque',48,30,0,.45),('conserve',-116,-60,0),('conserve',-114,-70,0),('bocal',30,-112,0),('mug',-30,-112,190)]:
    if not gros(q[0],q[1],q[2],q[3]+(180 if q[2]<-105 else -90 if q[1]<-150 else 0),q[4] if len(q)>4 else 1.): print('pas de place :',q)
nm=list(G); peu=['epices','conserve','bocal','lait','mug','huile','vin','moulin','cereales']
nb0=0
for q in range(1500): # le reste, le long du mur et dans la reserve
    if q==900: nb0=len(GR)
    if q<900: a=rng.uniform(-180,180); b=rng.uniform(170,181); x,z=[(a,b),(a,-b),(b,a),(-b,a)][rng.integers(4)]
    else: x,z=rng.uniform(108,180),rng.uniform(16,180)
    if len(GR)<(120 if q<900 else nb0+9): gros(peu[rng.integers(len(peu))],x,z,rng.uniform(0,360) if q>900 else rng.uniform(-14,14)+[180,0,-90,90][int(abs(x)>abs(z))*2+int((x if abs(x)>abs(z) else z)>0)],1,False,1.6)
print(len(GR),'gros objets')
tr=lambda i:(lambda t:t/np.linalg.norm(t))(T[(i+1)%n]-T[i-1])
# guinguettes
K=['guinguette_soupe','guinguette_brochettes','guinguette_pate','guinguette_gateau']; ke=0
def stand(x,z,r,dmin=1.6):
    global ke
    if free(x,z,2.9,dmin+2.0): put(K[ke%4],x,z,r); ke+=1; mark(x,z,3.6); return True
def vers(x,z,tx,tz): return math.degrees(math.atan2(-(tx-x),-(tz-z)))
for i in range(6,n,17):
    if not sol[i]: continue
    for s in(-1,1): t=tr(i); q=T[i]+np.array([-t[1],t[0]])*s*11.6; stand(q[0],q[1],vers(q[0],q[1],*T[i]),1.0) if rng.random()<.75 else None
for a in np.arange(0,360,60): x,z=146+20*math.cos(math.radians(a)),104+20*math.sin(math.radians(a)); stand(x,z,vers(x,z,146,104),1)
def lamp(x,z,r):
    if free(x,z,.7,1.0): put('lampe_bougie',x,z,r); mark(x,z,.9); return True
for i in range(4,n,9):
    if sol[i]: t=tr(i); s=1 if (i//9)%2 else -1; q=T[i]+np.array([-t[1],t[0]])*s*8.9; lamp(q[0],q[1],0) or lamp(*(T[i]-np.array([-t[1],t[0]])*s*8.9),0)
for x in range(112,182,17):
    for z in range(20,180,20): lamp(x+rng.uniform(-3,3),z+rng.uniform(-3,3),0)
def scatter(nm,cnt,fn,r,dmin=1.4,rotf=None):
    c=0
    for _ in range(cnt*40):
        x,z=fn()
        if free(x,z,r,dmin): put(nm,x,z,rng.uniform(0,360) if rotf is None else rotf(x,z)); mark(x,z,r+.1); c+=1
        if c>=cnt: break
AL=[(-60,120,40,120,8),(-120,70,-120,120,8),(-176,60,-176,130,6),(-176,-60,-176,-130,6),(-116,-50,-116,-120,8),(-90,-120,20,-120,8),(-120,-172,-30,-170,6),(20,-172,120,-170,6),(110,30,180,30,10),(110,84,180,84,12),(116,130,180,120,12),(-110,168,40,168,6),(-14,-30,50,-30,5),(20,8,50,20,8)]
PL=[(146,104,26),(146,50,26),(138,160,18),(-166,-150,16),(-160,150,18),(20,10,16),(160,-14,14)]
def inplaza():
    if rng.random()<.6: a=AL[rng.integers(len(AL))]; t=rng.random(); s=rng.uniform(-1,1)*a[4]; L=math.hypot(a[2]-a[0],a[3]-a[1]); return a[0]+(a[2]-a[0])*t-(a[3]-a[1])/L*s,a[1]+(a[3]-a[1])*t+(a[2]-a[0])/L*s
    p=PL[rng.integers(len(PL))]; a=rng.uniform(0,6.28); q=p[2]*math.sqrt(rng.random()); return p[0]+q*math.cos(a),p[1]+q*math.sin(a)
IS=np.where(sol)[0]
def edge(lo=8.2,hi=11.6):
    def f(): i=int(rng.choice(IS)); t=tr(i); s=rng.choice([-1,1])*rng.uniform(lo,hi); return T[i][0]-t[1]*s,T[i][1]+t[0]*s
    return f
for nm,c1,c2,r in (('tomate',30,26,1.4),('oeuf',22,24,1.8),('sucre',30,30,1.3),('bouchon',26,16,1.0),('allumettes',12,14,2.2),('sel',12,10,1.6),('fraise',20,20,1.2),('noix',14,16,1.3),('capsule',12,16,1.2),('olive',18,18,.9),('briquet',16,12,1.0),('chantilly',14,10,1.6),('biscuit',14,16,1.6),('carotte',10,12,2.2)):
    scatter(nm,c1,edge(8.2,12.5),r,1.0); scatter(nm,c2,inplaza,r,1.4)
for j in range(9): # barrieres de frites
    i=[34,96,150,214,262,330,404,440,560][j]%n
    if sol[i]:
        for q in range(4): w=T[(i+q)%n]; t=tr((i+q)%n); s=1 if j%2 else -1; x,z=w[0]-t[1]*8.6*s,w[1]+t[0]*8.6*s; (put('barriere_frites',x,z,math.degrees(math.atan2(-t[1],t[0]))),mark(x,z,.8)) if free(x,z,.5,.6) else None
# cadeaux : x z y
CG=[]
for i in range(8,n,16):
    if i_t0-3<=i<=i_t1+3 or i_c1-6<=i<i_c1: continue
    t=tr(i); s=rng.uniform(-4.3,4.3)
    if i_c1<=i<=i_c2: CG.append([round(float(T[i][0]),2),round(float(T[i][1]),2),5.2]); continue
    CG.append([round(float(T[i][0]-t[1]*s),2),round(float(T[i][1]+t[0]*s),2),round(float(Y[i]),2)])
g=0
for _ in range(700):
    x,z=inplaza()
    if free(x,z,1.4,2): CG.append([round(float(x),2),round(float(z),2),HB if boite(x,z,BIL) else 0]); mark(x,z,1.5); g+=1
    if g>=32: break
CG+=[[126,160,5.4],[136,78,4.6],[-164,-142,4.6]]
walk=plan&~mur&(bord<183)
for x,z,r in PLQ[2:]: walk&=np.hypot(gx-x,gz-z)>r+1.2
for o in O:
    if o[0].startswith('guinguette'): walk&=np.hypot(gx-o[1],gz-o[2])>2.1
# tablier : couteau, macaroni, tremplin ; hauteur sur une grille de 1 m, -99 ailleurs
pont=np.full((S,S),-99.,'f4'); best=np.full((S,S),1e9); haut=np.zeros((S,S),bool)
for i in list(range(i_k0,i_k1+1))+list(range(i_m0,i_m1+1))+list(range(i_c0,i_c1+1)):
    t=tr(i); q=(gx-T[i][0])*t[0]+(gz-T[i][1])*t[1]; d=np.hypot(gx-T[i][0],gz-T[i][1]); j=min(i+1,n-1); la=9.0 if i<=i_k1 and i>=i_k0 else HW+.9; m=(d<la)&(d<best); pont[m]=(Y[i]+(Y[j]-Y[i])*np.clip(q/2,-1,1))[m]; best[m]=d[m]
    if i_k0+4<=i<=i_k1-4: haut|=d<7.4
(walk.astype('u1')+2*haut.astype('u1')).astype('u1').tofile(D+'/cuisine/walk.bin'); pont.astype('<f4').tofile(D+'/cuisine/pont.bin')
cps=[0,idx(-146,82),idx(-141,-110),idx(80,-149,.3,.7),idx(152,-42,.4,.8),idx(16,14,.6)]; print('reperes',cps)
json.dump(dict(track=[[round(float(x),2),round(float(y),2),round(float(z),2)] for (x,z),y in zip(T,Y)],half_width=HW,objects=O,gros=GR,gifts=CG,checkpoints=cps,alleys=[a[:5] for a in AL],plazas=PL,couteau=[i_k0,i_k1],macaroni=[i_m0,i_m1],tube=[i_t0,i_t1],saut=[i_c0,i_c1,i_c2],turbo=[[idx(-24,150),2.2],[idx(-148,-74),-2.2],[i_c0-9,0],[idx(116,-146,.3,.8),2.0],[i_k0-5,0],[i_m0-1,0]],
 vide=VI,billot=[*BIL,HB],evier=[*EV,FE],frigo=FR,plaques=PLQ,chef=CHEF,rouleau=ROU,rampes=RAMPES,anneau=ANN,sol=[int(q) for q in sol]),open(D+'/cuisine/layout.json','w'))
print(len(O),'objets',len(CG),'cadeaux',{q:sum(o[0]==q for o in O) for q in sorted({o[0] for o in O})},'marchable',int(walk.sum()))
im=np.where(vide[...,None],[.10,.10,.13],[.42,.36,.30]); im=np.where((road>.5)[...,None],[.75,.70,.62],im); u=np.clip(((X2+220)).astype(int),0,439); v=np.clip(((Z2+220)).astype(int),0,439); im=np.where(mur[v,u][...,None],[.75,.35,.25],im); im=np.where((pont[v,u]>-50)[...,None],[.1,.65,.7],im); im=np.where((walk[v,u]>0)[...,None],im*1.15,im)
q=Image.fromarray((np.clip(im,0,1)*255).astype('u1')); d_=ImageDraw.Draw(q); f=lambda x,z:((x+220)/440*M,(z+220)/440*M)
for x,z,r in PLQ: a,b=f(x,z); w=r*M/440; d_.ellipse([a-w,b-w,a+w,b+w],outline=(255,40,0),width=3)
for o in O: a,b=f(o[1],o[2]); c=(255,200,40) if 'guing' in o[0] else (255,255,200) if o[0]=='lampe_bougie' else (120,60,220); w=5 if 'guing' in o[0] else 2; d_.rectangle([a-w,b-w,a+w,b+w],fill=c)
for o in GR: d_.text(f(o[1]-4,o[2]),o[0],fill=(255,255,255))
for i,c in enumerate(cps): d_.text(f(*T[c]),'CP%d'%i,fill=(0,120,0))
for x,z,r in RAMPES: d_.text(f(x,z),'RAMPE',fill=(255,255,0))
a,b=f(*CHEF); d_.ellipse([a-60,b-60,a+60,b+60],outline=(255,0,0)); d_.rectangle([*f(FR[0],FR[2]),*f(FR[1],FR[3])],outline=(120,200,255),width=3); d_.rectangle([*f(EV[0],EV[2]),*f(EV[1],EV[3])],outline=(80,120,255),width=3); q.save(tempfile.gettempdir()+'/plan_cuisine.png')
