import numpy as np, os, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, zoom
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/tex'); F=D+'/../fonts/'
rs=np.random.default_rng
def fbm(n,seed,beta=1.0,lo=2,hi=1e9):
    f=np.fft.rfft2(rs(seed).normal(size=(n,n)).astype('f4')); k=np.hypot(np.fft.fftfreq(n)[:,None],np.fft.rfftfreq(n)[None])*n; k[0,0]=1; f*=k**-beta*(k>=lo)*(k<=hi); o=np.fft.irfft2(f,s=(n,n)); o-=o.mean(); return (o/o.std()).astype('f4')
def cells(n,m,seed,jit=.9):
    """voronoi periodique : d1, d2-d1, id"""
    r=rs(seed); g=(np.arange(m)); px=(g[None]+.5+jit*(r.random((m,m))-.5)); py=(g[:,None]+.5+jit*(r.random((m,m))-.5)); y,x=np.mgrid[0:n,0:n]/n*m; cx,cy=x.astype(int),y.astype(int)
    d=np.full((3,3,n,n),9.,'f4'); ids=np.zeros((3,3,n,n),int)
    for i in range(-1,2):
        for j in range(-1,2):
            a=(cy+i)%m;b=(cx+j)%m; qx=px[a,b]+(cx+j-b);qy=py[a,b]+(cy+i-a); d[i+1,j+1]=np.hypot(qx-x,qy-y); ids[i+1,j+1]=a*m+b
    d=d.reshape(9,n,n); ids=ids.reshape(9,n,n); o=d.argsort(0); d1=np.take_along_axis(d,o[:1],0)[0]; d2=np.take_along_axis(d,o[1:2],0)[0]; return d1,d2-d1,np.take_along_axis(ids,o[:1],0)[0]
def nrm(h,s):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*s; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*s; l=1/np.sqrt(gx*gx+gy*gy+1); return np.stack([-gx*l,gy*l,l],-1)*.5+.5
def sv(n,a): Image.fromarray((np.clip(a,0,1)*255+.5).astype('u1')).save(f'{D}/{n}.png')
ONLY=__import__("sys").argv[1:]
def norm01(a): return (a-a.min())/(a.max()-a.min())
mix=lambda a,b,t:a+(b-a)*t
N=1024
# bruit commun RGBA
sv('noise',np.stack([norm01(fbm(512,1,1.6)),1-np.minimum(np.abs(fbm(512,2,1.3))/2,1),norm01(fbm(512,3,.6)),np.clip(cells(512,10,4)[1]*1.4,0,1)],-1))
# asphalte : rgb + rugosite dans alpha
g=fbm(N,5,.25,60); big=fbm(N,6,1.4,2,40); d1,cr,_=cells(N,5,7,1.); w=cr+fbm(N,8,1.2)*.035; crack=np.clip(1-np.abs(w)/.018,0,1)*(fbm(N,9,1.5)>.15)
peb=cells(N,150,10)[0]; h=np.clip(1-peb*1.5,0,1)*.6+g*.10-crack*1.5; c=.115+.022*g+.022*big+.03*(1-peb)-crack*.08
sv('asphalt',np.dstack([c*1.02,c,c*1.06,.62+.12*big*.5+.05*g])); sv('asphalt_n',nrm(h,1.6))
# paves arrondis en quinconce
y,x=np.mgrid[0:N,0:N]/N*12; row=y.astype(int); xs=(x+(row%2)*.5)%12; bx=xs.astype(int); fx,fy=xs%1,y%1; wob=fbm(N,11,1.3)*.025
e=np.minimum(np.minimum(fx,1-fx),np.minimum(fy,1-fy))+wob*.6; t=np.clip((e-.035)/.13,0,1); t=t*t*(3-2*t); tone=rs(12).random((12,12))[row,bx]; hue=rs(13).random((12,12))[row,bx]; n1=fbm(N,14,.8)
c=mix(.05,.17+.10*tone+.022*n1,t); sv('pavers',np.dstack([c*(1+.10*hue),c*.96,c*(1.06-.08*hue),mix(.9,.50+.15*tone+.05*n1,t)])); sv('pavers_n',nrm(t*1.0+n1*.03*t+tone*.12*t,5))
# terre / herbe morte
n1,n2,n3=fbm(N,15,1.2),fbm(N,16,.5),fbm(N,17,1.6); st=np.clip(1-cells(N,34,18)[0]*2.2,0,1)*(rs(19).random(34*34)[cells(N,34,18)[2]]>.72)
c=np.stack([.155+.03*n1+.02*n2,.105+.022*n1+.015*n2,.068+.014*n1+.01*n2],-1); c=mix(c,np.stack([.22+.02*n2]*3,-1),(st>.25)[...,None]*.8); sv('dirt',np.dstack([c,.85-.1*norm01(n3)])); sv('dirt_n',nrm(n1*.35+n2*.12+st*1.2,1.7))
bl=np.zeros((N,N),'f4'); r=rs(20); im=Image.new('L',(N,N)); dr=ImageDraw.Draw(im)
for i in range(26000):
    a,b=r.random(2)*N; t=r.normal(-1.57,.7); L=r.uniform(8,26); v=int(r.uniform(60,255))
    for ox in(-N,0,N) if a<30 or a>N-30 else (0,):
        for oy in(-N,0,N) if b<30 or b>N-30 else (0,): dr.line([a+ox,b+oy,a+ox+math.cos(t)*L,b+oy+math.sin(t)*L],fill=v,width=1 if r.random()<.6 else 2)
