"""Plan du parc : circuit, relief, sol, emplacements. Ecrit layout.json, splat.png, height.bin, walk.bin"""
import numpy as np, json, os, math, tempfile
from scipy.ndimage import distance_transform_edt, gaussian_filter
from PIL import Image
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets'); rng=np.random.default_rng(7)
P=[(0,150),(-40,150),(-85,149),(-125,138),(-148,115),(-155,88),(-155,60),(-155,28),(-151,2),(-134,-28),(-100,-49),(-62,-60),(-30,-69),(2,-78),(32,-102),(48,-134),(72,-149),(104,-149),(134,-138),(154,-108),(154,-72),(136,-42),(108,-20),(84,4),(70,34),(76,64),(96,88),(100,116),(82,140),(48,150)]
def crom(P,step=2.0):
    P=np.array(P,float); n=len(P); out=[]
    for i in range(n):
        a,b,c,d=P[i-1],P[i],P[(i+1)%n],P[(i+2)%n]; t0=0; t1=t0+np.linalg.norm(b-a)**.5; t2=t1+np.linalg.norm(c-b)**.5; t3=t2+np.linalg.norm(d-c)**.5
        for t in np.linspace(t1,t2,60,endpoint=False):
            A1=(t1-t)/(t1-t0)*a+(t-t0)/(t1-t0)*b;A2=(t2-t)/(t2-t1)*b+(t-t1)/(t2-t1)*c;A3=(t3-t)/(t3-t2)*c+(t-t2)/(t3-t2)*d
            B1=(t2-t)/(t2-t0)*A1+(t-t0)/(t2-t0)*A2;B2=(t3-t)/(t3-t1)*A2+(t-t1)/(t3-t1)*A3; out.append((t2-t)/(t2-t1)*B1+(t-t1)/(t2-t1)*B2)
    o=np.array(out+[out[0]]); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(o,axis=0),axis=1))]); m=int(L[-1]/step); s=np.linspace(0,L[-1],m,endpoint=False)
    return np.stack([np.interp(s,L,o[:,0]),np.interp(s,L,o[:,1])],1),L[-1]
T,LEN=crom(P); print('circuit',round(LEN),'m',len(T))
S=440; HW=7.0
def noise(n,sc,seed):
    r=np.random.default_rng(seed).normal(size=(n,n)); f=np.fft.fft2(r); k=np.hypot(np.fft.fftfreq(n)[:,None],np.fft.fftfreq(n)[None])*n; g=np.exp(-(k*sc)**2/2); o=np.fft.ifft2(f*g).real; return (o-o.mean())/o.std()
# --- relief : grille 2 m, 221x221, z = lignes
N=221; ax=np.linspace(-220,220,N); X,Z=np.meshgrid(ax,ax)
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def dtrack(X,Z):
    d=np.full(X.shape,1e9)
    for p in T: d=np.minimum(d,np.hypot(X-p[0],Z-p[1]))
    return d
dt=dtrack(X,Z); edge=np.maximum(np.abs(X),np.abs(Z))
H=smooth(188,218,edge)*13+smooth(180,215,edge)*noise(N,.05,1)*1.6
H+=8.5*np.exp(-(((X-152)/30)**2+((Z+92)/34)**2))
H+=2.2*np.exp(-(((X-86)/16)**2+((Z-2)/16)**2))
dune=smooth(0,14,np.minimum(np.minimum(X+186,-98-X),np.minimum(Z+186,-84-Z))); H+=dune*(1.6+1.5*np.sin(X*.23+1)*np.cos(Z*.21)+.5*noise(N,.06,3))
can=smooth(0,5,np.minimum(X-82,102-X))*smooth(0,22,-108-Z)*smooth(0,8,Z+184); H-=4.8*can
H+=.05*noise(N,.03,5)*(dt>9)
def hat(x,z):
    i=(np.array(z)+220)/2;j=(np.array(x)+220)/2;i0=np.clip(np.floor(i).astype(int),0,N-2);j0=np.clip(np.floor(j).astype(int),0,N-2);u=i-i0;v=j-j0
    return (H[i0,j0]*(1-u)*(1-v)+H[i0+1,j0]*u*(1-v)+H[i0,j0+1]*(1-u)*v+H[i0+1,j0+1]*u*v)
