import sys,os,json; sys.path.insert(0,os.path.dirname(__file__))
from sdf import *
V3=Vector; pi=math.pi; tau=2*pi
def C(r,a,z=0): return V3((r*math.cos(a),r*math.sin(a),z))
def ring(b,R,r,m,n=64,c=(0,0,0),ax='X',seg=6):
    c=V3(c); P=[]
    for i in range(n):
        t=tau*i/n; q=(math.cos(t)*R,math.sin(t)*R); P.append(c+V3({'X':(0,q[0],q[1]),'Y':(q[0],0,q[1]),'Z':(q[0],q[1],0)}[ax]))
    b.tube(P,r,m,n=seg,closed=True)
def bulb(b,p,r=.07,m='bulb'):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=r); b.bm(bm,m,Matrix.Translation(p))
def sculpt(b,add,m,tris,sub=(),k=.3,vox=.15,M=None,ks=None): 
    v,f=mesh(add,sub,k=k,ks=ks or k*.6,vox=vox,tris=tris); b.add(v,f,m,True,M)
def fin(b,n,a=40,loc=None):
    o=b.obj(n); autosmooth(o,a)
    if loc: o.location=loc
    return o
def truss(b,a,c,w,m,seg=6,r=.05,rd=.03):
    a=V3(a);c=V3(c); z=(c-a).normalized(); x=z.orthogonal().normalized(); 
    if abs(z.x)<.9: x=(V3((1,0,0))-z*z.x).normalized()
    y=z.cross(x); K=[(x+y)*w/2,(y-x)*w/2,(-x-y)*w/2,(x-y)*w/2]
    for k in K: b.cyl(a+k,c+k,r,m,n=6,caps=False)
    for i in range(seg):
        p=a.lerp(c,i/seg);q=a.lerp(c,(i+1)/seg)
        for j in range(4): b.cyl(p+K[j],q+K[(j+1)%4],rd,m,n=4,caps=False)
def awning(b,cx,y0,y1,z0,z1,w,n=12,val=.35,ms=('canvas_r','canvas_w')):
    """toile rayee inclinee avec festons"""
    for i in range(n):
        x0=cx-w/2+w*i/n;x1=x0+w/n; m=ms[i%2]
        b.add([(x0,y0,z0),(x1,y0,z0),(x1,(y0+y1)/2,(z0+z1)/2-.06),(x0,(y0+y1)/2,(z0+z1)/2-.06),(x1,y1,z1),(x0,y1,z1)],[[0,1,2,3],[3,2,4,5]],m)
        P=[(x1,y1,z1),(x0,y1,z1)]+[((x0+x1)/2-math.cos(pi*t/6)*w/n/2,y1,z1-val*.45-math.sin(pi*t/6)*val*.55) for t in range(7)]
        b.add(P,[list(range(9))],m,False)
# ---------------------------------------------------------------- grands maneges
def ferris():
    R=22;H=26; b=MB()
    for s in(-1,1):
        for q in(-1,1):
            truss(b,(s*3.2,q*11,0),(s*2.6,0,H),.9,'white',14,.09,.05); b.tube([(s*3.72,q*11*(1-t),H*t) for t in np.linspace(.02,.97,8)],.05,'neon' if q>0 else 'neon2',n=6)
        b.cyl((s*3.0,0,H),(s*1.9,0,H),.7,'metal',n=24); b.lathe([(0,s*3.5),(1.4,s*3.4),(1.5,s*3.2),(1.3,s*3.0)],'gold',32,'X',c=(0,0,H)); ring(b,1.55,.07,'neon2',32,(s*3.4,0,H))
        b.cyl((s*3.0,-8.6,5.6),(s*3.0,8.6,5.6),.12,'white')
    b.box((0,0,.3),(9,25,.6),'concrete',bev=.08); b.box((0,0,.75),(5.5,10,.35),'wood',bev=.03)
    for i in range(24): bulb(b,V3((4.55,-11.5+i,.66)),.09); bulb(b,V3((-4.55,-11.5+i,.66)),.09)
    r=MB(); n=16
    for s in(-1,1):
        x=s*1.7
        ring(r,R,.13,'white',64,(x,0,0)); ring(r,R-1.2,.07,'white',64,(x,0,0)); ring(r,R*.55,.09,'white',48,(x,0,0))
        ring(r,R+.05,.075,'neon2',96,(x+s*.16,0,0)); ring(r,R*.55,.07,'neon',64,(x+s*.13,0,0)); ring(r,R*.28,.07,'bulb',48,(x+s*.10,0,0))
        for i in range(n):
            a=tau*i/n; d=V3((0,math.cos(a),math.sin(a))); e=V3((0,-d.z,d.y)); O=V3((x,0,0))
            r.cyl(O+d*.6,O+d*R,.075,'white',n=6,caps=False); 
            a2=a+tau/n/2; d2=V3((0,math.cos(a2),math.sin(a2))); r.cyl(O+d*R*.55,O+d2*R,.045,'white',n=5,caps=False); r.cyl(O+d2*R,O+V3((0,math.cos(a+tau/n),math.sin(a+tau/n)))*R*.55,.045,'white',n=5,caps=False)
            # etoile de neon
            r.cyl(O+d*R*.30+V3((s*.12,0,0)),O+d*R*.93+V3((s*.12,0,0)),.05,('neon','neon2','bulb')[i%3] if i%2==0 else 'neon2',n=5,caps=False)
            for k in range(5): bulb(r,O+d2*(R*.62+k*1.75)+V3((s*.1,0,0)),.10)
    r.cyl((-2,0,0),(2,0,0),.62,'metal',n=24)
    for i in range(n):
        a=tau*i/n; d=V3((0,math.cos(a),math.sin(a))); r.cyl(d*R-V3((1.7,0,0)),d*R+V3((1.7,0,0)),.09,'metal',n=8)
    g=MB(); g.lathe([(0,-2.65),(.9,-2.6),(1.2,-2.2),(1.25,-1.65),(1.18,-1.65),(1.1,-2.15),(.0,-2.4)],'tint',24); g.lathe([(1.45,-.45),(.8,-.12),(.0,.05)],'tint',24); g.lathe([(1.45,-.45),(1.3,-.44),(0,-.05)],'white',24)
    g.cyl((0,0,-2.5),(0,0,0),.05,'chrome',n=8); ring(g,1.26,.04,'bulb',24,(0,0,-1.64),'Z'); g.cyl((-1.7,0,0),(1.7,0,0),.06,'metal',n=8)
    for i in range(4): p=C(1.18,tau*i/4+.4); g.cyl(p+V3((0,0,-1.7)),p+V3((0,0,-.4)),.025,'chrome',n=6)
    o=[fin(b,'base'),fin(r,'rotor',loc=(0,0,H)),fin(g,'cabin')]; return o
def horse(b,M,col):
    A=[ell((0,0,1.0),(.20,.48,.23)),cone((0,.36,1.08),(0,.62,1.48),.15,.10),cone((0,.62,1.50),(0,.90,1.36),.095,.062),cone((.05,.60,1.58),(.055,.60,1.68),.03,.01),cone((-.05,.60,1.58),(-.055,.60,1.68),.03,.01)]
    for s,(k,f) in((-1,(.30,.55)),(1,(.62,.40))): A+=[cone((s*.10,.34,.92),(s*.11,.34+k*.5,.62),.085,.05),cone((s*.11,.34+k*.5,.62),(s*.11,.34+k*.35,.30),.05,.04)]
    for s,k in((-1,-.35),(1,-.12)): A+=[cone((s*.11,-.34,.95),(s*.12,-.30+k*.5,.60),.11,.055),cone((s*.12,-.30+k*.5,.60),(s*.12,-.42+k*.6,.26),.05,.04)]
    sculpt(b,A,col,520,k=.07,vox=.035,M=M); sculpt(b,[cone((0,.30,1.30),(0,.55,1.64),.05,.06),cone((0,-.46,1.10),(0,-.72,.70),.07,.03)],'gold',90,k=.05,vox=.03,M=M)
    b.box((0,0,1.22),(.36,.36,.08),'canvas_r',bev=.03,M=M)
    for s in(-1,1): bulb(b,M@V3((s*.075,.74,1.47)),.022,'taillight')
