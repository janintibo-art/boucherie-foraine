"""Sons et musique de la cuisine geante. python3 sons_cuisine.py [bruits|musique]"""
import sys
from sons_ville import *
R=np.random.default_rng(1802)
nz=lambda d:R.normal(size=int(d*SR))
def bulle(y,f0,f1,l0,l1,g,i=None,k_=3): k=T(R.uniform(l0,l1)); f=R.uniform(f0,f1); pose(y,np.sin(tau*(f*k+f*R.uniform(1,k_)*k*k))*np.hanning(len(k)),int(R.integers(len(y))) if i is None else i,g)
def cloches(d,f0,L,dec): t=T(d); return sum(a*np.sin(tau*f0*r*t+r)*np.exp(-t/(x*dec)) for r,a,x in L)
def bruits():
    d=1.7; t=T(d); y=lp(nz(d),700)*np.exp(-t/.16)*4+bp(nz(d),700,6000)*np.minimum(t/.03,1)*np.exp(-t/.28)*.9+np.sin(tau*np.cumsum(60+170*np.exp(-t/.05))/SR)*np.exp(-t/.13)*1.6
    for _ in range(40): bulle(y[int(.12*SR):],180,900,.02,.08,R.uniform(.15,.9)*.8)
    sv('plouf',np.tanh(y)*np.minimum((d-t)/.4,1))
    d=1.8; t=T(d); sv('ding',cloches(d,2140,((1,1,.5),(2.76,.5,.25),(5.4,.25,.12),(1.004,.6,.6)),1)+hp(nz(d),4000)*np.exp(-t/.002)*.5,.6)
    d=2.2; t=T(d); f=np.interp(t,[0,.15,.5,.9,1.5,2.2],[70,120,96,150,88,58])*(1+.05*lp(nz(d),20)*12); ph=np.cumsum(f)/SR; g=(2*(ph%1)-1)*(1+.8*np.sign(np.sin(tau*27*t+2*np.sin(tau*3*t)))); y=sum(bp(g,a,b)*w for a,b,w in((90,300,1.3),(420,760,1.1),(950,1500,.6)))+bp(nz(d),300,2400)*(.5+.5*np.sign(np.sin(tau*27*t)))*.25 # le chef : cochon enorme
    sv('grognement',np.tanh(y*1.9)*np.interp(t,[0,.05,.5,.62,.72,1.6,2.2],[0,1,.9,.25,1,.8,0]))
    d=1.5; t=T(d); y=bp(nz(d),200,1400)*np.exp(-((t-.42)/.10)**2)*3+bp(nz(d),150,900)*np.clip((t-.4)/.1,0,1)*np.exp(-t/.7)*1.2
    for q in(.04,.15,.26): i=int(q*SR); y[i:i+2200]+=hp(nz(.05),2500)[:2200]*np.exp(-T(.05)/.004)[:2200]*1.2
    sv('gaz',np.tanh(y),.8)
    def gresille(d,n,b): 
        y=boucle(d,lambda f:(f>900)/(1+(f/5200)**2))*b
        for _ in range(n): k=T(R.uniform(.002,.012)); pose(y,R.normal(size=len(k))*np.exp(-k/.0022),int(R.integers(len(y))),R.random()**3*1.6)
        return y
    d=1.6; t=T(d); sv('friture1',hp(gresille(d,900,.5),500)*np.minimum(t/.01,1)*np.exp(-t/.55),.75); sv('friture',gresille(5,1700,.22),.6)
    d=1.1; t=T(d); sv('lame',cloches(d,1720,((1,1,.35),(1.83,.8,.3),(2.71,.7,.24),(4.1,.4,.16)),1)*np.minimum(t/.05,1)+hp(nz(d),3500)*np.exp(-((t-.10)/.07)**2)*1.1,.7)
    d=1.5; t=T(d); y=np.sin(tau*np.cumsum(70+130*np.exp(-t/.02))/SR)*np.exp(-t/.09)*2+lp(nz(d),900)*np.exp(-t/.03)*4+cloches(d,238,((1,1,.42),(2.76,.5,.2),(5.4,.35,.10)),1)*(1+.6*np.sin(tau*17*t))*.9; sv('plante',np.tanh(y))
    d=4; t=T(d); y=boucle(d,lambda f:(f>40)/(1+(f/170)**1.8))*(1+.35*np.sin(tau*2.5*t)); [pose(y,res(nz(.08)*np.exp(-T(.08)/.006),R.uniform(300,900),9)*5,int(R.integers(len(y))),R.uniform(.1,.7)) for _ in range(60)]; sv('roule',y,.8)
    y=boucle(5,lambda f:(f>250)/(1+(f/1900)**1.4))*.55; [bulle(y,250,1500,.01,.05,R.uniform(.1,.9)) for _ in range(420)]; sv('eau',y,.6)
    y=boucle(5,lambda f:(f>60)/(1+(f/240)**1.8))*.25; [bulle(y,90,420,.03,.12,R.uniform(.2,1)) for _ in range(150)]; sv('bouillon',y,.7)
    d=4; t=T(d); sv('frigo',np.sin(tau*50*t)+.6*np.sin(tau*100*t+1)*(1+.2*np.sin(tau*.5*t))+.25*np.sin(tau*150*t)+.12*np.sin(tau*300*t)+boucle(d,lambda f:(f>80)/(1+(f/400)**2))*.18,.6)
    d=3; t=T(d); f=205*(1+.006*np.sin(tau*5*t)); ph=205*t+.04*np.sin(tau*5*t); y=sum(np.sin(tau*ph*k_)/k_**.7 for k_ in range(1,16))*.5+boucle(d,lambda f:(f>500)/(1+(f/3500)**2))*.35; [pose(y,res(nz(.05)*np.exp(-T(.05)/.004),R.uniform(700,2500),12)*6,int(R.integers(len(y))),R.uniform(.2,1)) for _ in range(50)]; sv('mixeur',np.tanh(y*.7),.7)
    d=6; t=T(d); sv('hotte',boucle(d,lambda f:(f>50)/(1+(f/330)**1.5))+.35*np.sin(tau*98*t)+.15*np.sin(tau*196*t),.5)
    d=1.0; t=T(d); y=gresille(d,260,.10)*np.exp(-t/.25)+lp(nz(d),500)*np.exp(-t/.05)*3+bp(nz(d),500,3000)*np.exp(-((t-.09)/.05)**2)*1.2; sv('huile',np.tanh(y),.8) # jet d'huile bouillante
    print('bruits ok')
