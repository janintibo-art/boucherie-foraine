"""Sons et musique de Neo-Boucherie. python3 sons_ville.py [bruits|musique]"""
import numpy as np, os, wave, subprocess, sys
from scipy.signal import butter, sosfilt, fftconvolve, lfilter
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/snd'); SR=44100; R=np.random.default_rng(2099); tau=2*np.pi
def sv(n,a,pk=.89,ogg=False):
    a=np.asarray(a,float); a=a/np.abs(a).max()*pk; w=wave.open(f'{D}/{n}.wav','wb'); w.setparams((1 if a.ndim==1 else 2,2,SR,0,'NONE','')); w.writeframes((a*32767).astype('<i2').tobytes()); w.close()
    if ogg: subprocess.run(['ffmpeg','-v','error','-y','-i',f'{D}/{n}.wav','-q:a','5',f'{D}/{n}.ogg'],check=True); os.remove(f'{D}/{n}.wav')
T=lambda d:np.arange(int(d*SR))/SR
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
nz=lambda d:R.normal(size=int(d*SR))
def boucle(d,forme): n=int(d*SR); f=np.fft.rfft(R.normal(size=n))*forme(np.fft.rfftfreq(n,1/SR)); y=np.fft.irfft(f,n); return y/y.std()
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(t/a,1)*np.exp(-np.maximum(t-a,0)/d)
def res(x,f,q): w=tau*f/SR; r=np.exp(-w/(2*q)); return lfilter([1-r],[1,-2*r*np.cos(w),r*r],x)
def pose(B,s,i,g=1.): i%=len(B); k=(i+np.arange(len(s)))%len(B); B[k]+=s*g # ecrit en boucle
def bruits():
    # pluie : souffle, gouttes sur le metal, gouttieres
    d=7; n=d*SR; ch=[]
    for c in range(2):
        y=boucle(d,lambda f:(f>120)/(1+(f/1500)**.9)*(1/(1+(f/9000)**4)))*.34+boucle(d,lambda f:np.exp(-((f-300)/220)**2))*.10
        for _ in range(520): f=R.uniform(900,6500); k=T(R.uniform(.008,.03)); pose(y,np.sin(tau*f*k*(1+k*4))*np.exp(-k/R.uniform(.002,.009)),int(R.integers(n)),R.uniform(.05,.7)*R.random())
        ch.append(y)
    sv('pluie',np.stack(ch,1),.7,True)
    t=T(3); y=boucle(3,lambda f:(f>30)/(1+(f/240)**1.5))*.5+.22*np.sin(tau*148*t)+.12*np.sin(tau*296*t+.4)+.07*np.sin(tau*592*t)*(1+.5*np.sin(tau*4*t))
    for q in range(6): pose(y,np.tanh(res(nz(.25)*np.exp(-T(.25)/.02),210,6)*9),int(q*.5*SR+(.09*SR if q%2 else 0)),.5)
    sv('tram',y,.75)
    d=2.4; y=np.zeros(int(d*SR))
    for q in range(5): k=T(1.1); s=sum(a*np.sin(tau*1180*r*k+r)*np.exp(-k/x) for r,a,x in((1,1,.40),(2.01,.6,.28),(2.98,.45,.2),(4.17,.35,.13),(5.43,.25,.09)))+hp(nz(1.1),3000)*np.exp(-k/.003)*.5; i=int(q*.24*SR); y[i:i+len(s)]+=s[:len(y)-i]
    sv('cloche',y,.7)
    t=T(1.35); f=np.where((t%.45)<.30,1,0); f=np.convolve(f,np.ones(300)/300,'same'); s=sum(np.sign(np.sin(tau*p*(1+.012*np.minimum(t%.45,.1)*10)*t))*a for p,a in((233,.6),(311,.5),(466,.25))); sv('sirene',np.tanh(bp(s,260,3200)*1.6)*f*np.minimum((1.35-t)/.05,1),.8)
    d=2.6; t=T(d); x=np.sin(tau*np.cumsum(30+150*np.exp(-t/.035))/SR)*env(len(t),.001,.42)*3.0+lp(nz(d),300)*9*env(len(t),.001,.22); b=nz(d)*env(len(t),.001,.03)
    for _ in range(22): x+=res(b,R.uniform(180,3600),R.uniform(40,170))*R.uniform(.6,2.2)*2.4
    for _ in range(40): i=int(R.uniform(.08,1.2)*SR); s=hp(nz(.05),900)*np.exp(-T(.05)/.007)*R.uniform(.05,.5); x[i:i+len(s)]+=s
    sv('couperet',np.tanh(x*1.3))
    t=T(1.1); f=np.cumsum(120+1500*(t/1.1)**1.6)/SR; sv('turbo',(np.sin(tau*f)+.5*np.sign(np.sin(tau*f*.5)))*np.exp(-t/.42)*.5+bp(nz(1.1),600,7000)*np.minimum(t/.05,1)*np.exp(-t/.30)*1.2+np.sin(tau*np.cumsum(60+90*np.exp(-t/.05))/SR)*np.exp(-t/.16)*1.2,.8)
    d=.95; t=T(d); y=np.zeros(len(t)) # androide : la voix deraille, puis court-circuit
    i=0
    while i<.62*SR: l=int(R.uniform(.018,.06)*SR); p=R.choice([880,660,1320,440,1760,220,990])*(1-.55*i/len(t)); k=T(l/SR+.001)[:l]; y[i:i+l]+=np.sign(np.sin(tau*p*k+2.5*np.sin(tau*p*1.5*k)))*R.uniform(.35,.8)*(R.random()>.12); i+=l
    y=np.repeat(y[::7],7)[:len(t)]*np.exp(-t/.38); y+=bp(nz(d)*(R.random(len(t))<.05),900,9000)*7*np.exp(-t/.30)+np.sin(tau*np.cumsum(95+140*np.exp(-t/.05))/SR)*np.exp(-t/.09)*1.1+sum(res(nz(d)*np.exp(-t/.012),f,40)*2.2 for f in(730,1610,2750)); sv('androide',np.tanh(y*1.1),.8)
    d=6; t=T(d); sv('hologramme',sum(a*np.sin(tau*round(f*d)/d*t+q)*(1+.45*np.sin(tau*round(m*d)/d*t+q)) for q,(f,a,m) in enumerate(((110,1,.5),(165,.7,.33),(220.5,.5,.83),(331,.35,1.33),(1320,.10,2.5),(1980,.07,3.5))))+boucle(d,lambda f:np.exp(-((f-3200)/900)**2))*.07,.55)
    d=5.2; t=T(d); y=lp(nz(d),110)*7*np.exp(-t/1.6)*(1+.8*np.sin(tau*.9*t+1)*np.exp(-t/2))+lp(nz(d),420)*3.2*np.exp(-t/.5)+bp(nz(d),400,2600)*np.exp(-t/.09)*.8
    for q in range(7): i=int(R.uniform(.2,2.6)*SR); s=lp(nz(1.4),170)*6*env(int(1.4*SR),.08,.35)*R.uniform(.3,1); y[i:i+len(s)]+=s[:len(y)-i]
    sv('tonnerre',np.tanh(y*.9)*np.minimum((d-t)/.8,1),.85)
    d=1.8; t=T(d); y=bp(nz(d),200,1800)*env(len(t),.01,.16)*2+hp(nz(d),3500)*np.minimum(t/.12,1)*np.exp(-t/.55)*(.6+.4*lp(nz(d),18)*9)
    for _ in range(45): i=int(R.uniform(.05,1.2)*SR); k=T(R.uniform(.02,.07)); f0=R.uniform(160,900); s=np.sin(tau*(f0*k+f0*R.uniform(3,9)*k*k))*np.hanning(len(k))*R.uniform(.2,1); y[i:i+len(s)]+=s
    sv('acide',np.tanh(y),.8)
    d=5; y=boucle(d,lambda f:(f>60)/(1+(f/260)**1.6))*.10
    for _ in range(170): k=T(R.uniform(.03,.13)); f0=R.uniform(70,520); pose(y,np.sin(tau*(f0*k+f0*R.uniform(1,5)*k*k))*np.hanning(len(k)),int(R.integers(d*SR)),R.uniform(.1,1))
    sv('acide_boucle',y,.6)
    print('bruits ok')
