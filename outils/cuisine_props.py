"""Modeles de la cuisine geante. Un metre du modele = un centimetre reel. Avant du modele : +y ici, -z dans le jeu."""
import sys,os; sys.path.insert(0,os.path.dirname(__file__))
from props import *
for n in 'inox cuivre fonte faience ceramique verre verre_v tomate feuille pain mie fromage chair gras biscuit sucre chocolat creme glacage olive carotte bois bois_c flamme cire peau_c tissu_b tablier liege carton pieds_poule coquille plaque_r etiq_boite etiq_bocal etiq_cereales etiq_lait etiq_farine etiq_vin vin noir_b beurre cornichon plastique_j'.split(): MATS[n]={'tomate':(.8,.05,.03,0,.2),'inox':(.6,.6,.62,1,.3),'cuivre':(.8,.4,.2,1,.25),'fonte':(.05,.05,.05,.2,.6),'peau_c':(.85,.5,.45,0,.5),'fromage':(.9,.65,.15,0,.5),'pain':(.6,.32,.1,0,.8),'feuille':(.1,.4,.08,0,.5),'bois':(.45,.25,.1,0,.7),'bois_c':(.7,.48,.26,0,.7),'glacage':(.95,.3,.55,0,.2),'tint':(.2,.5,.6,.1,.3),'chocolat':(.2,.09,.04,0,.4),'olive':(.25,.3,.05,0,.3),'carotte':(.9,.35,.03,0,.5),'vin':(.25,.0,.03,0,.1),'chair':(.75,.25,.22,0,.4),'flamme':(1,.6,.1,0,.5),'cornichon':(.2,.4,.08,0,.4)}.get(n,(.85,.82,.76,0,.5))
def rb(b,c,d,m,bev=.03,R=None): b.box(c,d,m,R=R,bev=bev)
def lt(b,p,m,n=28,c=(0,0,0),**k): b.lathe(p,m,n,c=c,**k)
def uvf(o,fn,pre='etiq'):
    """coordonnees de texture des faces a etiquette : fn(position) -> (u, v), v vers le haut"""
    me=o.data; ids=[i for i,m in enumerate(me.materials) if m.name.startswith(pre)]; l=me.uv_layers.new(name='UVMap'); two=2*pi
    for p in me.polygons:
        if p.material_index not in ids: continue
        U=[fn(me.vertices[me.loops[q].vertex_index].co) for q in p.loop_indices]; u0=U[0][0]
        for q,(u,v) in zip(p.loop_indices,U): l.data[q].uv=(u,v)
    return o
def autour(z0,z1,rep): # l'etiquette fait le tour, rep exemplaires ; pas de saut a la couture
    ref=[None]
    def f(c):
        a=math.atan2(-c.x,c.y)/tau*rep; return a,(c.z-z0)/(z1-z0)
    return f
def uv_tour(o,z0,z1,rep):
    me=o.data; uvf(o,autour(z0,z1,rep)); ids=[i for i,m in enumerate(me.materials) if m.name.startswith('etiq')]; l=me.uv_layers[0]
    for p in me.polygons:
        if p.material_index in ids:
            U=[l.data[q].uv[0] for q in p.loop_indices]
            if max(U)-min(U)>rep/2:
                for q in p.loop_indices:
                    if l.data[q].uv[0]<0: l.data[q].uv[0]+=rep
            for q in p.loop_indices: l.data[q].uv[0]+=.5
    return o
# ================================================================ gros objets fixes
def conserve():
    b=MB(); lt(b,[(0,.3),(3.3,.3),(3.45,0),(3.75,.1),(3.75,.5),(3.62,.7),(3.62,10.3),(3.75,10.5),(3.75,10.9),(3.45,11.0),(3.35,10.6),(0,10.6)],['inox']*6+['etiq_boite']+['inox']*4,36)
    lt(b,[(2.4,10.66),(2.5,10.72),(2.6,10.66)],'inox',28); rb(b,(0,1.6,10.8),(1.2,2.4,.14),'inox',.05,rot('X',10)); return [uv_tour(fin(b,'conserve'),.7,10.3,2)]
def bocal():
    b=MB(); lt(b,[(0,0),(4.6,0),(5.1,.5),(5.1,2.2)],'verre',36); lt(b,[(5.13,2.2),(5.13,10.6)],'etiq_bocal',36); lt(b,[(5.1,10.6),(5.1,12.2),(4.2,13.6),(4.2,14.2)],'verre',36); lt(b,[(0,.3),(4.85,.4),(4.9,12.0),(0,12.0)],'chair',24)
    lt(b,[(4.35,13.6),(4.5,13.7),(4.5,15.3),(4.3,15.5),(0,15.6)],['red','red','red','inox'],28); [b.cyl((4.5*math.cos(a),4.5*math.sin(a),13.8),(4.5*math.cos(a),4.5*math.sin(a),15.2),.12,'red',n=5) for a in np.linspace(0,tau,28,endpoint=False)]
    return [uv_tour(fin(b,'bocal'),2.2,10.6,3)]
def epices():
    b=MB(); lt(b,[(0,0),(2.5,0),(2.6,.2),(2.6,1.2)],'verre',24); lt(b,[(2.62,1.2),(2.62,6.2)],'etiq_bocal',24); lt(b,[(2.6,6.2),(2.6,7.0),(2.2,7.6)],'verre',24); lt(b,[(0,.2),(2.45,.2),(2.45,6.9),(0,6.9)],'carotte',18); lt(b,[(2.35,7.4),(2.5,7.5),(2.5,9.6),(2.3,9.9),(0,9.9)],'plast' if 'plast' in MATS else 'black',22)
    return [uv_tour(fin(b,'epices'),1.2,6.2,3)]
def cereales():
    b=MB(); W,D_,H=20,7,30; q=lambda P,m:b.add(P,[[0,1,2,3]],m,False)
    q([(W/2,D_/2,0),(-W/2,D_/2,0),(-W/2,D_/2,H),(W/2,D_/2,H)],'etiq_cereales'); q([(-W/2,-D_/2,0),(W/2,-D_/2,0),(W/2,-D_/2,H),(-W/2,-D_/2,H)],'etiq_cereales'); [q([(s*W/2,-s*D_/2,0),(s*W/2,s*D_/2,0),(s*W/2,s*D_/2,H),(s*W/2,-s*D_/2,H)],'carton') for s in(-1,1)]
    q([(-W/2,-D_/2,H),(W/2,-D_/2,H),(W/2,D_/2,H),(-W/2,D_/2,H)],'black'); q([(-W/2,D_/2,H),(W/2,D_/2,H),(W/2,D_/2+4,H+2.4),(-W/2,D_/2+4,H+2.4)],'carton'); q([(-W/2,-D_/2,H),(W/2,-D_/2,H),(W/2,-D_/2-1.5,H+3.6),(-W/2,-D_/2-1.5,H+3.6)],'carton')
    r=np.random.default_rng(3); [ring(b,.75,.32,'biscuit',12,(r.uniform(-9,9),r.uniform(-2.5,2.5),H+r.uniform(-.2,.6)),'XYZ'[r.integers(3)],6) for _ in range(46)]
    o=b.obj('cereales',recalc=False); autosmooth(o,40); return [uvf(o,lambda c:(.5+(-c.x if c.y>0 else c.x)/W,c.z/H))]
def lait():
    b=MB(); W=7.4; H=17; q=lambda P,m:b.add(P,[list(range(len(P)))],m,False)
    for k in range(4): a=k*pi/2; R=lambda x,y:(x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a)); q([(*R(W/2,W/2),0),(*R(-W/2,W/2),0),(*R(-W/2,W/2),H),(*R(W/2,W/2),H)],'etiq_lait')
    [q([(s*W/2,s*W/2,H),(-s*W/2,s*W/2,H),(-s*W/2,0,H+4.2),(s*W/2,0,H+4.2)],'white') for s in(-1,1)]; [q([(s*W/2,-W/2,H),(s*W/2,W/2,H),(s*W/2,0,H+4.2)],'white') for s in(-1,1)]; rb(b,(0,0,H+4.9),(W,.35,1.6),'white',0); b.cyl((0,2.0,H+2.0),(0,2.9,H+3.2),1.2,'red',n=16)
    o=b.obj('lait'); autosmooth(o,30)
    def f(c): return ((.5-c.x/W if c.y>0 else .5+c.x/W),c.z/H)
    uvf(o,f); me=o.data; l=me.uv_layers[0]
    for p in me.polygons:
        if abs(p.normal.x)>.9:
            for q_ in p.loop_indices: c=me.vertices[me.loops[q_].vertex_index].co; l.data[q_].uv=(.5+(c.y if p.normal.x>0 else -c.y)/W,c.z/H)
    return [o]