# ------------------------------------------------ musique : tarentelle enragee, 176 a la noire pointee, la mineur : accordeon, tuba, guitares saturees, batterie de cuisine
def musique():
    b=60/176.; c=b/3; mes=96; n=int(mes*2*b*SR); hz=lambda m:440*2**((m-69)/12); Z=lambda:np.zeros((n,2)) # une mesure = deux temps ternaires
    def put(B,s,at,g=1.,pan=0.):
        i=int(at*SR); k=(i+np.arange(len(s)))%n; s=s if s.ndim==2 else np.stack([s*np.cos((pan+1)*np.pi/4),s*np.sin((pan+1)*np.pi/4)],1)*1.41; B[k]+=s*g
    memo={}
    def m_(k,f):
        if k not in memo: memo[k]=f()
        return memo[k]
    saw=lambda f,t,p=0.:2*((f*t+p)%1)-1
    def acco(m,d): # accordeon : anches doubles, un peu fausses, soufflet
        def f():
            t=T(d+.03); F=hz(m); x=sum((np.sign(np.sin(tau*F*r*t+p)-.35)+.35)*a for r,p,a in((1,0,.6),(1.0065,1,.55),(.994,2,.4),(2.003,.5,.28))); x=bp(x,250,5200); return x*np.minimum(t/.012,1)*np.clip((d+.03-t)/.03,0,1)*(1+.06*np.sin(tau*6*t))
        return m_(('a',m,round(d,3)),f)
    def tuba(m): 
        def f(): t=T(.26); F=hz(m); x=np.sin(tau*np.cumsum(F*(1+.12*np.exp(-t/.02)))/SR+1.4*np.sin(tau*F*t)*np.exp(-t/.09)); return np.tanh(x*1.6+lp(nz(.26),300)*np.exp(-t/.02))*np.minimum(t/.006,1)*np.minimum((.26-t)/.05,1)*np.exp(-t/.22)
        return m_(('t',m),f)
    def gtr(m,d,mut): # quinte saturee
        def f():
            t=T(d); o=[]
            for q in(0,1): F=hz(m)*(1+.002*(q*2-1)); x=sum(saw(F*r,t,.13*r+q*.4)*a for r,a in((1,1),(1.4983,.8),(2,.5))); e=np.exp(-t/(.055 if mut else 1.2)); o.append(bp(np.tanh(lp(x,2600)*e*5),90,4200)*np.minimum(t/.003,1)*np.minimum((d-t)/.012,1))
            return np.stack(o,1)
        return m_(('g',m,round(d,3),mut),f)
    def picc(m,d): 
        def f(): t=T(d+.05); F=hz(m)*(1+.006*np.sin(tau*6.5*t)*np.clip(t/.1,0,1)); ph=np.cumsum(F)/SR; return (np.sin(tau*ph)+.35*np.sin(tau*2*ph)+.12*np.sin(tau*3*ph)+bp(nz(d+.05),2000,7000)*.06)*np.minimum(t/.01,1)*np.clip((d+.05-t)/.05,0,1)
        return m_(('p',m,round(d,3)),f)
    k=T(.30); kick=np.tanh((np.sin(tau*np.cumsum(50+200*np.exp(-k/.014)+60*np.exp(-k/.045))/SR)*np.exp(-k/.10)+.4*hp(nz(.30),2500)*np.exp(-k/.003))*1.6)
    k=T(.26); sn=np.tanh((bp(nz(.26),700,9500)*np.exp(-k/.07)*1.6+np.sin(tau*np.cumsum(190+110*np.exp(-k/.018))/SR)*np.exp(-k/.06))*1.3); k=T(1.8); cy=hp(nz(1.8),3800)*np.exp(-k/.5)
    cass=lambda f:cloches(.45,f,((1,1,.13),(1.61,.7,.10),(2.44,.6,.08),(3.9,.4,.05)),1)+hp(nz(.45),2000)*np.exp(-T(.45)/.004)*.6 # casseroles
    C=[cass(f) for f in(430,560,760,980)]; k=T(.35); lame=cloches(.35,2900,((1,1,.08),(1.52,.8,.07),(2.31,.6,.05)),1)+hp(nz(.35),6000)*np.exp(-k/.02)*.7; pl=cloches(1.6,1850,((1,1,.5),(2.76,.5,.25),(5.4,.2,.1)),1)
    # accords : fondamentale, triade ; deux grilles de huit mesures
    am,dm,e,f,g,cc,bb=(45,(57,60,64)),(38,(57,62,65)),(40,(56,59,64)),(41,(57,60,65)),(43,(55,59,62)),(48,(55,60,64)),(46,(58,62,65))
    GA=[am,am,dm,am,e,e,am,e]; GB=[am,g,f,e,am,g,f,e]; GC=[dm,dm,am,am,bb,bb,e,e]
    # melodies : (note, croches), six croches par mesure
    MA=[[(69,1),(71,1),(72,1),(76,2),(72,1)],[(76,1),(75,1),(76,1),(81,2),(76,1)],[(77,1),(76,1),(74,1),(74,2),(77,1)],[(76,1),(74,1),(72,1),(72,2),(76,1)],[(74,1),(72,1),(71,1),(68,1),(71,1),(74,1)],[(77,2),(76,1),(74,1),(71,1),(68,1)],[(69,1),(72,1),(76,1),(81,1),(76,1),(72,1)],[(71,1),(74,1),(77,1),(76,3)]]
    MB=[[(81,3),(84,2),(81,1)],[(83,2),(79,1),(74,3)],[(81,2),(77,1),(72,2),(77,1)],[(76,1),(77,1),(80,1),(83,3)],[(88,3),(84,2),(81,1)],[(86,2),(83,1),(79,2),(83,1)],[(84,1),(83,1),(81,1),(77,2),(81,1)],[(80,2),(83,1),(88,3)]]
    MC=[[(74,1),(77,1),(81,1),(86,1),(81,1),(77,1)],[(74,1),(77,1),(81,1),(89,2),(86,1)],[(84,1),(81,1),(76,1),(72,1),(76,1),(81,1)],[(84,2),(83,1),(81,3)],[(82,1),(86,1),(82,1),(77,1),(82,1),(77,1)],[(74,1),(77,1),(82,1),(86,3)],[(83,1),(80,1),(76,1),(83,1),(80,1),(76,1)],[(74,1),(77,1),(80,1),(83,1),(86,1),(88,1)]]
    Dr,Ba,Gu,Ac,Le,Ca=(Z() for _ in range(6))
    for m in range(mes):
        t0=m*2*b; s=m//8; sec=['intro','A','A2','B','A2','C','casse','C','B2','A2','B2','fin'][s]; G_={'B':GB,'B2':GB,'C':GC}.get(sec,GA); r,tri=G_[m%8]; v=m%8; plein=sec in('A2','B','B2','C','fin'); pont=sec=='casse'
        for q in(0,1): put(Ba,tuba(r-(12 if r>44 else 0)+(0 if q==0 else 7 if r<41 else -5)),t0+q*b,.62)
        if not pont:
            for q in(0,1):
                for h in(1,2): [put(Ac,acco(x,c*.55),t0+q*b+h*c,.075,-.35) for x in tri] # pompe
        if plein:
            for q in range(6): put(Gu,gtr(r if r>=40 else r+12,c*.92,True),t0+q*c,.17 if q%3 else .25)
            if sec in('B2','fin','B') and v%2==0: put(Gu,gtr(r if r>=40 else r+12,2*b*.95,False),t0,.15)
        if sec!='intro' or m>=4:
            if not pont:
                put(Dr,kick,t0,.95); put(Dr,sn,t0+b,.62); put(Dr,kick,t0+b+2*c,.55 if plein else .25)
                if plein: put(Dr,kick,t0+2*c,.6)
                for q in range(6): put(Dr,lame,t0+q*c,(.17 if q%3==0 else .09),.4)
            if v==7: [put(Dr,sn,t0+q*c,.20+.08*q) for q in range(6)]
        # batterie de cuisine
        if pont: [put(Ca,C[(m*3+q*(1+m%3))%4],t0+q*c,(.42 if q%3==0 else .24)*(1 if (q+m)%5 else 0),(-.6,.2,.6,-.2)[q%4]) for q in range(6)]; put(Dr,kick,t0,.7); v>=4 and put(Dr,kick,t0+b,.7); m%2==1 and put(Ca,sn,t0+b,.35)
        elif sec!='intro' or m>=2: put(Ca,C[(0,2,1,3)[m%4]],t0+b+c,.20,.5); m%2 and put(Ca,C[2],t0+b+2*c,.18,-.5)
        if v==0 and s in(1,2,3,5,7,8,10,11): put(Dr,cy,t0,.38); put(Ca,pl,t0,.16)
        M=MB if sec in('B','B2') else MC if sec=='C' else MA; at=0
        if sec=='intro' and m<4: continue
        for x,l in M[v]:
            if pont and v<4: at+=l; continue
            d=l*c*.90; tt=t0+at*c
            if sec in('A','intro','casse'): put(Le,acco(x,d),tt,.20,.1)
            elif sec in('A2','fin'): put(Le,acco(x,d),tt,.16,.1); put(Le,picc(x+12,d),tt,.14,-.25); sec=='fin' and put(Le,gtr(x-12,d,False),tt,.10)
            elif sec in('B','B2'): put(Le,acco(x,d),tt,.15,.1); put(Le,acco(x-12,d),tt,.11,-.1); put(Le,picc(x+(12 if sec=='B2' else 0),d),tt,.13,-.25); sec=='B2' and put(Le,gtr(x-24,d,False),tt,.13)
            else: put(Le,picc(x,d),tt,.17,-.2); put(Le,acco(x-12,d),tt,.15,.2)
            at+=l
    ir=np.stack([np.random.default_rng(s).normal(size=int(1.1*SR))*np.exp(-T(1.1)/.22) for s in(1,2)],1); ir=np.stack([bp(ir[:,q],300,7000) for q in(0,1)],1)
    def reverb(X): X=np.concatenate([X[-SR*2:],X]); return np.stack([fftconvolve(X[:,q],ir[:,q])[SR*2:SR*2+n] for q in(0,1)],1)/30
    mix=Dr*.80+Ba*.85+Gu*.9+Ac*1.2+Le*1.35+Ca*.9+reverb(Le+Ca*.8+Ac*.6+Dr*.12)*.38; print('niveaux',[round(float(x.std()),3) for x in(Dr*.8,Ba*.85,Gu*.9,Ac*1.2,Le*1.35,Ca*.9)])
    sv('musique_cuisine',np.tanh(mix*.95),.88,True); print('musique ok',round(n/SR,1),'s')
if __name__=='__main__':
    q=sys.argv[1] if len(sys.argv)>1 else ''
    if q!='musique': bruits()
    if q!='bruits': musique()
