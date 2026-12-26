"""Modeles de Neo-Boucherie : mobilier de rue, echoppes, robot boucher, tram, voitures volantes, hologrammes."""
import sys,os,json; sys.path.insert(0,os.path.dirname(__file__))
from props import *   # C, ring, bulb, sculpt, fin, truss (et tout common / sdf)
for n,c in dict(led_b=(.75,.9,1),led_c=(.05,.85,1),led_m=(1,.05,.55),led_j=(1,.7,.1),led_v=(.15,1,.25),led_r=(1,.05,.05),led_o=(1,.35,.05),led_u=(.55,.15,1)).items(): MATS[n]=(*c,0,.3)
MATS.update(verre=(.02,.04,.06,.2,.1),acier=(.16,.17,.2,.9,.4),panneau=(.62,.64,.68,.2,.35),plast=(.02,.02,.025,0,.25),ecran_d=(.3,.7,.9,0,.3),tissu_r=(.5,.03,.05,0,.8),tissu_n=(.04,.04,.06,0,.8),danger=(.8,.55,.02,.1,.5),peau=(.8,.55,.45,0,.5),cervelle=(.8,.45,.5,0,.3),jaune=(.85,.5,.03,.3,.4),verre_v=(.1,.5,.2,0,.1),tint=(.1,.4,.6,.3,.3),vitre=(.2,.3,.35,0,.1),trafic=(.5,.5,.5,0,.5),holo=(.1,.8,1,0,.3),papier=(.9,.3,.1,0,.6))
def rb(b,c,d,m,bev=.03,R=None): b.box(c,d,m,R=R,bev=bev)
# ---------------------------------------------------------------- mobilier
def lampe_led():
    b=MB(); b.lathe([(.24,0),(.24,.10),(.11,.22),(.08,.5)],'acier',12); b.cyl((0,0,.4),(0,0,5.0),.075,'acier',.055,10); rb(b,(0,.62,5.05),(.10,1.5,.10),'acier',.02); rb(b,(0,.95,4.98),(.34,1.0,.07),'acier',.02); rb(b,(0,.95,4.93),(.24,.88,.04),'led_b',.01)
    b.cyl((0,0,1.0),(0,0,1.9),.10,'plast',n=10); rb(b,(0,.105,1.45),(.09,.02,.8),'led_c',0); rb(b,(0,0,2.6),(.05,.05,1.2),'led_m',0); rb(b,(.0,-.16,3.6),(.5,.05,.7),'acier',.02); rb(b,(0,-.19,3.6),(.42,.02,.60),'led_m',0); return [fin(b,'lampe_led')]
def distributeur():
    b=MB(); rb(b,(0,0,1.0),(1.10,.78,2.0),'tint',.05); rb(b,(-.10,.385,1.22),(.80,.05,1.30),'ecran_d',0); rb(b,(.42,.39,1.2),(.18,.03,1.2),'plast',.01)
    for i in range(4): rb(b,(.42,.41,.85+i*.16),(.10,.02,.08),['led_v','led_c','led_r','led_j'][i],0)
    rb(b,(0,.38,.32),(.86,.05,.26),'plast',.01); rb(b,(0,0,2.08),(1.14,.82,.16),'led_m',.03)
    for s in(-1,1): rb(b,(s*.545,.392,1.0),(.035,.03,1.96),'led_c',0)
    return [fin(b,'distributeur')]
def scooter():
    b=MB()
    for y in(-.62,.66): b.lathe([(.18,-.06),(.27,-.055),(.29,0),(.27,.055),(.18,.06),(.18,-.06)],'rubber',16,'X',(0,y,.29)); b.cyl((-.05,y,.29),(.05,y,.29),.15,'led_c' if y>0 else 'led_m',n=12)
    sculpt(b,[cone((0,-.70,.62),(0,-.1,.52),.17,.13),cone((0,-.1,.42),(0,.38,.36),.13,.10),cone((0,.38,.40),(0,.56,.86),.12,.08),ell((0,.60,.74),(.17,.12,.20)),ell((0,.66,.42),(.10,.20,.10))],'tint',420,k=.06,vox=.035)
    rb(b,(0,-.42,.80),(.26,.72,.10),'plast',.04); b.cyl((-.34,.50,1.0),(.34,.50,1.0),.022,'plast',n=8); b.cyl((0,.62,.30),(0,.50,1.0),.03,'metal',n=8); rb(b,(0,.71,.80),(.20,.03,.06),'led_b',.01); rb(b,(0,-.88,.66),(.22,.03,.05),'led_r',.01)
    for s in(-1,1): b.cyl((s*.30,.50,1.0),(s*.34,.52,1.18),.012,'metal',n=5); rb(b,(s*.36,.52,1.22),(.13,.02,.08),'chrome',.01); rb(b,(s*.13,-.05,.30),(.02,.7,.03),'led_c',0)
    rb(b,(0,-.80,1.02),(.42,.36,.36),'tint',.05); rb(b,(0,-.985,1.02),(.26,.01,.2),'led_j',0); return [fin(b,'scooter')]
def sacs():
    b=MB(); r=np.random.default_rng(4)
    for x,y,s in((-.35,.05,.36),(.32,.12,.31),(.02,-.30,.33),(-.02,.10,.28)):
        z=s*.86 if s>.29 else .62; A=[ell((x,y,z),(s,s*.92,s*.95))]+[ell((x+r.normal()*.12,y+r.normal()*.12,z+r.normal()*.10),s*.72) for _ in range(4)]+[cone((x,y,z+s*.8),(x+.02,y,z+s*1.28),.07,.10)]; sculpt(b,A,'plast',230,k=.05,vox=.045)
    rb(b,(.62,-.28,.20),(.42,.38,.40),'papier',.02,rot('Z',20)); return [fin(b,'sacs')]