bl=np.asarray(im,'f4')/255; p=norm01(fbm(N,21,1.5)); c=np.stack([mix(.05,.17,bl)+.06*p*bl,mix(.055,.18,bl)+.0*p,mix(.03,.075,bl)],-1); sv('grass',np.dstack([c,.92-.1*bl])); sv('grass_n',nrm(bl*.8+fbm(N,22,1.3)*.2,2.2))
# bois : planches
y,x=np.mgrid[0:N,0:N]/N; k=8; pl=(x*k).astype(int); fx=x*k%1; gr=np.zeros((N,N),'f4')
f=np.fft.rfft2(rs(23).normal(size=(N,N)).astype('f4')); ky=np.fft.fftfreq(N)[:,None]*N; kx=np.fft.rfftfreq(N)[None]*N; f*=np.exp(-(ky/7)**2)*(np.hypot(kx,ky)+1)**-.45; gr=np.fft.irfft2(f,s=(N,N)); gr=gr/gr.std(); gr=np.take_along_axis(gr,(((x*N).astype(int)+pl*131)%N),1)
ed=np.clip(np.minimum(fx,1-fx)/.035,0,1); nail=sum((np.hypot((fx-.5)/k,y-q)<.006) for q in(.06,.94)); tn=rs(24).random(k)[pl]; c=(.55+.35*tn+.13*gr)*mix(.25,1,ed)*(1-.7*nail); sv('wood',np.dstack([c*.75,c*.72,c*.70,np.full((N,N),.8)-.06*gr])); sv('wood_n',nrm(ed*2+gr*.16-nail*.8+tn*.4,1.5))
# usure metal : R rouille G rayures B crasse
sc=Image.new('L',(N,N)); dr=ImageDraw.Draw(sc); r=rs(25)
for i in range(900): a,b=r.random(2)*N; t=r.random()*6.28; L=r.uniform(20,260); dr.line([a,b,a+math.cos(t)*L,b+math.sin(t)*L],fill=int(r.uniform(40,255)),width=1)
ru=np.clip(fbm(N,26,1.25)*.35+fbm(N,27,.7)*.18+.42,0,1); sv('wear',np.stack([ru,np.asarray(sc)/255.,norm01(fbm(N,28,1.7))],-1)); sv('wear_n',nrm(fbm(N,29,.8)*.25,1.2))
# --- sang : 4 eclaboussures 512 (atlas 2x2) + trainee
def splat(n,seed,big=1.0,drops=90,dirv=None):
    """eclaboussure : flaque a lobes, projections fines de toutes longueurs, gouttes etirees ; rouge vif ou le sang est mince, sombre ou il est epais, lisere seche"""
    r=rs(seed); y,x=np.mgrid[0:n,0:n]/n*2-1; wx,wy,w2=fbm(n,seed+200,2.4),fbm(n,seed+201,2.4),fbm(n,seed+202,1.5); X=x+wx*.026; Y=y+wy*.026; f=np.zeros((n,n),'f4'); fl=np.zeros((n,n),'f4')
    tir=lambda e: r.normal(dirv,e) if dirv is not None and r.random()<.7 else r.random()*6.28
    def seg(a,q0,q1,r0,r1): # trait effile qui part du centre
        nonlocal f; c,s=math.cos(a),math.sin(a); u=X*c+Y*s; v=-X*s+Y*c; t=np.clip((u-q0)/max(q1-q0,1e-4),0,1); d=np.hypot(u-(q0+(q1-q0)*t),v)/(r0+(r1-r0)*t); f=np.maximum(f,np.clip(1.5-d,0,1.5))
    def lobe(cx,cy,ra): # les lobes se fondent les uns dans les autres
        nonlocal fl; fl+=np.exp(-((X-cx)**2+(Y-cy)**2)/(ra*ra)*1.1)
    lobe(0,0,.20*big)
    for _ in range(int(13*big)): a=tir(.9); q=r.uniform(.08,.30)*big; lobe(q*math.cos(a),q*math.sin(a),r.uniform(.045,.115)*big)
    f=np.clip(fl*1.55+w2*.05*(fl>.1),0,1.5)
    for _ in range(int(22+14*big)):
        a=tir(.55); l=.22*big+r.random()**2.2*.66; w=r.uniform(.0035,.0105); seg(a,.12*big,l,w*2.6,w*.5); b=w*r.uniform(1.3,2.8); seg(a,l,min(.94,l+b*r.uniform(0,3.5)),b,b*.7)
    for _ in range(drops): a=tir(.5); q=r.uniform(.26,.92); ra=r.uniform(.0035,.020)*(1.3-q)*(1 if r.random()<.85 else 1.7); seg(a,q,min(.95,q+ra*r.uniform(0,4)),ra,ra*r.uniform(.4,1.0))
    a=np.clip((f-.45)/.10,0,1)*np.clip((1-np.hypot(x,y))/.05,0,1); th=np.clip((f-.5)*.9+w2*.12*(f>.6)+wx*.12*(f>.9),0,1); lis=np.exp(-((f-.56)/.075)**2)
    c=mix(np.array([.66,.012,.010]),np.array([.46,.003,.007]),np.clip(th*1.7,0,1)[...,None]); c=mix(c,np.array([.32,.001,.005]),np.clip((th-.55)*2.2,0,1)[...,None]*(.75+.12*w2[...,None]).clip(.3,1)); c=c*(1-.42*lis[...,None]); h=gaussian_filter(np.minimum(f,.95)+w2*.03,1.4)
    return np.dstack([c,a]),nrm(h,7)