H.astype('<f4').tofile(D+'/height.bin')
# --- sol : 1024 px -> 440 m. R asphalte G paves B terre A flaques
M=1024; ax2=(np.arange(M)+.5)/M*S-S/2; X2,Z2=np.meshgrid(ax2,ax2); d2=dtrack(X2,Z2); nn=noise(M,.012,11)*.6+noise(M,.004,12)*.4
road=1-smooth(HW-.2,HW+.8,d2+nn*.5)
def seg(ax_,ay,bx,by,X,Z):
    ab=np.array([bx-ax_,by-ay]);t=np.clip(((X-ax_)*ab[0]+(Z-ay)*ab[1])/(ab@ab),0,1); return np.hypot(X-ax_-t*ab[0],Z-ay-t*ab[1])
AL=[(0,140,0,36,7),(-140,60,60,44,6),(0,36,-22,-52,6),(-62,92,-62,15,7),(0,84,60,100,6),(-90,60,-62,118,5),(-62,118,40,128,5),(25,36,25,10,6),(48,-134,20,-110,5)]
PL=[(5,62,26),(-62,92,17),(-62,15,14),(25,10,17),(60,100,17),(22,110,19),(-112,48,20),(0,133,16),(-60,134,12)]
def plaza(X,Z):
    d=np.full(X.shape,1e9)
    for a in AL: d=np.minimum(d,seg(*a[:4],X,Z)-a[4])
    for x,z,r in PL: d=np.minimum(d,np.hypot(X-x,Z-z)-r)
    return d
dp=plaza(X2,Z2); pave=1-smooth(-.6,.9,dp+nn*.6)
tent=1-smooth(28.5,30,np.hypot(X2+30,Z2+69)); dirt=np.clip((1-smooth(3,14,d2-HW+nn*4))*.75+smooth(.3,1.3,noise(M,.02,14))*.8+tent*1.5+smooth(.0,1,(d2<30)*0),0,1)
road=np.where(tent>.5,0,road); pave=pave*(1-tent)
pud=smooth(.55,1.25,noise(M,.010,21)*.8+noise(M,.004,22)*.35+.25*road)
can2=smooth(0,4,np.minimum(X2-82,102-X2))*smooth(0,20,-108-Z2); dirt=np.clip(dirt+can2,0,1)
Image.fromarray((np.stack([road,pave*(1-road),dirt,pud],-1)*255).astype('u1')).save(D+'/tex/splat.png')
# --- emplacements
O=[] # nom,x,z,rot(deg),echelle
def put(n,x,z,r=0,s=1.0): O.append([n,round(float(x),2),round(float(z),2),round(float(r),1),s])
BIG=[('grande_roue',5,62,90,14,9),('chapiteau',-30,-69,None,31,31),('bouche_clown',-155,62,180,0,0),('carrousel',-62,92,0,9.5,9.5),('tour_chute',-62,15,0,5,5),('bateau_pirate',25,10,0,7,12),('train_fantome',-112,44,180,14,11),('chaises_volantes',60,100,0,5,5),('autos_tamponneuses',22,110,0,14,9)]
td=T[(np.argmin(np.hypot(T[:,0]+30,T[:,1]+69))+6)%len(T)]-T[np.argmin(np.hypot(T[:,0]+30,T[:,1]+69))-6]
occ=np.zeros((S,S),bool) # 1 m
gx,gz=np.meshgrid(np.arange(S)+.5-S/2,np.arange(S)+.5-S/2)
for n,x,z,r,w,d in BIG:
    if n=='chapiteau': r=math.degrees(math.atan2(-td[0],-td[1]))
    put(n,x,z,r)
    if n=='chapiteau': q=np.hypot(gx-x,gz-z); a=np.abs(((gx-x)*td[0]+(gz-z)*td[1])/np.linalg.norm(td)); occ|=(q>20)&(q<31)&(a<q*.86)
    elif w: occ|=(np.abs(gx-x)<w+.8)&(np.abs(gz-z)<d+.8)