def borne():
    b=MB(); b.lathe([(.13,0),(.13,.06),(.08,.08),(.08,.62),(.085,.64),(.085,.86),(.08,.88),(.07,.93),(0,.95)],['acier','acier','acier','acier','led_j','acier','acier','acier'],12); return [fin(b,'borne')]
def baril_tox():
    b=MB(); b.lathe([(0,0),(.29,0),(.30,.03),(.285,.06),(.285,.30),(.305,.32),(.285,.34),(.285,.36),(.285,.52),(.285,.60),(.305,.62),(.285,.64),(.285,.86),(.30,.89),(.27,.90),(.27,.87),(0,.87)],['jaune']*6+['jaune','led_v']+['jaune']*8,20); b.cyl((.12,.08,.86),(.12,.08,.92),.04,'acier',n=8); [rb(b,(.286*math.cos(a),.286*math.sin(a),.74),(.02,.16,.14),'plast',0,rot('Z',math.degrees(a))) for a in(0,2.1,4.2)]; return [fin(b,'baril_tox')]
def batterie():
    b=MB(); rb(b,(0,0,.42),(.80,.56,.78),'acier',.05); rb(b,(0,0,.42),(.84,.40,.60),'danger',.02)
    for s in(-1,1):
        b.cyl((s*.22,0,.80),(s*.22,0,1.12),.07,'white',n=10); [ring(b,.10,.02,'metal',12,(s*.22,0,.86+k*.07),'Z',5) for k in range(4)]; bulb(b,(s*.22,0,1.18),.075,'led_c'); rb(b,(0,s*.285,.44),(.5,.02,.07),'led_c',0); rb(b,(0,s*.285,.30),(.5,.02,.07),'led_c',0)
    return [fin(b,'batterie')]
def robot_livreur():
    b=MB(); rb(b,(0,0,.46),(.56,.80,.46),'panneau',.07); rb(b,(0,0,.72),(.50,.72,.08),'tint',.03); rb(b,(0,.405,.50),(.38,.02,.20),'plast',.01)
    for s in(-1,1):
        rb(b,(s*.09,.42,.51),(.07,.01,.09),'led_c',0); rb(b,(s*.285,0,.40),(.01,.6,.05),'led_c',0)
        for y in(-.27,0,.27): b.lathe([(.06,-.05),(.135,-.05),(.145,0),(.135,.05),(.06,.05),(.06,-.05)],'rubber',12,'X',(s*.31,y,.145))
    b.cyl((.20,-.30,.74),(.20,-.30,1.35),.01,'metal',n=5); rb(b,(.20,-.24,1.28),(.01,.14,.10),'led_o',0); return [fin(b,'robot_livreur')]
def cabine():
    b=MB(); rb(b,(0,0,.06),(1.2,1.2,.12),'acier',.02); rb(b,(0,0,2.42),(1.24,1.24,.26),'plast',.03); rb(b,(0,.625,2.42),(1.0,.02,.17),'led_v',0); rb(b,(0,0,2.27),(.7,.7,.03),'led_b',0)
    for x in(-1,1):
        for y in(-1,1): rb(b,(x*.56,y*.56,1.2),(.07,.07,2.3),'acier',.01); rb(b,(x*.605,y*.56,1.2),(.02,.03,2.2),'led_v',0)
    for x in(-1,1): rb(b,(x*.56,0,1.2),(.015,1.05,2.1),'vitre',0)
    rb(b,(0,-.56,1.2),(1.05,.03,2.2),'acier',.0); rb(b,(0,-.45,1.25),(.5,.18,.9),'plast',.03); rb(b,(0,-.355,1.42),(.38,.01,.3),'ecran_d',0)
    # occupant oublie
    sculpt(b,[ell((0,-.1,.95),(.18,.13,.28)),ell((.04,-.02,1.42),(.10,.11,.12)),cone((-.16,-.08,1.1),(-.24,.10,.62),.05,.04),cone((.16,-.08,1.1),(.2,.12,.60),.05,.04),cone((-.08,0,.8),(-.12,.22,.45),.08,.06),cone((.08,0,.8),(.12,.22,.45),.08,.06),cone((-.12,.22,.45),(-.12,.12,.13),.06,.04),cone((.12,.22,.45),(.12,.12,.13),.06,.04)],'bone',420,k=.05,vox=.03); return [fin(b,'cabine')]
def cone_led():
    b=MB(); rb(b,(0,0,.025),(.40,.40,.05),'plast',.01); b.lathe([(.16,.05),(.115,.28),(.09,.40),(.055,.58),(.03,.70),(0,.71)],['orange','led_b','orange','led_b','orange'],14); return [fin(b,'cone_led')]
