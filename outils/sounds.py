import numpy as np, os, wave, subprocess, math, sys
from scipy.signal import lfilter, butter, sosfilt, fftconvolve
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/snd'); SR=44100; R=np.random.default_rng(3); tau=2*np.pi
def sv(n,a,pk=.89):
    a=np.asarray(a,float); a=a/np.abs(a).max()*pk; w=wave.open(f'{D}/{n}.wav','wb'); w.setparams((1 if a.ndim==1 else 2,2,SR,0,'NONE','')); w.writeframes((a*32767).astype('<i2').tobytes()); w.close()
T=lambda d:np.arange(int(d*SR))/SR
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(t/a,1)*np.exp(-np.maximum(t-a,0)/d)
nz=lambda d:R.normal(size=int(d*SR))
def loopnoise(d,shape): # bruit periodique
    n=int(d*SR); f=np.fft.rfft(R.normal(size=n)); f*=shape(np.fft.rfftfreq(n,1/SR)); return np.fft.irfft(f,n)
def res(x,f,q): w=tau*f/SR; r=np.exp(-w/(2*q)); return lfilter([1-r],[1,-2*r*np.cos(w),r*r],x)
def sansdc(x,f0=32): # coupe le continu sans casser la boucle
    n=len(x); f=np.fft.rfft(x); fr=np.fft.rfftfreq(n,1/SR); f*=(fr/f0)**4/(1+(fr/f0)**4); return np.fft.irfft(f,n)
# moteurs V8 : allumage irregulier, boucles parfaites
def engine(rpm,dirt,name,d=1.2):
    n=int(d*SR); cyc=round(rpm/120*d); y=np.zeros(n); pat=[0,1.04,1.93,3.05,3.96,5.02,5.95,7.03]; amp=[1,.82,.95,.76,1.05,.80,.92,.85]
    k=T(.09); pulse=np.exp(-k/.010)*np.sin(tau*78*k)+.55*np.exp(-k/.006)*np.sin(tau*190*k+.4)+.25*np.exp(-k/.003)*np.sin(tau*620*k)
    for c in range(cyc):
        for p,a in zip(pat,amp): i=int((c+p/8)/cyc*n+R.normal()*8)%n; idx=(i+np.arange(len(k)))%n; y[idx]+=pulse*a*(1+.1*R.normal())
    y=sansdc(y); y=y/y.std(); wh=loopnoise(d,lambda f:np.exp(-((f-900)/900)**2)); wh/=wh.std(); y=np.tanh(y*dirt+wh*.10*dirt)
    # compresseur
    t=np.arange(n)/SR; fw=round(rpm/60*8.6*d)/d; y=sansdc(y)+.05*np.sin(tau*fw*t)+.03*np.sin(2*tau*fw*t); sv(name,y,.8)
engine(950,1.3,'engine_idle',1.6); engine(3000,2.1,'engine_mid'); engine(5600,2.8,'engine_high')
n=int(1.5*SR); sk=loopnoise(1.5,lambda f:np.exp(-((f-1050)/130)**2)+.8*np.exp(-((f-1420)/90)**2)+.35*np.exp(-((f-2600)/500)**2)+.05*(f<6000)); sv('skid',sansdc(np.tanh(sk/sk.std()*.9),200),.6)
sv('roll',loopnoise(2,lambda f:np.where(f>30,1/(1+(f/220)**1.3),0)),.7); sv('wind',loopnoise(4,lambda f:np.exp(-((f-420)/330)**2)+.4*np.exp(-((f-1200)/400)**2)),.5)
# chocs
def crash(d,low,met,gl,seed):
    global R; R=np.random.default_rng(seed); t=T(d); x=lp(nz(d),180)*6*env(len(t),.002,.12)*low+np.sin(tau*(62*t+14*np.exp(-t/.05)))*env(len(t),.002,.16)*low*1.4
    b=nz(d)*env(len(t),.001,.035)+.35*nz(d)*env(len(t),.001,.18)*(R.random(len(t))<.25)
    for _ in range(16): f=R.uniform(280,4200); x+=res(b,f,R.uniform(14,60))*met*R.uniform(.5,1.6)*2.2
    if gl:
        for _ in range(60): i=int(R.uniform(.02,.7)*SR*min(1,d)); f=R.uniform(3200,9500); k=T(.12); s=np.sin(tau*f*k)*np.exp(-k/R.uniform(.01,.05))*R.uniform(.1,.5)*gl; j=min(len(s),len(x)-i); x[i:i+j]+=s[:j]
    return np.tanh(x*1.1)
