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
# ---------------------------------------------------------------- Neo-Boucherie
CY=(.05,.75,1.0); MG=(1.0,.05,.50)
def lr(f): return [x for s in(-1,1) for x in f(s)]
def punk():
    p=Ped(); T,A,H,L,S=body(1.0,1.12,.95); hd,ho=headbase(); sk=(.80,.60,.52); cu=(.035,.03,.04)
    p.g(T,(.62,.06,.10),2,360,k=.045)
    p.g([ell((0,-.01,1.24),(.195,.135,.235)),cone((-.15,0,1.39),(.15,0,1.39),.078)]+[cone(PIV[a],PIV[b],.074,.062) for a,b in((2,3),(4,5))]+[cone(PIV[3],WR+[0,0,.05],.060,.050),cone(PIV[5],mir(WR)+[0,0,.05],.060,.050)],cu,7,900,k=.035,sub=[ell((0,.17,1.20),(.075,.12,.34))])
    p.g(H,sk,3,360,k=.012,vox=.010); p.g(L,(.10,.22,.12),5,440); p.g([cone((s*.11,-.01,.34),(s*.11,-.01,.08),.078,.070) for s in(-1,1)]+[cone((s*.11,-.05,.06),(s*.12,.15,.055),.066,.060) for s in(-1,1)],(.05,.05,.055),7,340,k=.03)
    p.g(lr(lambda s:[cone((s*(.13+.035*i),.02-.03*(i%2),1.45-.012*i),(s*(.15+.05*i),.03-.04*(i%2),1.54-.02*i),.013,.002) for i in range(4)]),(.82,.84,.88),7,170,k=.004,vox=.007)
    p.g(hd+[cone((0,0,1.40),(0,0,1.56),.050)]+[ell((s*.095,0,1.64),(.014,.022,.032)) for s in(-1,1)],sk,3,660,sub=ho,k=.025,vox=.011)
    for i in range(7): a=-.35+i*.42; y,z=.012+.10*math.cos(a+.35),1.655+.118*math.sin(a+.35); u=np.array([0,math.cos(a+.35)*.6,math.sin(a+.35)+.25]); p.g([cone((0,y,z),tuple(np.array((0,y,z))+u*(.17 if 0<i<6 else .11)),.024,.006)],(1.0,.04,.45) if i%2 else (.95,.10,.75),6,60,vox=.010,k=0,bone=1)
    p.g([cone((-.10,.07,1.70),(-.02,.118,1.69),.016,.014),ell((-.040,.112,1.672),(.024,.018,.022))],(.55,.57,.60),7,110,vox=.008,bone=1); p.g([ell((-.040,.128,1.672),.013)],(1,.03,.02),6,50,vox=.006,k=0,bone=1); p.g([ell((.036,.098,1.672),.016)],(.9,1,.8),6,50,vox=.007,k=0,bone=1)
    p.mouth(w=.044,h=.020); p.g(lr(lambda s:[ell((s*.03,.128,1.555),.006),ell((s*.098,.03,1.61),.008)]),(.85,.85,.9),7,60,vox=.005,k=0,bone=1); return p