def parasol():
    b=MB(); b.lathe([(.55,.70),(.55,.74),(0,.74)],'panneau',20); b.lathe([(.55,.70),(0,.70)],'plast',20); b.cyl((0,0,0),(0,0,2.55),.035,'metal',n=8); b.lathe([(.26,0),(.24,.05),(.05,.08)],'acier',16)
    n=8; vs=[(0,0,2.62)]; fs=[]
    for i in range(n): a=tau*i/n; vs+=[(1.25*math.cos(a),1.25*math.sin(a),2.22),(.7*math.cos(a+tau/n/2)*1.05,.7*math.sin(a+tau/n/2)*1.05,2.50)]
    for i in range(n): p=1+2*i; q=1+(2*i+2)%(2*n); fs+=[[0,p,p+1],[0,p+1,q],[p,q,p+1]]
    b.add(vs,fs,'vitre',False)
    for i in range(n): a=tau*i/n;a2=tau*(i+1)/n; b.cyl((1.25*math.cos(a),1.25*math.sin(a),2.22),(1.25*math.cos(a2),1.25*math.sin(a2),2.22),.022,'led_m',n=5,caps=False); b.cyl((0,0,2.60),(1.25*math.cos(a),1.25*math.sin(a),2.21),.010,'metal',n=4,caps=False)
    for a in(.5,2.6,4.6): p=C(.95,a); b.cyl(p,p+V3((0,0,.42)),.03,'metal',n=6); b.lathe([(0,.42),(.17,.42),(.17,.48),(0,.48)],'tissu_r',14,c=tuple(p))
    rb(b,(.2,.1,.79),(.16,.16,.09),'white',.03); bulb(b,(-.18,.12,.80),.05,'led_o'); return [fin(b,'parasol')]
def caisse_led():
    b=MB(); s=.44; rb(b,(0,0,s),(2*s-.05,2*s-.05,2*s-.05),'plast',.02)
    for x in(-1,1):
        for y in(-1,1): rb(b,(x*(s-.03),y*(s-.03),s),(.075,.075,2*s),'acier',.01); rb(b,(x*(s-.03),0,s+y*(s-.03)),(.075,2*s,.075),'acier',.01); rb(b,(0,x*(s-.03),s+y*(s-.03)),(2*s,.075,.075),'acier',.01)
    for q in range(4): R=rot('Z',90*q); rb(b,R@V3((0,.42,s)),(.52,.02,.05),'led_o',0,R); rb(b,R@V3((0,.425,s-.17)),(.30,.01,.16),'danger',0,R)
    return [fin(b,'caisse_led')]
def barriere_led():
    b=MB(); 
    for s in(-1,1): b.cyl((s*.8,-.28,0),(s*.8,0,1.0),.03,'metal',n=6); b.cyl((s*.8,.28,0),(s*.8,0,1.0),.03,'metal',n=6); b.lathe([(0,1.12),(.07,1.12),(.075,1.22),(.05,1.30),(0,1.31)],'led_r' if s<0 else 'led_c',12,c=(s*.8,0,0))
    rb(b,(0,0,.82),(1.9,.07,.34),'plast',.02); rb(b,(0,0,.42),(1.9,.06,.18),'danger',.02)
    for k in(-1,1): [rb(b,(-.72+i*.29,k*.04,.82),(.17,.01,.20),'led_r' if i%2 else 'led_j',0,None) for i in range(6)]
    return [fin(b,'barriere_led')]
def rampe_led():
    b=MB(); L=7.0;W=4.6;h=1.85; n=10; top=[(L*(i/n-.5),h*(i/n)**1.35) for i in range(n+1)] # monte vers +y
    vs=[];fs=[]
    for y,z in top: vs+=[(-W/2,y,z+.02),(W/2,y,z+.02)]
    for i in range(n): a=2*i; fs.append([a,a+1,a+3,a+2])
    b.add(vs,fs,'tole',True)
    for s in(-1,1): b.add([(s*W/2,y,z) for y,z in top]+[(s*W/2,L/2,0)],[list(range(n+2)) if s>0 else list(range(n+2))[::-1]],'acier',False); b.tube([(s*(W/2+.03),y,z+.05) for y,z in top],.045,'led_c' if s<0 else 'led_m',n=6)
    b.add([(-W/2,L/2,0),(W/2,L/2,0),(W/2,L/2,h),(-W/2,L/2,h)],[[0,1,2,3][::-1]],'acier',False); b.cyl((-W/2,L/2,h+.05),(W/2,L/2,h+.05),.045,'led_j',n=6)
    for k in range(3): y=-1.7+k*1.7; z=h*((y/L+.5))**1.35+.045; sl=math.atan(h*1.35*((y/L+.5))**.35/L); [rb(b,(s*.42,y,z),(1.05,.16,.015),'led_c',0,rot('X',math.degrees(sl))@rot('Z',-s*35)) for s in(-1,1)]
    return [fin(b,'rampe_dur')]
MATS['tole']=(.2,.2,.23,.9,.4)
def anneau():
    b=MB(); R=4.6; ring(b,R,.16,'acier',48,(0,0,0),'Y',8); ring(b,R-.20,.06,'led_m',48,(0,0,0),'Y',6); ring(b,R+.20,.05,'led_c',48,(0,0,0),'Y',6)
    for i in range(12): a=tau*i/12; rb(b,(R*math.cos(a),0,R*math.sin(a)),(.5,.42,.30),'panneau',.05,rot('Y',-math.degrees(a)-90)); bulb(b,((R-.34)*math.cos(a),0,(R-.34)*math.sin(a)),.07,'led_b')
    return [fin(b,'anneau')]