occ|=(np.abs(gx+155)<9)&(np.abs(gx+155)>6)&(gz<68)&(gz>30)
def dgrid(x,z): return float(np.min(np.hypot(T[:,0]-x,T[:,1]-z)))
def near(x,z): i=int(np.argmin(np.hypot(T[:,0]-x,T[:,1]-z))); t=T[(i+1)%len(T)]-T[i-1]; return i,t/np.linalg.norm(t)
def free(x,z,r,dmin=0):
    if dgrid(x,z)<HW+dmin: return False
    i0,i1,j0,j1=int(z-r+S/2),int(z+r+S/2)+1,int(x-r+S/2),int(x+r+S/2)+1
    return i0>=0 and j0>=0 and i1<=S and j1<=S and not occ[i0:i1,j0:j1].any()
def mark(x,z,r): occ[(np.hypot(gx-x,gz-z)<r)]=True
for a in((0,150),): put('arche',a[0],a[1],90); [mark(0,150+s*9.5,1.4) for s in(-1,1)]
K=['stand_tir','stand_sucre','stand_chamboule','stand_loterie']; k=0
def stand(x,z,r):
    global k
    if free(x,z,3.2,3.0): put(K[k%4],x,z,r); k+=1; mark(x,z,3.6); return True
for x in range(-78,60,9):
    if abs(x)>5: stand(x+rng.uniform(-.6,.6),136.2,180); stand(x+rng.uniform(-.6,.6),164.2,0)
for z in range(120,70,-9): stand(-12,z,-90+0); stand(12.5,z,90)
for z in range(28,-40,-9): stand(-14-(36-z)*.25,z,-90); stand(7-(36-z)*.25,z,90)
for x in(-100,-90,-46,-37,-28): stand(x,66-(x+140)*.08+9,0); stand(x,66-(x+140)*.08-9 -4,180)
for a in np.arange(0,360,60): stand(-62+19*math.cos(math.radians(a)),92+19*math.sin(math.radians(a)),-a+90+0)
for x,z,r in((-40,30,-55),(-50,40,-30),(48,60,90),(46,72,90),(40,86,0),(-82,20,-90),(-82,8,-90),(-44,2,90)): stand(x,z,r)
put('tremplin',76.5,-149,-90); put('tremplin',-20,24,90); put('cerceau',-36,24,90); [mark(-36,24+s*5.2,1) for s in(-1,1)]
put('tremplin',-128,-120,150); put('tremplin',34,34,-45); put('tremplin',-100,120,-60)
for x,z,r in((-20,170,0),(40,172,0),(-90,128,180),(110,100,90),(60,-60,0),(-120,-70,0),(120,-170,0),(-170,-20,90)):
    if free(x,z,2.5,3): put('mirador',x,z,r+0); mark(x,z,3)
# lampadaires
def lamp(x,z,r):
    if free(x,z,.8,1.6): put('lampadaire',x,z,r); mark(x,z,.9); return True