def androide():
    p=Ped(); T,A,H,L,S=body(1,1,1); bl=(.80,.83,.88); no=(.045,.048,.06)
    p.g([ell((0,.005,1.29),(.160,.108,.155)),cone((-.13,0,1.39),(.13,0,1.39),.060)],bl,7,420,k=.04); p.g([cone((0,0,1.00),(0,0,1.20),.074,.082)]+[tor((0,0,1.04+.05*i),.083,.010) for i in range(4)],no,7,300,k=.008,vox=.011,bone=0); p.g([ell((0,0,.975),(.142,.105,.085))],bl,7,180,k=.02)
    p.g([ell(PIV[i],r) for i,r in((2,.056),(3,.044),(4,.056),(5,.044),(6,.070),(7,.056),(8,.070),(9,.056))]+H,no,7,620,k=.010,vox=.010)
    for s in(-1,1):
        m=(lambda q:np.array(q,float)) if s<0 else mir; a,b,w=m(PIV[2]),m(PIV[3]),m(WR); f=lambda u,v,t:u+(v-u)*t
        p.g([cone(f(a,b,.18),f(a,b,.82),.052,.043)],bl,7,90); p.g([cone(f(b,w,.16),f(b,w,.94),.044,.034)],bl,7,90); a,b,w=m(PIV[6]),m(PIV[7]),m((-.11,-.01,.10)); p.g([cone(f(a,b,.14),f(a,b,.84),.082,.058)],bl,7,120); p.g([cone(f(b,w,.14),f(b,w,.96),.060,.042)],bl,7,120); p.g([cone(m((-.11,-.05,.050)),m((-.12,.13,.040)),.048,.042)],bl,7,100)
        p.g([cone(f(a,b,.25)+[s*.075,0,0],f(a,b,.72)+[s*.056,0,0],.007,.007)],CY,6,40,vox=.007,k=0); p.g([cone(m((-.205,.02,1.33)),m((-.262,.02,1.17)),.008,.008)],CY,6,40,vox=.007,k=0)
    p.g([cone((0,0,1.40),(0,0,1.56),.036)],no,7,80,bone=1); p.g([ell((0,.0,1.660),(.088,.106,.126)),ell((0,.03,1.585),(.062,.074,.055))],bl,7,460,k=.03,sub=[ell((0,.115,1.672),(.082,.035,.036))],vox=.010,bone=1)
    p.g([ell((0,.070,1.672),(.078,.030,.027))],CY,6,130,vox=.008,bone=1); p.g([ell((0,.108,1.30),(.034,.016,.034))],CY,6,70,vox=.008,bone=0); p.g(lr(lambda s:[cone((s*.088,0,1.66),(s*.102,0,1.66),.030,.026)]),no,7,80,bone=1)
    p.stump=((.04,.55,.85),6,(.55,.57,.62),7); return p
def cadre():
    p=Ped(); T,A,H,L,S=body(1,1.1,1.05); hd,ho=headbase(); sk=(.74,.58,.48); co=(.050,.055,.085)
    p.g([ell((0,0,1.22),(.180,.125,.245)),ell((0,.005,1.0),(.170,.125,.13)),cone((-.15,0,1.385),(.15,0,1.385),.070)]+A,co,0,980,k=.035,sub=[ell((0,.165,1.37),(.052,.09,.17))])
    p.g([ell((0,.055,1.32),(.070,.065,.13))],(.86,.87,.92),0,130); p.g([cone((0,.122,1.40),(0,.140,1.17),.011,.024)],(1.0,.30,.04),6,70,vox=.008,k=0,bone=0)
    p.g(H,sk,3,360,k=.012,vox=.010); p.g(L,co,0,440); p.g(S,(.02,.02,.022),7,220); p.g(hd+[cone((0,0,1.40),(0,0,1.56),.050)]+[ell((s*.095,0,1.64),(.014,.022,.032)) for s in(-1,1)],sk,3,660,sub=ho,k=.025,vox=.011)
    p.g([ell((0,-.02,1.715),(.099,.112,.088)),cone((-.05,.08,1.765),(.06,.09,1.77),.026,.020)],(.03,.025,.025),7,240,sub=[ell((0,.125,1.62),(.10,.09,.10))],k=.02,bone=1)
    p.g([rbox((0,.105,1.675),(.088,.040,.034),.014)]+[cone((s*.088,.09,1.68),(s*.100,-.04,1.68),.012,.012) for s in(-1,1)],(.03,.03,.035),7,220,k=.01,vox=.009,bone=1); p.g([ell((0,.146,1.676),(.074,.010,.013))],(.10,1.0,.55),6,80,vox=.007,k=0,bone=1); p.mouth(w=.036,h=.018)
    q=mir(WR)+[0,.03,-.27]; p.g([rbox(tuple(q),(.036,.155,.105),.012)],(.30,.13,.05),7,90,vox=.012,bone=5); p.g([cone(q+[0,-.04,.13],q+[0,.04,.13],.009,.009)],(.6,.6,.62),7,40,vox=.008,k=0,bone=5); return p