# ---------------------------------------------------------------- echoppes
def echoppe(k):
    b=MB(); W=5.2;D=2.9; c={'ramen':('tissu_r','led_o','led_r'),'organes':('tissu_n','led_v','led_c'),'bras':('tissu_n','led_c','led_m'),'cerveaux':('tissu_r','led_m','led_u')}[k]
    rb(b,(0,0,.06),(W,D,.12),'acier',.02); rb(b,(0,-D/2+.06,1.4),(W,.08,2.7),'acier',.02)
    for s in(-1,1): rb(b,(s*(W/2-.06),-.45,1.4),(.08,D-.9,2.6),'acier',.02); b.cyl((s*(W/2-.08),D/2-.1,0),(s*(W/2-.08),D/2-.1,2.75),.05,'metal',n=8); rb(b,(s*(W/2-.02),D/2-.02,1.5),(.05,.05,2.4),c[1],0)
    rb(b,(0,.05,2.80),(W+.5,D+.5,.10),'acier',.02,rot('X',4)); rb(b,(0,D/2+.28,2.74),(W+.5,.07,.09),c[2],0); rb(b,(0,1.55,3.25),(W-.3,.10,.80),'plast',.03); 
    for z in(2.86,3.64): rb(b,(0,1.60,z),(W-.3,.03,.045),c[1],0)
    for s in(-1,1): rb(b,(s*(W/2-.16),1.60,3.25),(.045,.03,.8),c[1],0)
    rb(b,(0,.80,.55),(W-.4,.62,.90),'plast',.03); rb(b,(0,.82,1.03),(W-.3,.74,.07),'panneau',.02); rb(b,(0,1.125,.55),(W-.7,.02,.05),c[2],0); rb(b,(0,-.3,2.66),(W-1.2,.12,.05),'led_b',0)
    n=7 # noren : bandes de tissu
    for i in range(n): x=-W/2+.35+i*(W-.7)/(n-1); b.add([(x-.33,1.30,2.72),(x+.33,1.30,2.72),(x+.31,1.42,2.22),(x-.31,1.40,2.22)],[[0,1,2,3]],c[0],False)
    r=np.random.default_rng(len(k))
    if k=='ramen':
        for x in(-1.7,-.6): b.lathe([(.30,1.07),(.32,1.45),(.34,1.47),(.30,1.47),(.28,1.12),(0,1.12)],'metal',18,c=(x,.62,0)); b.lathe([(0,1.40),(.29,1.40)],'orange',18,c=(x,.62,0))
        for i in range(5): b.lathe([(.07,1.07),(.10,1.09),(.17,1.20),(.15,1.20),(.08,1.11),(0,1.11)],['red','white'][i%2],14,c=(.3+i*.42,.95,0)); b.lathe([(0,1.18),(.145,1.18)],'yellow',12,c=(.3+i*.42,.95,0))
        for i in range(5): x=-1.9+i*.95; b.cyl((x,1.65,0),(x,1.65,.62),.035,'metal',n=6); b.lathe([(0,.62),(.18,.62),(.18,.69),(0,.69)],'tissu_r',14,c=(x,1.65,0))
        for s in(-1,1): b.lathe([(.06,2.0),(.20,2.08),(.27,2.28),(.27,2.42),(.20,2.62),(.06,2.70)],['plast','led_o','led_o','led_o','plast'],14,c=(s*(W/2+.12),1.75,0))
    elif k=='organes':
        for z in(1.3,1.85,2.35):
            rb(b,(0,-1.15,z-.02),(W-.5,.42,.04),'panneau',.01)
            for i in range(9): x=-2.1+i*.52; b.lathe([(0,z),(.15,z),(.16,z+.03),(.16,z+.30),(.13,z+.34)],'vitre',10,c=(x,-1.12,0)); b.lathe([(.14,z+.33),(.14,z+.39),(0,z+.39)],'metal',10,c=(x,-1.12,0)); b.sph((x+r.normal()*.02,-1.12,z+.16),(.085,.07,.10),['gore','cervelle','led_v','gore'][int(r.integers(4))],8)
        for i in range(6): x=-1.9+i*.75; rb(b,(x,.85,1.09),(.52,.42,.05),'white',.01); b.sph((x,.85,1.16),(.16,.12,.08),['gore','cervelle'][i%2],10); b.sph((x+.12,.92,1.15),(.09,.08,.06),'gore',8)
        rb(b,(2.1,.85,1.22),(.42,.4,.3),'panneau',.03); rb(b,(2.1,1.06,1.26),(.3,.01,.12),'led_v',0)
    elif k=='bras':
        b.cyl((-2.4,-.2,2.35),(2.4,-.2,2.35),.03,'metal',n=6)
        for i in range(9):
            x=-2.1+i*.525; m=['peau','chrome','peau','acier'][i%4]; b.cyl((x,-.2,2.35),(x,-.2,2.2),.012,'metal',n=4); sculpt(b,[cone((x,-.2,2.12),(x+.02,-.17,1.72),.075,.055),cone((x+.02,-.17,1.72),(x,-.05,1.36),.052,.036),ell((x,-.03,1.27),(.045,.03,.07))]+[cone((x-.03+.02*q,-.02,1.23),(x-.045+.03*q,.0,1.13),.012,.010) for q in range(4)],m,190,k=.02,vox=.022); b.sph((x,-.2,2.14),(.08,.08,.04),'gore' if m=='peau' else 'led_c',8)
        for i in range(4): x=-1.7+i*1.1; sculpt(b,[cone((x-.3,.8,1.13),(x+.05,.84,1.13),.06,.045),cone((x+.05,.84,1.13),(x+.34,.8,1.12),.045,.032),ell((x+.42,.8,1.12),(.07,.05,.03))],['chrome','peau'][i%2],160,k=.02,vox=.024)
        rb(b,(2.05,-1.1,1.6),(.6,.5,1.6),'plast',.03); rb(b,(2.05,-.84,1.7),(.42,.01,1.2),'led_c',0)
    else:
        for i in range(5):
            x=-1.9+i*.95; b.lathe([(.26,1.07),(.26,1.14),(.22,1.16)],'metal',16,c=(x,.80,0)); b.lathe([(.21,1.16),(.22,1.45),(.17,1.60),(0,1.64)],'vitre',16,c=(x,.80,0)); sculpt(b,[ell((x-.055,.80,1.37),(.085,.13,.10)),ell((x+.055,.80,1.37),(.085,.13,.10)),ell((x,.72,1.29),(.07,.06,.05)),cone((x,.77,1.28),(x,.78,1.17),.03,.02)],'cervelle',200,k=.018,vox=.022); b.lathe([(.215,1.155),(.215,1.18)],'led_m',16,c=(x,.80,0)); b.tube([(x,.60,1.12),(x+.05,.2,1.0),(x+.1,-.4,1.5),(x,-1.3,1.9)],.018,'plast',n=5)
        rb(b,(0,-1.2,1.75),(3.6,.3,1.1),'plast',.03); [rb(b,(-1.5+i*.5,-1.04,1.45+(i*7%3)*.28),(.34,.01,.17),['led_v','led_c','led_m','led_j'][i%4],0) for i in range(7)]
    return [fin(b,'stand_dur')]
