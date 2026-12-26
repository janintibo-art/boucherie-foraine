import sys,os; sys.path.insert(0,os.path.dirname(__file__))
from sdf import *
PIV=np.array([(0,0,.95),(0,.0,1.47),(-.19,0,1.39),(-.28,0,1.12),(.19,0,1.39),(.28,0,1.12),(-.095,0,.92),(-.105,0,.50),(.095,0,.92),(.105,0,.50)])
PAR=[-1,0,0,2,0,4,0,6,0,8]
WR=np.array([-.32,.03,.88]); 
# motifs shader : 0 tissu 1 pois 2 rayures 3 peau 4 poil 5 jean 6 lumineux 7 brillant 8 viande 9 os
def mir(p): return np.array(p)*[-1,1,1]
def body(fat=1,arm=1,leg=1):
    """primitives de base par zone"""
    T=[('t',ell((0,0,1.22),(.165*fat,.115*fat,.23))),('t',ell((0,.01,1.02),(.15*fat,.115*fat,.15))),('t',cone((-.14,0,1.38),(.14,0,1.38),.065))]
    A=[];H=[];L=[];S=[]
    for s in(-1,1):
        m=(lambda p:np.array(p,float)) if s<0 else mir
        A+=[cone(m(PIV[2]),m(PIV[3]),.058*arm,.048*arm),cone(m(PIV[3]),m(WR),.047*arm,.034*arm)]
        H+=[ell(m(WR+[-.008,.012,-.055]),(.03,.045,.055)),cone(m(WR+[0,.05,-.02]),m(WR+[.005,.075,-.06]),.013,.011)]+[cone(m(WR+[-.01,.045-.024*i,-.09]),m(WR+[-.004,.05-.024*i,-.15]),.0125,.010) for i in range(4)]
        L+=[cone(m(PIV[6]),m(PIV[7]),.088*leg,.062*leg),cone(m(PIV[7]),m((-.11,-.01,.10)),.062*leg,.043*leg)]
        S+=[cone(m((-.11,-.05,.055)),m((-.12,.13,.045)),.052,.046)]
    return [x[1] for x in T],A,H,L,S
def headbase(z=0,r=1): return [ell((0,.005,1.655+z),(.092*r,.108*r,.125*r)),ell((0,.03,1.585+z),(.068*r,.08*r,.07*r)),ell((0,.105*r,1.625+z),(.018,.022,.028))],[ell((-.036,.108*r,1.672+z),(.024,.02,.018)),ell((.036,.108*r,1.672+z),(.024,.02,.018))]
class Ped:
    def __init__(s): s.G=[]
    def g(s,add,col,pat,tris,sub=(),k=.03,vox=.013,ks=.015,bone=None): V,F=mesh(add,sub,k=k,ks=ks,vox=vox,tris=tris); s.G.append((V,F,col,pat,bone)); return s
    def eyes(s,z=0,r=1,col=(1,.75,.1),pat=6,dy=0,dx=.036,sz=.016):
        for q in(-1,1): s.g([ell((q*dx,.098*r+dy,1.672+z),sz)],col,pat,60,vox=.007,k=0,bone=1)
    def mouth(s,z=0,r=1,w=.05,h=.022,dy=0):
        s.g([ell((0,.10*r+dy,1.572+z),(w,.018,h))],(.12,.0,.0),7,70,vox=.008,bone=1)
        n=6
        for i in range(n):
            x=(i-(n-1)/2)*w*1.7/n
            for q in(-1,1): s.g([cone((x,.112*r+dy,1.572+z+q*h*.72),(x,.118*r+dy,1.572+z+q*h*.15),.0075,.0035)],(.85,.78,.5),9,14,vox=.005,k=0,bone=1)