def geisha():
    p=Ped(); T,A,H,L,S=body(.84,.86,.86); hd,ho=headbase(); fa=(.95,.93,.92); ki=(.16,.02,.30)
    p.g([ell((0,0,1.23),(.140,.105,.20)),cone((-.13,0,1.38),(.13,0,1.38),.058)]+[cone(PIV[a],PIV[b],.060,.075) for a,b in((2,3),(4,5))],ki,1,620,k=.04,sub=[ell((0,.13,1.42),(.045,.09,.07))])
    for s in(-1,1): m=(lambda q:np.array(q,float)) if s<0 else mir; p.g([cone(m(PIV[3]),m(WR)+[0,0,.02],.066,.078),ell(m(WR)+[0,-.045,-.10],(.030,.082,.165))],ki,1,320,k=.04,bone=3 if s<0 else 5); p.g([ell(m(WR)+[0,-.045,-.235],(.034,.070,.030))],MG,6,70,vox=.011,bone=3 if s<0 else 5)
    p.g(H,fa,3,340,k=.012,vox=.010); p.g(L,(.90,.88,.90),0,420); p.g([ell((0,0,1.075),(.146,.116,.078))],(.95,.55,.05),7,200,bone=0); p.g([ell((0,-.135,1.11),(.085,.055,.095))],(.95,.55,.05),7,120,bone=0); p.g([tor((0,0,1.075),.136,.012)],CY,6,150,vox=.010,k=0,bone=0)
    n=22;vs=[];fs=[];R=[(.128,1.04),(.185,.86),(.235,.66),(.242,.625)]
    for i in range(n): a=2*math.pi*i/n; vs+=[(r*math.cos(a),r*.92*math.sin(a),z) for r,z in R]
    for i in range(n):
        for j in range(3): a,b=i*4+j,((i+1)%n)*4+j; fs+=[[a,b,b+1],[a,b+1,a+1],[a,b+1,b],[a,a+1,b+1]]
    p.G.append((np.array(vs),fs,ki,1,0)); p.g([tor((0,0,.628),.236,.011)],MG,6,220,vox=.012,k=0,bone=0)
    p.g([rbox((s*.115,.03,.035),(.050,.115,.012),.006) for s in(-1,1)]+[rbox((s*.115,.03+d,.012),(.045,.016,.022),.004) for s in(-1,1) for d in(-.05,.06)],(.70,.04,.04),7,200,k=.004,vox=.011); p.g(S,(.92,.92,.95),0,180)
    p.g(hd+[cone((0,0,1.36),(0,0,1.56),.043)],fa,3,620,sub=ho,k=.025,vox=.011)
    p.g([ell((0,-.025,1.705),(.108,.115,.105)),ell((-.095,-.02,1.72),(.055,.07,.065)),ell((.095,-.02,1.72),(.055,.07,.065)),ell((0,-.045,1.835),(.078,.072,.060))],(.02,.015,.03),7,460,sub=[ell((0,.135,1.625),(.082,.09,.11))],k=.03,bone=1)
    for s,c in((-1,CY),(1,MG)): p.g([cone((s*-.10,.0,1.80),(s*.17,-.02,1.90),.008,.006),ell((s*.17,-.02,1.90),.020)],c,6,80,vox=.008,k=.005,bone=1)
    p.g([ell((0,.107,1.578),(.020,.012,.011))],(.85,.01,.02),7,50,vox=.006,bone=1); p.eyes(col=(1,.10,.55)); p.g([ell((0,.108,1.735),.009)],(.9,.02,.05),6,40,vox=.006,k=0,bone=1); return p
