"""Pieces propres aux quatre vehicules de boss : bus de ramassage, camion-benne, depanneuse, camion-friteuse. Appele par cars.py (deco)."""
from common import *
MATS.update({'fromage':(.9,.65,.15,0,.5),'inox':(.6,.6,.62,1,.3),'huile':(1,.55,.06,0,.1),'peau':(.8,.5,.4,0,.5),'chair':(.75,.2,.16,0,.4),'plaque_r':(1,.15,.02,0,.5)})
def ecrit(b,t,p,h,m,R=None,ep=.012):
    """mot en relief, centre en p ; lisible depuis +y sans rotation"""
    c=bpy.data.curves.new('t','FONT'); c.body=t; c.size=h; c.extrude=ep; c.align_x='CENTER'; c.align_y='CENTER'; c.resolution_u=2
    o=bpy.data.objects.new('t',c); bpy.context.collection.objects.link(o); bpy.context.view_layer.update()
    me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    Q=(R or Matrix.Identity(3))@rot('Z',180)@rot('X',90)
    b.add([Vector(p)+Q@v.co for v in me.vertices],[list(q.vertices) for q in me.polygons],m,False); bpy.data.objects.remove(o)
def cote(s): return rot('Z',-90*s) # face tournee vers le cote s
def dent(b,p,d,L,r,m='bone',n=4): p=Vector(p); d=Vector(d).normalized(); b.cyl(p-d*.03,p+d*L,r,m,r2=.004,n=n,smooth=n>5)
def raye(b,c,dx,dz,m1='yellow',m2='dark',n=8,ep=.03,axe='x'):
    """planche a rayures de chantier : n bandes penchees"""
    for i in range(n):
        x0=-dx/2+dx*i/n; w=dx/n; s=dz*.35
        P=[(x0-s,-dz/2),(x0+w-s,-dz/2),(x0+w+s,dz/2),(x0+s,dz/2)]; P=[(min(dx/2,max(-dx/2,x)),z) for x,z in P]
        q=lambda x,y,z:(c[0]+x,c[1]+y,c[2]+z) if axe=='x' else (c[0]+y,c[1]+x,c[2]+z)
        vs=[q(x,e,z) for e in(-ep/2,ep/2) for x,z in P]; b.add(vs,[[3,2,1,0],[4,5,6,7]]+[[k,(k+1)%4,4+(k+1)%4,4+k] for k in range(4)],m1 if i%2 else m2,False)
def tete(b,p,r=.13,cheveux='red'):
    x,y,z=p; b.sph(p,(r*.92,r*1.02,r*1.12),'white',14); b.sph((x,y+r*1.02,z-.01),r*.27,'red',8)
    for s in(-1,1): b.sph((x+s*r*.38,y+r*.90,z+r*.32),r*.20,'black',7); b.sph((x+s*r*.98,y-r*.25,z+r*.25),r*.66,cheveux,8)
    b.box((x,y+r*.96,z-r*.52),(r*.95,r*.20,r*.16),'red',bev=.01)