def farine():
    b=MB(); W,D_,H=15,10,22; r=np.random.default_rng(1)
    P=[(W/2,D_/2),(-W/2,D_/2),(-W/2,-D_/2),(W/2,-D_/2)]
    for k in range(4): a,c=P[k],P[(k+1)%4]; b.add([(*a,0),(*c,0),(c[0]*.98,c[1]*.98,H),(a[0]*.98,a[1]*.98,H)],[[0,1,2,3]],'etiq_farine' if k in(0,2) else 'papier_b' if 'papier_b' in MATS else 'white',False)
    b.add([(W/2*.98,D_/2*.98,H),(-W/2*.98,D_/2*.98,H),(-W/2*.98,-D_/2*.98,H),(W/2*.98,-D_/2*.98,H)],[[0,1,2,3]],'sucre',False); sculpt(b,[ell((0,0,H),(6.2,3.8,1.8)),ell((2,1,H+.6),(3,2.4,1.6))],'sucre',160,k=1,vox=.6); sculpt(b,[ell((1,D_/2+3,-.4),(9,5,1.7)),ell((6,D_/2+5,-.3),(5,4,1.2))],'sucre',300,k=2,vox=.8)
    o=b.obj('farine',recalc=False); autosmooth(o,40); return [uvf(o,lambda c:(.5+(-c.x if c.y>0 else c.x)/W,c.z/H))]
def huile():
    b=MB(); lt(b,[(0,0),(3.8,0),(4.1,.4),(4.1,5)],'verre_v',28); lt(b,[(4.13,5),(4.13,14)],'etiq_vin',28); lt(b,[(4.1,14),(4.1,18),(3.4,21.5),(1.7,24),(1.5,27.5),(1.7,27.7),(1.7,28.2)],'verre_v',28); lt(b,[(0,.3),(3.8,.4),(3.8,16.5),(0,16.5)],'olive',20); b.cyl((0,0,28),(0,0,29.6),1.3,'inox',n=14); b.tube([(0,0,29.4),(0,.3,31),(0,1.8,32.4)],.45,'inox',n=8); return [uv_tour(fin(b,'huile'),5,14,2)]
def vin():
    b=MB(); lt(b,[(0,1),(3.2,0),(3.9,.4),(3.9,5)],'verre_v',28); lt(b,[(3.93,5),(3.93,14)],'etiq_vin',28); lt(b,[(3.9,14),(3.9,19),(3.4,21.5),(1.8,24),(1.45,26)],'verre_v',28); lt(b,[(1.5,25.4),(1.5,29.6),(1.65,29.8),(1.65,30.6),(0,30.7)],'red',18); lt(b,[(0,.8),(3.6,.6),(3.6,18.5),(0,18.5)],'vin',20); return [uv_tour(fin(b,'vin'),5,14,2)]
def mug():
    b=MB(); lt(b,[(0,.0),(3.6,0),(4.1,.5),(4.3,9.3),(4.1,9.6),(3.85,9.3),(3.7,1),(0,.8)],'tint',30); b.tube([(4.0+2.9*math.sin(a),0,4.9-3.2*math.cos(a)) for a in np.linspace(.15,pi-.15,12)],.62,'tint',n=10); lt(b,[(3.8,7.6),(0,7.6)],'chocolat',24); return [fin(b,'mug')]
def livres():
    b=MB(); z=0; r=np.random.default_rng(5)
    for k,(m,h,w,d) in enumerate((('red',4.2,21,15),('green',3.0,19,14),('blue',3.6,20,13),('purple',2.4,17,12))):
        R=rot('Z',r.uniform(-9,9)); rb(b,(0,0,z+h/2),(w-.8,d-.6,h-.7),'white',0,R); [rb(b,(0,0,z+(.2 if q<0 else h-.2)),(w,d,.4),m,.08,R) for q in(-1,1)]; c=R@V3((0,-d/2+.15,0)); rb(b,(c.x,c.y,z+h/2),(w,.5,h),m,.1,R); c=R@V3((-w*.25,-d/2-.12,0)); rb(b,(c.x,c.y,z+h/2),(1.2,.1,h*.8),'gold',0,R); z+=h
    return [fin(b,'livres')]
def assiettes():
    b=MB(); r=np.random.default_rng(6)
    for k in range(9): x,y=r.uniform(-.35,.35,2)*(k/3+1); lt(b,[(0,0),(7.5,0),(8,.4),(13,1.7),(13.2,2.0),(12.8,2.05),(8,.8),(0,.6)],['faience']*4+['blue']+['faience']*2,36,c=(x,y,k*1.45))
    sculpt(b,[ell((1,0,14.6),(4,3,1.4)),ell((-3,2,14.4),(2.5,2,1.2))],'gore',160,k=1,vox=.6); return [fin(b,'assiettes')]
def essuie_tout():
    b=MB(); lt(b,[(0,0),(8,0),(8,.8),(7.6,1.1),(0,1.1)],'bois_c',30); b.cyl((0,0,1),(0,0,31),.9,'bois_c',n=12); b.sph((0,0,31.6),1.5,'bois_c'); lt(b,[(2,1.3),(6.2,1.3),(6.3,1.6),(6.3,25.6),(6.2,26),(2,26),(2,1.3)],'papier_b' if 'papier_b' in MATS else 'white',34)
    vs=[];n=10
    for i in range(n): t=i/(n-1); x=6.2*math.cos(.2)-.0+(1.2*math.sin(t*5)); y=6.0*math.sin(.2)+t*9; vs+=[(5.8+.9*math.sin(t*4),.2+t*9.5,1.6),(5.8+.9*math.sin(t*4),.2+t*9.5,25.6)]
    b.add(vs,[[2*i,2*i+2,2*i+3,2*i+1] for i in range(n-1)]+[[2*i+1,2*i+3,2*i+2,2*i] for i in range(n-1)],'white'); return [fin(b,'essuie_tout')]
def grille_pain():
    b=MB(); sculpt(b,[rbox((0,0,9.5),(14,8.5,8.4),3.0)],'chrome',2600,sub=[rbox((0,s*3.6,17),(11,1.5,7),.4) for s in(-1,1)],k=.2,vox=.55,ks=.2); rb(b,(0,0,.7),(26,15.5,1.4),'noir_b',.3)
    for s in(-1,1): rb(b,(0,s*3.6,10.2),(21.6,2.4,.2),'plaque_r',0); [rb(b,(x,s*3.6+q*1.42,13.6),(21,.10,.25),'plaque_r',0) for q in(-1,1) for x in(0,)]; [rb(b,(0,s*3.6+q*1.42,11.4+k*1.7),(21,.08,.20),'plaque_r',0) for q in(-1,1) for k in range(3)]
    rb(b,(14.0,0,9),(.3,1.2,10),'black',0); rb(b,(15.3,0,13),(2.6,4.4,1.2),'noir_b',.3); b.cyl((14,-5,5),(15.2,-5,5),1.5,'noir_b',n=18); b.cyl((14,5,5),(14.5,5,5),.8,'red',n=14)
    ta=MB(); sculpt(ta,[rbox((0,0,5),(5.6,.9,5),.8),ell((-2.8,0,10),(3.0,.95,1.9)),ell((2.8,0,10),(3.0,.95,1.9))],'pain',420,k=.4,vox=.4); [rb(ta,(0,s*.92,5),(9.6,.1,8.6),'mie',0) for s in(-1,1)]; return [fin(b,'grille_pain'),fin(ta,'tartine')]