def flic():
    p=Ped(); T,A,H,L,S=body(1.18,1.32,1.2); hd,ho=headbase(); ar=(.045,.052,.075); no=(.02,.02,.025)
    p.g(T+A,no,0,760,k=.04); p.g([rbox((0,.06,1.25),(.150,.075,.145),.04),rbox((0,-.07,1.24),(.150,.065,.155),.04),rbox((0,.04,1.05),(.140,.085,.045),.03)],ar,7,420,k=.02,vox=.014,bone=0)
    p.g(lr(lambda s:[ell((s*.225,0,1.425),(.085,.098,.075)),ell((s*.275,-.02,1.12),(.056,.066,.075))]),ar,7,300,k=0); p.g(H,no,7,320,k=.012,vox=.010); p.g(L,(.05,.06,.09),5,440); p.g(lr(lambda s:[ell((s*.105,.045,.50),(.066,.050,.085)),cone((s*.11,.03,.40),(s*.11,.03,.14),.062,.054)]),ar,7,280,k=.01); p.g([cone((s*.11,-.01,.24),(s*.11,-.01,.08),.072,.066) for s in(-1,1)]+[cone((s*.11,-.05,.06),(s*.12,.15,.052),.062,.055) for s in(-1,1)],no,7,300,k=.03)
    p.g([cone((0,0,1.40),(0,0,1.58),.060)],no,0,80); p.g([ell((0,-.008,1.690),(.128,.146,.150)),rbox((0,.075,1.560),(.075,.055,.040),.025)],ar,7,460,sub=[ell((0,.135,1.675),(.100,.070,.048))],k=.02,vox=.012,bone=1)
    p.g([ell((0,.080,1.675),(.098,.056,.040))],(.04,.22,1.0),6,170,vox=.010,bone=1); p.g([ell((-.225,.02,1.495),(.030,.022,.018))],(1,.02,.02),6,50,vox=.009,k=0,bone=0); p.g([ell((.225,.02,1.495),(.030,.022,.018))],(.03,.20,1),6,50,vox=.009,k=0,bone=0)
    p.g([cone(WR+[.0,-.04,-.075],WR+[.0,.09,-.055],.019,.019)],no,7,60,vox=.009,k=0,bone=3); p.g([cone(WR+[.0,.09,-.055],WR+[.0,.50,.01],.015,.013)],(.25,.60,1.0),6,60,vox=.009,k=0,bone=3); return p
# ---------------------------------------------------------------- la cuisine geante
BL=(.88,.87,.83)
def toque(p,z=1.76,r=.088,h=.10,g=1.0):
    p.g([cone((0,-.012,z),(0,-.018,z+h),r,r*1.03)],BL,0,150,bone=1); p.g([ell((0,-.02,z+h+.055),(.118*g,.118*g,.072))]+[ell((.092*g*math.cos(a),-.02+.092*g*math.sin(a),z+h+.06+.012*math.sin(a*3)),.056*g) for a in np.linspace(0,6.283,7,endpoint=False)],BL,0,340,k=.018,bone=1)
def tete(p,sk,hd,ho,cou=.05,c0=1.40): p.g(hd+[cone((0,0,c0),(0,0,1.56),cou)]+[ell((s*.095,0,1.64),(.014,.022,.032)) for s in(-1,1)],sk,3,660,sub=ho,k=.025,vox=.011)
def cuistot(): # chef de partie ventru, veste croisee, moustache, couteau
    p=Ped(); T,A,H,L,S=body(1.42,1.28,1.15); hd,ho=headbase(0,1.06); sk=(.80,.54,.44)
    p.g(T+[ell((0,.045,1.10),(.215,.185,.215)),cone((-.15,0,1.385),(.15,0,1.385),.072)]+A,BL,0,980,k=.05); p.g([cone((-.02,.06,1.42),(-.05,.16,1.33),.030,.018),cone((.02,.06,1.42),(.05,.16,1.33),.030,.018),tor((0,.0,1.425),.078,.026)],(.70,.03,.03),0,200,k=.012,bone=0)
    p.g([ell((s*.06,.200-.020*abs(k-1),1.24-.085*k),.0125) for s in(-1,1) for k in range(3)],(.03,.03,.035),7,130,vox=.008,k=0,bone=0)
    p.g(H,sk,3,360,k=.012,vox=.010); p.g(L,(.16,.17,.21),2,440); p.g(S,(.03,.03,.03),7,220); tete(p,sk,hd,ho,.062)
    p.g([cone((0,.126,1.604),(s*.055,.112,1.600),.019,.015) for s in(-1,1)]+[cone((s*.055,.112,1.600),(s*.098,.085,1.640),.014,.004) for s in(-1,1)],(.05,.025,.015),4,200,k=.008,vox=.008,bone=1); toque(p,1.755,.094,.10,1.08); p.mouth(w=.034,h=.014); p.eyes(col=(1,.85,.35),r=1.06)
    q=WR+np.array([0,.05,-.075]); p.g([cone(q+[0,-.055,0],q+[0,.05,.004],.014,.013)],(.10,.05,.02),7,50,vox=.008,k=0,bone=3); p.g([rbox(tuple(q+[0,.155,.0]),(.004,.105,.032),.003)],(.72,.74,.78),7,90,vox=.009,k=0,bone=3); return p