def bus(c,b,fb,rb,k,yf,yr,ww,zc):
    zr=k['zr']; w=k['w']; W=c['st'][-1][6]; zb=c['st'][-1][1]; out=[]
    # pare-buffles en rails d'autoroute, dents soudees
    for z,d in((zb+.08,.34),(zb+.42,.30)):
        for s in(-1,1): fb.cyl((s*.62,yf-.1,z),(s*.62,yf+d,z),.045,'dark')
        P=[(x*W*1.06,yf+d+.05-.16*abs(x)**3,z) for x in np.linspace(-1,1,13)]
        for e in(-.075,0,.075): fb.tube([(x,y+(.05 if e else -.02),q+e) for x,y,q in P],.050,'metal',n=8)
        for i in range(8): x=(i-3.5)/3.5*.92; dent(fb,(x*W,yf+d+.08-.16*abs(x)**3,z),(x*.25,1,.05),.26,.055,'chrome')
    for s in(-1,1): fb.box((s*W*.86,yf+.18,zb+.55),(.07,.12,.95),'dark',bev=.015); fb.box((s*.44,yf+.26,zb+.55),(.07,.10,.80),'dark',bev=.015)
    fb.tube([(-W*.86,yf+.20,zb+1.02),(0,yf+.30,zb+1.06),(W*.86,yf+.20,zb+1.02)],.045,'dark')
    raye(fb,(0,yf+.335,zb+.86),W*1.62,.20,n=12)
    # feux de ramassage, fronton
    for y,s in((k['ry0']+.03,1),(k['ry1']-.05,-1)):
        b.box((0,y-s*.10,zr+.03),(1.86,.30,.30),'paint',bev=.05)
        ecrit(b,'RAMASSAGE' if s>0 else 'TERMINUS',(0,y+s*.055,zr+.03),.21,'black',None if s>0 else rot('Z',180))
        for x in(-.80,.80): b.lathe([(.115,-.02),(.115,.045),(.09,.05)],'dark',18,'Y',c=(x,y+s*.05-(0 if s>0 else .02),zr+.03)); b.lathe([(.09,s*.03),(.05,s*.06),(0,s*.065)],'bulb' if x>0 else 'taillight',16,'Y',c=(x,y+s*.05,zr+.03))
    # bandes noires et tole rivetee
    for s in(-1,1):
        for z in(.72,.88,1.27): b.box((s*(ww(-.5)+.012 if z<1.1 else ww(-.5)-.03),-.55,z),(.03,4.7,.055),'dark',bev=.01)
        b.box((s*(ww(-.5)+.012),-.45,1.10),(.05,2.6,.23),'dark',bev=.01); ecrit(b,'TRANSPORT DE CLOWNS',(s*(ww(-.5)+.040),-.45,1.10),.19,'yellow',cote(s))
        for i,(y,h) in enumerate(((.42,.52),(-1.55,.60))): # vitres bouchees a la tole
            if s*(1-2*i)<0: continue
            b.box((s*(w+.02),y,1.90),(.03,.78,h),'metal',bev=.01,R=rot('X',5*s)@rot('Y',-s*4))
            for a in(-1,1):
                for e in(-1,1): b.cyl((s*(w+.02),y+a*.33,1.90+e*h*.40),(s*(w+.06),y+a*.33,1.90+e*h*.40),.022,'chrome',n=6)
        # bras tombes des fenetres
        for y,m in((-.62,'yellow'),(-2.28,'pink')):
            if m=='pink' and s<0: continue
            b.tube([(s*(w-.06),y,1.52),(s*(w+.10),y,1.50),(s*(w+.15),y+.03,1.30),(s*(w+.13),y+.02,1.12)],[.05,.055,.05,.04],m,n=8); b.sph((s*(w+.13),y+.02,1.05),(.05,.06,.07),'white',10)
    # panneau stop, cote gauche
    q=[(.25*math.cos(math.radians(22.5+45*i)),.25*math.sin(math.radians(22.5+45*i))) for i in range(8)]; x0=-w-.42
    for m,e,r in(('red',.014,1),('white',.010,1.10)): b.add([(x0+a*r,1.02+y,1.78+z*r) for y in(-e,e) for a,z in q],[list(range(8)),list(range(8,16))[::-1]]+[[i,(i+1)%8,8+(i+1)%8,8+i] for i in range(8)],m,False)
    ecrit(b,'STOP',(x0,1.045,1.78),.17,'white'); b.box((-w-.10,1.02,1.78),(.20,.05,.06),'dark'); b.box((-w-.10,1.02,1.62),(.20,.05,.04),'dark')
    # galerie : malles, bouee, une poupee
    for s in(-1,1): b.tube([(s*.78,.9,zr+.02),(s*.82,.8,zr+.24),(s*.82,-2.5,zr+.24),(s*.78,-2.6,zr+.02)],.026,'dark'); [b.cyl((s*.80,y,zr-.02),(s*.82,y,zr+.24),.018,'dark',n=6) for y in np.linspace(.4,-2.2,5)]
    for y in(.8,-.3,-1.4,-2.5): b.cyl((-.82,y,zr+.24),(.82,y,zr+.24),.02,'dark',n=8)
    for (x,y,z),d,m,a in(((-.35,.30,.22),(.72,.52,.34),'leather',6),((.40,.10,.19),(.55,.80,.28),'wood',-8),((-.30,-.62,.26),(.62,.80,.42),'blue',4),((.36,-.95,.21),(.60,.50,.32),'leather',12),((.02,-1.75,.24),(1.10,.70,.38),'wood',-4),((-.25,-1.72,.52),(.52,.42,.22),'green',14)):
        b.box((x,y,zr+z),d,m,R=rot('Z',a),bev=.04); b.box((x,y,zr+z),(d[0]*1.02,.05,d[2]*1.03),'gold',R=rot('Z',a),bev=.01)
    b.tube([(.42+.24*math.cos(t),-.95+.24*math.sin(t),zr+.44) for t in np.linspace(0,2*math.pi,21)[:-1]],.07,'red',n=8,closed=True)
    tete(b,(.30,-1.72,zr+.60),.17,'green'); b.sph((.30,-1.74,zr+.40),(.20,.16,.16),'yellow',12)
    for s in(-1,1): # pavillons
        b.lathe([(0,-.20),(.05,-.20),(.05,.05),(.14,.28),(.15,.28),(.05,.07)],'chrome',18,'Y',c=(s*.42,k['ry0']-.18,zr+.28))
    for s in(-1,1): # dents le long du toit
        for i in range(9): dent(b,(s*.93,1.4-i*.5,zr-.05),(s*.9,0,.8),.20,.04,'chrome')
    # moteur a nu sur le nez
    e=MB(); y=2.62; z=zc(y); e.box((0,y,z+.05),(.60,.62,.14),'metal',bev=.03)
    for s in(-1,1): e.lathe([(.0,.34),(.13,.34),(.15,.30),(.15,-.10),(.10,-.16),(0,-.16)],'chrome',20,'Y',c=(s*.19,y-.05,z+.22)); [e.tube([(s*.30,y-.2+i*.14,z+.05),(s*.44,y-.2+i*.14,z+.10),(s*.50,y-.24+i*.14,z+.26)],.03,'chrome',n=8) for i in range(4)]
    o=e.obj('engine'); autosmooth(o,40); out.append(o)
    # les passagers
    p=MB()
    for i in range(5):
        y=-.55-i*.52
        for x in(-.62,.62):
            p.box((x,y-.20,1.45),(.72,.10,.75),'leather',bev=.04); p.box((x,y,1.12),(.72,.42,.12),'leather',bev=.04)
            if (i*3+(x>0))%4!=1: tete(p,(x+(.16 if i%2 else -.12),y+.02,1.86-.06*(i%2)),.125,['red','green','blue','pink'][(i+(x>0))%4]); p.sph((x+(.16 if i%2 else -.12),y,1.52),(.19,.14,.26),['yellow','red','blue','green','pink'][(i*2+(x>0))%5],12)
    p.box((0,-1.6,1.02),(1.9,2.9,.04),'dark'); o=p.obj('passagers'); autosmooth(o,45); out.append(o)
    return out