def carousel():
    b=MB(); b.lathe([(8.6,0),(8.6,.35),(8.2,.35),(8.2,.55),(0,.55)],['wood','wood','red','wood'],48); 
    for i in range(48): bulb(b,C(8.63,tau*i/48,.2),.06)
    r=MB(); r.lathe([(0,.62),(7.8,.62),(7.9,.50)],'wood',48); 
    n=24
    r.lathe([(1.7,.6),(1.9,.9),(1.6,1.1),(1.6,4.2),(2.2,4.8)],['gold','gold','white','gold'],16)
    for i in range(8):
        a=tau*(i+.5)/8; p=C(1.62,a,2.6); r.box(p,(.05,.9,2.0),'chrome',R=Matrix.Rotation(a,3,'Z')); r.box(p,(.03,1.05,2.2),'gold',R=Matrix.Rotation(a,3,'Z'))
    for i in range(n): # toit raye
        a,c=tau*i/n,tau*(i+1)/n; m=('canvas_r','canvas_w')[i%2]
        r.add([C(8.4,a,4.7),C(8.4,c,4.7),C(4,c,6.2),C(4,a,6.2),C(.25,c,8.4),C(.25,a,8.4)],[[0,1,2,3],[3,2,4,5]],m)
        P=[C(8.4,c,4.72),C(8.4,a,4.72)]+[C(8.42,a+(c-a)*t/6,4.05-.35*math.sin(pi*t/6)) for t in range(7)]; r.add(P,[list(range(9))],('gold','red')[i%2],False)
        for t in(.25,.75): bulb(r,C(8.5,a+(c-a)*t,4.55),.075)
        for t in range(1,6): bulb(r,C(8.4,a).lerp(C(.25,a),t/6)+V3((0,0,4.7+(1.5*min(1,(t/6*8.15)/4.4)+2.2*max(0,(t/6*8.15-4.4)/3.75))+.08)),.05)
    r.lathe([(8.4,4.7),(1.7,4.9)],'dark',48); ring(r,8.45,.05,'neon2',64,(0,0,4.78),'Z'); r.lathe([(.3,8.3),(.45,8.5),(.1,9.0),(.0,9.6)],'gold',16); ring(r,5.0,.04,'neon',48,(0,0,4.72),'Z')
    cols=['white','pink','black','gold','blue','red']
    for i in range(18):
        rr=6.6 if i%3 else 4.2; a=tau*i/18; z=.45+.35*math.sin(i*2.4); p=C(rr,a); r.cyl(p+V3((0,0,.6)),p+V3((0,0,4.75)),.035,'gold',n=8)
        horse(r,Matrix.Translation(p+V3((0,0,z+.25)))@Matrix.Rotation(a+0,4,'Z')@Matrix.Translation((0,-.05,0)),cols[i%6])
    return [fin(b,'base'),fin(r,'rotor')]
def bigtop():
    R=30;n=48;E=8.0; pr=[(R,E),(24,10.2),(17,13.4),(10,17.2),(5,20.5),(1.2,24)]; b=MB(); w=MB()
    op=.36 # demi-angle des ouvertures (axe Y)
    isop=lambda a: min(abs(((a-pi/2+pi)%tau)-pi),abs(((a+pi/2+pi)%tau)-pi))<op
    for i in range(n):
        a,c=tau*i/n,tau*(i+1)/n; m=('canvas_r','canvas_w')[i%2]; vs=[];fs=[]
        for k,(r,z) in enumerate(pr): vs+=[C(r,a,z),C(r*.992,(a+c)/2,z-.12*(k<5)),C(r,c,z)]
        for k in range(len(pr)-1): o=k*3; fs+=[[o,o+1,o+4,o+3],[o+1,o+2,o+5,o+4]]
        b.add(vs,fs,m)
        P=[C(R,c,E+.02),C(R,a,E+.02)]+[C(R+.03,a+(c-a)*t/6,E-1.0-.5*math.sin(pi*t/6)) for t in range(7)]; b.add(P,[list(range(9))],('yellow','red')[i%2],False)
        mid=(a+c)/2
        if not isop(mid): w.add([C(R-.1,a,0),C(R-.35,mid,0),C(R-.1,c,0),C(R-.1,c,E),C(R-.35,mid,E),C(R-.1,a,E)],[[0,1,4,5],[1,2,3,4]],m)
        if i%2==0:
            for k in range(1,16):
                rr=R-(R-1.5)*k/16; z=float(np.interp(rr,[p[0] for p in pr[::-1]],[p[1] for p in pr[::-1]])); bulb(b,C(rr,a,z+.12),.09); 
                if k%2: bulb(b,C(rr,a,z-.25),.07)
        bulb(b,C(R+.1,mid,E-.35),.11)
    ring(b,R+.05,.09,'neon2',96,(0,0,E+.1),'Z'); b.lathe([(1.4,23.8),(1.5,24.2),(.3,25)],'gold',16); b.cyl((0,0,24),(0,0,30),.1,'metal'); b.add([(0,0,29.8),(0,0,28.2),(2.6,.3,28.7),(3.2,0,29.3)],[[0,1,2,3]],'red')
    st=MB()
    for i in range(4): p=C(13,pi/4+i*pi/2); st.cyl(p,p+V3((0,0,15.6)),.28,'white',n=14); [st.lathe([(.30,2+j*2),(.30,3+j*2)],'red',14,c=(p.x,p.y,0)) for j in range(7)]
    for s in(-1,1): # montants d'entree
        for q in(-1,1): p=C(R,s*pi/2+q*op); st.cyl(p,p+V3((0,0,E)),.3,'gold',n=12); [bulb(b,p+V3((0,s*.35,.5+.6*j)),.09) for j in range(12)]
    # gradins
    for s in(0,pi):
        for k in range(5):
            r0=21.0+k*1.35; h=.55+.55*k; A=np.linspace(s-.92,s+.92,20); vs=[];fs=[]
            for a in A: vs+=[C(r0,a,0),C(r0,a,h),C(r0+1.4,a,h)]
            for i in range(19): o=i*3; fs+=[[o,o+3,o+4,o+1],[o+1,o+4,o+5,o+2]]
            st.add(vs,fs,'wood' if k%2 else 'red',False)
    ringb=MB(); 
    for i in range(48):
        a=tau*i/48; 
        if min(abs(((a-pi/2+pi)%tau)-pi),abs(((a+pi/2+pi)%tau)-pi))>.52: ringb.box(C(16,a,.3),(.5,2.05,.6),('red','white')[i%2],R=Matrix.Rotation(a,3,'Z'),bev=.08)
    # trapezes / projecteurs
    for i in range(3): x=-4+i*4; b.cyl((x-.6,0,11),(x+.6,0,11),.04,'chrome'); [b.cyl((x+s*.6,0,11),(x+s*.6,0,18.2 if abs(x)<1 else 17),.015,'white',n=4) for s in(-1,1)]
    return [fin(b,'toile'),fin(w,'murs_dur'),fin(st,'gradins_dur'),fin(ringb,'piste_dur')]