def commis(): # maigre, tablier taché, casserole sur la tete
    p=Ped(); T,A,H,L,S=body(.90,.92,.92); hd,ho=headbase(); sk=(.84,.64,.54)
    p.g(T+[cone((-.14,0,1.38),(.14,0,1.38),.062)]+A[:],(.46,.60,.70),2,820,k=.04); p.g([ell((0,.020,1.17),(.148,.120,.235)),rbox((0,.075,.84),(.135,.030,.175),.03)],(.86,.84,.78),0,420,k=.04,bone=0); p.g([ell((-.03,.137,1.15),(.05,.012,.07)),ell((.05,.132,1.03),(.035,.012,.05)),ell((.03,.108,.82),(.055,.012,.08)),ell((-.06,.107,.74),(.03,.012,.05))],(.45,.01,.015),8,150,k=.01,vox=.010,bone=0)
    p.g(H,sk,3,340,k=.012,vox=.010); p.g(L,(.10,.12,.20),5,440); p.g(S,(.80,.80,.80),7,220); tete(p,sk,hd,ho,.045)
    p.g([cone((0,-.005,1.705),(0,-.012,1.815),.120,.126)],(.62,.36,.20),7,190,bone=1); p.g([tor((0,-.012,1.700),.122,.008),cone((0,-.13,1.795),(0,-.36,1.825),.012,.015)],(.10,.09,.09),7,150,vox=.009,k=0,bone=1); p.mouth(w=.044,h=.026); p.eyes(col=(.95,1,.85),sz=.019); return p
def serveur(): # gilet noir, noeud papillon, plateau colle a la main
    p=Ped(); T,A,H,L,S=body(.96,1.0,1.0); hd,ho=headbase(); sk=(.72,.52,.42); no=(.028,.028,.034)
    p.g(T+[cone((-.14,0,1.385),(.14,0,1.385),.064)]+A,BL,0,820,k=.04); p.g([ell((0,-.004,1.19),(.172,.126,.22))],no,7,420,k=.03,sub=[ell((0,.17,1.33),(.075,.10,.17))],bone=0); p.g([cone((0,.112,1.425),(s*.052,.114,1.432),.007,.026) for s in(-1,1)],(.70,.02,.03),7,110,vox=.008,k=.003,bone=0)
    p.g(H,BL,7,340,k=.012,vox=.010); p.g(L,no,0,440); p.g(S,(.02,.02,.022),7,220); tete(p,sk,hd,ho,.047); p.g([ell((0,-.022,1.712),(.097,.108,.090)),cone((-.05,.07,1.765),(.055,.082,1.768),.022,.018)],(.035,.022,.016),7,240,sub=[ell((0,.125,1.62),(.10,.09,.10))],k=.02,bone=1)
    p.g([cone((0,.128,1.606),(s*.040,.116,1.612),.008,.003) for s in(-1,1)],(.035,.022,.016),4,70,vox=.006,k=.003,bone=1); p.mouth(w=.034,h=.014); p.eyes(col=(.75,.95,1))
    q=mir(WR)+[.02,.06,-.115]; p.g([ell(q,(.165,.165,.014))],(.74,.75,.78),7,220,vox=.010,k=0,bone=5); p.g([ell(q+[.03,.02,.055],(.085,.085,.055))],(.52,.22,.10),8,130,k=0,bone=5); p.g([cone(q+[-.075,-.03,.02],q+[-.075,-.03,.11],.022,.030)],(.45,.02,.05),7,60,vox=.010,k=0,bone=5); return p