def benne(c,b,fb,rb,k,yf,yr,ww,zc):
    W=c['st'][-1][6]; zb=c['st'][-1][1]; zr=k['zr']; out=[]; w=k['w']
    # caisson compacteur : profil dans le plan y-z
    q=MB(); X=1.13; P=[(.92,1.02),(.92,2.66),(.72,2.84),(-2.05,2.84),(-2.72,2.52),(-3.22,1.86),(-3.10,1.30),(-2.62,1.02)]; n=len(P)
    q.add([(s*X,y,z) for s in(-1,1) for y,z in P],[list(range(n)),list(range(n,2*n))[::-1]]+[[i,n+i,n+(i+1)%n,(i+1)%n] for i in range(n)],'paint',False)
    for s in(-1,1):
        for y in(.70,.10,-.50,-1.10,-1.70): q.box((s*(X+.03),y,1.94),(.08,.10,1.74),'dark',bev=.02)
        q.box((s*(X+.02),-.55,2.74),(.10,2.9,.09),'metal',bev=.02); q.box((s*(X+.02),-.75,1.10),(.10,3.2,.12),'metal',bev=.02)
        q.box((s*(X+.055),-.80,1.24),(.03,2.9,.05),'neon2',bev=.01)
        q.box((s*(X+.075),-.50,2.02),(.03,2.5,.50),'paint2',bev=.01); ecrit(q,'NÉO-PROPRETÉ',(s*(X+.095),-.50,2.05),.34,'neon',cote(s))
        raye(q,(s*(X+.02),-2.32,1.30),1.1,.20,n=6,axe='y')
        q.cyl((s*(X+.06),-1.95,2.56),(s*(X+.06),-2.62,1.86),.065,'dark',n=14); q.cyl((s*(X+.06),-2.50,1.98),(s*(X+.06),-2.98,1.52),.036,'chrome',n=12)
    # gueule arriere : ouverture noire, dents, sacs, et ce qui reste du dernier client
    q.box((0,-2.98,2.02),(1.90,.40,.62),'black',R=rot('X',-37)); 
    for i in range(9): x=-.88+.22*i; dent(q,(x,-3.02,2.34),(0,-.55,-1),.30,.075); dent(q,(x+.10 if i<8 else x,-3.28,1.86),(0,-.1,1),.24,.065)
    for (x,z,r) in((-.55,1.98,.24),(-.10,1.92,.27),(.42,2.00,.25),(.70,1.90,.19)): q.sph((x,-3.12,z),(r,r*.8,r*.85),'black',10); q.cyl((x,-3.18,z+r*.7),(x+.02,-3.20,z+r*1.05),.03,'black',n=6)
    q.tube([(.12,-3.10,2.05),(.16,-3.36,2.12),(.14,-3.46,1.94)],[.055,.05,.04],'pink',n=8); q.sph((.14,-3.47,1.88),(.05,.05,.07),'white',10)
    q.tube([(-.34,-3.10,2.06),(-.38,-3.38,2.24),(-.36,-3.52,2.42)],[.075,.065,.05],'blue',n=8); q.sph((-.36,-3.60,2.46),(.09,.17,.07),'red',10)
    q.box((0,.94,2.20),(1.7,.06,1.0),'dark',bev=.02); q.box((0,-.6,2.88),(.9,2.2,.07),'metal',bev=.02)
    for i in range(4): q.box((0,.2-.5*i,2.93),(.8,.10,.04),'dark',bev=.01)
    o=q.obj('benne'); mod(o,'BEVEL',width=.012,segments=1,limit_method='ANGLE',angle_limit=math.radians(40)); apply(o); autosmooth(o,40); out.append(o)
    # machoire de devant : godet dente, levre du haut dentee, bras hydrauliques
    n=10; vs=[]; fs=[]; A=[(yf+.02,zb-.10),(yf+.50,zb-.16),(yf+.62,zb+.02)]
    for i in range(n+1):
        x=(i/n*2-1)*(W+.16)
        for y,z in A: vs.append((x,y-.10*abs(x/W)**3,z)); 
    for i in range(n):
        for j in range(2): a=i*3+j; fs.append([a,a+3,a+4,a+1])
    t=MB(); t.add(vs,fs,'metal',False); o=t.obj('t'); mod(o,'SOLIDIFY',thickness=.045); apply(o); fb.add([v.co for v in o.data.vertices],[list(p.vertices) for p in o.data.polygons],'metal',False); bpy.data.objects.remove(o)
    for i in range(9):
        x=(i-4)/4*(W+.06); y=yf+.60-.10*abs(x/W)**3; dent(fb,(x,y,zb+.02),(0,.45,1),.34,.085)
        if i<8: x+=.14; dent(fb,(x,yf+.42,1.22),(0,.45,-1),.36,.085,'chrome')
    fb.tube([(-W-.10,yf+.02,1.24),(-W*.9,yf+.36,1.26),(0,yf+.44,1.27),(W*.9,yf+.36,1.26),(W+.10,yf+.02,1.24)],.10,'dark',n=10); raye(fb,(0,yf+.535,1.28),W*1.5,.13,n=12)
    for s in(-1,1): fb.cyl((s*(W+.06),yf-.12,.72),(s*(W+.06),yf+.44,zb+.0),.05,'chrome',n=12); fb.cyl((s*(W+.06),yf-.30,.90),(s*(W+.06),yf+.08,.66),.08,'dark',n=14); fb.box((s*(W+.08),yf+.02,.98),(.10,.22,.60),'metal',bev=.02)
    # calandre lumineuse
    b.box((0,yf+.02,.98),(1.42,.05,.32),'dark',bev=.02); [b.box((0,yf+.05,.88+.07*i),(1.30,.02,.022),'neon') for i in range(4)]
    # toit : gyrophares, enseigne
    b.box((0,k['ry0']-.55,zr+.06),(1.5,.40,.10),'dark',bev=.03)
    for s in(-1,1): b.lathe([(.12,0),(.12,.05),(.10,.06)],'dark',18,c=(s*.60,k['ry0']-.55,zr+.10)); b.lathe([(.10,0),(.10,.12),(.06,.18),(0,.19)],'bulb',18,c=(s*.60,k['ry0']-.55,zr+.15))
    ecrit(b,'BROYÉ FRAIS',(0,k['ry0']-.36,zr+.20),.17,'neon2'); b.box((0,k['ry0']-.40,zr+.20),(1.0,.04,.22),'black',bev=.01)
    for s in(-1,1): # colonnes d'echappement, reservoirs, echelle
        b.tube([(s*1.02,1.06,.9),(s*1.04,1.06,2.95),(s*1.08,1.00,3.12)],.065,'chrome',n=14); b.tube([(s*1.03,1.06,1.6),(s*1.03,1.06,2.6)],.09,'dark',n=14)
        b.lathe([(0,-.42),(.20,-.42),(.23,-.36),(.23,.36),(.20,.42),(0,.42)],'chrome',22,'Y',c=(s*.98,.10,.62)); b.box((s*1.0,-.62,.62),(.40,.42,.36),'dark',bev=.03)
    for i in range(3): b.box((-1.20,-.20+.30*i,.40),(.05,.24,.03),'yellow')
    return out