sv('crash0',crash(1.4,1.4,1,.6,10)); sv('crash1',crash(1.6,1.6,1.1,1,11)); sv('crash2',crash(1.2,1.2,1.2,.3,12)); sv('hit0',crash(.5,.8,.9,0,13),.7); sv('hit1',crash(.45,.7,1,0,14),.7); sv('wood',np.tanh(sum(res(nz(.7)*env(int(.7*SR),.001,.03+.05*i),f,9)*3 for i,f in enumerate((180,340,520,890)))+crash(.7,.9,.15,0,15)*.7))
gl=np.zeros(int(1.2*SR))
for _ in range(170): i=int(abs(R.normal())*.28*SR); f=R.uniform(2500,11000); k=T(.2); s=np.sin(tau*f*k+R.random()*6)*np.exp(-k/R.uniform(.008,.06))*R.uniform(.1,1); j=max(0,min(len(s),len(gl)-i)); gl[i:i+j]+=s[:j]
sv('glass',gl+hp(nz(1.2),3000)*env(len(gl),.001,.05)*2,.7)
# chair
for q in range(4):
    R=np.random.default_rng(20+q); d=.75; t=T(d); y=np.sin(tau*(95-q*8)*t*np.exp(-t*2.2))*env(len(t),.002,.07)*1.8+lp(nz(d),700+150*q)*env(len(t),.004,.06)*2.2
    for _ in range(26): # bulles humides
        i=int(R.uniform(.01,.5)*SR); k=T(R.uniform(.02,.06)); f0=R.uniform(180,900); s=np.sin(tau*(f0*k+f0*R.uniform(2,9)*k*k))*np.hanning(len(k))*R.uniform(.2,.9)*np.exp(-i/SR*3); y[i:i+len(s)]+=s[:len(y)-i]
    if q%2==0:
        for _ in range(7): i=int(R.uniform(0,.13)*SR); s=nz(.012)*np.exp(-T(.012)/.002)*R.uniform(1,3); y[i:i+len(s)]+=hp(s,900)
    sv(f'splat{q}',np.tanh(y*1.2))
def voice(f0,d,F,breath=.12,dist=1.6,vib=6,seed=0):
    r=np.random.default_rng(seed); n=len(f0); t=np.arange(n)/SR; j=lp(r.normal(size=n),30)*18; f=f0*(1+.022*np.sin(tau*vib*t)+j*.012); ph=np.cumsum(f)/SR; s=2*(ph%1)-1; s=np.diff(s,prepend=0)*-.4+s*.5; s=s+r.normal(size=n)*breath
    y=sum(res(s,fr,q)*g for fr,q,g in F); return np.tanh(y/np.abs(y).max()*dist*2)
A_=[(850,7,1),(1350,8,.8),(2900,10,.55),(3900,10,.3)]; E_=[(620,7,1),(1900,9,.7),(2700,10,.5)]
for q,(a,b,c,d,F) in enumerate([(320,620,300,1.0,A_),(420,880,380,1.2,A_),(260,430,180,.8,A_),(520,1050,600,.9,E_),(200,380,120,1.3,A_),(380,700,220,.7,E_)]):
    n=int(d*SR); x=np.linspace(0,1,n); f0=np.where(x<.18,a+(b-a)*x/.18,b+(c-b)*((x-.18)/.82)**1.4); e=np.minimum(x/.03,1)*np.minimum((1-x)/.25,1); sv(f'scream{q}',voice(f0,d,F,.18,1.9,7+q*.4,q)*e,.8)