def mixeur():
    b=MB(); lt(b,[(0,0),(9,0),(9.4,.8),(8.2,8),(6.6,11),(6.6,12.5),(0,12.5)],['noir_b','noir_b','inox','inox','noir_b','noir_b'],32); [b.cyl((x,8.0,4.2),(x,9.5,4.0),.9,m,n=14) for x,m in((-3.4,'white'),(-1.1,'white'),(1.2,'white'),(3.5,'red'))]
    v=MB(); lt(v,[(5.2,12.6),(5.6,13),(7.8,33),(8.1,34),(7.9,34.2)],'verre',30); v.tube([(7.4,0,30),(11,0,29.5),(11.6,0,26),(10.4,0,18),(6.4,0,16)],.8,'verre',n=10); lt(v,[(8.2,34),(8.4,34.2),(8.4,36),(7.6,37),(3,37.2),(3,39),(0,39.2)],'noir_b',28)
    j=MB(); lt(j,[(0,13.2),(5.2,13.2),(6.9,27),(6.3,27.6),(3,26.2),(0,25.0)],'gore',28)
    for a in np.linspace(0,tau,7,endpoint=False): z=26.2+math.sin(a*3)*.5; sculpt(j,[cone((4.6*math.cos(a),4.6*math.sin(a),z),(4.6*math.cos(a)*.9,4.6*math.sin(a)*1.1,z+1.5+1.3*math.sin(a*5)),.32,.28)],'peau_c' if int(a*3)%2 else 'bone',30,vox=.25)
    [j.sph((3*math.cos(a),3*math.sin(a),26.4),.9,'white',10) for a in(.5,2.8,4.6)]; l=MB()
    for a in range(4): t=a*pi/2; l.add([(.3*math.cos(t+1.5),.3*math.sin(t+1.5),14),(3.8*math.cos(t),3.8*math.sin(t),15.2+(a%2)),(3.6*math.cos(t+.3),3.6*math.sin(t+.3),15.0+(a%2)),(.3*math.cos(t-1.5),.3*math.sin(t-1.5),14)],[[0,1,2,3],[3,2,1,0]],'chrome',False)
    return [fin(b,'mixeur'),fin(v,'mixeur_verre'),fin(j,'mixeur_jus')]
def bouilloire():
    b=MB(); lt(b,[(0,0),(8.6,0),(8.8,.6),(8.4,2.0)],'noir_b',32); lt(b,[(8.4,2.0),(8.6,3.0),(7.2,16),(6.0,18.5),(5.6,18.7)],'inox',32); lt(b,[(5.7,18.6),(4.6,20),(1.2,20.6),(1.2,21.6),(1.9,22.4),(1.2,23.2),(0,23.3)],['inox','inox','noir_b','noir_b','noir_b','noir_b'],26); sculpt(b,[cone((-6,0,11),(-11.5,0,18),1.9,1.1)],'inox',160,sub=[cone((-10,0,16.4),(-13,0,20),.8,.8)],vox=.4)
    b.tube([(5.6,0,18),(9,0,20),(12.0,0,17),(12.2,0,11),(8.4,0,5)],.95,'noir_b',n=10); b.cyl((12.6,0,6),(12.6,0,7.6),.5,'led_r' if 'led_r' in MATS else 'red',n=8); return [fin(b,'bouilloire')]
def theiere():
    b=MB(); lt(b,[(0,0),(4.6,0),(5,.5),(8,4),(8.4,7),(6.8,11),(4,12.6),(3.8,12.9)],['faience']*3+['blue']+['faience']*3,32); lt(b,[(4,12.8),(3.2,13.8),(.8,14.4),(.6,15.2),(1.2,15.9),(0,16.6)],['faience','faience','blue','blue','blue'],24); sculpt(b,[cone((-6.5,0,5),(-10.5,0,9.5),1.7,1.0),cone((-10.5,0,9.5),(-12.6,0,11.8),1.0,.75)],'faience',200,vox=.35); b.tube([(6.8+4.6*math.sin(a),0,7-4.2*math.cos(a)) for a in np.linspace(.35,pi-.35,12)],.7,'faience',n=10); return [fin(b,'theiere')]
def casserole():
    b=MB(); lt(b,[(0,0),(10.8,0),(11.5,.8),(11.5,11.5),(12.0,11.9),(11.7,12.3),(11.0,11.9),(11.0,1.4),(0,1.2)],['cuivre']*4+['inox']*4,40); lt(b,[(11,9.6),(0,9.6)],'olive',30); b.tube([(0,-11,9.8),(0,-15,10.8),(0,-30,13.5)],[1.0,1.3,1.5],'noir_b',n=12)
    for a,l in((.4,0),(1.9,1),(3.5,2),(5.0,0)): # commis en train de cuire
        x,y=6.4*math.cos(a),6.4*math.sin(a); sculpt(b,[ell((x,y,9.8),(1.0,1.0,1.1)),cone((x+1,y,9.4),(x+2.0,y+.6,11.6),.36,.28),cone((x-1,y,9.4),(x-1.7,y-.4,11.9),.36,.28)],'peau_c',120,k=.3,vox=.3); lt(b,[(.75,10.6),(.8,11.6),(1.3,12.1),(1.2,12.9),(0,13.3)],'tissu_b',14,c=(x,y,0))
    for a in np.linspace(0,tau,9,endpoint=False): b.sph((9*math.cos(a+.2),9*math.sin(a+.2),9.7),(1.1,1.1,.5),'carotte' if int(a*2)%2 else 'feuille',10)
    return [fin(b,'casserole')]
def poele():
    b=MB(); lt(b,[(0,0),(13,0),(16.5,4.4),(16.9,4.6),(16.4,4.9),(12.7,.9),(0,.9)],'fonte',40); b.tube([(0,-15.8,4.4),(0,-20,5.6),(0,-36,8.0)],[1.0,1.4,1.7],'bois',n=12); sculpt(b,[ell((-4,3,1.4),(5.6,5.0,.55)),ell((0,6,1.3),(4.2,3.4,.5)),ell((-7,-1,1.3),(4,3.6,.5))],'faience',260,k=1.6,vox=.5); b.sph((-4,3.4,1.7),(2.3,2.3,1.5),'plastique_j',18)
    for k in range(3): # tranches de lard
        P=[]; n=16
        for i in range(n): t=i/(n-1)*12-6; z=1.4+.55*math.sin(t*1.7+k); P+=[(2.2+k*3.1,t-3,z),(4.0+k*3.1,t-3,z+.1),(4.8+k*3.1,t-3,z)]
        F=[];m=[]
        for i in range(n-1):
            for j in range(2): a=i*3+j; F+=[[a,a+1,a+4,a+3],[a+3,a+4,a+1,a]]; m+=[('chair','gras')[j]]*2
        b.add(P,F,m)
    return [fin(b,'poele')]
def miche():
    b=MB(); sculpt(b,[ell((0,0,5.6),(15,7,6.6)),rbox((0,0,2.4),(12.5,6,2.4),1.5)],'pain',900,sub=[cone((x-1.5,-4.5,12.4),(x+1.5,4.5,12.4),.9,.9) for x in(-8,-2.6,2.6,8)],k=2.4,vox=.7,ks=.6); [b.cyl((x-1.4,-4.1,11.2),(x+1.4,4.1,11.2),.55,'mie',n=8) for x in(-8,-2.6,2.6,8)]; return [fin(b,'miche',60)]