def clown():
    p=Ped(); T,A,H,L,S=body(1.18,1.35,1.3); hd,ho=headbase()
    p.g(T+A[:],(.92,.72,.10),1,900,k=.05); p.g(L,(.92,.72,.10),1,500,k=.03)
    p.g(H,(.9,.9,.88),7,420,k=.012,vox=.009); p.g(hd+[cone((0,0,1.42),(0,0,1.56),.05)],(.93,.92,.90),3,620,sub=ho,k=.03,vox=.011)
    big=[]
    for s in(-1,1): big+=[cone((s*.11,-.05,.06),(s*.12,.10,.05),.058,.055),ell((s*.125,.22,.065),(.075,.10,.062))]
    p.g(big,(.75,.04,.04),7,360,k=.05)
    p.g([ell((0,.135,1.63),.034)],(.95,.03,.02),7,90,vox=.01,bone=1)
    for s in(-1,1): p.g([ell((s*.11,-.03,1.70),.07),ell((s*.13,-.02,1.77),.06),ell((s*.13,-.05,1.63),.055),ell((s*.10,-.07,1.76),.06)],(.10,.65,.18),4,240,k=.015,bone=1)
    m=MB(); n=24; vs=[];fs=[]
    for i in range(n*2):
        a=math.pi*i/n; w=.025*(1 if i%2 else -1)
        for r,z in((.07,1.47),(.21,1.44+w)): vs.append((r*math.cos(a),r*.9*math.sin(a),z))
    for i in range(n*2): a=i*2;b=(i*2+2)%(n*4); fs+=[[a,b,b+1],[a,b+1,a+1],[a,b+1,b],[a,a+1,b+1]]
    p.G.append((np.array(vs),fs,(.95,.95,.92),0,0))
    for i in range(3): p.g([ell((0,.135-.012*(i==0),1.32-.11*i),.032)],(.85,.05,.08),4,60,vox=.012,bone=0)
    # maquillage : larme et sourire
    p.g([ell((0,.098,1.572),(.062,.018,.034))],(.8,.02,.02),7,120,vox=.008,bone=1); p.mouth(w=.052,h=.022,dy=.004); p.eyes(); return p
def lapin():
    p=Ped(); T,A,H,L,S=body(1.35,1.5,1.45); c=(.90,.42,.58)
    p.g(T+A+[cone((0,0,1.38),(0,0,1.58),.105,.10)],c,4,900,k=.06); p.g(L,c,4,500); p.g(H,(.95,.9,.88),4,300,k=.02,vox=.011)
    p.g([ell((0,.07,1.17),(.14,.11,.22))],(.95,.88,.86),4,200)
    p.g([ell((0,.02,1.70),(.19,.18,.20)),ell((0,.13,1.63),(.12,.10,.09))]+[cone((s*.08,-.02,1.86),(s*.15,-.05,2.18),.045,.035) for s in(-1,1)],c,4,900,k=.04,sub=[ell((s*.07,.20,1.76),(.045,.04,.055)) for s in(-1,1)]+[ell((0,.24,1.575),(.075,.06,.04))],vox=.016)
    for s in(-1,1): p.g([cone((s*.083,.015,1.89),(s*.147,-.018,2.15),.026,.020)],(.98,.75,.80),0,70,bone=1); p.g([ell((s*.07,.175,1.76),(.036,.03,.044))],(.02,.02,.02),7,80,bone=1); p.g([ell((s*.07,.20,1.76),.012)],(1,.05,.02),6,40,vox=.006,bone=1)
    p.g([ell((0,.235,1.665),(.032,.02,.022))],(.2,.02,.05),7,60,bone=1)
    for s in(-1,1): p.g([rbox((s*.019,.205,1.585),(.016,.008,.032),.005)],(.92,.88,.70),9,24,vox=.006,bone=1)
    p.g([ell((0,.19,1.57),(.07,.03,.03))],(.15,0,0),7,70,bone=1)
    big=[]
    for s in(-1,1): big+=[ell((s*.12,.05,.06),(.075,.16,.062))]
    p.g(big,(.95,.88,.86),4,260); p.g([ell((0,-.17,.98),.07)],(.98,.95,.95),4,90,bone=0); return p