# ---------------------------------------------------------------- robot boucher geant : enjambe la route (z -> jambes a x = +-14.5 cote blender y)
def robot_boucher():
    J=MB() # jambes, axe de la route = x ; jambes en y = +-14.5
    for s in(-1,1):
        y=s*14.5; rb(J,(0,y,.6),(6.4,4.6,1.2),'acier',.25); rb(J,(1.0,y,1.45),(5.0,3.6,.7),'jaune',.2); rb(J,(3.3,y,.9),(.2,3.8,.35),'led_r',0)
        J.cyl((0,y,1.7),(0,y,2.6),1.25,'metal',n=20); rb(J,(0,y-s*.35,5.2),(2.5,2.2,5.4),'acier',.25,rot('X',-s*4)); rb(J,(1.32,y-s*.35,5.4),(.12,1.0,4.0),'led_o',0,rot('X',-s*4)); rb(J,(0,y-s*1.0,8.4),(3.0,2.7,1.6),'jaune',.3)
        J.cyl((-1.7,y-s*1.0,8.4),(1.7,y-s*1.0,8.4),.95,'metal',n=20)
        a=V3((0,y-s*1.0,8.4));c=V3((0,s*3.6,14.2)); d=(c-a); R=d.to_track_quat('Z','Y').to_matrix(); rb(J,a.lerp(c,.5),(2.2,2.0,d.length),'acier',.25,R); 
        for q in(-.7,.7): J.cyl(a+V3((q,0,1.2)),c+V3((q,0,.9)),.20,'chrome',n=10)
        for k in range(4): p=a.lerp(c,.2+.2*k); rb(J,p,(2.35,2.1,.14),'led_o',0,R)
        J.tube([a+V3((-1.1,0,.5)),a.lerp(c,.5)+V3((-1.8,s*1.4,.8)),c+V3((-1.2,0,0))],.16,'plast',n=8)
    rb(J,(0,0,14.4),(4.4,9.4,2.2),'acier',.35); rb(J,(2.22,0,14.4),(.1,5.0,.5),'led_r',0); J.cyl((0,0,15.3),(0,0,16.4),2.1,'metal',n=28)
    # torse : pivote autour de z, origine (0,0,16.4)
    T=MB(); rb(T,(0,0,2.6),(5.0,8.2,4.6),'jaune',.6); rb(T,(.5,0,5.2),(4.2,6.6,1.2),'acier',.3); rb(T,(2.55,0,2.3),(.2,5.4,3.4),'white',.1) # tablier
    for q in range(16): r_=np.random.default_rng(q); T.sph((2.66,r_.uniform(-2.4,2.4),r_.uniform(.9,3.8)),(.03,r_.uniform(.12,.5),r_.uniform(.15,.6)),'gore',10)
    rb(T,(2.68,0,3.55),(.06,3.6,.16),'led_r',0)
    T.cyl((.4,0,5.7),(.4,0,6.6),.9,'metal',n=16); rb(T,(.7,0,7.9),(3.0,3.2,2.6),'acier',.35); rb(T,(2.25,0,8.15),(.2,2.7,.75),'plast',.08)
    for s in(-1,1): T.sph((2.36,s*.68,8.15),(.10,.36,.26),'led_r',14); rb(T,(2.26,s*1.1,7.15),(.16,.5,.9),'chrome',.05)
    for i in range(7): rb(T,(2.30,-.9+i*.3,7.0),(.12,.2,.55),'white',.03)
    T.lathe([(1.5,9.1),(1.55,9.5),(1.5,9.55),(1.9,10.3),(2.0,11.0),(1.7,11.5),(1.0,11.7),(0,11.75)],'white',24,c=(.7,0,0)) # toque
    T.lathe([(1.58,9.25),(1.60,9.42)],'led_r',24,c=(.7,0,0))
    for s in(-1,1): T.cyl((-.6,s*2.6,5.6),(-1.4,s*2.8,8.4),.34,'metal',n=12); T.lathe([(.34,8.3),(.5,8.5),(.42,8.9),(.2,8.9)],'black',12,c=(-1.4,s*2.8,0)); T.cyl((0,s*3.9,4.1),(0,s*5.0,4.1),1.25,'metal',n=20)
    # bras gauche fixe : croc
    y=5.3; A=V3((0,y,4.1)); T.sph(A,1.35,'acier',18); B=V3((1.6,y+1.2,-.2)); d=B-A; rb(T,A.lerp(B,.5),(1.3,1.3,d.length),'jaune',.2,d.to_track_quat('Z','Y').to_matrix()); T.sph(B,.95,'metal',14); E=V3((4.6,y+.4,1.0)); d=E-B; rb(T,B.lerp(E,.5),(1.0,1.0,d.length),'acier',.2,d.to_track_quat('Z','Y').to_matrix()); T.tube([E,E+V3((.8,0,-.2)),E+V3((1.3,0,-1.2)),E+V3((.9,0,-2.3)),E+V3((.0,0,-2.6)),E+V3((-.5,0,-2.0))],[.28,.26,.24,.2,.13,.03],'chrome',n=10)
    # bras droit : epaule en (0,-5.3,20.5), fait tomber le hachoir ; dessine a l'horizontale vers +x
    H=MB(); H.sph((0,0,0),1.45,'acier',18); rb(H,(3.1,0,0),(5.2,1.5,1.5),'jaune',.25); rb(H,(3.1,-.78,0),(4.2,.06,.3),'led_o',0); H.cyl((5.9,-1.0,0),(5.9,1.0,0),.95,'metal',n=18); rb(H,(8.6,0,0),(4.8,1.2,1.2),'acier',.2); H.cyl((3.4,0,1.0),(8.2,0,.8),.2,'chrome',n=10)
    H.cyl((11.0,0,-1.6),(11.0,0,2.0),.42,'wood',n=12); rb(H,(11.0,0,.2),(1.5,1.3,1.4),'metal',.2)
    P=[(9.0,-1.5),(16.6,-1.7),(17.2,-2.4),(17.0,-7.2),(16.2,-7.6),(8.9,-7.3),(8.7,-3.0)]; t=.16 # lame, tranchant vers le bas
    vs=[(x,-t,z) for x,z in P]+[(x,t,z) for x,z in P]; k=len(P); H.add(vs,[list(range(k)),[k+i for i in range(k)][::-1]]+[[i,k+i,k+(i+1)%k,(i+1)%k] for i in range(k)],'chrome',False)
    H.add([(8.9,-t,-7.3),(16.2,-t,-7.6),(16.4,0,-8.5),(8.9,0,-8.2),(8.9,t,-7.3),(16.2,t,-7.6)],[[0,1,2,3],[4,3,2,5]],'white',False)
    for q in range(9): r_=np.random.default_rng(40+q); H.sph((r_.uniform(9.4,16),(-1)**q*.17,r_.uniform(-7.6,-5)),(r_.uniform(.2,.9),.03,r_.uniform(.3,1.1)),'gore',10)
    H.tube([(8.9,-.02,-8.25),(16.4,-.02,-8.55)],.05,'led_r',n=5)
    return [fin(J,'jambes'),fin(T,'torse',loc=(0,0,16.4)),fin(H,'hachoir',loc=(0,-5.3,20.5))]