def crane(c,b,fb,rb,k,yf,yr,ww,zc):
    W=c['st'][-1][6]; zb=c['st'][-1][1]; zr=k['zr']; out=[]; wf,wr,tx,rf,rr=c['wheels']; zp=1.46
    # chassis et ponts
    for y in(wf,wr): b.cyl((-1.0,y,rf),(1.0,y,rf),.085,'dark'); b.sph((0,y,rf),.20,'dark',14)
    for s in(-1,1):
        for y in(wf,wr): b.cyl((s*.35,y*.82,1.0),(s*.86,y,rf+.05),.05,'red'); b.cyl((s*.55,y*.78,1.25),(s*.66,y,rf+.05),.055,'chrome')
    b.box((0,-.1,.80),(.78,4.6,.16),'dark',bev=.03)
    # machoire chromee en guise de calandre, crane sur le nez
    y=yf+.02; b.box((0,y,1.12),(1.36,.06,.52),'black',bev=.03)
    for i in range(9): x=-.60+.15*i; b.box((x,y+.05,1.25+.03*abs(x)),(.125,.07,.24),'chrome',bev=.03); b.box((x,y+.05,.98+.03*abs(x)),(.125,.07,.22),'chrome',bev=.03)
    b.tube([(-.74,y+.03,1.28),(-.45,y+.06,1.42),(0,y+.07,1.44),(.45,y+.06,1.42),(.74,y+.03,1.28)],.05,'red',n=10); b.tube([(-.74,y+.03,1.00),(-.45,y+.06,.85),(0,y+.07,.83),(.45,y+.06,.85),(.74,y+.03,1.00)],.05,'red',n=10)
    z=zc(yf-.15); b.sph((0,yf-.10,z+.16),(.15,.17,.16),'bone',18); b.box((0,yf+.0,z+.05),(.17,.13,.10),'bone',bev=.03)
    for s in(-1,1): b.sph((s*.06,yf+.055,z+.18),.045,'black',10); b.tube([(s*.12,yf-.12,z+.24),(s*.30,yf-.12,z+.30),(s*.40,yf-.05,z+.46)],[.05,.035,.004],'bone',n=10)
    # soc de chasse-neige
    z0=zb-.40; H=.72; n=8
    for s in(-1,1):
        A=Vector((0,yf+.72,z0)); B=Vector((s*(W+.34),yf+.18,z0)); up=Vector((0,-.10,H)); vs=[]; fs=[]
        for i in range(n+1):
            p=A.lerp(B,i/n)
            for j in range(5): t=j/4; vs.append(p+up*t+Vector((0,-.18*math.sin(t*math.pi)+.05*t,0)))
        for i in range(n):
            for j in range(4): a=i*5+j; fs.append([a,a+5,a+6,a+1])
        t=MB(); t.add(vs,fs,'metal'); o=t.obj('t'); mod(o,'SOLIDIFY',thickness=.035); apply(o); fb.add([v.co for v in o.data.vertices],[list(p.vertices) for p in o.data.polygons],'metal',False); bpy.data.objects.remove(o)
        d=(B-A).normalized().cross(Vector((0,0,1))); d=d if d.y>0 else -d
        for i in range(6): dent(fb,A.lerp(B,(i+.5)/6.3)+up*.95,d+Vector((0,0,.25)),.34,.06,'bone',n=8)
        for t in(.10,.45): p=A.lerp(B,.15)+up*t; q=A.lerp(B,.92)+up*t; fb.cyl(p+d*.03,q+d*.03,.035,'yellow')
        fb.cyl((s*.5,yf-.15,zb+.10),(s*.46,yf+.24,zb-.02),.055,'dark')
    # plateau
    for s in(-1,1): b.box((s*.98,-1.98,zp+.16),(.07,2.35,.36),'paint',bev=.02); b.box((s*1.02,-1.98,zp+.16),(.03,2.2,.06),'red',bev=.01); ecrit(b,'DÉPANNAGE',(s*1.02,-1.98,zp+.27),.16,'red',cote(s))
    b.box((0,-1.95,zp),(1.95,2.45,.08),'metal',bev=.01); raye(b,(0,yr-.06,zp-.12),1.9,.24,n=10)
    # voitures compressees
    for (x,y,z),d,m,a in(((-.45,-1.25,.30),(.78,.62,.46),'blue',4),((.42,-1.20,.27),(.72,.70,.40),'red',-7),((-.02,-1.22,.70),(.80,.66,.36),'green',10)):
        b.box((x,y,zp+z),d,m,R=rot('Z',a),bev=.03)
        for i in range(4): b.box((x,y,zp+z-d[2]*.36+i*d[2]*.24),(d[0]*1.03,d[1]*1.03,.03),'dark',R=rot('Z',a+(i%2)*4-2)@rot('Y',(i%3-1)*4))
        b.lathe([(.11,-.02),(.11,.02),(.06,.03)],'rubber',14,'Y',c=(x+.1,y-d[1]*.53,zp+z-.03))
    # la grue : fleche en treillis, treuil, cable, crochet et le client accroche
    g=MB(); P0=Vector((0,-1.72,zp+.10)); P1=Vector((0,-3.30,3.30)); u=(P1-P0).normalized(); v=Vector((0,u.z,-u.y))
    for s in(-1,1): g.cyl(P0+Vector((s*.44,0,0)),P1+Vector((s*.12,0,0)),.055,'yellow'); g.cyl(Vector((s*.56,-2.72,zp)),P0.lerp(P1,.62)+Vector((s*.24,0,0)),.045,'yellow'); g.cyl(Vector((s*.40,-1.10,zp+.1)),P0.lerp(P1,.45)+Vector((s*.30,0,0)),.06,'dark',n=14); g.cyl(P0.lerp(P1,.22)+Vector((s*.38,.35,.12)),P0.lerp(P1,.45)+Vector((s*.30,0,0)),.035,'chrome',n=12)
    for i in range(6): a=P0.lerp(P1,.08+.15*i); e=P0.lerp(P1,.08+.15*(i+1)); wa=.44-.32*(.08+.15*i); we=.44-.32*(.08+.15*(i+1)); h=1 if i%2 else -1; g.cyl(a+Vector((h*wa,0,0)),e+Vector((-h*we,0,0)),.028,'yellow',n=8)
    g.lathe([(.14,-.05),(.18,-.04),(.15,0),(.18,.04),(.14,.05)],'dark',22,'X',c=P1); g.cyl(P1-Vector((.2,0,0)),P1+Vector((.2,0,0)),.04,'chrome')
    g.lathe([(.20,-.30),(.24,-.28),(.24,-.25),(.13,-.24),(.13,.24),(.24,.25),(.24,.28),(.20,.30)],'metal',22,'X',c=(0,-1.80,zp+.42)); g.cyl((0,-1.80,zp+.62),P1+Vector((0,.12,.16)),.013,'chrome',n=6)
    H=P1+Vector((0,-.17,-1.02)); g.cyl(P1+Vector((0,-.17,0)),H,.013,'chrome',n=6); g.sph(H+Vector((0,0,-.06)),(.10,.10,.13),'red',14)
    g.tube([H+Vector((0,.02,-.16)),H+Vector((0,.02,-.30)),H+Vector((0,-.10,-.42)),H+Vector((0,-.22,-.34)),H+Vector((0,-.23,-.22)),H+Vector((0,-.19,-.14))],[.05,.05,.055,.045,.03,.005],'chrome',n=10)
    B=H+Vector((0,-.12,-.52)); g.sph(B+Vector((0,0,-.16)),(.17,.13,.24),'yellow',14); tete(g,tuple(B+Vector((.05,-.04,.14))),.13,'pink') # pris par le col
    for s in(-1,1): g.tube([B+Vector((s*.14,0,-.02)),B+Vector((s*.27,-.02,-.20)),B+Vector((s*.24,.02,-.42))],.045,'yellow',n=8); g.sph(B+Vector((s*.24,.02,-.46)),.055,'white',8); g.tube([B+Vector((s*.08,0,-.34)),B+Vector((s*.13,.02,-.62)),B+Vector((s*.10,-.03,-.86))],.06,'blue',n=8); g.sph(B+Vector((s*.10,.03,-.92)),(.07,.16,.06),'red',10)
    o=g.obj('grue'); autosmooth(o,40); out.append(o)
    # cheminees, rampe de gyrophares
    for s in(-1,1): b.tube([(s*.96,k['y1']-.16,1.3),(s*.96,k['y1']-.16,2.90),(s*1.02,k['y1']-.24,3.06)],.075,'chrome',n=16); b.tube([(s*.96,k['y1']-.16,1.7),(s*.96,k['y1']-.16,2.5)],.10,'dark',n=16); [b.lathe([(.102,0),(.114,.012),(.102,.024)],'chrome',16,c=(s*.96,k['y1']-.16,1.76+.16*i)) for i in range(5)]
    y=(k['ry0']+k['ry1'])/2; b.box((0,y,zr+.09),(1.5,.26,.05),'dark',bev=.02)
    for i in range(5): x=-.60+.30*i; b.lathe([(.11,0),(.11,.10),(.07,.16),(0,.17)],'bulb' if i%2==0 else 'taillight',16,c=(x,y,zr+.11))
    e=MB(); y=(k['y0']+yf)/2; z=zc(y); e.box((0,y,z+.10),(.62,.70,.24),'metal',bev=.03); e.box((0,y,z+.32),(.40,.62,.22),'chrome',bev=.06)
    for i in range(7): e.box((0,y-.25+i*.084,z+.34),(.425,.018,.21),'metal',bev=.006)
    for s in(-1,1): e.box((s*.13,y+.04,z+.52),(.20,.44,.18),'red',bev=.05); [e.tube([(s*.28,y-.24+i*.16,z+.08),(s*.50,y-.24+i*.16,z+.20),(s*.58,y-.30+i*.16,z+.42)],.038,'chrome',n=10) for i in range(4)]
    o=e.obj('engine'); autosmooth(o,40); out.append(o)
    return out