def visiteur():
    p=Ped(); T,A,H,L,S=body(1,1.1,1.05); hd,ho=headbase(); sk=(.55,.62,.45)
    sl=[]
    for s in(-1,1):
        a=PIV[2]*[-s if s>0 else 1,1,1]; a=PIV[2] if s<0 else PIV[4]; b=PIV[3] if s<0 else PIV[5]; sl.append(cone(a,a+(b-a)*.6,.068,.064))
    p.g([ell((0,0,1.22),(.18,.128,.24)),ell((0,.01,1.02),(.165,.125,.15)),cone((-.14,0,1.38),(.14,0,1.38),.072)]+sl,(.12,.25,.62),0,800,k=.045)
    p.g(A+H,sk,3,760,k=.014,vox=.010); p.g(L,(.10,.14,.26),5,440); p.g(S,(.85,.85,.85),7,220)
    p.g(hd+[cone((0,0,1.40),(0,0,1.56),.05)]+[ell((s*.095,0,1.64),(.014,.022,.032)) for s in(-1,1)],sk,3,700,sub=ho+[ell((.055,.03,1.765),(.05,.06,.035))],k=.025,vox=.011)
    p.g([ell((.05,.02,1.748),(.045,.055,.035)),ell((.03,-.01,1.755),(.03,.03,.03))],(.55,.05,.07),8,120,vox=.010,bone=1)
    p.g([ell((-.03,-.03,1.70),(.092,.098,.098))],(.12,.07,.04),4,220,sub=[ell((.055,.03,1.765),(.065,.08,.05)),ell((0,.12,1.64),(.1,.09,.1))],bone=1)
    p.mouth(w=.038,h=.02); p.eyes(col=(.9,1,.8)); return p
def ballerine():
    p=Ped(); T,A,H,L,S=body(.82,.82,.85); hd,ho=headbase(); sk=(.80,.70,.66)
    p.g([ell((0,0,1.20),(.132,.095,.20)),ell((-.055,.075,1.29),(.058,.05,.055)),ell((.055,.075,1.29),(.058,.05,.055)),ell((0,.0,1.02),(.13,.10,.10))],(.55,.04,.10),2,520,k=.035)
    p.g([cone((-.13,0,1.385),(.13,0,1.385),.052)]+A+H+[cone((0,0,1.36),(0,0,1.56),.043)],sk,3,820,k=.016,vox=.010); p.g(L,(.93,.80,.84),0,440)
    p.g(S,(.8,.12,.25),7,220); p.g(hd,sk,3,560,sub=ho,k=.025,vox=.011)
    p.g([ell((0,-.025,1.70),(.10,.11,.105)),ell((0,-.06,1.83),(.055,.055,.05)),cone((-.075,-.045,1.70),(-.085,-.05,1.46),.035,.018),cone((.075,-.045,1.70),(.085,-.05,1.46),.035,.018)],(.05,.03,.04),4,420,sub=[ell((0,.13,1.63),(.095,.09,.12))],bone=1)
    n=20;vs=[];fs=[]
    for lay in range(3):
        o=len(vs)
        for i in range(n*2):
            a=math.pi*i/n; w=.022*(1 if i%2 else -1)
            for r,z in((.11,1.03-.02*lay),(.40-.05*lay,1.05-.05*lay+w)): vs.append((r*math.cos(a),r*math.sin(a),z))
        for i in range(n*2): a=o+i*2;b=o+(i*2+2)%(n*4); fs+=[[a,b,b+1],[a,b+1,a+1],[a,b+1,b],[a,a+1,b+1]]
    p.G.append((np.array(vs),fs,(.92,.55,.68),0,0)); p.mouth(w=.034,h=.018); p.eyes(col=(1,.2,.1)); return p