# ---------------------------------------------------------------- tram
def tram():
    b=MB()
    for c in(-1,1):
        y=c*4.45; n=9; pr=[(-1.25,.35),(-1.35,.9),(-1.35,2.4),(-1.15,3.05),(-.6,3.3),(.6,3.3),(1.15,3.05),(1.35,2.4),(1.35,.9),(1.25,.35)]; Y=[y-c*4.2,y+c*2.6,y+c*3.7,y+c*4.3]; sc=[1,1,.90,.62]
        vs=[(x*s,Yq,.35+(z-.35)*(s if s<1 else 1)) for Yq,s in zip(Y,sc) for x,z in pr]; k=len(pr); fs=[[i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j] for i in range(3) for j in range(k)]; b.add(vs,fs+[[j for j in range(k)],[3*k+j for j in range(k)][::-1]],'panneau',False)
        for s in(-1,1):
            rb(b,(s*1.335,y-c*.9,1.95),(.06,6.2,.85),'led_b',0); [rb(b,(s*1.35,y-c*.9-2.9+q*1.45,1.95),(.07,.10,.9),'plast',0) for q in range(5)]; rb(b,(s*1.32,y-c*.8,1.12),(.05,6.6,.10),'led_m',0); rb(b,(s*1.30,y-c*.8,.62),(.05,6.6,.06),'led_c',0)
            rb(b,(s*.62,y+c*4.22,.98),(.34,.10,.14),'led_b' if c>0 else 'led_r',0)
        rb(b,(0,y+c*4.02,2.02),(1.5,.35,.75),'plast',.05); rb(b,(0,y+c*3.55,3.0),(1.3,.12,.24),'led_o',0); rb(b,(0,y,.28),(2.0,7.4,.3),'black',.02); b.box((0,y+c*4.25,.55),(1.7,.25,.45),'danger',bev=.05)
    rb(b,(0,0,1.8),(2.2,.6,2.3),'plast',.05); return [fin(b,'tram')]
def signal_tram():
    b=MB(); b.cyl((0,0,0),(0,0,3.0),.06,'acier',n=8); b.lathe([(.16,0),(.14,.08),(.06,.12)],'acier',10); [rb(b,(0,0,2.75),(1.5,.05,.2),'white',.01,rot('Y',s*38)) for s in(-1,1)]; rb(b,(0,0,2.05),(.86,.12,.36),'plast',.04); return [fin(b,'signal_tram')]