def clowngate():
    b=MB(); D=5.0
    # tete geante : bouche = tunnel (axe Y)
    def tun(P): # demi-cylindre 6.4 x 6.6 
        x,z=P[...,0],P[...,2]; return -(np.where(z>1.2,np.hypot(x/6.6,(z-1.2)/5.0),np.abs(x)/6.6)-1)*5.0
    def clip(P): return np.maximum(np.maximum(tun(P),-P[...,2]-.05),-(P[...,1]+4.2))
    v,f=mesh([ell((0,0,8.2),(8.4,D,8.6)),ell((-5.6,1.6,6.2),(2.7,3.0,2.3)),ell((5.6,1.6,6.2),(2.7,3.0,2.3)),ell((0,2.2,12.6),(5.6,3,2.4)),cone((-3.6,4.1,12.8),(-1.6,4.9,11.9),.55,.4),cone((3.6,4.1,12.8),(1.6,4.9,11.9),.55,.4)],[ell((-2.9,5.0,10.6),(1.75,1.5,1.45)),ell((2.9,5.0,10.6),(1.75,1.5,1.45))],k=1.4,ks=.7,vox=.24,clip=clip,tris=7000); b.add(v,f,'visage')
    A=[]
    for t in np.linspace(-.12,pi+.12,28): A.append(V3((math.cos(t)*7.1,4.55-abs(math.cos(t))**2*1.2,max(.2,1.2+math.sin(t)*5.55))))
    b.tube(A,[.75]*len(A),'levre',n=14)
    for i in range(11): # crocs du haut
        t=pi*(i+1)/12; x=math.cos(t)*6.5; z=1.2+math.sin(t)*5.0; L=1.0 if i%2 else 1.5; b.cyl((x,4.4-abs(math.cos(t))*1.0,z+.35),(x*.93,4.6-abs(math.cos(t)),z-L),.52,'bone',r2=.04,n=10)
    for s in(-1,1):
        b.sph((s*2.9,3.95,10.6),(1.35,1.15,1.2),'white',24); b.sph((s*2.75,4.85,10.5),(.62,.42,.62),'oeil',18); b.sph((s*2.7,5.18,10.48),(.17,.16,.42),'black',12)
        b.add([(s*2.9-.55,4.75,12.3),(s*2.9+.55,4.75,12.3),(s*2.9,4.6,14.9)],[[0,1,2]],'blue',False); b.add([(s*2.9-.45,5.0,8.95),(s*2.9+.45,5.0,8.95),(s*2.9,5.15,6.9)],[[0,1,2]],'blue',False)
        sculpt(b,[ell((s*8.2,-.6,11.2),2.5),ell((s*9.6,-.8,8.8),2.3),ell((s*7.6,-.9,13.6),2.1),ell((s*9.9,-.8,6.4),1.9),ell((s*10.6,-1,10.4),1.7)],'cheveux',1500,k=.5,vox=.32)
        b.sph((s*5.7,3.95,6.6),(1.1,.6,1.0),'pink',18)
    b.sph((0,5.7,8.75),1.35,'nez',28)
    # chapeau
    b.lathe([(3.1,0),(3.2,.2),(1.9,.35),(1.75,3.4),(0,3.5)],'purple',32,c=(1.6,-.2,16.1)); b.lathe([(1.93,.45),(1.9,1.1)],'yellow',32,c=(1.6,-.2,16.1)); ring(b,3.2,.09,'neon',48,(1.6,-.2,16.25),'Z')
    N=MB()
    N.tube([p+V3((0,.72,.12)) for p in A],.09,'neon2',n=8)
    N.tube([V3((math.cos(t)*7.9,3.2,1.2+math.sin(t)*6.4)) for t in np.linspace(0,pi,30)],.08,'bulb',n=6)
    for s in(-1,1): ring(N,1.62,.07,'neon',40,(s*2.9,4.95,10.6),'Y')
    # tunnel derriere
    t=MB(); L0,L1=-4.0,-30; prof=[(math.cos(a)*6.6,max(0,1.2+math.sin(a)*5.0) if a not in(0,pi) else 0) for a in np.linspace(0,pi,19)]; prof=[(6.6,0)]+[(x,z) for x,z in [(math.cos(a)*6.6,1.2+math.sin(a)*5.0) for a in np.linspace(0,pi,19)]]+[(-6.6,0)]
    vs=[];fs=[]; ny=10
    for k in range(ny+1): y=L0+(L1-L0)*k/ny; vs+=[(x,y,z) for x,z in prof]; 
    m=len(prof)
    for k in range(ny):
        for j in range(m-1): fs.append([k*m+j,k*m+j+1,(k+1)*m+j+1,(k+1)*m+j])
    t.add(vs,fs,'dark'); vs2=[(x*1.07+(.0),y,z*1.06+.05) for x,y,z in vs]; t.add(vs2,[f[::-1] for f in fs],'canvas_r')
    for y in(L1,): t.add([(x,y,z) for x,z in prof]+[(x*1.07,y,z*1.06+.05) for x,z in prof],[[j,j+1,m+j+1,m+j] for j in range(m-1)],'gold')
    for k in range(9): y=L0-1.5-k*2.9; N.tube([(x*.975,y,z*.985) for x,z in prof],.075,('neon','neon2','bulb')[k%3],n=6)
    return [fin(b,'tete_dur'),fin(t,'tunnel_dur'),fin(N,'neons')]
def droptower():
    b=MB(); H=46; truss(b,(0,0,0),(0,0,H),2.2,'white',30,.12,.06); b.box((0,0,.4),(9,9,.8),'concrete',bev=.1); b.lathe([(0,H+5),(.4,H+3),(2.2,H+.6),(2.4,H)],'red',16)
    for i in range(4):
        a=pi/4+i*pi/2; p=C(1.72,a); b.cyl(p+V3((0,0,1)),p+V3((0,0,H)),.08,('neon','neon2')[i%2],n=6)
    for k in range(9): ring(b,2.0+.0*k,.06,'bulb',24,(0,0,4+k*5),'Z')
    g=MB(); g.lathe([(2.2,-.4),(3.6,-.5),(3.7,.3),(2.2,.6)],'tint',32); ring(g,3.75,.07,'neon2',48,(0,0,.1),'Z')
    for i in range(16):
        a=tau*i/16; R=Matrix.Rotation(a-pi/2,3,'Z'); p=C(3.95,a); g.box(p+V3((0,0,-.35)),(.5,.5,.12),'dark',R=R,bev=.03); g.box(C(3.72,a,.2),(.5,.12,1.0),'dark',R=R,bev=.04); g.tube([C(3.7,a-.05,.7),C(4.25,a-.05,.55),C(4.25,a-.05,-.0),C(4.25,a+.05,0),C(4.25,a+.05,.55),C(3.7,a+.05,.7)],.035,'yellow',n=6)
    return [fin(b,'base'),fin(g,'nacelle',loc=(0,0,3))]