q=[splat(512,40,1.25,70),splat(512,41,.8,150),splat(512,42,1.0,110,.0),splat(512,43,1.6,40)]
for i,(a,b) in enumerate(q): sv(f'blood{i}',a); sv(f'blood{i}_n',b)
# fluide d'androide : meme forme, en gris clair teinte par le jeu ; _e = ce qui brille (noir hors de la tache)
for i,(a,b) in enumerate([splat(512,140,1.3,80),splat(512,141,.9,150)]): c=np.clip(1.15-a[...,0],.3,1); sv(f'fluide{i}',np.dstack([c,c,c,a[...,3]])); sv(f'fluide{i}_n',b); sv(f'fluide{i}_e',np.dstack([(c**1.6*a[...,3])[...,None].repeat(3,-1)]))
n=512; y,x=np.mgrid[0:n,0:n]/n; s=fbm(n,50,1.1); f=np.fft.rfft2(rs(51).normal(size=(n,n))); f*=np.exp(-(np.fft.fftfreq(n)[:,None]*n/3)**2)*(np.fft.rfftfreq(n)[None]*n+1)**-.3; s=np.fft.irfft2(f,s=(n,n)); s/=s.std(); a=np.clip(.75+s*.35,0,1)*np.clip(np.minimum(x,1-x)/.12,0,1); sv('track',np.dstack([np.ones((n,n,3)),a]))
# brulure
n=512; y,x=np.mgrid[0:n,0:n]/n*2-1; ang=np.arctan2(y,x); r_=np.hypot(x,y); ray=gaussian_filter(rs(52).normal(size=720),2,mode='wrap'); ray/=ray.std(); rr=r_-.10*ray[((ang+np.pi)/(2*np.pi)*719).astype(int)]; a=np.clip(1.15-rr*1.45+fbm(n,53,1.2)*.08,0,1)*np.clip((1-r_)/.1,0,1); sv('scorch',np.dstack([np.full((n,n,3),.01),a*.95]))
# fumee, flamme, etincelle, goutte, halo
n=256; y,x=np.mgrid[0:n,0:n]/n*2-1; r_=np.hypot(x,y)
A=[]
for i in range(4): f=fbm(n,60+i,1.7); f2=fbm(n,64+i,1.1); a=np.clip(1.05-r_*1.25+f*.22+f2*.07,0,1)*np.clip((1-r_)/.22,0,1); s=np.clip(.72+f2*.10-y*.18+f*.08,0,1); A.append(np.dstack([s,s,s,a**1.3]))
sv('smoke',np.vstack([np.hstack(A[:2]),np.hstack(A[2:])]))
A=[]
for i in range(4): f=fbm(n,70+i,1.5); yy=(y+1)/2; wd=.62*np.clip(yy*1.6,0,1)**.7*np.clip((1.02-yy)*5,0,1)**.5; d=np.abs(x+f*.10)/np.maximum(wd,1e-3); v=np.clip(1.15-d+f*.22-(1-yy)*.45,0,1); A.append(np.dstack([np.clip(v*2.2,0,1),np.clip(v*1.5-.28,0,1),np.clip(v*1.3-.75,0,1),np.clip(v*1.9,0,1)]))
sv('fire',np.vstack([np.hstack(A[:2]),np.hstack(A[2:])]))
g=np.clip(1-r_,0,1); sv('glow',np.dstack([np.ones((n,n,3)),g**2.4])); sv('spark',np.dstack([np.ones((n,n,3)),np.clip(1-np.hypot(x*5,y),0,1)**1.2]))
d=np.clip((.78-np.hypot(x*1.35,y*.95+.1*(1-x*x))+fbm(n,80,1.4)*.03)/.06,0,1); hl=np.clip(1-np.hypot(x+.2,y+.3)*3.2,0,1)[...,None]; sv('drop',np.dstack([mix(np.array([.30,.0,.004]),np.array([1.,.35,.35]),hl*.8),d]))
# --- affiches
fr=lambda f,s:ImageFont.truetype(F+f,s); W,H=768,512
def poster(i,bg,l,fg,ic):
    pap=norm01(fbm(1024,90+i,1.3))[:H,:W]; im=Image.new('RGB',(W,H),bg); d=ImageDraw.Draw(im)
    for k in range(24):
        if k%2: a=k*2*math.pi/24; d.polygon([(W/2,H*.55),(W/2+900*math.cos(a),H*.55+900*math.sin(a)),(W/2+900*math.cos(a+.262),H*.55+900*math.sin(a+.262))],fill=tuple(int(c*.72) for c in bg))
    d.rectangle([14,14,W-15,H-15],outline=fg,width=8); y=34
    for t,f,s in l:
        ft=fr(f,s)
        while ft.getlength(t)>W-90: s-=2; ft=fr(f,s)
        b=ft.getbbox(t); d.text((W/2-ft.getlength(t)/2+4,y+4),t,font=ft,fill=(0,0,0)); d.text((W/2-ft.getlength(t)/2,y),t,font=ft,fill=fg); y+=b[3]+16
    a=np.asarray(im,'f4')/255*(.55+.55*pap[...,None]); 
    if ic: s=np.asarray(Image.fromarray((splat(512,95+i,1.1,120)[0]*255).clip(0,255).astype('u1')).resize((430,430)),'f4')/255; y0,x0=H-400,[20,330,160,300][i]; s=s[:H-y0,:W-x0]; a[y0:y0+s.shape[0],x0:x0+s.shape[1]]=mix(a[y0:y0+s.shape[0],x0:x0+s.shape[1]],s[...,:3],s[...,3:]*.92)
    return a