def patissiere(): # robe a pois, tablier rose, charlotte, fouet
    p=Ped(); T,A,H,L,S=body(1.0,.95,.98); hd,ho=headbase(); sk=(.88,.68,.60); ro=(.92,.30,.48)
    p.g([ell((0,0,1.22),(.158,.120,.215)),ell((-.06,.075,1.28),(.066,.058,.062)),ell((.06,.075,1.28),(.066,.058,.062)),cone((-.135,0,1.38),(.135,0,1.38),.058)]+[cone(PIV[a],PIV[a]+(PIV[b]-PIV[a])*.5,.064,.068) for a,b in((2,3),(4,5))],(.95,.90,.86),1,560,k=.04)
    n=24;vs=[];fs=[];R=[(.130,1.09),(.235,.92),(.290,.72),(.300,.665)]
    for i in range(n): a=2*math.pi*i/n; w=1+.05*math.cos(6*a); vs+=[(r*w*math.cos(a),r*w*.94*math.sin(a),z) for r,z in R]
    for i in range(n):
        for j in range(3): a,b=i*4+j,((i+1)%n)*4+j; fs+=[[a,b,b+1],[a,b+1,a+1],[a,b+1,b],[a,a+1,b+1]]
    p.G.append((np.array(vs),fs,(.95,.90,.86),1,0)); p.g([ell((0,.052,1.20),(.125,.100,.20))],ro,0,220,k=.02,bone=0); p.g([rbox((0,.205,.90),(.115,.020,.150),.02,rot('X',19))],ro,0,120,bone=0); p.g([tor((0,0,1.085),.142,.014)],ro,7,150,vox=.010,k=0,bone=0)
    p.g(A+H,sk,3,700,k=.014,vox=.010); p.g(L,(.93,.86,.84),0,420); p.g(S,(.75,.10,.22),7,220); tete(p,sk,hd,ho,.043)
    p.g([ell((0,-.030,1.700),(.106,.112,.105)),ell((-.098,.0,1.60),(.034,.045,.075)),ell((.098,.0,1.60),(.034,.045,.075))],(.60,.22,.05),4,380,sub=[ell((0,.135,1.625),(.084,.09,.11))],k=.03,bone=1); p.g([ell((0,-.03,1.80),(.128,.130,.075))]+[ell((.118*math.cos(a),-.03+.120*math.sin(a),1.758),.026) for a in np.linspace(0,6.283,12,endpoint=False)],BL,1,300,k=.012,bone=1)
    p.g([ell((0,.107,1.578),(.022,.012,.012))],(.85,.01,.04),7,50,vox=.006,bone=1); p.eyes(col=(1,.55,.8)); q=WR+np.array([0,.05,-.075]); p.g([cone(q+[0,-.05,0],q+[0,.07,.01],.012,.012)],(.10,.05,.02),7,40,vox=.008,k=0,bone=3); p.g([ell(q+[0,.165,.02],(.040,.100,.040))],(.76,.77,.80),7,90,sub=[ell(q+[s*.03,.165,.02],(.014,.075,.050)) for s in(-1,1)],vox=.009,k=0,ks=.004,bone=3); return p