def pirate():
    b=MB(); H=13
    for s in(-1,1):
        for q in(-1,1): truss(b,(s*3.4,q*6,0),(s*3.0,0,H),.6,'gold',9,.08,.045)
        b.cyl((s*3.4,0,H),(s*2.2,0,H),.4,'metal',n=16); b.tube([(s*3.8,q*6*(1-t),H*t) for q,t in((-1,.05),(-1,.95),(1,.95),(1,.05))],.06,'neon',n=6)
    b.box((0,0,.25),(9,15,.5),'wood',bev=.05)
    g=MB(); ny=24;nx=8;vs=[];fs=[]
    for i in range(ny+1):
        t=i/ny*2-1; y=t*7.2; wd=2.0*(1-abs(t)**3.2)+.12; zt=-10.0+2.6*abs(t)**2.4+(1.2 if t<-.7 else 0)*((abs(t)-.7)/.3 if t<-.7 else 0); zb=-12.2+2.6*abs(t)**2.6
        for j in range(nx+1): u=j/nx*2-1; vs.append((wd*u,y,zb+(zt-zb)*abs(u)**2.2))
    for i in range(ny):
        for j in range(nx): a=i*(nx+1)+j; fs.append([a,a+1,a+nx+2,a+nx+1])
    g.add(vs,fs,'wood'); g.add([(v[0]*.94,v[1]*.98,v[2]+.12) for v in vs],[f[::-1] for f in fs],'red')
    for s in(0,nx): g.tube([vs[i*(nx+1)+s] for i in range(ny+1)],.10,'gold',n=8); g.tube([V3(vs[i*(nx+1)+s])+V3((.12 if s else -.12,0,-.15)) for i in range(ny+1)],.045,'bulb',n=5)
    for i in range(6): g.box((0,-4+i*1.6,-10.9),(2.9,.3,.5),'dark',bev=.05)
    for s in(-1,1):
        for q in(-1,1): g.cyl((s*1.95,q*2.6,-10.1),(s*2.3,0,0),.10,'white',n=8)
    g.cyl((-2.6,0,0),(2.6,0,0),.22,'metal'); g.cyl((0,0,-11),(0,0,-3.6),.11,'wood'); g.add([(-1.7,.05,-4.2),(1.7,.05,-4.2),(1.5,.5,-6.2),(1.9,.1,-8.2),(-1.9,.1,-8.2),(-1.5,.5,-6.2)],[[0,1,2,5],[5,2,3,4]],'black')
    skull(g,Matrix.Translation((0,7.4,-9.9))@Matrix.Scale(.62,4),900); return [fin(b,'base'),fin(g,'bateau',loc=(0,0,H))]