C='Creepster-Regular.ttf';R='Rye-Regular.ttf'
P=[poster(0,(150,20,18),[('CE SOIR',R,70),('LA GRANDE',R,64),('BOUCHERIE',C,170),('ENTRÉE GRATUITE, SORTIE PAYANTE',R,34)],(255,220,130),1),poster(1,(30,40,95),[('FEMME-TRONC',C,130),('LES JAMBES SONT EN SOLDE',R,44),('STAND 13',R,84)],(255,235,190),1),poster(2,(22,75,50),[('DISPARU',C,170),('BOZO LE CLOWN',R,72),('dernier contact : pare-chocs avant',R,34)],(250,230,160),1),poster(3,(95,30,100),[('INTERDIT',C,140),('AUX PIÉTONS',C,130),('la direction décline toute',R,34),('responsabilité et tout morceau',R,34)],(255,200,60),1)]
sv('posters',np.vstack([np.hstack(P[:2]),np.hstack(P[2:])]))
print('textures ok')
# crasse generique (multiplie la couleur) + rugosite
a=norm01(fbm(N,120,1.5)); b=norm01(fbm(N,121,.7)); f=np.fft.rfft2(rs(122).normal(size=(N,N)).astype('f4')); f*=np.exp(-(np.fft.fftfreq(N)[:,None]*N/9)**2)*(np.fft.rfftfreq(N)[None]*N+4)**-.6; s=np.fft.irfft2(f,s=(N,N)); s/=s.std()
g=np.clip(.50+.62*a+.14*(b-.5)-.12*np.clip(s,0,2)*(a<.6),0,1); sv('grime',np.stack([g,g*.985,g*.95],-1)); sv('rough',np.stack([np.clip(.55+.5*(b-.5)+.35*(1-a),0,1)]*3,-1))