# ---------------------------------------------------------------- musique : synthes sombres, 120 a la noire, re mineur
def musique():
    b=.5; s16=b/4; mes=56; n=int(mes*4*b*SR); hz=lambda m:440*2**((m-69)/12); Z=lambda:np.zeros((n,2))
    def put(B,s,at,g=1.,pan=0.):
        i=int(at*SR); k=(i+np.arange(len(s)))%n; s=s if s.ndim==2 else np.stack([s*np.cos((pan+1)*np.pi/4),s*np.sin((pan+1)*np.pi/4)],1)*1.41; np.add.at(B,k,s*g) if len(s)>n else B.__setitem__(k,B[k]+s*g)
    saw=lambda f,t,p=0.:2*((f*t+p)%1)-1
    def nappe(m,d,co,voix=7,lar=.012): # accord de scies desaccordees
        t=T(d); o=np.zeros((len(t),2))
        for q in range(voix): dt=1+lar*(q/(voix-1)-.5); x=saw(hz(m)*dt,t,R.random()); p=q/(voix-1); o+=np.stack([x*(1-p),x*p],1)
        return np.stack([lp(o[:,c],co) for c in(0,1)],1)*np.minimum(np.minimum(t/.12,1),np.maximum(d-t,0)/.10)[:,None]
    memo={}
    def basse(m,dur,co):
        k=(m,round(dur,3),co)
        if k not in memo: t=T(dur); f=hz(m); x=saw(f,t)*.6+saw(f*1.006,t,.3)*.5+np.sign(np.sin(tau*f*t))*.35; e=np.exp(-t/.09); x=lp(x,co,2)*(1-e)+lp(x,min(9000,co*4.5),2)*e; memo[k]=np.tanh(x*1.7+.5*np.sin(tau*f*.5*t))*np.minimum(t/.003,1)*np.minimum((dur-t)/.012,1)
        return memo[k]
    def pince(m):
        k=('p',m)
        if k not in memo: t=T(.34); f=hz(m); x=saw(f,t)+saw(f*1.008,t,.4)+.5*np.sign(np.sin(tau*f*.5*t)); e=np.exp(-t/.05); memo[k]=(lp(x,900)*(1-e)+lp(x,5200)*e)*np.exp(-t/.13)*np.minimum(t/.002,1)
        return memo[k]
    def chant(m,d,pr=None): # voix principale : scies, portamento, vibrato
        t=T(d+.12); f0=hz(pr if pr else m); f=hz(m)+(f0-hz(m))*np.exp(-t/.030); f*=1+.007*np.sin(tau*5.4*t)*np.clip((t-.18)/.25,0,1); ph=np.cumsum(f)/SR; x=sum(2*((ph*dt+o)%1)-1 for dt,o in((1,0),(1.007,.3),(.993,.6),(.5,.1))); x=lp(x,5200)*.6+bp(x,900,2600)*.35; return np.tanh(x*.7)*np.minimum(t/.012,1)*np.clip((d+.12-t)/.12,0,1)
    def grogne(m,d,lfo): t=T(d); f=hz(m); mo=np.sin(tau*f*2*t)*(1.2+3.2*(.5-.5*np.cos(tau*lfo*t))); x=np.sin(tau*f*t+mo)+.6*saw(f,t)*(.5-.5*np.cos(tau*lfo*t)); return np.tanh(bp(x,60,3800)*2.6)*np.minimum(t/.004,1)*np.minimum((d-t)/.015,1)
    k=T(.36); kick=np.tanh((np.sin(tau*np.cumsum(47+190*np.exp(-k/.016)+60*np.exp(-k/.05))/SR)*np.exp(-k/.13)+.35*hp(nz(.36),2500)*np.exp(-k/.003))*1.5)
    k=T(.42); sn=np.tanh((bp(nz(.42),500,9000)*np.where(k<.17,np.exp(-k/.16),np.exp(-.17/.16)*np.exp(-(k-.17)/.022))*1.5+np.sin(tau*np.cumsum(185+90*np.exp(-k/.02))/SR)*np.exp(-k/.07))*1.2)
    k=T(.06); hh=hp(nz(.06),8000)*np.exp(-k/.014); k=T(.26); ho=hp(nz(.26),7000)*np.exp(-k/.085); k=T(2.4); cy=hp(nz(2.4),3800)*np.exp(-k/.7); k=T(.30); tom=lambda f:np.sin(tau*np.cumsum(f*(1+.9*np.exp(-T(.30)/.03)))/SR)*np.exp(-T(.30)/.10)
    ac=[(38,(62,65,69)),(38,(62,65,69)),(34,(58,62,65)),(34,(58,62,65)),(31,(58,62,67)),(31,(58,62,67)),(33,(57,61,64)),(33,(57,61,67))]
    A=[[(74,3),(77,1),(76,2),(74,2),(69,4),(72,2),(74,2)],[(74,6),(72,2),(74,2),(76,2),(77,4)],[(77,3),(81,1),(79,2),(77,2),(74,4),(77,2),(79,2)],[(77,8),(74,4),(70,4)],[(79,3),(82,1),(81,2),(79,2),(74,4),(77,2),(79,2)],[(79,6),(77,2),(76,2),(77,2),(79,4)],[(81,4),(79,2),(76,2),(73,4),(76,4)],[(81,6),(82,2),(81,4),(76,4)]]
    B_=[[(86,2),(0,1),(86,1),(84,2),(81,2),(77,2),(81,2),(84,4)],[(86,4),(89,4),(88,4),(84,4)],[(82,2),(0,1),(82,1),(81,2),(77,2),(74,2),(77,2),(81,4)],[(82,4),(86,4),(84,4),(81,4)],[(79,2),(82,2),(86,2),(91,6),(89,4)],[(91,4),(89,4),(86,4),(82,4)],[(88,3),(85,3),(81,2),(85,3),(88,3),(93,2)],[(93,6),(91,2),(88,4),(85,4)]]
    Ba,Dr,Ar,Le,Pa=Z(),Z(),Z(),Z(),Z(); pat=[0,0,12,0,0,12,0,0,12,0,0,12,0,0,12,10]; pr=None
    for m in range(mes):
        t0=m*4*b; r,tri=ac[m%8]; sec='intro' if m<8 else 'A' if m<24 else 'pont' if m<32 else 'B' if m<48 else 'fin'
        if sec!='pont' or m>=28:
            for q in range(16):
                if sec=='B' and q%16 in(6,7,14,15): continue
                put(Ba,basse(r+pat[q],s16*.92,{'intro':520+60*m,'A':900,'pont':600+130*(m-28),'B':1300,'fin':900}[sec]),t0+q*s16,.50 if q%4 else .40)
        if sec=='B': put(Ba,grogne(r,s16*1.9,8 if m%2 else 4),t0+6*s16,.50); put(Ba,grogne(r+(12 if m%4==3 else 0),s16*1.9,16),t0+14*s16,.50)
        if sec!='pont':
            for q in range(4): put(Dr,kick,t0+q*b,.95)
            if m>=4: [put(Dr,sn,t0+q*b,.60) for q in(1,3)]
            for q in range(16): put(Dr,hh,t0+q*s16,(.20 if q%4==2 else .11)*(1 if m>=4 else .6),.35)
            if sec in('A','B'): [put(Dr,ho,t0+q*b+b/2,.17,-.3) for q in range(4)]
        elif m>=30: [put(Dr,sn,t0+q*s16*(2 if m==30 else 1),.12+.028*q) for q in range(8 if m==30 else 16)]
        if m%8==7 and sec!='pont': [put(Dr,tom(f),t0+(12+q)*s16,.6,p) for q,(f,p) in enumerate(((190,-.5),(150,-.1),(120,.2),(90,.5)))]
        if m in(8,16,32,40,48): put(Dr,cy,t0,.40)
        notes=[tri[0],tri[1],tri[2],tri[0]+12]; oo=[0,1,2,3,2,1,3,2]
        for q in range(16):
            if sec=='intro' and m<2 and q%2: continue
            put(Ar,pince(notes[oo[q%8]]+(12 if sec in('B','pont') and q%16>7 else 0)),t0+q*s16,.17 if sec!='pont' else .24,.55*(-1)**q)
        for x in tri: put(Pa,nappe(x-(0 if sec=='pont' else 12)+12,4*b,1500 if sec in('pont','B') else 900),t0,.050 if sec!='pont' else .085)
        me=A if sec in('A','fin') else B_ if sec=='B' else None
        if me:
            q=0
            for x,l in me[m%8]:
                if x: put(Le,chant(x,l*s16*.96,pr),t0+q*s16,.30); pr=x
                if x and sec=='B': put(Le,chant(x-12,l*s16*.96),t0+q*s16,.13)
                q+=l
        elif sec=='pont' and m%2==0: put(Le,chant(tri[2]+12,4*b,tri[0]+12),t0,.17)
    # pompage par la grosse caisse, echos, reverberation
    tt=np.arange(n)/SR; ph=(tt%b)/b; po=np.ones(n); act=(tt<16*1.0*1.0) | True; mu=((tt>=24*4*b)&(tt<32*4*b)); po=np.where(mu,1.,.25+.75*np.minimum(ph/.55,1)**1.3); po=po[:,None]
    def echo(X,d,fb,g):
        o=X.copy(); Y=X
        # rebonds gauche droite
        for q in range(1,5): Y=np.roll(Y[:,::-1],int(d*SR),0)*fb; o+=Y*g
        return o
    ir=np.stack([np.random.default_rng(s).normal(size=int(1.9*SR))*np.exp(-T(1.9)/.45) for s in(1,2)],1); ir=np.stack([bp(ir[:,c],250,6500) for c in(0,1)],1)
    def reverb(X): X=np.concatenate([X[-SR*2:],X]); return np.stack([fftconvolve(X[:,c],ir[:,c])[SR*2:SR*2+n] for c in(0,1)],1)/38
    Ar=echo(Ar,b*.75,.55,.8); Le=echo(Le,b*.75,.45,.55); env_=Le*.8+Ar*.5+Pa*1.2+Dr*.10; mix=Dr*.95+Ba*po*.92+(Pa*1.5+Ar)*(.35+.65*po)+Le*(.6+.4*po)+reverb(env_)*.42
    sv('musique_ville',np.tanh(mix*.82),.88,True); print('musique ok',round(n/SR,1),'s')
if __name__=='__main__':
    q=sys.argv[1] if len(sys.argv)>1 else ''
    if q!='musique': bruits()
    if q!='bruits': musique()