def laugh(base,name,seed):
    L=[]; r=np.random.default_rng(seed)
    for i in range(9): d=.13+.015*i; n=int(d*SR); x=np.linspace(0,1,n); f=base*(1.25-.05*i)*(1+.25*np.sin(np.pi*x)); L+=[voice(f,d,A_,.35,1.6,5,i)*np.sin(np.pi*x)**.6*(1-.05*i),np.zeros(int(.06*SR))]
    y=np.concatenate(L+[np.zeros(SR//2)]); ir=np.exp(-T(.9)/.22)*r.normal(size=int(.9*SR)); sv(name,y+.10*fftconvolve(y,ir)[:len(y)]/8,.8)
laugh(210,'laugh0',1); laugh(330,'laugh1',2)
# explosion
R=np.random.default_rng(30); d=2.6; t=T(d); x=lp(nz(d),240)*9*env(len(t),.004,.45)+np.sin(tau*np.cumsum(28+70*np.exp(-t/.09))/SR)*env(len(t),.003,.5)*2.4+bp(nz(d),300,3000)*env(len(t),.001,.09)*2+lp(nz(d),900)*env(len(t),.05,.7)*.8; sv('explosion',np.tanh(x*1.3))
# bonus / interface
def seq(notes,d,f=lambda p,t:np.sign(np.sin(tau*p*t))*.4+np.sin(tau*p*t)*.6,dec=.16):
    y=np.zeros(int((len(notes)*d+.6)*SR))
    for i,p in enumerate(notes): t=T(.6); s=f(p,t)*np.exp(-t/dec); a=int(i*d*SR); y[a:a+len(s)]+=s[:len(y)-a]
    return y
sv('bonus',seq([523,659,784,1047,1319],.055),.6); sv('malus',seq([392,330,262,196],.10,lambda p,t:np.sign(np.sin(tau*p*t+2*np.sin(tau*6*t))),.2),.5); sv('checkpoint',seq([784,1175,1568],.09,lambda p,t:np.sin(tau*p*t)+.4*np.sin(tau*2.76*p*t)*np.exp(-t/.05),.3),.6); sv('bip',seq([440],.1,dec=.09),.5); sv('go',seq([880,880],.03,dec=.35),.6); sv('clic',seq([1200],.02,dec=.02),.4)
sv('caisse',seq([1568,2093],.07,lambda p,t:np.sin(tau*p*t)+.6*np.sin(tau*p*2.4*t)+.4*np.sin(tau*p*3.9*t),.22),.55)
t=T(.75); f=np.where(t<.3,330,262); h=np.sign(np.sin(tau*np.cumsum(f*(1+.02*np.sin(tau*30*t)))/SR)); sv('klaxon',bp(h,350,2600)*np.where((t>.27)&(t<.33),.1,1)*np.minimum((.75-t)/.05,1),.75)
x=nz(1.1)*(R.random(int(1.1*SR))<.04); t=T(1.1); sv('zap',np.tanh((bp(x,800,9000)*9+np.sign(np.sin(tau*100*t))*.25*np.abs(np.sin(tau*50*t)))*np.minimum((1.1-t)/.3,1)*1.4),.7)
t=T(.9); sv('repare',sum(np.roll(crash(.9,.2,1,0,50+i)*.5,int(i*.16*SR))*(t>i*.16) for i in range(5)),.6); t=T(.9); sv('nitro',(bp(nz(.9),500,5000)*np.minimum(t/.08,1)*np.exp(-t/.5)+.4*np.sin(tau*np.cumsum(90+300*t)/SR)*np.exp(-t/.5)),.7)
sv('feu',loopnoise(2.5,lambda f:1/(1+(f/300)**1.1)*(f>40))*(1+.0)+np.convolve((R.random(int(2.5*SR))<.0009)*R.normal(size=int(2.5*SR))*1.2,np.exp(-T(.004)/.0006),'same')*.02,.6)
# foule lointaine
d=6; n=d*SR; y=np.zeros(n)
for i in range(90): dd=R.uniform(.25,.8); m=int(dd*SR); x=np.linspace(0,1,m); s=voice(R.uniform(110,300)*(1+.25*np.sin(np.pi*x*R.uniform(1,3))),dd,[(R.uniform(400,800),6,1),(R.uniform(900,2000),7,.6)],.2,1,5,i)*np.sin(np.pi*x)*R.uniform(.2,1); a=R.integers(n); y[(a+np.arange(m))%n]+=s
f=np.fft.rfft(y); fr=np.fft.rfftfreq(n,1/SR); y=np.fft.irfft(f/(1+(fr/1100)**2),n); sv('foule',y,.6)
# ---------------------------------------------------------------- musique : valse d'orgue puis metal de foire
def music():
    bpm=208; b=60/bpm; bars=64; n=int(bars*3*b*SR); L=np.zeros(n+SR*3); O=np.zeros(n+SR*3); G=np.zeros(n+SR*3); Dm=np.zeros(n+SR*3)
    hz=lambda m:440*2**((m-69)/12)
    def put(B,s,at,g): i=int(at*SR); j=min(len(s),len(B)-i); B[i:i+j]+=s[:j]*g
    def organ(m,d,tr=1): t=T(d+.06); f=hz(m); v=1+.006*np.sin(tau*6.2*t); ph=np.cumsum(f*v)/SR; s=sum(a*np.sin(tau*h*ph+h) for h,a in((1,1),(2,.55),(3,.18),(4,.32),(8,.09))); s+=.05*R.normal(size=len(t))*np.exp(-t/.02); return s*np.minimum(t/.012,1)*np.minimum((d+.06-t)/.05,1)
    def tuba(m,d): t=T(d); f=hz(m); s=2*((f*t)%1)-1; return lp(s,f*5)*np.minimum(t/.01,1)*np.exp(-t/.28)
    def gtr(m,d,mute=0): t=T(d); s=sum(2*((hz(m+k)*(1+dt)*t+.3*k)%1)-1 for k in(0,7,12) for dt in(-.003,.003)); s=np.tanh(s*(1 if not mute else 1.2)*np.exp(-t/(.07 if mute else 1.2))*2.2); s=bp(s,90,4200); return s*np.minimum((d-t)/.01,1)
    # do mineur harmonique : progression de 16 mesures
    ch=[(48,(60,63,67)),(48,(60,63,67)),(43,(59,62,67)),(43,(59,62,65)),(43,(59,62,65)),(43,(59,65,67)),(48,(60,63,67)),(48,(60,63,67)),(53,(60,65,68)),(53,(60,65,68)),(48,(60,63,67)),(48,(63,67,72)),(50,(60,62,66)),(43,(59,62,67)),(48,(60,63,67)),(43,(59,62,65))]
    mel=[[79,78,79],[84,79,75],[77,76,77],[83,77,74],[74,75,77],[80,79,77],[75,74,75],[79,0,72],[80,79,80],[84,80,77],[79,78,79],[87,84,79],[78,81,84],[86,83,79],[84,83,84],[79,77,74]]
    mel2=[[84,0,83,84,87,84],[79,0,78,79,84,79],[83,0,82,83,86,83],[79,77,74,77,79,83],[86,0,85,86,89,86],[83,79,77,79,83,86],[87,0,86,87,91,87],[84,79,75,79,84,87],[89,87,84,87,89,92],[89,84,80,84,89,80],[87,84,79,84,87,91],[87,79,75,79,87,75],[90,87,84,81,84,87],[91,86,83,79,83,86],[84,0,79,75,79,0],[72,74,75,77,78,79]]
    k=T(.32); kick=np.sin(tau*np.cumsum(48+130*np.exp(-k/.018))/SR)*np.exp(-k/.11)+.4*hp(nz(.32),2500)*np.exp(-k/.004); k=T(.28); sn=bp(nz(.28),350,8000)*np.exp(-k/.065)*1.3+np.sin(tau*196*k)*np.exp(-k/.05); k=T(.09); hh=hp(nz(.09),7000)*np.exp(-k/.02); k=T(1.6); cy=hp(nz(1.6),4500)*np.exp(-k/.5)
    for bar in range(bars):
        sec=bar//16; c,tri=ch[bar%16]; t0=bar*3*b; heavy=sec in(1,3)
        put(O,tuba(c-12 if bar%2==0 else c-5,b*1.1),t0,.75); 
        for q in(1,2): 
            for m in tri: put(L,organ(m,b*.42),t0+q*b,.13)
        if sec!=2 or True:
            src=mel if sec in(0,3) else mel2
            nn=src[bar%16]; dd=3*b/len(nn)
            for i,m in enumerate(nn):
                if m: put(L,organ(m,dd*.86),t0+i*dd,.30); 
                if m and sec==3: put(L,organ(m+12,dd*.7),t0+i*dd,.13)
        if heavy:
            for i in range(6): put(G,gtr(c-12,b/2,mute=i not in(0,)),t0+i*b/2,.30 if i else .42)
            for i in range(6): put(Dm,kick,t0+i*b/2,.75 if i%2==0 else .5)
            put(Dm,sn,t0+b*1.0,.0); put(Dm,sn,t0+b*(1.5 if bar%2 else 1),.55); put(Dm,sn,t0+b*(2.5 if bar%4==3 else 2),.35)
            for i in range(3): put(Dm,hh,t0+i*b,.35)
            if bar%8==0: put(Dm,cy,t0,.5)
        else:
            put(Dm,kick,t0,.45); [put(Dm,hh,t0+q*b,.30) for q in(1,2)]; put(Dm,sn,t0+2*b,.10)
            if bar%16==15: [put(Dm,sn,t0+i*b/2,.2+.06*i) for i in range(6)]
    ir=lambda s:np.random.default_rng(s).normal(size=int(1.1*SR))*np.exp(-T(1.1)/.28)
    dry=L*.9+O*.7; w=[fftconvolve(L+.3*Dm,ir(s))[:len(L)]/42 for s in(1,2)]; Gd=np.concatenate([np.zeros(500),G[:-500]])
    st=np.stack([dry+w[0]+G*.95+Gd*.35+Dm*.9,dry+w[1]+Gd*.95+G*.35+Dm*.9],1); st[:SR*3]+=st[n:n+SR*3]*1.0; st=st[:n]; sv('musique',np.tanh(st*.95),.85)
music()
for n in('musique','foule','wind'): subprocess.run(['ffmpeg','-v','error','-y','-i',f'{D}/{n}.wav','-q:a','5',f'{D}/{n}.ogg'],check=True); os.remove(f'{D}/{n}.wav')
print('sons ok',len(os.listdir(D)))