for i in range(0,len(T),11):
    t=T[(i+1)%len(T)]-T[i-1]; t/=np.linalg.norm(t); s=1 if (i//11)%2 else -1; p=T[i]+np.array([-t[1],t[0]])*s*9.4; 
    if np.hypot(p[0]+30,p[1]+69)>33: lamp(p[0],p[1],math.degrees(math.atan2(t[0],t[1])))
for a in AL:
    L=math.hypot(a[2]-a[0],a[3]-a[1]); d=((a[2]-a[0])/L,(a[3]-a[1])/L)
    for q in np.arange(8,L-4,17): 
        s=1 if int(q/17)%2 else -1; lamp(a[0]+d[0]*q-d[1]*s*(a[4]-1),a[1]+d[1]*q+d[0]*s*(a[4]-1),0)
# petits objets
def scatter(n,cnt,fn,r,dmin=1.4,rotf=None):
    c=0
    for _ in range(cnt*30):
        x,z=fn()
        if abs(x)<184 and abs(z)<184 and abs(hat(x,z))<20 and free(x,z,r,dmin): put(n,x,z,rng.uniform(0,360) if rotf is None else rotf(x,z)); mark(x,z,r); c+=1
        if c>=cnt: break
def inplaza():
    if rng.random()<.6: a=AL[rng.integers(len(AL))]; t=rng.random(); return a[0]+(a[2]-a[0])*t+rng.normal()*a[4]*.7,a[1]+(a[3]-a[1])*t+rng.normal()*a[4]*.7
    p=PL[rng.integers(len(PL))]; a=rng.uniform(0,6.28); q=p[2]*rng.uniform(.6,1.15); return p[0]+q*math.cos(a),p[1]+q*math.sin(a)
def edgeroad(lo=8.4,hi=13):
    def f(): i=rng.integers(len(T)); t=T[(i+1)%len(T)]-T[i-1]; t/=np.linalg.norm(t); s=rng.choice([-1,1])*rng.uniform(lo,hi); return T[i][0]-t[1]*s,T[i][1]+t[0]*s
    return f
anyw=lambda:(rng.uniform(-184,184),rng.uniform(-184,184))
scatter('popcorn',10,inplaza,1.2);scatter('guichet',7,inplaza,1.6);scatter('banc',26,inplaza,1.0);scatter('poubelle',30,inplaza,.5);scatter('ballons',14,inplaza,.5);scatter('nounours',9,inplaza,1.0)
scatter('toilette',9,inplaza,.9); scatter('caisse',26,inplaza,.7); scatter('baril',34,edgeroad(),.5,.9); scatter('gaz',16,inplaza,.4); scatter('pneus',34,edgeroad(7.9,9),.5,.7); scatter('cone',30,edgeroad(7.4,8.2),.3,.2)
for q in range(9): # murs de bottes de paille dans les virages
    i=[20,52,150,196,250,292,330,395,430][q]%len(T); 
    for j in range(5): 
        w=T[(i+j)%len(T)]; t=T[(i+j+1)%len(T)]-T[(i+j)-1]; t/=np.linalg.norm(t); x,z=w[0]-t[1]*8.6,w[1]+t[0]*8.6
        if free(x,z,.6,.9): put('paille',x,z,math.degrees(math.atan2(-t[1],t[0]))); mark(x,z,.8)
barr=0
for i in range(len(T)-22,len(T)+34,1): # barrieres devant les stands
    p=T[i%len(T)]; t=T[(i+1)%len(T)]-T[i%len(T)-1]; t/=np.linalg.norm(t)
    for s in(-1,1):
        if rng.random()<.62:
            x,z=p[0]-t[1]*s*8.3,p[1]+t[0]*s*8.3
            if free(x,z,.4,.6): put('barriere',x,z,math.degrees(math.atan2(-t[1],t[0]))); mark(x,z,.7); barr+=1
scatter('affiche',18,edgeroad(9,12),1.2,2,lambda x,z:(lambda t:math.degrees(math.atan2(-t[1],t[0]))+(180 if (T[near(x,z)[0]]-np.array([x,z]))@np.array([t[1],-t[0]])<0 else 0))(near(x,z)[1]))
for i in range(5): put('dodgem',22+rng.uniform(-10,10),110+rng.uniform(-5,5),rng.uniform(0,360))
for i in range(3): put('dodgem',22+rng.uniform(-18,-14),110+rng.uniform(-9,9),rng.uniform(0,360))
def tr():
    x,z=anyw(); return x,z
def treeok(x,z): return dp[int((z+220)/440*M),int((x+220)/440*M)]>5 and dgrid(x,z)>13
c=0
while c<170:
    x,z=anyw() if rng.random()<.45 else ((rng.uniform(176,208)*rng.choice([-1,1]),rng.uniform(-208,208)) if rng.random()<.5 else (rng.uniform(-208,208),rng.uniform(176,208)*rng.choice([-1,1])))
    if treeok(x,z) and not (80<x<104 and z<-100) and (max(abs(x),abs(z))>184 or free(x,z,1.2,5)): put(f'arbre{rng.integers(3)}',x,z,rng.uniform(0,360),round(float(rng.uniform(.8,1.7)),2)); mark(x,z,1.2); c+=1
for s in(-1,1): # cloture
    for i in range(62): put('cloture',-183+i*6,s*186,0); put('cloture',s*186,-183+i*6,90)
# cadeaux
g=0; CG=[]
for i in range(8,len(T),17):
    t=T[(i+1)%len(T)]-T[i-1]; t/=np.linalg.norm(t); s=rng.uniform(-4.5,4.5); CG.append([round(float(T[i][0]-t[1]*s),2),round(float(T[i][1]+t[0]*s),2)])
for _ in range(400):
    x,z=inplaza() if rng.random()<.7 else anyw()
    if free(x,z,1.5,2): CG.append([round(float(x),2),round(float(z),2)]); mark(x,z,1.5); g+=1
    if g>=34: break
CG+=[[-46,24],[92,-152],[34,34]]
walk=(~occ)&(np.maximum(np.abs(gx),np.abs(gz))<182)&~((gx>80)&(gx<104)&(gz<-104)); walk.astype('u1').tofile(D+'/walk.bin')
cps=[0,int(len(T)*.17),int(len(T)*.33),int(len(T)*.50),int(len(T)*.66),int(len(T)*.83)]
json.dump(dict(track=[[round(float(x),2),round(float(hat(x,z)),2),round(float(z),2)] for x,z in T],half_width=HW,objects=O,gifts=CG,checkpoints=cps,alleys=AL,plazas=PL),open(D+'/layout.json','w'))
print(len(O),'objets',len(CG),'cadeaux',{n:sum(o[0]==n for o in O) for n in sorted({o[0] for o in O})})
im=np.zeros((M,M,3),'f4')+.12; im[...,1]+=.05; im=im*(1-dirt[...,None]*.3)+np.array([.3,.2,.1])*dirt[...,None]*.6; im=np.where(pave[...,None]>.5,[.45,.42,.5],im); im=np.where(road[...,None]>.5,[.25,.25,.28],im); im=np.clip(im+(np.kron(H,np.ones((5,5)))[:M,:M,None][:, :,:]*.0),0,1)
from PIL import ImageDraw
q=Image.fromarray((im*255).astype('u1')); dr=ImageDraw.Draw(q)
for n,x,z,r,s in O:
    u,v=(x+220)/440*M,(z+220)/440*M; c=(255,60,60) if n in [b[0] for b in BIG] else (255,200,40) if 'stand' in n else (90,160,90) if 'arbre' in n else (255,255,200) if n=='lampadaire' else (0,255,255) if n in('tremplin','cerceau') else (200,120,255); w=6 if c==(255,60,60) else 3 if 'stand' in n else 1; dr.rectangle([u-w,v-w,u+w,v+w],fill=c)
    if w==6: dr.text((u+8,v),n)
for x,z in CG: u,v=(x+220)/440*M,(z+220)/440*M; dr.ellipse([u-2,v-2,u+2,v+2],fill=(255,0,255))
for i in cps: u,v=(T[i][0]+220)/440*M,(T[i][1]+220)/440*M; dr.text((u,v),'CP%d'%cps.index(i),fill=(0,255,0))
q.save(tempfile.gettempdir()+'/plan.png')