def skull(b,M,tris=3000,vox=.05,eye='taillight'):
    A=[ell((0,-.15,.35),(.78,.95,.82)),ell((0,.42,-.22),(.55,.48,.42)),ell((-.50,.42,-.02),(.24,.34,.18)),ell((.50,.42,-.02),(.24,.34,.18)),cone((-.46,.62,.42),(.46,.62,.42),.17)]
    S=[ell((-.30,.80,.16),(.23,.34,.22)),ell((.30,.80,.16),(.23,.34,.22)),cone((-.07,.95,-.16),(0,.95,.04),.09,.04),cone((.07,.95,-.16),(0,.95,.04),.09,.04)]
    sculpt(b,A,'bone',tris,S,k=.14,vox=vox,M=M,ks=.05)
    for i in range(8): x=(i-3.5)*.105; y=.86-.9*abs(x)**1.8*1.2; b.box(M@V3((x,y,-.60)),(.09*M.median_scale,.10*M.median_scale,.20*M.median_scale),'bone',bev=.02*M.median_scale)
    sculpt(b,[cone((-.50,.05,-.55),(-.40,.45,-.98),.10,.11),cone((.50,.05,-.55),(.40,.45,-.98),.10,.11),cone((-.40,.45,-.98),(0,.74,-1.02),.12,.14),cone((.40,.45,-.98),(0,.74,-1.02),.12,.14)],'bone',tris//4,k=.10,vox=vox,M=M)
    for i in range(7): x=(i-3)*.10; b.box(M@V3((x,.80-1.0*abs(x)**1.8,-.86)),(.08*M.median_scale,.09*M.median_scale,.18*M.median_scale),'bone',bev=.02*M.median_scale)
    for s in(-1,1): b.sph(M@V3((s*.29,.62,.16)),.11*M.median_scale,eye,12)
def ghosthouse():
    b=MB(); g=MB()
    b.box((0,-5,4),(24,10,8),'planche',bev=.1); 
    # facade decoupee
    P=[(-13,0),(-13,8.5),(-11.4,12),(-9.8,8.8),(-6,10.2),(-3.8,14.5),(0,16.5),(3.8,14.5),(6,10.2),(9.8,8.8),(11.4,13),(13,8.5),(13,0)]
    vs=[(x,.0,z) for x,z in P]+[(x,.5,z) for x,z in P]; k=len(P); b.add(vs,[list(range(k)),list(range(k,2*k))[::-1]]+[[i,k+i,k+(i+1)%k,(i+1)%k] for i in range(k)],'planche',False)
    g.tube([(x,.62,z) for x,z in P],.09,'neon_v',n=8)
    skull(b,Matrix.Translation((0,.2,10.6))@Matrix.Scale(3.1,4),5000,vox=.055,eye='oeil')
    for s in(-1,1):
        b.box((s*4.2,.55,2.5),(4.0,.3,5.0),'black'); g.tube([(s*4.2-2.05,.75,0),(s*4.2-2.05,.75,4.2),(s*4.2-1.2,.75,5.2),(s*4.2+1.2,.75,5.2),(s*4.2+2.05,.75,4.2),(s*4.2+2.05,.75,0)],.07,'neon2',n=6)
        for z,x in((3.4,8.8),(6.6,8.8),(3.4,11.4)): b.box((s*x,.52,z),(1.5,.1,1.9),'fenetre'); b.box((s*x,.60,z),(.10,.08,1.9),'black'); b.box((s*x,.60,z),(1.5,.08,.10),'black'); b.box((s*x,.62,z-1.05),(1.9,.3,.15),'wood')
        b.lathe([(1.5,0),(1.5,10.5),(1.9,10.6),(0,15.5)],['planche','planche','ardoise'],10,c=(s*12.4,-.6,0),smooth=False)
        # mains griffues geantes
        F=[ell((s*8.2,1.0,8.6),(.75,.5,.8)),cone((s*8.2,.3,8.4),(s*9.4,-.2,7.0),.55,.6)]+[cone((s*(7.55+.42*i),1.2,8.2),(s*(7.35+.5*i),1.65,6.6-.3*(i in(1,2))),.22,.13) for i in range(4)]; sculpt(b,F,'zombie',900,k=.2,vox=.10)
    b.box((0,3,.15),(16,6,.3),'planche'); 
    for i in range(20): bulb(g,V3((-9.5+i,6.05,.35)),.09,'bulb')
    return [fin(b,'maison_dur'),fin(g,'neons')]
def chairswing():
    b=MB(); b.lathe([(4,0),(4,.6),(1.6,.8),(1.2,1.6),(.9,9),(1.3,10)],['concrete','wood','gold','white','gold'],24)
    for i in range(12): a=tau*i/12; b.cyl(C(1.12,a,1.7),C(.93,a,9),.04,('neon','neon2')[i%2],n=6)
    r=MB(); n=24
    for i in range(n):
        a,c=tau*i/n,tau*(i+1)/n; m=('canvas_w','purple')[i%2]; r.add([C(7,a,.2),C(7,c,.2),C(2.4,c,2.2),C(2.4,a,2.2),C(.2,c,3.4),C(.2,a,3.4)],[[0,1,2,3],[3,2,4,5]],m)
        r.add([C(7,c,.22),C(7,a,.22)]+[C(7.02,a+(c-a)*t/6,-.5-.35*math.sin(pi*t/6)) for t in range(7)],[list(range(9))],('gold','purple')[i%2],False); bulb(r,C(7.1,a,-.05),.10); bulb(r,C(4.6,a,1.35),.07)
        # chaise volante inclinee
        if i%2==0:
            p=C(6.2,a,0); q=C(9.6,a,-4.6)
            for s in(-1,1): t=C(1,a+pi/2)*.22*s; r.cyl(p+t,q+t,.014,'chrome',n=4,caps=False)
            R=Matrix.Rotation(a-pi/2,3,'Z')@rot('X',-32).to_3x3(); r.box(q+V3((0,0,-.25)),(.5,.45,.07),'red',R=R,bev=.02); r.box(q+C(.0,a)-C(.2,a)*1+V3((0,0,.05)),(.5,.07,.6),'red',R=R,bev=.02)
    r.lathe([(7,.2),(1.0,.0)],'dark',24); ring(r,7.05,.07,'neon2',64,(0,0,.3),'Z'); ring(r,4,.05,'neon',48,(0,0,.05),'Z'); r.lathe([(.4,3.3),(.6,3.6),(0,5)],'gold',12)
    return [fin(b,'base'),fin(r,'rotor',loc=(0,0,10))]
def dodgems():
    b=MB(); W,D=26,16; b.box((0,0,.2),(W,D,.4),'metal',bev=.03)
    for x in(-12,-4,4,12):
        for y in(-7.3,7.3): b.cyl((x,y,.4),(x,y,5.2),.16,'chrome',n=12); b.lathe([(.24,1.0),(.24,1.25)],'red',12,c=(x,y,0)); [ring(b,.22,.03,'neon2' if k%2 else 'neon',12,(x,y,1.6+k*.8),'Z') for k in range(4)]
    b.box((0,0,5.5),(W+1,D+1,.5),'dark',bev=.05); b.box((0,0,6.3),(W-6,D-6,1.2),'purple',bev=.3)
    for s in(-1,1):
        for k,m in((0,'neon'),(.32,'neon2')): b.cyl((-W/2-.5,s*(D/2+.55),5.35+k),(W/2+.5,s*(D/2+.55),5.35+k),.055,m,n=6); b.cyl((s*(W/2+.55),-D/2-.5,5.35+k),(s*(W/2+.55),D/2+.5,5.35+k),.055,m,n=6)
        for i in range(27): bulb(b,V3((-13+i,s*(D/2+.62),5.55)),.08)
        for i in range(7): b.cyl((-12+i*4,-7,5.2),(-12+i*4,7,5.2),.03,'bulb',n=5) if s>0 else None
    return [fin(b,'piste_dur')]
# ---------------------------------------------------------------- stands
def stand(kind):
    b=MB(); W=6;D=3.4
    b.box((0,0,.08),(W+.3,D+.3,.16),'planche'); b.box((0,-D/2,1.6),(W,.1,3.2),'planche'); [b.box((s*W/2,-.3,1.6),(.1,D-.6,3.2),'planche') for s in(-1,1)]
    cm={'tir':'blue','sucre':'pink','chamboule':'red','loterie':'purple'}[kind]
    b.box((0,D/2-.25,.62),(W,.5,1.0),cm,bev=.03); b.box((0,D/2-.2,1.16),(W+.2,.75,.08),'wood',bev=.02)
    for i in range(9): b.box((-W/2+.35+i*.66,D/2+.005,.62),(.28,.02,.9),'canvas_w',bev=.004)
    for s in(-1,1): b.cyl((s*W/2,D/2,.1),(s*W/2,D/2,3.1),.06,'gold',n=10)
    ms={'tir':('blue','canvas_w'),'sucre':('pink','canvas_w'),'chamboule':('canvas_r','canvas_w'),'loterie':('purple','yellow')}[kind]
    awning(b,0,-D/2-.2,D/2+.7,4.3,3.05,W+.6,12,.42,ms); 
    for i in range(14): bulb(b,V3((-W/2-.2+i*(W+.4)/13,D/2+.78,3.0)),.07)
    b.box((0,D/2+.1,4.25),(W*.86,.16,1.0),'dark',bev=.05); X=W*.43+.04
    b.tube([(-X,D/2+.22,3.75),(X,D/2+.22,3.75),(X,D/2+.22,4.75),(-X,D/2+.22,4.75)],.045,'neon2' if kind in('sucre','loterie') else 'neon',n=6,closed=True)
    b.cyl((-W/2+.3,.2,3.0),(W/2-.3,.2,3.0),.035,'bulb',n=6)
    rng=np.random.default_rng(len(kind))
    if kind=='tir':
        for r in range(3):
            b.box((0,-D/2+.35,1.2+r*.6),(W-.4,.3,.05),'wood')
            for i in range(8): x=-2.4+i*.68; b.sph((x,-D/2+.35,1.36+r*.6),(.10,.07,.09),'yellow',10); b.sph((x+.08,-D/2+.35,1.49+r*.6),.055,'yellow',8); b.cyl((x+.12,-D/2+.35,1.49+r*.6),(x+.2,-D/2+.35,1.48+r*.6),.02,'red',n=6)
        for i in range(3): x=-1.7+1.7*i; b.cyl((x,1.45,1.25),(x+.1,.75,1.32),.025,'metal'); b.box((x,1.55,1.22),(.05,.3,.1),'wood')
    if kind=='sucre':
        sculpt(b,[ell((.0+x,.2+y,6.2+z),r) for x,y,z,r in((0,0,0,.95),(.6,.2,.4,.7),(-.6,0,.35,.75),(.1,0,1.0,.7),(-.2,.3,-.4,.7),(.35,-.3,-.3,.65))],'pink',800,k=.15,vox=.13); b.cyl((0,.2,4.0),(0,.2,5.9),.14,'white')
        for i in range(6): x=-2.3+i*.9; b.cyl((x,1.4,1.2),(x,1.4,1.55),.015,'white',n=5); b.sph((x,1.4,1.68),(.17,.17,.2),('pink','blue','canvas_w')[i%3],10)
        b.lathe([(.5,1.0),(.55,1.35),(.5,1.35),(.1,1.1)],'chrome',20,c=(1.2,-.4,.0))
    if kind=='chamboule':
        for q in(-1.6,1.6):
            b.box((q,-.7,.7),(1.4,.6,1.2),'wood')
            for r in range(4):
                for i in range(4-r): b.cyl((q-.33+i*.22+r*.11,-.7,1.31+r*.27),(q-.33+i*.22+r*.11,-.7,1.56+r*.27),.10,('metal','red')[(i+r)%2],n=12)
        for i in range(5): b.sph((-.5+i*.22,1.5,1.28),.075,'white',10)
    if kind=='loterie':
        for i in range(16): a,c=tau*i/16,tau*(i+1)/16; b.add([(0,-1.4,2.0),(1.1*math.cos(a),-1.4,2.0+1.1*math.sin(a)),(1.1*math.cos(c),-1.4,2.0+1.1*math.sin(c))],[[0,1,2]],('red','yellow','blue','white')[i%4],False); bulb(b,V3((1.2*math.cos(a),-1.38,2.0+1.2*math.sin(a))),.05)
    if kind in('tir','loterie','chamboule'):
        for i in range(7): # peluches pendues
            p=V3((-2.5+i*.83,.95,2.55)); m=('pink','yellow','green','blue','white')[i%5]; b.sph(p,(.13,.11,.16),m,10); b.sph(p+V3((0,.02,.22)),.11,m,10); [b.sph(p+V3((s*.08,.0,.32)),.04,m,6) for s in(-1,1)]; [b.sph(p+V3((s*.12,.05,-.12)),.06,m,6) for s in(-1,1)]; b.cyl(p+V3((0,0,.3)),p+V3((0,0,.6)),.006,'white',n=4)
    return [fin(b,'stand_dur')]
# ---------------------------------------------------------------- petits objets
def small(kind):
    b=MB()
    if kind=='lampadaire':
        b.lathe([(.22,0),(.22,.25),(.12,.4),(.065,.8),(.05,4.4),(.09,4.45)],'dark',12)
        b.tube([(-.75,0,4.5),(-.7,0,4.75),(0,0,4.45),(.7,0,4.75),(.75,0,4.5)],.03,'dark',n=8)
        for s in(-1,1): b.sph((s*.75,0,4.32),.19,'bulb',14); b.lathe([(.05,4.62),(.2,4.5),(.21,4.46)],'gold',12,c=(s*.75,0,0))
        b.sph((0,0,4.75),.23,'bulb',14); b.lathe([(.06,5.0),(.22,4.95),(.0,5.15)],'gold',12)
    if kind=='banc':
        for i in range(4): b.box((0,-.18+i*.13,.45),(1.8,.11,.045),'wood',bev=.01)
        for i in range(3): b.box((0,-.28-.02*i,.62+i*.14),(1.8,.035,.11),'wood',bev=.01)
        for s in(-1,1): b.tube([(s*.75,.25,0),(s*.75,.24,.42),(s*.75,-.22,.42),(s*.75,-.34,.98)],.03,'dark'); b.cyl((s*.75,-.22,.42),(s*.75,-.3,0),.03,'dark')
    if kind=='poubelle':
        b.lathe([(.26,0),(.30,.05),(.33,.85),(.36,.9),(.33,.95)],'green',18); b.lathe([(.33,.93),(.25,1.15),(.0,1.2)],'dark',18); [b.box(C(.315,tau*i/9,.45),(.02,.09,.7),'dark',R=Matrix.Rotation(tau*i/9,3,'Z')) for i in range(9)]
    if kind=='baril':
        b.lathe([(0,0),(.29,0),(.30,.02),(.30,.29),(.32,.31),(.30,.33),(.30,.58),(.32,.60),(.30,.62),(.30,.87),(.29,.89),(.0,.87)],'baril',24); b.lathe([(.303,.36),(.303,.55)],'yellow',24); b.cyl((.15,0,.87),(.15,0,.91),.04,'metal',n=8)
    if kind=='caisse':
        b.box((0,0,.45),(.84,.84,.84),'planche'); 
        for z in(.06,.84): 
            for s in(-1,1): b.box((0,s*.43,z),(.92,.07,.13),'wood',bev=.01); b.box((s*.43,0,z),(.07,.80,.13),'wood',bev=.01)
        for s in(-1,1):
            for q in(-1,1): b.box((s*.43,q*.43,.45),(.08,.08,.7),'wood',bev=.01)
    if kind=='cone': b.box((0,0,.02),(.42,.42,.04),'orange',bev=.01); b.lathe([(.16,.04),(.115,.25),(.085,.42),(.03,.7),(0,.71)],['orange','white','orange','orange'],16)
    if kind=='barriere':
        b.tube([(-1.1,0,.12),(-1.1,0,1.08),(1.1,0,1.08),(1.1,0,.12)],.022,'metal',closed=True)
        for i in range(12): b.cyl((-1.0+i*.182,0,.12),(-1.0+i*.182,0,1.08),.010,'metal',n=5)
        for s in(-1,1): b.box((s*.8,0,.02),(.06,.7,.03),'metal')
    if kind=='popcorn':
        b.box((0,0,.85),(1.3,.75,.8),'red',bev=.03); b.box((0,0,1.62),(1.2,.65,.72),'vitre'); sculpt(b,[ell((-.3,0,1.35),(.33,.28,.2)),ell((.25,.05,1.32),(.33,.26,.16))],'yellow',160,k=.05,vox=.07)
        for s in(-1,1): [b.cyl((s*.6,q*.32,1.25),(s*.6,q*.32,2.0),.025,'gold',n=8) for q in(-1,1)]; b.lathe([(.34,-.04),(.38,0),(.34,.04)],'gold',24,'X',c=(s*.72,0,.38)); [b.cyl((s*.72,0,.38),V3((s*.72,0,.38))+rot('X',45*i)@V3((0,0,.35)),.015,'gold',n=5) for i in range(8)]
        for i in range(8): x=-.7+i*.175; b.add([(x,-.42,2.0),(x+.175,-.42,2.0),(x+.175,0,2.35),(x,0,2.35),(x+.175,.42,2.0),(x,.42,2.0)],[[0,1,2,3],[3,2,4,5]],('canvas_r','canvas_w')[i%2])
        b.cyl((-.55,0,1.95),(.55,0,1.95),.03,'bulb',n=6)
    if kind=='guichet':
        b.lathe([(1.05,0),(1.05,1.05),(1.12,1.1),(1.0,1.12)],['red','gold','gold'],8,smooth=False); b.lathe([(.95,1.12),(.95,2.2)],'vitre',8,smooth=False); [b.cyl(C(.97,tau*i/8,1.1),C(.97,tau*i/8,2.25),.045,'gold',n=6) for i in range(8)]
        for i in range(16): a,c=tau*i/16,tau*(i+1)/16; b.add([C(1.4,a,2.2),C(1.4,c,2.2),C(.05,c,3.3),C(.05,a,3.3)],[[0,1,2,3]],('canvas_r','canvas_w')[i%2]); bulb(b,C(1.42,a,2.18),.055)
        b.sph((0,0,3.4),.14,'gold',10); b.sph((0,0,1.6),(.12,.12,.14),'zombie',10); b.box((0,0,1.25),(.45,.25,.5),'blue',bev=.08)
    if kind=='toilette':
        b.box((0,0,1.1),(1.1,1.1,2.15),'blue',bev=.04); b.box((0,.56,1.05),(.8,.03,1.85),'white',bev=.01); b.box((0,0,2.24),(1.2,1.2,.14),'white',bev=.05); b.box((.3,.585,1.0),(.05,.03,.2),'dark'); b.cyl((.35,-.35,2.2),(.35,-.35,2.6),.05,'dark',n=8)
    if kind=='paille': b.box((0,0,.3),(1.2,.6,.6),'paille',bev=.04); [b.box((s*.3,0,.3),(.03,.63,.63),'wood') for s in(-1,1)]
    if kind=='pneus':
        for i in range(4): b.lathe([(.18,.0),(.30,-.02),(.36,.05),(.36,.17),(.30,.24),(.18,.22),(.18,0)],['rubber']*6,20,c=(.02*(-1)**i,.015*i,i*.225+.02))
        b.lathe([(.365,.55),(.365,.61)],'white',20)
    if kind=='gaz':
        b.lathe([(0,.02),(.15,.02),(.17,.08),(.17,.95),(.13,1.08),(.05,1.14),(.05,1.2),(0,1.2)],'orange',18); b.cyl((0,0,1.2),(0,0,1.28),.025,'gold',n=8); b.tube([C(.13,tau*i/12,1.30) for i in range(10)],.015,'orange',n=5); b.lathe([(.173,.5),(.173,.72)],'white',18)
    if kind=='ballons':
        rng=np.random.default_rng(5)
        for i in range(13):
            p=V3((rng.uniform(-.5,.5),rng.uniform(-.5,.5),2.4+rng.uniform(-.35,.55))); m=('red','yellow','blue','pink','green')[i%5]; b.lathe([(0,.20),(.10,.17),(.16,.08),(.165,0),(.12,-.12),(.04,-.21),(0,-.23)],m+'_b',12,c=p); b.cyl(p+V3((0,0,-.22)),(0,0,1.0),.004,'white',n=3,caps=False)
        b.cyl((0,0,0),(0,0,1.0),.02,'metal',n=6)
    if kind=='nounours':
        A=[ell((0,0,.72),(.50,.42,.55)),ell((0,.05,1.52),(.42,.38,.38))]; 
        for s in(-1,1): A+=[ell((s*.30,-.02,1.86),(.15,.09,.15)),cone((s*.42,.05,1.0),(s*.72,.35,.72),.17,.15),cone((s*.28,.2,.28),(s*.42,.72,.20),.21,.20)]
        sculpt(b,A,'peluche',900,k=.08,vox=.06); b.sph((0,.36,1.44),(.17,.13,.13),'canvas_w',12); b.sph((0,.48,1.50),.045,'black',8); [b.sph((s*.15,.37,1.62),.05,'taillight' if s>0 else 'black',8) for s in(-1,1)]; sculpt(b,[ell((-.12,.36,.8),(.14,.08,.2)),ell((-.05,.40,.6),(.07,.05,.14))],'gore',120,k=.05,vox=.035)
    if kind=='cadeau':
        b.box((0,0,.6),(1.0,1.0,1.0),'cadeau',bev=.05); b.box((0,0,.6),(1.04,.18,1.04),'ruban',bev=.01); b.box((0,0,.6),(.18,1.04,1.04),'ruban',bev=.01)
        for i in range(6): a=tau*i/6; b.tube([C(.0,a,1.12),C(.22,a-.3,1.42),C(.38,a,1.32),C(.22,a+.3,1.16),C(.0,a,1.12)],.045,'ruban',n=6)
    if kind=='dodgem':
        L=[(1.0*abs(math.cos(a))**.6*np.sign(math.cos(a)),1.25*abs(math.sin(a))**.7*np.sign(math.sin(a)),.32) for a in np.linspace(0,tau,33)[:-1]]
        b.tube(L,.13,'rubber',n=8,closed=True); sculpt(b,[ell((0,.1,.45),(.85,1.10,.38)),ell((0,.75,.62),(.5,.42,.28)),ell((0,-.85,.8),(.62,.25,.45))],'tint',800,[ell((0,-.18,.95),(.55,.55,.5))],k=.15,vox=.07); b.box((0,-.45,.55),(.8,.35,.25),'dark',bev=.08); b.cyl((0,.1,.75),(0,.0,.88),.03,'metal'); ring(b,.17,.02,'dark',16,(0,-.02,.9),'Z')
        b.cyl((0,-1.1,.6),(0,-1.2,4.6),.025,'chrome',n=6); [b.sph((s*.3,1.08,.62),.1,'headlight',10) for s in(-1,1)]; ring(b,.0,.0,'dark',4)
    if kind=='tremplin':
        W=5;L=11;H=2.7; n=10; vs=[];fs=[]
        for i in range(n+1): t=i/n; z=H*t**1.45; vs+=[(-W/2,-L/2+L*t,z),(W/2,-L/2+L*t,z)]
        b.add(vs,[[2*i,2*i+1,2*i+3,2*i+2] for i in range(n)],'planche',False)
        for s in(0,1): b.add([vs[2*i+s] for i in range(n+1)]+[(vs[2*i+s][0],vs[2*i+s][1],-.3) for i in range(n+1)],[[i,i+1,n+2+i,n+1+i] for i in range(n)],'red',False); b.tube([V3(vs[2*i+s])+V3((0,0,.05)) for i in range(n+1)],.06,'neon',n=6)
        b.add([vs[-2],vs[-1],(W/2,L/2,-.3),(-W/2,L/2,-.3)],[[0,1,2,3]],'red',False)
        for k in range(4):
            t=.2+.2*k; f=lambda t:H*t**1.45+.04; y=-L/2+L*t; dy=L*.09
            for s in(-1,1): b.add([(0,y+dy,f(t+.09)),(0,y+dy-.5,f(t+.09-.5/L)),(s*1.9,y-dy*.6-.5,f(max(0,t-.054-.5/L))),(s*1.9,y-dy*.6,f(t-.054))],[[0,1,2,3]],'neon2',False)
    if kind=='cerceau':
        for s in(-1,1): truss(b,(s*5.2,0,-.2),(s*5.2,0,9.4),.5,'dark',12,.05,.03)
        ring(b,4.4,.22,'metal',48,(0,0,5.6),'Y',8); b.cyl((-5.2,0,5.6),(-4.4,0,5.6),.1,'dark'); b.cyl((5.2,0,5.6),(4.4,0,5.6),.1,'dark'); ring(b,4.75,.05,'taillight',48,(0,0,5.6),'Y')
    if kind=='arche':
        for s in(-1,1):
            truss(b,(s*9.5,0,0),(s*9.5,0,9),1.3,'dark',9,.09,.05); b.box((s*9.5,0,.3),(2.4,2.4,.6),'concrete',bev=.05)
            for q in(-1,1): b.cyl((s*9.5+.72*s,q*.7,.6),(s*9.5+.72*s,q*.7,9),.06,'neon2',n=6)
            skull(b,Matrix.Translation((s*9.5,.2,10.6))@Matrix.Scale(1.05,4),1400,vox=.06)
        truss(b,(-9.5,0,8.4),(9.5,0,8.4),1.3,'dark',16,.09,.05); b.box((0,.0,9.9),(15.6,.5,2.6),'dark',bev=.1)
        b.tube([(-7.9,.35,8.6),(7.9,.35,8.6),(7.9,.35,11.2),(-7.9,.35,11.2)],.08,'neon2',n=6,closed=True); [bulb(b,V3((-7.6+i*.8,.36,z)),.09) for i in range(20) for z in(8.85,10.95)]
    if kind=='cloture':
        for s in(-1,1): b.box((s*3,0,1.6),(.35,.35,3.2),'concrete',bev=.03); b.cyl((s*3,0,3.2),(s*3,0,3.7),.14,'dark',r2=.0,n=8)
        for z in(.4,2.7): b.box((0,0,z),(6,.06,.08),'dark')
        for i in range(23): x=-2.75+i*.25; b.cyl((x,0,.15),(x,0,3.0),.018,'dark',n=5,caps=False); b.cyl((x,0,3.0),(x,0,3.25),.035,'dark',r2=0,n=5,caps=False)
    if kind=='mirador':
        for s in(-1,1):
            for q in(-1,1): truss(b,(s*2,q*2,0),(s*1.6,q*1.6,14),.4,'dark',12,.05,.03)
        b.box((0,0,14.1),(4.4,4.4,.2),'metal'); [b.box((-1.5+i*1.0,1.9,15.1),(.8,.3,.8),'dark',bev=.05) for i in range(4)]; [b.sph((-1.5+i*1.0,2.06,15.1),(.33,.08,.33),'headlight',14) for i in range(4)]
    if kind=='affiche':
        for s in(-1,1): b.box((s*1.3,0,1.6),(.12,.12,3.2),'wood')
        b.box((0,.0,2.2),(3.0,.10,2.0),'planche'); b.box((0,.06,2.2),(2.7,.02,1.75),'affiche')
    return [fin(b,kind)]
def arbre(seed):
    rng=np.random.default_rng(seed); b=MB()
    def br(p,d,L,r,k):
        pts=[p]; rs=[r]; n=5
        for i in range(n): d=(d+V3(rng.normal(size=3)*.16)+V3((0,0,.05))).normalized(); p=p+d*L/n; pts.append(p); rs.append(r*(1-.55*(i+1)/n))
        b.tube(pts,rs,'ecorce',n=max(3,7-k),caps=False)
        if k<4:
            for i in range(3 if k<2 else 2): t=rng.integers(2,n+1); a=V3(rng.normal(size=3)); a=(a-d*a.dot(d)).normalized(); br(pts[t],(d*.75+a*.75+V3((0,0,.12))).normalized(),L*rng.uniform(.55,.78),rs[t]*.72,k+1)
    br(V3((0,0,-.2)),V3((0,0,1)),3.4,.30,0); return [fin(b,'arbre')]
def coaster():
    # voie fermee, coordonnees Blender (y = -z Godot)
    P=[(112,28,3),(116,52,6),(108,78,16),(88,92,25),(62,88,27),(46,72,12),(40,48,7),(52,24,14),(74,8,17),(98,-4,9),(120,-14,6),(150,-18,14),(170,-2,17),(172,26,10),(158,44,8),(136,40,11),(122,20,6)]
    from scipy.interpolate import CubicSpline
    Q=np.array(P+[P[0]],float); t=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(Q,axis=0),axis=1)**.6)]); cs=CubicSpline(t,Q,bc_type='periodic')
    T=np.linspace(0,t[-1],4001); X=cs(T); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(X,axis=0),axis=1))]); n=int(L[-1]/1.0); s=np.linspace(0,L[-1],n+1)[:-1]; X=np.stack([np.interp(s,L,X[:,i]) for i in range(3)],1); X[:,2]=np.maximum(X[:,2],3.2)
    TR=json.load(open(OUT+'/../layout.json'))['track']
    b=MB(); g=MB(); fr=[]
    for i in range(n):
        a,c,d=X[i-1],X[i],X[(i+1)%n]; f=V3(d-a).normalized(); cur=V3(d-2*c+a); up=(V3((0,0,1))+cur*7).normalized(); r=f.cross(up).normalized(); up=r.cross(f); fr.append((V3(c),f,r,up))
    for q,m,rr in((-.55,'red',.075),(.55,'red',.075)): b.tube([p+r*q for p,f,r,u in fr],rr,m,n=6,closed=True)
    b.tube([p-u*.55 for p,f,r,u in fr],.17,'white',n=8,closed=True)
    for q in(-.72,.72): g.tube([p+r*q-u*.03 for p,f,r,u in fr],.04,'neon' if q<0 else 'neon2',n=5,closed=True)
    for i,(p,f,r,u) in enumerate(fr):
        for q in(-.55,.55): b.cyl(p+r*q,p-u*.55,.045,'white',n=5,caps=False)
        if i%11==0 and p.z>1 and min((p.x-t[0])**2+(-p.y-t[2])**2 for t in TR)>100: k=V3((p.x,p.y,p.z-.6)); b.cyl(k,(p.x,p.y,-9 if p.x>140 else -1),.17,'white',n=8,caps=False)
    o=[fin(b,'voie'),fin(g,'neons')]; js=[[round(v,3) for v in (p.x,p.z,-p.y,f.x,f.z,-f.y,u.x,u.z,-u.y)] for p,f,r,u in fr]; json.dump(js,open(OUT+'/coaster.json','w'))
    w=MB(); sculpt(w,[ell((0,0,.45),(.62,1.05,.42))],'tint',420,[ell((0,-.05,.85),(.45,.75,.45))],k=.1,vox=.07); w.box((0,-.1,.35),(.9,1.5,.2),'dark'); [w.box((s*.24,y,.7),(.4,.1,.6),'dark',bev=.04) for s in(-1,1) for y in(-.6,.15)]; [w.sph((s*.45,.95,.5),.09,'headlight',8) for s in(-1,1)]
    o.append(fin(w,'wagon')); return o
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/props'); os.makedirs(OUT,exist_ok=True)
X=dict(visage=(.88,.86,.80,0,.45),levre=(.75,.02,.03,0,.25),oeil=(1,.75,.05,0,.2),cheveux=(.08,.55,.15,0,.8),nez=(1,.03,.03,0,.15),purple=(.28,.04,.40,0,.5),tint=(.8,.1,.1,0,.3),planche=(.25,.15,.09,0,.85),neon_v=(.3,1,.2,0,.3),zombie=(.42,.55,.33,0,.6),ardoise=(.08,.07,.12,0,.7),fenetre=(1,.65,.2,0,.4),baril=(.55,.06,.03,.3,.5),vitre=(.5,.6,.6,0,.05),orange=(.95,.30,.03,0,.5),paille=(.62,.48,.18,0,.95),peluche=(.42,.24,.12,0,.95),cadeau=(.55,.05,.75,0,.3),ruban=(1,.8,.1,0,.3),affiche=(.8,.7,.5,0,.8),ecorce=(.10,.075,.06,0,.95),red_b=(.9,.03,.03,0,.15),yellow_b=(.95,.7,.05,0,.15),blue_b=(.05,.2,.9,0,.15),pink_b=(.95,.3,.6,0,.15),green_b=(.1,.7,.2,0,.15))
MATS.update(X); MATS.update(white=(.80,.79,.75,0,.45),orange=X['orange'])
SM=['lampadaire','banc','poubelle','baril','caisse','cone','barriere','popcorn','guichet','toilette','paille','pneus','gaz','ballons','nounours','cadeau','dodgem','tremplin','cerceau','arche','cloture','mirador','affiche']
B=dict(grande_roue=ferris,carrousel=carousel,chapiteau=bigtop,bouche_clown=clowngate,tour_chute=droptower,bateau_pirate=pirate,train_fantome=ghosthouse,chaises_volantes=chairswing,autos_tamponneuses=dodgems,montagnes_russes=coaster)
for k in('tir','sucre','chamboule','loterie'): B['stand_'+k]=(lambda k=k:stand(k))
for k in SM: B[k]=(lambda k=k:small(k))
for i in range(3): B[f'arbre{i}']=(lambda i=i:arbre(i+1))
CAM={'grande_roue':((38,48,22),(0,0,22)),'carrousel':((8,14,5),(0,0,4)),'chapiteau':((30,62,20),(0,0,9)),'bouche_clown':((9,30,7),(0,0,8.5)),'tour_chute':((25,50,18),(0,0,24)),'bateau_pirate':((17,14,6),(0,0,7)),'train_fantome':((9,28,7),(0,0,7.5)),'chaises_volantes':((14,20,7),(0,0,7)),'autos_tamponneuses':((16,24,8),(0,0,3)),'montagnes_russes':((60,-160,90),(105,-40,8)),'arche':((8,22,5),(0,0,6)),'tremplin':((8,-10,5),(0,0,1)),'cerceau':((6,14,5),(0,0,5)),'mirador':((10,18,8),(0,0,8))}
if __name__=='__main__':
    for n in sys.argv[1].split(',') if len(sys.argv)>1 and sys.argv[1]!='all' else B:
        reset(); objs=B[n](); export(f'{OUT}/{n}.glb'); print(n,sum(len(p.vertices)-2 for o in objs for p in o.data.polygons),'tris')
        if '--render' in sys.argv:
            z=max((o.matrix_world@V3(c)).z for o in objs for c in o.bound_box); w=max(max(o.dimensions.x,o.dimensions.y) for o in objs); q=max(z,w)
            if n=='grande_roue':
                for i in range(16): a=tau*i/16; d=bpy.data.objects.new('i',objs[2].data); d.location=(0,22*math.cos(a),26+22*math.sin(a)); bpy.context.collection.objects.link(d)
            cam,tgt=CAM.get(n,((q*1.1,q*1.9,z*.5+q*.5),(0,0,z*.45))); render(APERCU+f'/o_{n}.png',cam=cam,tgt=tgt,res=(480,360),samples=8,lens=38)
