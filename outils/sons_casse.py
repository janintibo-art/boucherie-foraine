"""Sons de la casse et du garage : jeu/assets/snd/*.wav (numpy seulement)"""
import numpy as np, os, wave
from scipy.signal import lfilter, butter, sosfilt
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/snd'); SR=44100; tau=2*np.pi
def sv(n,a,pk=.89):
    a=np.asarray(a,float); a=a-a.mean(); k=min(len(a)//4,400); a[-k:]*=np.linspace(1,0,k); a=a/np.abs(a).max()*pk
    w=wave.open(f'{D}/{n}.wav','wb'); w.setparams((1,2,SR,0,'NONE','')); w.writeframes((a*32767).astype('<i2').tobytes()); w.close(); print(n,'%.2f s'%(len(a)/SR))
T=lambda d:np.arange(int(d*SR))/SR
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(t/a,1)*np.exp(-np.maximum(t-a,0)/d)
def res(x,f,q): w=tau*f/SR; r=np.exp(-w/(2*q)); return lfilter([1-r],[1,-2*r*np.cos(w),r*r],x)
def modes(b,F,Q,G): return sum(res(b,f,q)*g for f,q,g in zip(F,Q,G))
R=np.random.default_rng(41); nz=lambda d:R.normal(size=int(d*SR))
# pneu qui eclate : claquement sec, puis l'air qui fuit
t=T(1.0); x=nz(1.0)*env(len(t),.0008,.014)*3+np.sin(tau*(85*t+9*np.exp(-t/.02)))*env(len(t),.001,.09)*2.2+hp(nz(1.0),1800)*env(len(t),.03,.24)*.55; sv('pneu',np.tanh(x*1.3))
# rate du moteur : petarade a l'echappement
t=T(.42); x=np.zeros(len(t))
for d,g in((0,1),(.075,.7),(.16,.35)): i=int(d*SR); n=len(t)-i; x[i:]+=g*(lp(nz(.42)[:n],900)*env(n,.001,.028)*4+np.sin(tau*(70*t[:n]+7*np.exp(-t[:n]/.012)))*env(n,.001,.06)*2)
sv('rate',np.tanh(x*1.4),.85)
# tole qui se plie : gros froissement grave, craquements serres
t=T(1.1); n=len(t); b=nz(1.1)*env(n,.004,.20)*(.35+.65*(R.random(n)<.06)*6); x=modes(b,[140,215,330,470,690,980,1430,2100],[9,12,16,20,24,26,30,34],[3,2.6,2.2,1.8,1.5,1.2,.9,.6])+lp(nz(1.1),140)*env(n,.003,.10)*7
for _ in range(34): i=int(abs(R.normal())*.26*SR); k=T(.05); s=res(R.normal(size=len(k))*np.exp(-k/.004),R.uniform(500,3200),R.uniform(12,40))*R.uniform(1,5)*np.exp(-i/SR*2); j=max(0,min(len(s),n-i)); x[i:i+j]+=s[:j]
sv('tole',np.tanh(x*.9))
# piece arrachee : dechirure de metal qui monte, puis coup
t=T(1.25); n=len(t); f=np.interp(t,[0,.30,.62,1.25],[260,620,1500,380]); ph=np.cumsum(f)/SR; dech=(2*(ph%1)-1+.6*(2*((ph*1.51)%1)-1))*(.35+.65*np.abs(lp(R.normal(size=n),70)*9).clip(0,1))*np.interp(t,[0,.05,.55,.70,1.25],[0,.9,1,.15,0])
x=bp(dech,300,5200)*1.5+hp(nz(1.25),2500)*np.interp(t,[0,.08,.55,.72,1.25],[0,.35,.5,.05,0])*.7; i=int(.52*SR); b=nz(.7)*env(int(.7*SR),.001,.05); c=modes(b,[95,180,310,520,860,1480],[10,16,22,28,34,40],[5,3,2.4,1.8,1.3,.9]); x[i:i+len(c)]+=c[:n-i]*2.4; sv('arrache',np.tanh(x*1.2))
# gond qui grince
t=T(.75); f=430+90*np.sin(tau*2.1*t)+240*t; ph=np.cumsum(f)/SR; g=np.sign(np.sin(tau*ph))*(.5+.5*np.sin(tau*31*t+4*np.sin(tau*3*t)))*np.sin(np.pi*t/.75)**.7; x=modes(g,[640,1180,1900,2900],[14,18,22,26],[1,1.2,.9,.5]); sv('grince',x+.05*nz(.75)*np.sin(np.pi*t/.75),.6)
# visseuse a chocs du garage
t=T(.30); n=len(t); x=np.zeros(n)
for i in range(9): j=int((.012+i*.029)*SR); k=T(.05); s=(res(R.normal(size=len(k))*np.exp(-k/.003),2350,16)*5+res(R.normal(size=len(k))*np.exp(-k/.003),980,12)*4+R.normal(size=len(k))*np.exp(-k/.0015))*(1-.05*i); m=min(len(s),n-j); x[j:j+m]+=s[:m]
f=np.interp(t,[0,.05,.24,.30],[120,410,430,200]); x+=.5*(2*((np.cumsum(f)/SR)%1)-1)*np.minimum(t/.02,1)*np.interp(t,[0,.25,.30],[1,1,0]); sv('visse',np.tanh(x*.8),.8)
# scie circulaire dans la tole
t=T(.40); n=len(t); f=np.interp(t,[0,.06,.40],[1500,2350,2050])*(1+.012*np.sin(tau*61*t)); ph=np.cumsum(f)/SR; x=np.sin(tau*ph)+.7*np.sin(tau*2.01*ph+1)+.45*np.sin(tau*2.99*ph)+hp(nz(.40),2600)*.9; x*=(.65+.35*np.sign(np.sin(tau*47*t)))*np.sin(np.pi*np.minimum(t/.40,1))**.35; sv('scie',np.tanh(x*.9),.8)
# corne de brume : trois trompes desaccordees, attaque enorme
t=T(2.1); n=len(t); e=np.interp(t,[0,.05,1.15,2.1],[0,1,.85,0]); x=np.zeros(n)
for f0,g in((73.4,1.),(92.6,.8),(110.5,.7),(147.2,.4)): f=f0*(1-.10*np.exp(-t/.05))*(1+.004*np.sin(tau*5.1*t)); ph=np.cumsum(f)/SR; x+=g*np.tanh(sum(np.sin(tau*h*ph+.3*h)/h**.75 for h in range(1,15))*1.3)
x=x*e+lp(nz(2.1),260)*np.interp(t,[0,.02,.35,2.1],[0,3.2,.5,0]); y=x.copy()
for d,g in((.11,.35),(.23,.24),(.41,.15)): i=int(d*SR); y[i:]+=lp(x[:-i],1500)*g
sv('corne',np.tanh(y*.75),.97)
# alarme du tableau de bord
t=T(.62); x=np.sign(np.sin(tau*880*t))*.6+np.sin(tau*1760*t)*.4; x*=((t%.21)<.13)*1.; sv('alarme',lp(x,3800),.5)
# duel final : sirene de foire qui monte
t=T(2.6); f=np.interp(t,[0,1.1,1.7,2.6],[190,640,640,240]); ph=np.cumsum(f)/SR; x=np.sign(np.sin(tau*ph))*.5+np.sin(tau*ph)+.5*np.sin(tau*1.498*ph); x=lp(x,2600)*np.interp(t,[0,.15,1.9,2.6],[0,1,1,0]); y=x.copy()
for d,g in((.17,.4),(.33,.25)): i=int(d*SR); y[i:]+=x[:-i]*g
sv('sirene_duel',np.tanh(y*.8),.75)