def fromage():
    b=MB(); R=13;H=9;a0=.55
    vs=[];fs=[];mm=[];n=36
    for i in range(n+1): t=a0+(tau-2*a0)*i/n; vs+=[(R*math.sin(t),R*math.cos(t),0),(R*math.sin(t),R*math.cos(t),H)]
    o=len(vs); vs+=[(0,0,0),(0,0,H)]
    for i in range(n): fs+=[[2*i,2*i+2,2*i+3,2*i+1],[2*i+1,2*i+3,o+1]]; mm+=['bois_c','fromage']
    fs+=[[0,1,o+1,o],[o,o+1,2*n+1,2*n]]; mm+=['fromage']*2; b.add(vs,fs,mm,False); r=np.random.default_rng(2)
    for s,t in((1,a0),(-1,-a0)):
        d=V3((math.sin(t),math.cos(t),0)); nn=V3((math.cos(t),-math.sin(t),0))*(-s)
        for k in range(8): p=d*r.uniform(2,11.5)+V3((0,0,r.uniform(1.5,7.8))); q=r.uniform(.45,1.25); b.cyl(p-nn*.3,p+nn*.03,q,'orange' if 'orange' in MATS else 'carotte',n=14)
    for k in range(9): t=r.uniform(a0+.3,tau-a0-.3); q=r.uniform(3,10.5); b.cyl((q*math.sin(t),q*math.cos(t),H-.2),(q*math.sin(t),q*math.cos(t),H+.03),r.uniform(.4,1.1),'orange' if 'orange' in MATS else 'carotte',n=14)
    return [fin(b,'fromage')]