def hercule():
    p=Ped(); T,A,H,L,S=body(1.5,1.75,1.4); hd,ho=headbase(0,1.05); sk=(.78,.52,.42)
    p.g([ell((0,.03,1.10),(.24,.20,.24)),ell((0,.0,.98),(.21,.16,.13))]+[cone((s*.10,.02,1.20),(s*.12,.0,1.42),.075,.05) for s in(-1,1)],(.80,.06,.06),2,640,k=.05)
    p.g([ell((0,.0,1.30),(.235,.15,.15)),cone((-.18,0,1.39),(.18,0,1.39),.085)]+A+[cone((0,0,1.40),(0,0,1.56),.078)],sk,3,900,k=.04); p.g(H,sk,3,360,k=.012,vox=.010)
    p.g(L,sk,3,440); p.g([cone((s*.11,-.01,.30),(s*.11,-.01,.08),.075,.066) for s in(-1,1)]+S,(.08,.05,.04),7,300,k=.03)
    p.g(hd,sk,3,560,sub=ho,k=.025,vox=.011)
    p.g([cone((0,.125,1.603),(s*.06,.105,1.592),.019,.014) for s in(-1,1)]+[cone((s*.06,.105,1.592),(s*.095,.09,1.632),.013,.004) for s in(-1,1)],(.06,.03,.02),4,200,k=.008,vox=.008,bone=1)
    p.g([tor((0,0,.99),.205,.028)],(.65,.45,.12),7,240,bone=0); p.mouth(w=.034,h=.014); p.eyes(col=(1,.4,.1)); return p
SEG=[(0,(0,0,.9),(0,0,1.42)),(1,(0,0,1.5),(0,0,1.8)),(2,PIV[2],PIV[3]),(3,PIV[3],WR+[0,0,-.12]),(4,PIV[4],PIV[5]),(5,PIV[5],mir(WR)+[0,0,-.12]),(6,PIV[6],PIV[7]),(7,PIV[7],(-.11,0,.0)),(8,PIV[8],PIV[9]),(9,PIV[9],(.11,0,.0))]
def bonew(V,only):
    n=len(V); D=np.zeros((n,10))
    for b,a,c in SEG:
        a=np.array(a,float);c=np.array(c,float); ba=c-a; h=np.clip((V-a)@ba/(ba@ba),0,1); D[:,b]=np.linalg.norm(V-a-h[:,None]*ba,axis=1)-{0:.13,1:.07}.get(b,.05)
    near=np.full(n,only) if only is not None else D.argmin(1)
    if only is not None: return near,near,np.zeros(n),near
    # regles : bras seulement si |x| assez grand, jambes sous le bassin
    A=near.copy();B=near.copy();W=np.zeros(n)
    for c in range(1,10):
        p=PAR[c]; J=PIV[c]; q=dict((b,(np.array(x,float),np.array(y,float))) for b,x,y in SEG)[c]; d=q[1]-J; d/=np.linalg.norm(d)
        t=(V-J)@d; near_j=np.isin(near,[p,c])&(np.linalg.norm(V-J,axis=1)<(.13 if c!=1 else .1))
        w=np.clip(t/(.055)*.5+.5,0,1); w=w*w*(3-2*w); A[near_j]=p;B[near_j]=c;W[near_j]=w[near_j]
    dom=np.where(W>.5,B,A); return A,B,W,dom