def portail():
    b=MB(); 
    for s in(-1,1): rb(b,(s*2.5,.25,2.6),(.7,.6,5.2),'acier',.08); rb(b,(s*2.12,.57,2.5),(.07,.03,4.9),'led_m',0); [rb(b,(s*2.5,.56,.6+q*.5),(.6,.03,.2),'danger',0,rot('Y',s*20)) for q in range(9)]
    rb(b,(0,.25,5.25),(5.7,.6,.9),'acier',.08); rb(b,(0,.57,4.78),(4.2,.03,.07),'led_m',0); rb(b,(0,-.02,2.4),(4.4,.1,4.8),'black',0); return [fin(b,'portail')]
def arche():
    b=MB()
    for s in(-1,1): rb(b,(s*9.4,0,.4),(2.2,2.2,.8),'acier',.15); truss(b,(s*9.4,0,.6),(s*9.4,0,9.2),1.2,'metal',8,.07,.035); rb(b,(s*9.4,0,5.0),(.35,.35,8.4),'led_c' if s<0 else 'led_m',0); rb(b,(s*9.4,0,9.5),(1.9,1.9,.7),'acier',.12)
    truss(b,(-9.4,0,9.4),(9.4,0,9.4),1.1,'metal',16,.07,.035); rb(b,(0,.0,7.95),(13.4,.35,1.9),'plast',.08)
    for z in(6.95,8.95): rb(b,(0,.0,z),(13.5,.42,.07),'led_c',0)
    for s in(-1,1): rb(b,(s*6.75,0,7.95),(.07,.42,2.0),'led_m',0); [b.cyl((s*(2+q*3.2),0,9.9),(s*(2+q*3.2),.4,10.6),.16,'acier',.24,10) for q in range(3)]
    return [fin(b,'arche')]
# ---------------------------------------------------------------- toits et facades
def clim():
    b=MB(); rb(b,(0,.30,0),(.92,.5,.68),'panneau',.03); b.lathe([(.27,.56),(.27,.54),(0,.54)],'black',16,'Y'); [b.cyl((0,.565,0),(.26*math.cos(a),.565,.26*math.sin(a)),.016,'metal',n=4) for a in np.linspace(0,tau,7)[:-1]]; ring(b,.28,.018,'metal',16,(0,.56,0),'Y',4)
    for s in(-1,1): b.cyl((s*.36,0,-.36),(s*.36,.56,-.36),.022,'acier',n=4)
    b.tube([(.40,.2,-.3),(.5,.08,-.6),(.5,.04,-1.3)],.03,'white',n=5); return [fin(b,'clim')]
def citerne():
    b=MB(); [b.cyl((x*.8,y*.8,0),(x*.7,y*.7,1.4),.06,'acier',n=5) for x in(-1,1) for y in(-1,1)]; b.lathe([(0,1.4),(1.15,1.4),(1.2,1.5),(1.2,3.4),(1.1,3.55),(0,3.95)],'acier',16); ring(b,1.21,.05,'led_c',20,(0,0,2.9),'Z',5); return [fin(b,'citerne')]
def antenne():
    b=MB(); truss(b,(0,0,0),(0,0,7),.5,'metal',7,.035,.02); b.cyl((0,0,7),(0,0,10.5),.05,'metal',.02,6); [b.cyl((-.7+.1*k,0,7.4+k*.6),(.7-.1*k,0,7.4+k*.6),.02,'metal',n=4) for k in range(4)]; bulb(b,(0,0,10.6),.16,'led_r'); bulb(b,(0,0,6.9),.12,'led_r')
    b.lathe([(.05,0),(.35,.08),(.62,.28)],'panneau',14,'X',(.2,0,5.4)); return [fin(b,'antenne')]
def lanterne():
    b=MB(); b.lathe([(.05,.0),(.17,.05),(.24,.18),(.24,.30),(.17,.43),(.05,.48)],['plast','led_o','led_o','led_o','plast'],12); b.cyl((0,0,.48),(0,0,.62),.01,'plast',n=4); b.cyl((0,0,-.14),(0,0,0),.02,'tissu_r',n=4); return [fin(b,'lanterne')]
def drone():
    b=MB(); sculpt(b,[ell((0,0,0),(.55,.7,.22)),ell((0,.45,-.08),(.3,.3,.18))],'plast',300,k=.15,vox=.07); b.sph((0,.68,-.10),(.15,.12,.12),'led_r',10)
    for x in(-1,1):
        for y in(-1,1): b.cyl((x*.35,y*.35,.02),(x*.98,y*.92,.12),.05,'acier',n=6); ring(b,.36,.035,'led_c' if y>0 else 'led_r',16,(x*.98,y*.92,.14),'Z',5); b.cyl((x*.98,y*.92,.05),(x*.98,y*.92,.2),.07,'metal',n=8)
    return [fin(b,'drone')]