def friteuse(c,b,fb,rb,k,yf,yr,ww,zc):
    """camion-friteuse : caisson de restauration, bacs d'huile bouillante sur le toit, fourchettes en pare-chocs"""
    W=c['st'][-1][6]; zb=c['st'][-1][1]; zr=k['zr']; out=[]; r=np.random.default_rng(77); X=1.12; y0,y1=.92,-3.02; zt=2.62
    q=MB(); q.box((0,(y0+y1)/2,(1.02+zt)/2),(2*X,y0-y1,zt-1.02),'paint',bev=.10)
    for z,m in((1.10,'metal'),(zt-.04,'metal')): q.box((0,(y0+y1)/2,z),(2*X+.06,y0-y1+.06,.10),m,bev=.02)
    q.box((0,(y0+y1)/2,1.30),(2*X+.03,y0-y1+.03,.20),'paint2',bev=.01)
    # comptoir ouvert a droite : on voit la cuisine, le cuisinier et ce qui pend
    q.box((X-.02,-.95,1.98),(.10,2.30,.86),'black',bev=.01); q.box((X+.03,-.95,2.06),(.02,2.10,.60),'dark',bev=.0)
    for y in(-2.12,.22): q.box((X+.04,y,1.98),(.09,.08,.94),'chrome',bev=.02)
    q.box((X+.05,-.95,2.43),(.09,2.42,.07),'chrome',bev=.02); q.box((X+.17,-.95,1.53),(.40,2.46,.07),'chrome',bev=.02); q.box((X+.06,-.95,2.36),(.05,2.1,.05),'bulb',bev=.01)
    for i in range(12): # auvent raye
        y=.24-2.42*(i+.5)/12; q.box((X+.36,y,2.40),(.70,2.42/12,.035),'canvas_r' if i%2 else 'canvas_w',R=rot('Y',20),bev=.0); q.cyl((X+.685,y-.10,2.275),(X+.685,y+.10,2.275),.055,'canvas_r' if i%2 else 'canvas_w',n=8)
    for i,y in enumerate((-.10,-.62,-1.55,-1.95)): # cornets sur le comptoir
        q.cyl((X+.20,y,1.565),(X+.20,y,1.76),.055,'red' if i%2 else 'paint2',r2=.10,n=14)
        for j in range(9): a=j*2.4; q.box((X+.20+.05*math.cos(a),y+.05*math.sin(a),1.82+.03*(j%3)),(.026,.026,.20),'fromage',R=rot('X',r.uniform(-14,14))@rot('Y',r.uniform(-14,14)))
    tete(q,(X-.06,-1.12,2.10),.17,'white'); q.cyl((X-.06,-1.12,2.22),(X-.06,-1.12,2.36),.13,'white',n=16); q.sph((X-.08,-1.12,1.80),(.14,.24,.20),'white',12) # le cuistot, qui se penche
    for s in(-1,1): q.tube([(X-.06,-1.12+s*.22,1.84),(X+.14,-1.12+s*.30,1.70),(X+.28,-1.12+s*.20,1.62)],.05,'white',n=8)
    # flanc gauche : enseigne, ardoise, hublot
    q.box((-X-.03,-.95,1.98),(.05,2.9,.72),'paint2',bev=.02); ecrit(q,'LA FRITEUSE',(-X-.065,-.95,2.08),.44,'yellow',cote(-1),.02); ecrit(q,'CUISSON EN MARCHE',(-X-.065,-.95,1.76),.17,'white',cote(-1))
    ecrit(q,'LA FRITEUSE',(X+.04,-.95,1.30),.19,'yellow',cote(1)); ecrit(q,'CLIENT BIEN CUIT',(-X-.03,-.95,1.30),.17,'yellow',cote(-1))
    # arriere : porte, bouteilles de gaz, louche et mains
    q.box((0,y1-.03,1.86),(1.0,.05,1.30),'metal',bev=.03); q.box((.36,y1-.08,1.80),(.05,.07,.34),'chrome',bev=.02); ecrit(q,'SORTIE DES PLATS',(0,y1-.07,2.28),.12,'red',rot('Z',180))
    for s in(-1,1): q.lathe([(0,0),(.20,0),(.23,.06),(.23,.74),(.16,.88),(.06,.90),(.06,1.0),(0,1.0)],'red' if s>0 else 'blue',22,c=(s*.82,y1-.22,1.02)); q.box((s*.82,y1-.22,1.38),(.50,.50,.05),'dark',bev=.01); q.box((s*.82,y1-.22,1.70),(.50,.50,.05),'dark',bev=.01)
    # le toit : deux bacs d'huile bouillante, paniers et clients
    for yb,sg in((.10,1),(-1.72,-1)):
        for a,d in(((0,yb+.72,zt+.20),(1.86,.10,.44)),((0,yb-.72,zt+.20),(1.86,.10,.44)),((.90,yb,zt+.20),(.10,1.44,.44)),((-.90,yb,zt+.20),(.10,1.44,.44))): q.box(a,d,'inox',bev=.02)
        q.box((0,yb,zt+.28),(1.74,1.36,.03),'huile',bev=.0)
        for _ in range(20): x,y=r.uniform(-.78,.78),r.uniform(-.58,.58); q.sph((x,yb+y,zt+.295),(r.uniform(.03,.09),)*2+(.03,),'huile',8)
        for _ in range(26): x,y=r.uniform(-.76,.76),r.uniform(-.58,.58); q.box((x,yb+y,zt+.32+r.uniform(0,.06)),(.07,.07,.44),'fromage',R=rot('Z',r.uniform(0,180))@rot('X',r.uniform(30,85)))
    for x,yb,a in((-.42,.10,-12),(.44,-1.72,10)): # panier a frites grillage, un client dedans
        R_=rot('Z',a); Z0=zt+.34
        def P(u,v,w): return Vector((x,yb,Z0))+R_@Vector((u,v,w))
        for w in(0,.20,.40): q.tube([P(-.30,-.44,w),P(.30,-.44,w),P(.30,.44,w),P(-.30,.44,w)],.018,'chrome',n=6,closed=True)
        for i in range(6): u=-.30+.12*i; q.tube([P(u,-.44,.40),P(u,-.44,0),P(u,.44,0),P(u,.44,.40)],.011,'chrome',n=5)
        for i in range(8): v=-.44+.126*i; q.tube([P(-.30,v,.40),P(-.30,v,0),P(.30,v,0),P(.30,v,.40)],.011,'chrome',n=5)
        s=1 if a>0 else -1; q.tube([P(0,-.44,.40),P(0,-.80,.66),P(0,-1.10,.70)],.035,'dark',n=10)
        tete(q,tuple(P(.02,.14,.36)),.15,'fromage'); q.sph(P(0,-.10,.18),(.20,.26,.16),'white',12)
        for d in(-1,1): q.tube([P(d*.16,.02,.24),P(d*.38,.10,.52),P(d*.40,.02,.80)],.045,'peau',n=8); q.sph(P(d*.40,.02,.86),(.05,.05,.07),'peau',8)
    # cornet geant au-dessus de la cabine
    q.lathe([(0,0),(.26,0),(.50,.66),(.47,.66),(.24,.05),(0,.05)],'red',28,c=(0,1.62,zr+.03)); ecrit(q,'FRITES',(0,1.62+.41,zr+.40),.20,'yellow',rot('X',-20))
    for i in range(24): a=i*2.399; rr=.40*math.sqrt((i+.5)/24); q.box((rr*math.cos(a),1.62+rr*math.sin(a),zr+.80+.10*((i*7)%4)/3-.25*rr),(.085,.085,.80),'fromage',R=rot('Y',rr*42*math.cos(a))@rot('X',-rr*42*math.sin(a)))
    for s in(-1,1): q.tube([(s*.11,1.98,zr+.62),(s*.14,2.10,zr+.92),(s*.13,2.02,zr+1.10)],[.05,.045,.04],'peau',n=8); [q.cyl((s*.13+.03*(j-1),2.02,zr+1.10),(s*.13+.05*(j-1),2.03,zr+1.24),.015,'peau',n=6) for j in range(3)]
    o=q.obj('benne'); autosmooth(o,40); out.append(o) # meme nom de piece que l'eboueur : la casse la connait
    # pare-chocs : une rangee de fourchettes geantes, et un gril rougeoyant pour calandre
    fb.box((0,yf+.12,zb+.16),(2*W+.24,.18,.24),'inox',bev=.05); raye(fb,(0,yf+.225,zb+.16),W*1.7,.15,'yellow','red',n=12)
    for i in range(5):
        x=(i-2)/2*(W-.10); R_=rot('Z',-(i-2)*5); O=Vector((x,yf+.16,zb+.12))
        P=lambda u,v,w:O+R_@Vector((u,v,w))
        fb.tube([P(0,0,0),P(0,.20,-.04),P(0,.36,.02)],[.045,.05,.075],'chrome',n=10); fb.box(P(0,.40,.03),(.30,.09,.05),'chrome',bev=.02,R=R_)
        for j in range(4): u=-.12+.08*j; fb.tube([P(u,.40,.03),P(u,.62,.06),P(u,.86,.16)],[.022,.020,.004],'chrome',n=8)
    fb.box((0,yf+.04,1.02),(1.50,.06,.46),'black',bev=.02); fb.box((0,yf+.06,1.02),(1.40,.02,.38),'plaque_r',bev=.0)
    for i in range(12): x=-.66+.12*i; fb.cyl((x,yf+.12,.80),(x,yf+.12,1.24),.022,'dark',n=8)
    fb.box((0,yf+.12,.79),(1.52,.07,.06),'chrome',bev=.02); fb.box((0,yf+.12,1.25),(1.52,.07,.06),'chrome',bev=.02)
    for x,y in((-.34,.10),(.28,-.02)): fb.tube([(x-.14,yf+.17,1.02+y),(x,yf+.19,1.06+y),(x+.16,yf+.17,1.0+y)],[.05,.06,.05],'chair',n=10) # deux saucisses, ou presque
    # cheminees de cuisine
    for s in(-1,1): b.tube([(s*1.03,1.02,.9),(s*1.05,1.02,2.80)],.075,'chrome',n=14); b.lathe([(.10,0),(.17,.05),(.17,.09),(.02,.20),(0,.20)],'chrome',18,c=(s*1.05,1.02,2.84))
    for s in(-1,1): b.lathe([(0,-.42),(.20,-.42),(.23,-.36),(.23,.36),(.20,.42),(0,.42)],'fromage',22,'Y',c=(s*.98,.10,.62)); b.box((s*1.0,-.62,.62),(.40,.42,.36),'dark',bev=.03)
    return out
DECO={'bus':bus,'benne':benne,'crane':crane,'friteuse':friteuse}