def pasteque():
    b=MB(); n=40;vs=[];fs=[];mm=[]
    for i in range(n+1):
        for j in range(13): t=tau*i/n;p=pi*j/12; vs.append((12*math.sin(p)*math.cos(t),12*math.sin(p)*math.sin(t),11.6-11.6*math.cos(p)))
    for i in range(n):
        for j in range(12): a=i*13+j; fs.append([a,a+13,a+14,a+1]); mm.append('feuille' if (i//2)%2 else 'green')
    b.add(vs,fs,mm); b.tube([(0,0,23),(.6,.3,24.4),(2.0,.2,25)],.4,'bois',n=8); return [fin(b,'pasteque')]
def ananas():
    b=MB(); sculpt(b,[ell((0,0,9),(5.6,5.6,8.6))],'fromage',400,vox=.8)
    for k in range(13):
        z=2+k*1.12; r=5.7*math.sqrt(max(.05,1-((z-9)/8.7)**2)); m=11
        for i in range(m): a=tau*(i+.5*(k%2))/m; b.cyl((r*math.cos(a)*.93,r*math.sin(a)*.93,z),(r*math.cos(a)*1.12,r*math.sin(a)*1.12,z+.25),.80,'carotte',.10,n=6,smooth=False)
    for k in range(4):
        for i in range(8): a=tau*(i+.5*(k%2))/8; l=9-k*1.2; q=1.8-k*.35; P=[(q*math.cos(a),q*math.sin(a),16.8+k*.6)]; e=V3((math.cos(a),math.sin(a),0)); s=V3((-math.sin(a),math.cos(a),0)); o=e*q+V3((0,0,16.6+k*.6)); p1=o+e*(3.2-k*.6)+V3((0,0,l*.55)); p2=o+e*(5.2-k*1.0)+V3((0,0,l*.8)); b.add([o-s*.9,o+s*.9,p1+s*.75,p1-s*.75,p2],[[0,1,2,3],[3,2,4],[3,2,1,0],[4,2,3]],'feuille',False)
    return [fin(b,'ananas')]
def pot_ustensiles():
    b=MB(); lt(b,[(0,0),(6,0),(6.4,.5),(7.0,15.5),(6.7,16),(6.3,15.5),(5.8,1),(0,1)],['faience','faience','blue','faience','faience','faience','faience'],32)
    b.cyl((1,2,2),(4,5,31),.5,'bois_c',n=10); sculpt(b,[ell((4.6,5.6,35),(2.6,.9,4.0),rot('Y',8))],'bois_c',240,sub=[ell((4.6,6.5,35),(1.9,.8,3.1),rot('Y',8))],vox=.35)
    b.cyl((-1,1,2),(-5,2,29),.45,'inox',n=8); [b.tube([(-5+math.cos(a)*q*2.6,2+math.sin(a)*q*2.6,z) for q,z in((.15,29),(.8,32),(1.0,35),(.7,37.6),(0,38.6),(-.7,37.6),(-1,35),(-.8,32),(-.15,29))],.13,'inox',n=5) for a in np.linspace(0,pi,6,endpoint=False)]
    b.cyl((0,-2,2),(1,-5,28),.45,'noir_b',n=8); rb(b,(1.4,-6,33),(6.4,.35,10),'noir_b',.1,rot('X',7)); [rb(b,(1.4+x,-6.05,33.4),(.7,.45,6.6),'black',0,rot('X',7)) for x in(-1.7,0,1.7)]
    b.cyl((-2,-2,2),(-6,-4.5,30),.45,'inox',n=8); b.sph((-6.6,-4.9,33),(3.2,1.6,2.6),'inox',18); return [fin(b,'pot_ustensiles')]
def balance():
    b=MB(); rb(b,(0,0,4.5),(19,17,9),'tint',1.6); b.cyl((0,8.3,5),(0,9.0,4.8),3.6,'white',n=26); ring(b,3.7,.3,'chrome',28,(0,8.95,4.9),'Y',6); rb(b,(.7,9.1,5.9),(.3,.1,2.9),'red',0,rot('Y',30)); b.cyl((0,0,9),(0,0,12),2,'inox',n=16); lt(b,[(0,12),(6,12),(12.0,14.6),(12.2,15),(11.8,15),(6,12.6),(0,12.6)],'inox',34); sculpt(b,[ell((-2,0,14),(5,4,2.2)),ell((3,2,13.8),(3.6,3.4,1.8))],'chair',240,k=1.4,vox=.6); b.cyl((-5,0,14.4),(-9,1,15.4),.8,'bone',n=10); b.sph((-9.3,1,15.6),1.4,'bone',10); return [fin(b,'balance')]
def jambon():
    b=MB(); sculpt(b,[ell((0,-3,7.5),(8,11,7.4)),ell((0,6,7),(6,9,5.6)),cone((0,10,7),(0,17,8),3.6,2.2)],'chair',900,k=3,vox=.8); sculpt(b,[ell((0,-4,8.2),(8.2,10.4,7.2)),ell((0,5,7.6),(6.2,8,5.6))],'peau_c',500,sub=[rbox((0,-16,7),(12,6,12),.5)],k=3,vox=.8)
    lt(b,[(0,0),(1.7,0),(1.7,.6),(0,.6)],'bone',16,axis='Y',c=(0,-13.9,8)); b.cyl((0,15,7.8),(0,22,8.8),1.3,'bone',n=12); [b.sph((s*1.1,22.4,8.9),1.6,'bone',12) for s in(-1,1)]; [b.cyl((8.0*math.cos(a)*.98,y,8+7.1*math.sin(a)*.98),(8.6*math.cos(a),y,8+7.7*math.sin(a)),.32,'chocolat',n=6) for a in(.6,1.1,1.6,2.1,2.6) for y in(-8,-4,0)]; return [fin(b,'jambon',60)]
def moulin():
    b=MB(); lt(b,[(0,0),(3.4,0),(3.6,.6),(3.2,1.8),(2.4,4),(2.7,6),(2.2,9),(1.6,12),(2.1,14.4),(2.4,15),(2.4,15.4)],'bois',26); lt(b,[(2.3,15.4),(2.3,15.9)],'inox',22); lt(b,[(2.4,15.9),(2.8,17.6),(2.2,19.6),(1.0,20.4),(.7,20.8)],'bois',26); b.sph((0,0,21.7),1.1,'inox',14); return [fin(b,'moulin')]
# ================================================================ petits objets destructibles
def tomate():
    b=MB(); n=30;vs=[];fs=[]
    for i in range(n):
        for j in range(11): t=tau*i/n;p=pi*j/10; r=1.35*math.sin(p)*(1+.05*math.cos(5*t)*math.sin(p)); vs.append((r*math.cos(t),r*math.sin(t),1.15-1.15*math.cos(p)-(.22*math.exp(-(p-pi)**2*7))))
    for i in range(n):
        for j in range(10): a=i*11+j;c=((i+1)%n)*11+j; fs.append([a,c,c+1,a+1])
    b.add(vs,fs,'tomate'); [b.add([(0,0,2.14),(.42*math.cos(a-.35),.42*math.sin(a-.35),2.22),(1.0*math.cos(a),1.0*math.sin(a),2.12),(.42*math.cos(a+.35),.42*math.sin(a+.35),2.22)],[[0,1,2,3],[3,2,1,0]],'feuille',False) for a in np.linspace(0,tau,5,endpoint=False)]; b.cyl((0,0,2.05),(.08,0,2.6),.09,'feuille',n=6); return [fin(b,'tomate')]
def oeuf():
    b=MB(); lt(b,[(1.6*math.sin(p)*(1-.13*math.cos(p)*-1),2.05-2.05*math.cos(p)) for p in np.linspace(0,pi,15)],'coquille',24); return [fin(b,'oeuf')]
def sucre():
    b=MB(); rb(b,(0,0,.6),(2.4,1.7,1.2),'sucre',.08); return [fin(b,'sucre')]
def bouchon():
    b=MB(); lt(b,[(0,0),(1.0,0),(1.1,.1),(1.1,3.6),(1.0,3.7),(0,3.7)],['vin','liege','liege','liege','liege'],18); return [fin(b,'bouchon')]
def allumettes():
    b=MB(); rb(b,(0,0,.75),(5.0,3.4,1.5),'red',.03); rb(b,(-1.0,0,.75),(5.0,3.1,1.15),'carton',.02); [rb(b,(0,s*1.71,.75),(4.9,.03,1.2),'chocolat',0) for s in(-1,1)]; rb(b,(.2,0,1.51),(3.2,2.2,.03),'yellow',0)
    r=np.random.default_rng(9); [(b.cyl((-3.4+r.uniform(-.1,.1),y,1.36),(-.8,y,1.36),.10,'bois_c',n=5),b.sph((-3.45,y,1.36),.17,'tomate',8)) for y in np.linspace(-1.3,1.3,8)]; return [fin(b,'allumettes')]
def sel():
    b=MB(); lt(b,[(0,0),(1.5,0),(1.6,.2),(1.35,4.4)],'verre',18); lt(b,[(0,.15),(1.35,.15),(1.25,3.2),(0,3.3)],'sucre',14); lt(b,[(1.4,4.3),(1.5,4.4),(1.4,5.4),(.8,6.1),(0,6.2)],'inox',18); [b.cyl((.45*math.cos(a),.45*math.sin(a),6.05),(.45*math.cos(a),.45*math.sin(a),6.2),.09,'black',n=6) for a in np.linspace(0,tau,5,endpoint=False)]; return [fin(b,'sel')]
def fraise():
    b=MB(); sculpt(b,[ell((0,0,1.55),(1.05,1.05,.9)),cone((0,0,1.5),(0,0,.35),.95,.30)],'tomate',360,k=.35,vox=.12); r=np.random.default_rng(4)
    for k in range(34): z=r.uniform(.35,2.0); a=k*2.4; q=(.42+.64*min(1,(z-.2)/1.2)) if z<1.6 else 1.0*math.sqrt(max(0,1-((z-1.55)/.95)**2)); b.sph((q*math.cos(a),q*math.sin(a),z),(.05,.05,.09),'fromage',6)
    [b.add([(0,0,2.42),(.4*math.cos(a-.3),.4*math.sin(a-.3),2.44),(1.05*math.cos(a),1.05*math.sin(a),2.15),(.4*math.cos(a+.3),.4*math.sin(a+.3),2.44)],[[0,1,2,3],[3,2,1,0]],'feuille',False) for a in np.linspace(0,tau,8,endpoint=False)]; b.cyl((0,0,2.3),(.1,0,2.9),.08,'feuille',n=5); return [fin(b,'fraise')]
def noix():
    b=MB(); sculpt(b,[ell((0,0,1.0),(1.2,1.0,1.0))]+[ell((1.1*math.cos(a)*math.cos(p),.92*math.sin(a)*math.cos(p),1.0+.92*math.sin(p)),.22) for a in np.linspace(0,tau,9,endpoint=False) for p in(-.7,0,.7)],'bois',420,sub=[tor((0,0,1.0),1.22,.05,1)],k=.16,vox=.09); return [fin(b,'noix',70)]
def capsule():
    b=MB(); n=21; vs=[(0,0,.62)]+[(.98*math.cos(tau*i/n),.98*math.sin(tau*i/n),.60) for i in range(n)]+[((1.42 if j%2 else 1.22)*math.cos(pi*j/n),(1.42 if j%2 else 1.22)*math.sin(pi*j/n),.0) for j in range(2*n)]; fs=[[0,1+i,1+(i+1)%n] for i in range(n)]
    for i in range(n): a=1+i;c=1+(i+1)%n;d=1+n+2*i; fs+=[[a,d,d+1],[a,d+1,c],[c,d+1,1+n+(2*i+2)%(2*n)]]
    b.add(vs,fs,'tint',False); lt(b,[(0,.63),(.6,.63)],'gold',16); return [fin(b,'capsule',25)]
def olive():
    b=MB(); b.sph((0,0,.62),(.85,.65,.62),'olive',18); b.sph((.80,0,.62),(.16,.24,.24),'tomate',10); return [fin(b,'olive')]
def briquet():
    b=MB(); rb(b,(0,0,2.6),(2.0,1.0,5.2),'tint',.35); lt(b,[(0,5.1),(1.0,5.1),(1.0,6.4),(.9,6.6)],'chrome',14); rb(b,(-.35,0,6.7),(1.0,.8,1.0),'chrome',.1); b.cyl((.45,-.3,6.7),(.45,.3,6.7),.42,'inox',n=14); rb(b,(.75,0,5.9),(.7,.8,.3),'red',.08); rb(b,(0,.51,2.7),(1.1,.02,2.4),'yellow',0); sculpt(b,[ell((0,.52,2.9),(.34,.03,.4)),cone((0,.52,3.1),(0,.52,3.7),.2,.05)],'tomate',60,vox=.06); return [fin(b,'briquet')]
def chantilly():
    b=MB(); lt(b,[(0,0),(1.7,0),(1.8,.2),(1.8,1.2),(1.8,2.0),(1.8,6.6),(1.8,7.6),(1.5,8.4),(.9,8.8)],['inox','inox','inox','red','creme','red','inox','inox'],22); lt(b,[(.85,8.7),(.85,9.4),(.45,9.6),(.35,11.0),(0,11.1)],'faience',14); [b.cyl((.45*math.cos(a),.45*math.sin(a),9.8),(.34*math.cos(a),.34*math.sin(a),11.3),.09,'faience',n=5) for a in np.linspace(0,tau,6,endpoint=False)]
    for a in(0,2.1,4.2): x,y=1.82*math.cos(a),1.82*math.sin(a); R=rot('Z',math.degrees(a)); rb(b,(x,y,4.4),(.06,1.6,1.6),'red',0,R@rot('X',45)); rb(b,(x*1.01,y*1.01,4.4),(.07,1.2,1.2),'yellow',0,R@rot('X',45)); rb(b,(x*1.02,y*1.02,4.55),(.08,.16,.7),'black',0,R); rb(b,(x*1.02,y*1.02,4.0),(.08,.18,.18),'black',0,R)
    return [fin(b,'chantilly')]
def biscuit():
    b=MB(); [rb(b,(0,0,z),(3.6,2.7,.42),'chocolat',.12) for z in(.21,1.05)]; rb(b,(0,0,.63),(3.3,2.4,.44),'creme',.15); [b.cyl((x,y,1.24),(x,y,1.30),.10,'black',n=6) for x in(-1.2,-.4,.4,1.2) for y in(-.8,0,.8)]; return [fin(b,'biscuit')]
def carotte():
    b=MB(); sculpt(b,[cone((-2.6,0,.62),(2.6,0,.35),.62,.12),ell((-2.6,0,.62),(.5,.6,.6))],'carotte',220,k=.2,vox=.11); [b.tube([(-2.9,0,.7),(-3.6,.2*s,1.0),(-4.4,.6*s,1.1+.2*abs(s))],[.12,.10,.04],'feuille',n=6) for s in(-1.4,-.6,.2,1.0,1.6)]; return [fin(b,'carotte')]
def barriere_frites():
    b=MB(); r=np.random.default_rng(8); [rb(b,(0,0,z),(2.5,.26,.26),'fromage',.04,rot('Y',r.uniform(-3,3))) for z in(.45,1.05)]; [rb(b,(x,.02*r.uniform(-1,1),.75+r.uniform(-.05,.1)),(.26,.26,1.5+r.uniform(-.1,.3)),'fromage',.04,rot('Y',r.uniform(-4,4))) for x in(-1.0,-.35,.35,1.0)]; [rb(b,(x,0,1.62),(.24,.24,.16),'tomate',.05) for x in(-1.0,1.0)]; return [fin(b,'barriere_frites')]
def lampe_bougie(): # bougie d'anniversaire dans une bobeche en sucre
    b=MB(); lt(b,[(0,0),(.75,0),(.85,.12),(.6,.35),(.35,.5),(.32,.8)],'glacage',16); vs=[];fs=[];mm=[];n=20;k=26;H=4.0
    for j in range(k+1):
        for i in range(n): a=tau*i/n+j*.14; r=.21+.022*math.cos(4*(a-j*.14)); vs.append((r*math.cos(a),r*math.sin(a),.5+H*j/k))
    for j in range(k):
        for i in range(n): fs.append([j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i]); mm.append('tint' if (i*4//n)%2 else 'cire')
    b.add(vs,fs,mm); lt(b,[(.22,4.5),(.12,4.55),(0,4.48)],'cire',14); [b.tube([(.21*math.cos(a),.21*math.sin(a),4.52),(.25*math.cos(a),.25*math.sin(a),4.3-l*.4),(.24*math.cos(a),.24*math.sin(a),4.2-l)],[.05,.06,.075],'cire',n=6) for a,l in((.4,.3),(2.3,.7),(4.4,.5))]; b.cyl((0,0,4.45),(0,0,4.72),.025,'black',n=5)
    lt(b,[(0,4.62),(.10,4.74),(.135,4.90),(.10,5.10),(.045,5.32),(0,5.50)],'flamme',12); return [fin(b,'lampe_bougie')]
# ================================================================ guinguettes des cuistots
def guinguette(nom,toit,des):
    b=MB(); [rb(b,(x,.55,.62+.0),(1.24,.9,1.2),'sucre',.07) for x in(-1.9,-.63,.64,1.91)]; rb(b,(0,.75,1.28),(5.3,1.3,.14),'biscuit',.05); rb(b,(0,-1.25,1.6),(5.2,.12,3.2),'carton',0)
    for x in(-2.45,2.45): b.cyl((x,1.05,0),(x,1.05,3.25),.10,'bois_c',n=8); b.sph((x,1.05,3.3),.16,'tomate',8); b.cyl((x,-1.2,0),(x,-1.2,3.45),.10,'bois_c',n=8)
    awning(b,0,-1.5,2.0,3.75,2.85,5.9,12,ms=toit); rb(b,(0,1.62,3.25),(4.9,.12,.95),'carton',.05); [rb(b,(0,1.69,3.25+s*.44),(4.9,.04,.07),'led_j' if 'led_j' in MATS else 'bulb',0) for s in(-1,1)]; des(b); return [fin(b,'stand_dur')]
def ds(b):
    lt(b,[(.55,1.36),(.72,1.45),(.72,2.1),(.76,2.12),(.68,2.12),(.64,1.5)],'cuivre',18); lt(b,[(.67,1.95),(0,1.95)],'gore',14); [sculpt(b,[cone((x,.75+y,1.9),(x+.05,.75+y,2.35),.07,.06)],'peau_c',24,vox=.05) for x,y in((-.3,.1),(.05,.3),(.3,-.1),(-.05,-.3))]; [lt(b,[(.18,1.36),(.30,1.55),(.27,1.55),(.1,1.42)],'faience',12,c=(x,1.0,0)) for x in(-1.9,-1.3,1.3,1.9)]
def db(b):
    for x in(-1.8,-.9,0,.9,1.8): b.cyl((x,.2,1.42),(x,1.35,1.42),.03,'inox',n=5); [b.sph((x,.4+k*.26,1.5),(.15,.12,.14),('chair','feuille','gore','tomate')[k%4],8) for k in range(4)]
    b.cyl((1.6,-.6,1.2),(1.6,-.6,3.0),.05,'inox',n=6); sculpt(b,[ell((1.6,-.6,2.1),(.36,.36,.62))],'chair',160,vox=.08)
def dp(b):
    for x in(-1.6,0,1.6): rb(b,(x,.8,1.55),(1.1,.6,.42),'pain',.1); rb(b,(x,1.11,1.55),(.9,.02,.28),'chair',0); b.sph((x,.8,1.80),(.2,.2,.1),'peau_c',8)
    b.sph((0,-.5,1.9),.32,'bone',14); [b.sph((s*.11,-.22,1.93),.08,'black',8) for s in(-1,1)]
def dg(b):
    lt(b,[(0,1.36),(.95,1.36),(.95,1.85),(.65,1.85),(.65,2.25),(0,2.25)],['glacage','glacage','creme','glacage','creme'],22,c=(-.9,.8,0)); [b.sph((-.9+.8*math.cos(a),.8+.8*math.sin(a),1.92),.10,'tomate',8) for a in np.linspace(0,tau,8,endpoint=False)]; b.cyl((-.9,.8,2.2),(-.9,.8,2.65),.05,'cire',n=6); lt(b,[(0,2.65),(.05,2.73),(0,2.9)],'flamme',8,c=(-.9,.8,0))
    [(b.lathe([(.16,1.36),(.27,1.62)],'papier_b' if 'papier_b' in MATS else 'white',12,c=(x,.85,0)),b.sph((x,.85,1.70),(.29,.29,.2),m,10),b.sph((x,.85,1.92),.08,'peau_c',6)) for x,m in((.5,'glacage'),(1.2,'creme'),(1.9,'chocolat'))]
# ================================================================ pieces uniques
def rampe_fromage():
    b=MB(); L=12.;W=7.5;H=3.6; vs=[(-W/2,-L/2,0),(W/2,-L/2,0),(W/2,L/2,0),(-W/2,L/2,0),(-W/2,L/2,H),(W/2,L/2,H)]; b.add(vs,[[0,3,2,1],[0,1,5,4]],'fromage',False); b.add(vs,[[3,4,5,2],[0,4,3],[1,2,5]],'fromage',False); r=np.random.default_rng(3)
    for s in(-1,1):
        for k in range(9): y=r.uniform(-3,5.4); h=(y+L/2)/L*H; q=min(r.uniform(.2,.55),h*.36); z=r.uniform(q+.1,max(q+.12,h-q-.15)); b.cyl((s*(W/2-.02),y,z),(s*(W/2+.02),y,z),q,'carotte',n=14)
    for k in range(9): x=r.uniform(-3,3);z=r.uniform(.6,3.0);b.cyl((x,L/2-.02,z),(x,L/2+.02,z),r.uniform(.2,.5),'carotte',n=14)
    for x in(-W/2,W/2): b.cyl((x,-L/2,.0),(x,L/2,H),.10,'red',n=6)
    return [fin(b,'rampe_dur',20)]
def beignet():
    b=MB(); ring(b,4.6,1.0,'pain',48,(0,0,0),'Y',16); n=56;m=12;vs=[];fs=[]
    for i in range(n):
        a=tau*i/n; w=1.0+.22*math.sin(a*7)+.12*math.sin(a*13+1)
        for j in range(m): t=(j/(m-1)-.5)*2*w+pi/2; r=1.07; vs.append(((4.6+r*math.cos(t))*math.cos(a),r*math.sin(t),(4.6+r*math.cos(t))*math.sin(a)))
    for i in range(n):
        for j in range(m-1): a=i*m+j;c=((i+1)%n)*m+j; fs+=[[a,c,c+1,a+1]]
    b.add(vs,fs,'glacage'); r=np.random.default_rng(1)
    for k in range(70): a=r.uniform(0,tau); t=pi/2+r.uniform(-.8,.8); p=V3(((4.6+1.12*math.cos(t))*math.cos(a),1.12*math.sin(t),(4.6+1.12*math.cos(t))*math.sin(a))); d=V3((r.normal(),r.normal()*.2,r.normal())).normalized()*.2; b.cyl(p-d,p+d,.055,('led_c','led_j','led_v','white')[k%4] if 'led_c' in MATS else 'yellow',n=5)
    return [fin(b,'beignet')]
def rouleau():
    b=MB(); lt(b,[(0,-13),(3.9,-13),(4.2,-12.7),(4.2,12.7),(3.9,13),(0,13)],'bois_c',36,axis='X'); [lt(b,[(1.2,s*13),(1.2,s*14),(1.7,s*15),(1.9,s*17.5),(1.5,s*20),(.8,s*20.8),(0,s*20.9)],'bois',20,axis='X') for s in(-1,1)]
    for k,(x,a) in enumerate(((-9,0),(-5,2),(-1.5,4),(3,1),(7,3.2),(10.5,5))): # ceux qu'il a deja etales
        n=14;P=[(0,0)]+[((1.1+.7*((q*7+k)%3)/2)*math.cos(tau*q/n),(1.1+.7*((q*5+k)%3)/2)*math.sin(tau*q/n)) for q in range(n)]; vs=[(x+u,4.24*math.cos(a+w/4.24),4.24*math.sin(a+w/4.24)) for u,w in P]; b.add(vs,[[0,q+1,(q+1)%n+1] for q in range(n)]+[[(q+1)%n+1,q+1,0] for q in range(n)],'gore')
    return [fin(b,'rouleau')]
def robinet():
    b=MB(); lt(b,[(0,0),(4.2,0),(4.4,.5),(3.2,1.2),(2.2,2.2),(2.1,12)],'chrome',28); P=[(0,0,10),(0,0,34)]+[(0,11-11*math.cos(a),34+11*math.sin(a)) for a in np.linspace(.2,pi-.1,14)]+[(0,22.2,30)]; b.tube(P,1.7,'chrome',n=18); b.cyl((0,22.2,30.5),(0,22.3,28.6),2.1,'chrome',n=20); b.cyl((2,0,8),(6,0,9),1.1,'chrome',n=14); b.tube([(5.6,0,9),(7.6,0,11),(8.4,0,17)],.7,'chrome',n=10); b.sph((8.4,0,17.4),1.1,'chrome',12); b.sph((8.4,.95,17.5),.35,'red',8); return [fin(b,'robinet')]
def arche(): # deux fourchettes plantees dans des bouchons, un chapelet de saucisses entre les deux
    b=MB()
    for s in(-1,1):
        x=s*9.6; lt(b,[(0,0),(2.0,0),(2.2,.2),(2.2,3.4),(2.0,3.6),(0,3.6)],'liege',22,c=(x,0,0)); b.tube([(x,0,2.5),(x,0,8.5),(x-s*.2,0,13)],[.34,.42,.36],'inox',n=10)
        for k in range(4): X=x-s*.2+(k-1.5)*.62; b.tube([(x-s*.2,0,12.6),(X,.05,13.9),(X,.3,15.2),(X,.15,18.4),(X,-.1,19.2)],[.30,.22,.20,.16,.05],'inox',n=8)
        for q in(5.0,9.4): b.cyl((x-.55,0,q),(x+.55,0,q),.5,'inox',n=12)
    n=9; pt=lambda t:V3((-9.2+18.4*t,0,12.6-4*t*(1-t)*2.0))
    for i in range(n): p,q=pt((i+.08)/n),pt((i+.92)/n); m=(p+q)/2-V3((0,0,.18)); b.tube([p,p.lerp(m,.35),m,q.lerp(m,.35),q],[.10,.42,.48,.42,.10],'chair',n=12)
    rb(b,(0,0,8.6),(13.4,.5,2.5),'carton',.1); [rb(b,(0,s*.27,8.6+q*1.18),(13.2,.05,.10),'led_o' if 'led_o' in MATS else 'bulb',0) for s in(-1,1) for q in(-1,1)]; [b.cyl((x,0,9.8),(x*1.06,0,11.4),.05,'inox',n=5) for x in(-5.5,-2,2,5.5)]; return [fin(b,'arche')]
def couteau(): # pointe a l'origine, manche vers le haut
    b=MB(); P=[(0,0),(1.5,2.2),(2.5,6),(2.7,12),(2.7,21),(-2.3,21),(-2.3,1.2),(-1.2,.2)]; n=len(P); e=lambda x:.40 if x<0 else .40*(1-x/2.7)+.02
    b.add([(x,s*e(x),z) for s in(-1,1) for x,z in P],[list(range(n)),list(range(n,2*n))[::-1]]+[[i,i+n,(i+1)%n+n,(i+1)%n] for i in range(n)],'chrome',False); rb(b,(0,0,21.6),(5.0,1.5,1.4),'inox',.2); rb(b,(-.1,0,27.6),(3.4,1.7,11),'noir_b',.5); [b.cyl((-.1,-.92,z),(-.1,.92,z),.5,'gold',n=12) for z in(24.4,27.6,30.8)]; return [fin(b,'couteau',30)]
def cuilleres(): # accroche au mur : louche, ecumoire, fouet
    b=MB(); rb(b,(0,-1,40),(70,1,2.4),'bois',.2)
    for k,x in enumerate(np.linspace(-30,30,6)):
        b.tube([(x,-.4,40),(x,1.6,40.6),(x,1.8,38.6)],.35,'gold',n=6); b.cyl((x,1.2,39),(x,1.2,12),.7,'inox',.55,n=10)
        if k%3==0: b.sph((x,2.6,9),(5,3.4,5),'inox',20)
        elif k%3==1: b.cyl((x,1.0,8),(x,1.5,8),5.4,'inox',n=28); [b.cyl((x+q*2*math.cos(a),1.5,8+q*2*math.sin(a)),(x+q*2*math.cos(a),1.56,8+q*2*math.sin(a)),.4,'black',n=8) for q in(1,2) for a in np.linspace(0,tau,6*q,endpoint=False)]
        else: rb(b,(x,1.2,7),(7,.5,11),'inox',.2)
    return [fin(b,'cuilleres')]
# ---------------------------------------------------------------- le chef : un cochon de 1,95 m
def chef():
    o=[]; b=MB()
    for s in(-1,1): sculpt(b,[cone((s*15,0,-28),(s*17,0,-78),17,11.5)],'pieds_poule',260,vox=2.4); sculpt(b,[ell((s*17,6,-81),(9,16,5)),ell((s*17,-2,-79),(8,8,6))],'noir_b',300,k=3,vox=1.4)
    sculpt(b,[ell((0,5,-6),(32,29,33)),ell((0,0,26),(28,22,27)),cone((-27,0,43),(27,0,43),13),ell((0,-2,-24),(29,24,20))],'tissu_b',2600,k=9,vox=1.9)
    sculpt(b,[ell((0,7.5,-8),(30,29.5,35))],'tablier',1500,sub=[rbox((0,-28,0),(60,33,70),1),rbox((0,20,40),(60,40,20),1)],k=1,vox=1.9,ks=1); sculpt(b,[tor((0,4,-7),33,1.3)],'tablier',240,vox=1.0)
    [b.sph((s*7,21.5-k*0,38-k*9),(1.7,1.2,1.7),'noir_b',10) for s in(-1,1) for k in range(2)]; sculpt(b,[tor((0,0,54),13.5,4.6)],'tomate',420,vox=1.1); sculpt(b,[cone((3,14,53),(6,22,42),3.6,2.0),cone((-2,14,53),(-3,23,44),3.2,1.8)],'tomate',200,k=2,vox=.9); o.append(fin(b,'corps',60))
    t=MB(); sculpt(t,[ell((0,2,14),(18,18,17)),ell((-9,7,7),(10,9,9)),ell((9,7,7),(10,9,9)),ell((0,10,2),(12,9,7)),cone((0,12,13),(0,19.5,12),9.4,8.0),cone((0,0,2),(0,0,-8),13,15)],'peau_c',2800,k=5,vox=1.05,ks=1.4,sub=[ell((s*8.2,18.6,20.5),(4.0,4.2,3.4)) for s in(-1,1)]+[ell((0,20.5,1.6),(8.4,7.5,2.6))])
    [t.sph((s*3.1,27.6,12.3),(1.7,.5,2.8),'noir_b',12) for s in(-1,1)]
    sculpt(t,[ell((0,27.0,12),(8.6,2.6,7.4))],'chair',420,k=.5,vox=.55,sub=[ell((s*3.1,29.4,12.3),(1.6,2.8,2.7)) for s in(-1,1)],ks=.5); sculpt(t,[ell((0,18,1.4),(7.8,6.5,1.7))],'gore',160,vox=.7)
    for s in(-1,1):
        for q in range(4): sculpt(t,[cone((s*(1.4+q*1.9),24.0-q*1.1,4.3),(s*(1.4+q*1.9),24.0-q*1.1,2.3),.85,.6)],'bone',18,vox=.3)
        sculpt(t,[cone((s*6.4,20.5,.6),(s*7.8,22.6,7.4),1.5,.4)],'bone',60,vox=.4); t.sph((s*8.2,17.4,20.4),3.2,'white',18); t.sph((s*7.9,19.6,20.3),1.45,'oeil_c',12); sculpt(t,[cone((s*3.4,20.6,23.0),(s*13,16.4,26.4),1.5,1.2)],'chocolat',120,vox=.6)
        sculpt(t,[ell((s*17,1,25),(7.5,2.4,10),rot('Y',s*42)),ell((s*21.5,5.0,24.6),(5.0,2.4,5.5),rot('Y',s*70))],'peau_c',360,k=2,vox=.75); sculpt(t,[ell((s*17.4,2.8,24.6),(4.8,1.5,7.2),rot('Y',s*42))],'chair',90,vox=.7)
    lt(t,[(15.5,25),(16.2,26),(16.6,37),(15.6,37.6)],'tissu_b',32,c=(0,-1,0)); sculpt(t,[ell((0,-1,44),(17,17,10))]+[ell((13.5*math.cos(a),-1+13.5*math.sin(a),44.5+2*math.sin(a*3)),8.6) for a in np.linspace(0,tau,8,endpoint=False)],'tissu_b',1300,k=2.2,vox=1.2); sculpt(t,[ell((9,14.0,31),(4.4,1.8,3.2)),ell((4,15.2,33),(2.4,1.2,2.0)),cone((9,14.8,30),(9.4,15.2,25.6),1.1,.8)],'gore',160,k=1,vox=.6); o.append(fin(t,'tete',60))
    h=MB(); sculpt(h,[cone((0,0,0),(0,38,0),12.5,10),ell((0,38,0),(10,8,10))],'tissu_b',500,k=3,vox=1.2); [ring(h,10.6-k*.3,.9,'tissu_b',26,(0,35+k*1.8,0),'Y',6) for k in range(3)]; o.append(fin(h,'bras_haut',60))
    a=MB(); sculpt(a,[ell((0,1,0),(9,9,9)),cone((0,2,0),(0,32,0),8.8,6.2),ell((0,37,0),(7.6,7.5,8.2))]+[cone((-5.5+3.6*k,41.5,3.5),(-5.5+3.6*k,42.0,-4.2),2.3,2.2) for k in range(4)]+[cone((7,36,2),(3.5,43,5.5),2.4,2.1)],'peau_c',1700,k=1.6,vox=.95); o.append(fin(a,'avant_bras',60))
    k_=MB(); k_.tube([(0,-5,0),(0,3,0),(0,12,0)],[1.9,2.1,1.8],'bois',n=12); [k_.cyl((s*1.6,y,0),(s*2.15,y,0),.6,'gold',n=10) for s in(-1,1) for y in(-2,3,8)]; rb(k_,(0,13.4,.4),(2.2,3.4,4.6),'inox',.3)
    P=[(15,4.5),(42,5.6),(43.4,4.0),(43.4,-13.4),(42.6,-14.4),(17,-14.4),(15,-12)]; Q=len(P); W=lambda z:.95 if z>-10 else .95*max(.02,(z+14.4)/4.4); vs=[(s*W(z),y,z) for s in(-1,1) for y,z in P]+[(s*.95,y,-10) for s in(-1,1) for y in(15,43.4)]
    k_.add([(s*.95,y,z) for s in(-1,1) for y,z in((15,4.5),(42,5.6),(43.4,4.0),(43.4,-10),(15,-10))],[[0,1,2,3,4],[9,8,7,6,5]]+[[i,i+5,(i+1)%5+5,(i+1)%5] for i in range(5)],'inox',False); k_.add([(-.95,15,-10),(-.95,43.4,-10),(.95,43.4,-10),(.95,15,-10),(0,15.6,-14.4),(0,43.0,-14.4)],[[0,1,5,4],[2,3,4,5],[1,2,5],[3,0,4]],'chrome',False); k_.cyl((-1.1,39.6,2.4),(1.1,39.6,2.4),1.1,'black',n=16)
    for s in(-1,1):
        n=60; hs=[1.7+1.0*math.sin(i*.31+s)+.9*math.sin(i*.83+2*s)+.4*math.sin(i*2.1) for i in range(n+1)] # nappe de sang au bord ondule, et coulures arrondies
        vs=[(s*1.0,15.05+i*28.2/n,z) for i in range(n+1) for z in(-10.2,-10.2+max(.6,hs[i]))]; k_.add(vs,[[2*i,2*i+2,2*i+3,2*i+1][::s] for i in range(n)],'gore',False)
        for i in range(17): y=16.2+i*1.62; q=1.8+3.4*abs(math.sin(i*2.3+s)); k_.cyl((s*.86,y,-9.6),(s*.86,y,-9.6+q),.30+.16*(i%3),'gore',n=8); k_.sph((s*.86,y,-9.6+q),(.34+.16*(i%3),)*3,'gore',8)
        rb(k_,(s*.50,29.2,-12.2),(.62,28.2,3.0),'gore',0)
    o.append(fin(k_,'hachoir',35)); return o
MODS={f.__name__:f for f in (conserve,bocal,epices,cereales,lait,farine,huile,vin,mug,livres,assiettes,essuie_tout,grille_pain,mixeur,bouilloire,theiere,casserole,poele,miche,fromage,pasteque,ananas,pot_ustensiles,balance,jambon,moulin,tomate,oeuf,sucre,bouchon,allumettes,sel,fraise,noix,capsule,olive,briquet,chantilly,biscuit,carotte,barriere_frites,lampe_bougie,rampe_fromage,beignet,rouleau,robinet,arche,couteau,cuilleres,chef)}
MODS.update(guinguette_soupe=lambda:guinguette('soupe',('canvas_r','canvas_w'),ds),guinguette_brochettes=lambda:guinguette('b',('vichy','canvas_w'),db),guinguette_pate=lambda:guinguette('p',('jaune_t','canvas_w'),dp),guinguette_gateau=lambda:guinguette('g',('rose_t','canvas_w'),dg))
MATS.update(vichy=(.1,.3,.7,0,.8),jaune_t=(.85,.55,.08,0,.8),rose_t=(.9,.35,.55,0,.8),oeil_c=(1,.1,.02,0,.3),papier_b=(.88,.86,.8,0,.8),tint=(.1,.45,.6,.1,.3),orange=(.9,.5,.08,0,.6))
if __name__=='__main__':
    OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/cuisine'); os.makedirs(OUT,exist_ok=True); want=[a for a in sys.argv[1:] if not a.startswith('--')]; want=want[0].split(',') if want else list(MODS)
    for n in want:
        reset(); o=MODS[n](); export(f'{OUT}/{n}.glb'); bb=[q.matrix_world@Vector(c) for q in o for c in q.bound_box]; lo=Vector([min(p[i] for p in bb) for i in range(3)]); hi=Vector([max(p[i] for p in bb) for i in range(3)]); print(n,sum(len(q.data.polygons) for q in o),[q.name for q in o],[round(v,1) for v in lo],[round(v,1) for v in hi],flush=True)
        if '--render' in sys.argv: c=(lo+hi)/2; r=(hi-lo).length/2; render(APERCU+f'/c_{n}.png',cam=tuple(c+Vector((.65,1.0,.40)).normalized()*r*2.9),tgt=tuple(c),res=(360,300),samples=8,lens=42)