# ---------------------------------------------------------------- voitures volantes : couleurs par sommet, un seul materiau (alpha 0 = lumineux)
COUL=dict(tint=(1,1,1,1),plast=(.02,.02,.025,1),verre=(.02,.04,.06,1),led_b=(1,.95,.85,0),led_r=(1,.03,.02,0),led_c=(.05,.8,1,0),led_j=(1,.55,.05,0),led_m=(1,.05,.55,0),acier=(.12,.12,.14,1),panneau=(.45,.46,.5,1))
def volante(k):
    b=MB(); L,W,h={0:(4.4,1.8,1.0),1:(4.2,1.8,1.2),2:(6.4,2.2,2.2)}[k]
    if k<2:
        A=[rbox((0,0,.45),(W/2,L/2,.30),.16),rbox((0,-.15,.85),(W*.38,L*.24,.26),.15),ell((0,L*.36,.45),(W*.42,L*.17,.22))]; sculpt(b,A,'tint',900,k=.18,vox=.10); rb(b,(0,L*.13,.88),(W*.66,.5,.30),'verre',.06,rot('X',-28)); [rb(b,(s*W*.375,-.15,.88),(.03,L*.36,.24),'verre',0) for s in(-1,1)]
    else: rb(b,(0,-.7,1.25),(W,4.6,2.0),'panneau',.12); rb(b,(0,2.2,.95),(W*.92,1.5,1.3),'tint',.25); rb(b,(0,2.72,1.25),(W*.8,.5,.55),'verre',.05); [rb(b,(s*(W/2+.02),-.7,1.35),(.02,3.4,1.1),'led_m' if s>0 else 'led_c',0) for s in(-1,1)]
    for s in(-1,1): rb(b,(s*W*.36,L/2+.0,.48),(W*.2,.08,.12),'led_b',0); rb(b,(s*W*.34,-L/2-.02,.52),(W*.26,.08,.10),'led_r',0); [rb(b,(s*W*.44,y,.14),(.34,.8,.16),'acier',.04) for y in(-L*.3,L*.3)]; [rb(b,(s*W*.44,y,.045),(.26,.66,.03),'led_c' if k!=1 else 'led_j',0) for y in(-L*.3,L*.3)]
    if k==1: rb(b,(0,-.15,1.2),(.7,.24,.2),'led_j',0)
    o=b.obj(f'vol{k}'); autosmooth(o,45); me=o.data; ca=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); nm=[m.name for m in me.materials]; cc=np.ones((len(me.loops),4),'f')
    for p in me.polygons: cc[p.loop_start:p.loop_start+p.loop_total]=COUL[nm[p.material_index]]
    ca.data.foreach_set('color',cc.ravel()); me.color_attributes.active_color=ca; me.materials.clear(); me.materials.append(mat('trafic')); me.polygons.foreach_set('material_index',[0]*len(me.polygons)); return [o]
# ---------------------------------------------------------------- hologrammes
def crane():
    b=MB(); sculpt(b,[ell((0,0,.35),(1.0,1.18,.95)),ell((0,.55,-.35),(.62,.55,.45)),rbox((0,.62,-.78),(.42,.36,.22),.12)],'holo',2600,sub=[ell((s*.40,1.02,.12),(.27,.36,.25)) for s in(-1,1)]+[ell((0,1.15,-.28),(.13,.3,.20)),rbox((0,1.0,-.86),(.62,.12,.035),.02)]+[rbox((-.33+.11*i,1.02,-.86),(.012,.14,.17),.01) for i in range(7)],k=.22,vox=.055,ks=.05); return [fin(b,'crane',60)]
def koi():
    b=MB(); A=[ell((0,1.2,0),(.42,1.0,.50)),ell((0,0,0),(.50,1.5,.58)),cone((0,-1.0,0),(0,-2.6,0),.40,.10),ell((0,2.0,-.05),(.30,.40,.32))]; sculpt(b,A,'holo',1400,k=.3,vox=.09)
    def nag(P): b.add(P,[[0,i,i+1] for i in range(1,len(P)-1)],'holo',False)
    nag([(0,-2.5,0)]+[(0,-3.0-1.3*math.cos(a)*(1+.3*abs(math.sin(a*2))),1.5*math.sin(a)) for a in np.linspace(-1.2,1.2,11)]); nag([(0,.9,.45)]+[(0,.9-1.9*t,.5+.8*math.sin(pi*t)**.6) for t in np.linspace(0,1,9)]); [nag([(s*.4,1.1,-.2)]+[(s*(.4+1.2*math.sin(pi*t)),1.1-1.2*t,-.3-.5*t) for t in np.linspace(0,1,8)]) for s in(-1,1)]
    return [fin(b,'koi',50)]
MODS=dict(lampe_led=lampe_led,distributeur=distributeur,scooter=scooter,sacs=sacs,borne=borne,baril_tox=baril_tox,batterie=batterie,robot_livreur=robot_livreur,cabine=cabine,cone_led=cone_led,parasol=parasol,caisse_led=caisse_led,barriere_led=barriere_led,rampe_led=rampe_led,anneau=anneau,robot_boucher=robot_boucher,tram=tram,signal_tram=signal_tram,portail=portail,arche_ville=arche,clim=clim,citerne=citerne,antenne=antenne,lanterne=lanterne,drone=drone,vol0=lambda:volante(0),vol1=lambda:volante(1),vol2=lambda:volante(2),crane=crane,koi=koi,**{'echoppe_'+k:(lambda k=k:echoppe(k)) for k in('ramen','organes','bras','cerveaux')})
if __name__=='__main__':
    OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/ville'); os.makedirs(OUT,exist_ok=True); want=[a for a in sys.argv[1:] if not a.startswith('--')]; want=want[0].split(',') if want else list(MODS); allo=[]
    for n in want:
        reset(); o=MODS[n](); export(f'{OUT}/{n}.glb'); print(n,sum(len(q.data.polygons) for q in o),[q.name for q in o],[round(v,2) for v in (max((q.matrix_world@Vector(c))[i] for q in o for c in q.bound_box) for i in range(3))])
        if '--render' in sys.argv:
            bb=[q.matrix_world@Vector(c) for q in o for c in q.bound_box]; lo=Vector([min(p[i] for p in bb) for i in range(3)]); hi=Vector([max(p[i] for p in bb) for i in range(3)]); c=(lo+hi)/2; r=(hi-lo).length/2; render(APERCU+f'/v_{n}.png',cam=tuple(c+Vector((.75,1.0,.45)).normalized()*r*2.9),tgt=tuple(c),res=(360,300),samples=8,lens=42)