def critique(): # serviette au cou, chapeau melon, fourchette : il ne notera plus personne
    p=Ped(); T,A,H,L,S=body(1.28,1.12,1.1); hd,ho=headbase(0,1.03); sk=(.82,.60,.52); co=(.17,.055,.075)
    p.g(T+[ell((0,.035,1.09),(.200,.165,.205)),cone((-.15,0,1.385),(.15,0,1.385),.070)]+A,co,0,960,k=.045); p.g([ell((0,.118,1.33),(.105,.060,.130)),cone((0,.150,1.26),(0,.186,1.08),.075,.018),tor((0,.0,1.43),.074,.022)],(.94,.93,.90),0,260,k=.03,bone=0); p.g([ell((.035,.186,1.27),(.028,.012,.035)),ell((-.030,.190,1.20),(.020,.012,.028))],(.55,.02,.02),8,60,vox=.008,k=.005,bone=0)
    p.g(H,sk,3,360,k=.012,vox=.010); p.g(L,(.08,.07,.09),2,440); p.g(S,(.12,.05,.03),7,220); tete(p,sk,hd,ho,.058); p.g([ell((0,-.01,1.765),(.100,.112,.088)),ell((0,-.01,1.722),(.150,.162,.013))],(.045,.035,.040),7,300,k=.008,vox=.011,bone=1,sub=[rbox((0,0,1.62),(.2,.2,.090),.005)])
    p.g([tor((.036,.128,1.672),.030,.0045,1)],(.85,.62,.20),7,110,vox=.006,k=0,bone=1); p.mouth(w=.040,h=.018); p.eyes(col=(1,.95,.7),r=1.03); q=WR+np.array([0,.05,-.075]); p.g([cone(q+[0,-.05,0],q+[0,.14,.01],.009,.009)]+[cone(q+[x,.14,.01],q+[x,.22,.02],.0055,.003) for x in(-.018,-.006,.006,.018)]+[cone(q+[-.018,.14,.01],q+[.018,.14,.01],.007,.007)],(.74,.75,.79),7,120,vox=.006,k=.003,bone=3); return p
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
    if name in('clown','lapin','visiteur','ballerine','hercule'): lo=mk(name+'_far',vs,fs,cs,uv,uv2); mod(lo,'DECIMATE',ratio=.22); apply(lo); lo.name=name+'_far'
    else: # piece par piece : les membres gardent leur forme, les details s'allegent davantage
        L=[]; o0=0
        for V,F,col,pat,only in p.G:
            m=len(V); q=mk(name+'_q',vs[o0:o0+m],[list(f) for f in F],cs[o0:o0+m],uv[o0:o0+m],uv2[o0:o0+m]); o0+=m; big=max(np.ptp(np.array(V),axis=0))>.30; mod(q,'DECIMATE',ratio=min(1,max(.30 if big else .16,14/len(F)))); apply(q); L.append(q)
        with bpy.context.temp_override(active_object=L[0],object=L[0],selected_objects=L,selected_editable_objects=L): bpy.ops.object.join()
        lo=L[0]; lo.name=name+'_far'
    objs.append(lo)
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
            sc=getattr(p,'stump',((.45,.02,.03),8,(.88,.82,.66),9)) # chair et os, ou cables et metal
            for add,col,pat,t in(([ell(J+d*.0,(r,r,r*.8)),ell(J+d*.03+[.01,.012,0],r*.55),ell(J+d*.025-[.014,.01,0],r*.5)],*sc[:2],70),([cone(J,J+d*.075,r*.26,r*.20),ell(J+d*.08,r*.28)],*sc[2:],40)):
                VV,FF=mesh(add,k=.01,vox=.011,tris=t); o=len(v); v+=VV.tolist(); f+=[[x+o for x in t2] for t2 in FF]; c+=[(*col,1)]*len(VV); u+=[(b/16,b/16)]*len(VV); u2+=[(0,pat/16)]*len(VV)
        objs.append(mk(names[b],v,f,c,u,u2,PIV[b]))
    return objs
if __name__=='__main__':
    MATS['ped']=(.8,.8,.8,0,.6)
    OUT=os.path.join(os.path.dirname(__file__),'../jeu/assets/peds'); os.makedirs(OUT,exist_ok=True)
    fn=dict(clown=clown,lapin=lapin,visiteur=visiteur,ballerine=ballerine,hercule=hercule,punk=punk,androide=androide,cadre=cadre,geisha=geisha,flic=flic,cuistot=cuistot,commis=commis,serveur=serveur,patissiere=patissiere,critique=critique)
    for n in (sys.argv[1].split(',') if len(sys.argv)>1 else fn):
        reset(); objs=make(n,fn[n]()); export(f'{OUT}/{n}.glb'); print(n,[len(o.data.polygons) for o in objs])
        if '--render' in sys.argv:
            m=bpy.data.materials['ped']; nt=m.node_tree; a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); nt.links.new(a.outputs[0],b.inputs['Base Color'])
            objs[1].location=(.9,0,0)
            for i,o in enumerate(objs[2:]): p=PIV[i]; o.location=(p[0]*1.5-1.05,p[1],p[2]*1.18-.12)
            render(APERCU+f'/p_{n}.png',cam=(.9,4.6,1.7),tgt=(0,0,.98),res=(700,520),samples=16,lens=52)