def make(name,p):
    vs=[];fs=[];cs=[];uv=[];uv2=[];dom=[];gid=[]
    for gi,(V,F,col,pat,only) in enumerate(p.G):
        o=len(vs); A,B,W,d=bonew(V,only)
        vs+=V.tolist(); fs+=[[x+o for x in f] for f in F]; cs+=[(*col,1)]*len(V); dom+=d.tolist()
        uv+=[(a/16,b/16) for a,b in zip(A,B)]; uv2+=[(w,pat/16) for w in W]
    def mk(n,vs,fs,cs,uv,uv2,off=(0,0,0)):
        me=bpy.data.meshes.new(n); me.from_pydata([tuple(np.array(v)-off) for v in vs],[],fs); me.materials.append(mat('ped'))
        ca=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.array(cs,'f').ravel()); me.color_attributes.active_color=ca
        li=np.zeros(len(me.loops),'i'); me.loops.foreach_get('vertex_index',li)
        for nn,U in(('UVMap',uv),('UV2',uv2)):
            l=me.uv_layers.new(name=nn); U=np.array(U,'f')[li].copy(); U[:,1]=1-U[:,1]; l.data.foreach_set('uv',U.ravel())
        me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o); return o
    objs=[mk(name,vs,fs,cs,uv,uv2)]
    # version lointaine
    lo=mk(name+'_far',vs,fs,cs,uv,uv2); mod(lo,'DECIMATE',ratio=.22); apply(lo); lo.name=name+'_far'; objs.append(lo)
    # morceaux pour le demembrement
    dom=np.array(dom); names=['torso','head','uarmL','farmL','uarmR','farmR','thighL','shinL','thighR','shinR']
    V=np.array(vs)
    for b in range(10):
        ff=[f for f in fs if np.bincount(dom[f],minlength=10).argmax()==b]
        used=sorted({i for f in ff for i in f}); mp={i:k for k,i in enumerate(used)}
        v=[vs[i] for i in used]; f=[[mp[i] for i in t] for t in ff]; c=[cs[i] for i in used]; u=[uv[i] for i in used]; u2=[uv2[i] for i in used]
        # moignons sanglants
        stumps=[(PIV[b],PIV[b]-np.array([0,0,.95]) if b==0 else None)] if b else []
        js=[(b,-1)] if b else []; js+=[(c2,1) for c2 in range(10) if PAR[c2]==b]
        for j,sg in js:
            J=PIV[j]; q=[s for s in SEG if s[0]==j][0]; d=np.array(q[2],float)-J; d/=np.linalg.norm(d); d=d*sg
            r={1:.052,2:.056,3:.045,4:.056,5:.045,6:.078,7:.054,8:.078,9:.054}[j]
            for add,col,pat,t in(([ell(J+d*.0,(r,r,r*.8)),ell(J+d*.03+[.01,.012,0],r*.55),ell(J+d*.025-[.014,.01,0],r*.5)],(.45,.02,.03),8,70),([cone(J,J+d*.075,r*.26,r*.20),ell(J+d*.08,r*.28)],(.88,.82,.66),9,40)):
                VV,FF=mesh(add,k=.01,vox=.011,tris=t); o=len(v); v+=VV.tolist(); f+=[[x+o for x in t2] for t2 in FF]; c+=[(*col,1)]*len(VV); u+=[(b/16,b/16)]*len(VV); u2+=[(0,pat/16)]*len(VV)
        objs.append(mk(names[b],v,f,c,u,u2,PIV[b]))
    return objs
if __name__=='__main__':
    MATS['ped']=(.8,.8,.8,0,.6)
    OUT=os.path.join(os.path.dirname(__file__),'../jeu/assets/peds'); os.makedirs(OUT,exist_ok=True)
    fn=dict(clown=clown,lapin=lapin,visiteur=visiteur,ballerine=ballerine,hercule=hercule)
    for n in (sys.argv[1].split(',') if len(sys.argv)>1 else fn):
        reset(); objs=make(n,fn[n]()); export(f'{OUT}/{n}.glb'); print(n,[len(o.data.polygons) for o in objs])
        if '--render' in sys.argv:
            m=bpy.data.materials['ped']; nt=m.node_tree; a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); nt.links.new(a.outputs[0],b.inputs['Base Color'])
            objs[1].location=(.9,0,0)
            for i,o in enumerate(objs[2:]): p=PIV[i]; o.location=(p[0]*1.5-1.05,p[1],p[2]*1.18-.12)
            render(APERCU+f'/p_{n}.png',cam=(.9,4.6,1.7),tgt=(0,0,.98),res=(700,520),samples=16,lens=52)
