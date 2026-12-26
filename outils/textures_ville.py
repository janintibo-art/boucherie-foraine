"""Textures de Neo-Boucherie : enseignes, publicites, interieurs de boutiques, dalles, tole."""
import numpy as np, os, math, re, urllib.request, tempfile
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/tex'); P=os.path.join(tempfile.gettempdir(),'polices'); os.makedirs(P,exist_ok=True)
rs=np.random.default_rng; mix=lambda a,b,t:a+(b-a)*t
def police(nom): # polices libres (OFL) de Google Fonts, seulement pour dessiner les images
    f=P+'/'+re.sub('[^A-Za-z0-9]','_',nom)+'.ttf'
    if not os.path.exists(f):
        q=urllib.request.Request('https://fonts.googleapis.com/css2?family='+nom,headers={'User-Agent':'curl/7'}); u=re.search('https://fonts.gstatic.com[^)]*',urllib.request.urlopen(q,timeout=30).read().decode())[0]; open(f,'wb').write(urllib.request.urlopen(u,timeout=60).read())
    return f
DELA=police('Dela+Gothic+One'); DOT=police('DotGothic16'); RAMP=police('Rampart+One'); TILT=police('Tilt+Neon'); AUD=police('Audiowide'); TEKO=police('Teko:wght@700'); MONO=police('Monoton')
_f={}
def F(p,s):
    if (p,s) not in _f: _f[p,s]=ImageFont.truetype(p,s)
    return _f[p,s]
def sv(n,a): Image.fromarray((np.clip(a,0,1)*255+.5).astype('u1')).save(f'{D}/{n}.png')
def fbm(n,seed,beta=1.0,lo=2,hi=1e9):
    f=np.fft.rfft2(rs(seed).normal(size=(n,n)).astype('f4')); k=np.hypot(np.fft.fftfreq(n)[:,None],np.fft.rfftfreq(n)[None])*n; k[0,0]=1; f*=k**-beta*(k>=lo)*(k<=hi); o=np.fft.irfft2(f,s=(n,n)); o-=o.mean(); return (o/o.std()).astype('f4')
def nrm(h,s):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*s; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*s; l=1/np.sqrt(gx*gx+gy*gy+1); return np.stack([-gx*l,gy*l,l],-1)*.5+.5
C=dict(r=(255,30,50),m=(255,25,150),c=(20,225,255),j=(255,200,30),v=(60,255,90),o=(255,110,20),b=(255,250,240),u=(170,60,255),n=(0,0,0),bl=(40,90,255))
def fit(d,t,p,w,h,s=400):
    while s>8:
        b=d.textbbox((0,0),t,font=F(p,s))
        if b[2]-b[0]<=w and b[3]-b[1]<=h: return F(p,s),b
        s=int(s*.94)
    return F(p,8),d.textbbox((0,0),t,font=F(p,8))
def centre(d,t,p,box,col,**k):
    x0,y0,x1,y1=box; f,b=fit(d,t,p,x1-x0,y1-y0); d.text(((x0+x1)/2-(b[0]+b[2])/2,(y0+y1)/2-(b[1]+b[3])/2),t,font=f,fill=col,**k)
def tube(im,masque,col,e=6): # texte en tube de neon : coeur blanc, halo colore
    a=np.asarray(masque,'f4')/255; g=gaussian_filter(a,e)*1.5+gaussian_filter(a,e*3.2)*1.5; core=np.clip(gaussian_filter(a,1.2)*1.3-.28,0,1); c=np.array(col,'f4')/255; o=np.asarray(im,'f4')/255; o=o+g[...,None]*c*.75; o=mix(o,c*.35+.75,core[...,None]); return Image.fromarray((np.clip(o,0,1)*255).astype('u1'))
def fond(w,h,c0,c1,seed): y=np.linspace(0,1,h)[:,None,None]; a=mix(np.array(c0,'f4'),np.array(c1,'f4'),y)*np.ones((1,w,1)); a*=(.9+.05*rs(seed).normal(size=(h,w,1))); return Image.fromarray(a.clip(0,255).astype('u1'))
# --- enseignes verticales : 16 cases de 128 x 512 (dessinees en double)
V=[('肉屋','BOUCHER','r',0),('ラーメン','NOUILLES','j',1),('臓器','ORGANES','c',0),('義体','PROTHÈSES','m',1),('ホテル','HÔTEL','u',0),('薬局','PILULES','v',1),('居酒屋','BAR','o',0),('カラオケ','KARAOKÉ','m',0),
('電脳','CERVEAUX','c',1),('葬儀','OBSÈQUES','b',1),('血液','SANG FRAIS','r',1),('歯医者','DENTISTE','v',0),('人肉','TRIPES','r',0),('夢屋','RÊVES','u',1),('駐車場','PARKING','bl',1),('地獄','ENFER','o',1)]
W,H=256,1024; A=Image.new('RGB',(W*16,H))
for i,(j,t,c,plein) in enumerate(V):
    col=C[c]
    if plein: im=fond(W,H,col,[int(x*.62) for x in col],i); d=ImageDraw.Draw(im); fg=(12,4,16) if c in ('j','v','c','o','b') else (255,250,240); bord=(255,255,255)
    else: im=fond(W,H,[int(x*.10)+6 for x in col],[int(x*.05)+5 for x in col],i); d=ImageDraw.Draw(im); fg=col; bord=col
    n=len(j); y0=36; ch=(H-36-250)/n
    m=Image.new('L',(W,H)); dm=ImageDraw.Draw(m)
    for k,g in enumerate(j): centre(dm if not plein else d,g,DELA,(26,y0+k*ch+6,W-26,y0+(k+1)*ch-6),255 if not plein else fg)
    t2=Image.new('L',(230,96)); centre(ImageDraw.Draw(t2),t,TEKO,(4,4,226,92),255); t2=t2.rotate(0)
    if not plein: m.paste(t2,(13,H-226)); dm.rectangle([10,10,W-11,H-11],outline=255,width=8); [dm.ellipse([W/2-14,H-105+q*36,W/2+14,H-77+q*36],fill=255) for q in range(2)]; im=tube(im,m,col,7)
    else: im.paste(Image.new('RGB',(230,96),fg),(13,H-226),t2); d.rectangle([8,8,W-9,H-9],outline=bord,width=9); d.polygon([(W/2-44,H-110),(W/2+44,H-110),(W/2,H-40)],fill=fg)
    A.paste(im,(i*W,0))
A.resize((2048,512),Image.LANCZOS).save(D+'/enseignes_v.png')
# --- enseignes horizontales : 2 x 16 cases de 512 x 128
T=['RAMEN HUMAIN','ORGANES D’OCCASION','BRAS NEUFS -50 %','CERVEAUX EN KIT','CHEZ TANTE SCIE','SANG POUR SANG','CLINIQUE LOW COST','MÉMOIRES EFFACÉES','TATOUAGE LASER','SUSHI SUSPECT','LE COURT-CIRCUIT','PIÈCES DÉTACHÉES','ASSURANCE PIÉTON','CRÉMATION EXPRESS','MASSAGE HYDRAULIQUE','LAVERIE DE CERVEAU',
'YEUX GARANTIS 2 ANS','PEAU SUR MESURE','KARAOKÉ MORTEL','HÔTEL CERCUEIL','DRONES À GOGO','NOUILLES 24 H','PRÊT SUR REIN','ROBOTS FATIGUÉS','BOUCHERIE 2.0','CHROME ET CHAIR','LE POUMON D’OR','OPTIQUE CYCLOPE','LE DERNIER VERRE','VIDE-CRÂNE','CASINO ROTULE','TRIPES ET WIFI']
J=['人肉拉麺','中古臓器','新品義手','脳自作','鋸おばさん','血','激安医院','記憶消去','刺青','怪しい寿司','回路短絡','部品','歩行者保険','速達火葬','油圧按摩','洗脳','眼球','人工皮膚','死のカラオケ','棺桶ホテル','無人機','麺','腎臓質屋','中古ロボ','肉屋弐','鉄と肉','金の肺','単眼','最後の一杯','頭蓋骨','賭場','腸と電波']
W,H=1024,256; A=Image.new('RGB',(W*2,H*16)); K=['r','c','m','j','o','r','v','u','c','o','bl','j','v','o','m','c']
for i,t in enumerate(T):
    c=K[(i*5+i//16)%16]; col=C[c]; sty=i%4; police_=[DELA,TILT,TEKO,AUD][i%4]
    if sty in(0,2):
        im=fond(W,H,col,[int(x*.6) for x in col],100+i); d=ImageDraw.Draw(im); fg=(14,4,18) if c in 'jvco' else (255,252,240); d.rectangle([10,10,W-11,H-11],outline=(255,255,255),width=8)
        if i%8==2: [d.polygon([(x,16),(x+34,16),(x-26,H-16),(x-60,H-16)],fill=tuple(int(q*.72) for q in col)) for x in range(-40,W+60,92)]
        centre(d,t,police_,(40,24,W-40,170),fg); centre(d,J[i],DELA,(60,176,W-60,H-26),fg)
    else:
        im=fond(W,H,[int(x*.10)+6 for x in col],[int(x*.05)+5 for x in col],100+i); m=Image.new('L',(W,H)); dm=ImageDraw.Draw(m); centre(dm,t,police_,(50,30,W-50,172),255); dm.rectangle([12,12,W-13,H-13],outline=255,width=7); im=tube(im,m,col,7); m=Image.new('L',(W,H)); centre(ImageDraw.Draw(m),J[i],DELA,(90,182,W-90,H-32),255); im=tube(im,m,C[K[(i*3+4)%16]],5)
    A.paste(im,((i%2)*W,(i//2)*H))
A.resize((1024,2048),Image.LANCZOS).save(D+'/enseignes_h.png')
# --- publicites geantes : 4 x 2 cases de 512 x 768
W,H=1024,1536
def trame(im,seed): # points d'imprimerie et eclat
    a=np.asarray(im,'f4')/255; y,x=np.mgrid[0:H,0:W]; dots=(np.hypot((x%16)-8,(y%16)-8)<4.4*(1-y/H)+1.2); a=a*(1+.16*dots[...,None]); return Image.fromarray((np.clip(a,0,1)*255).astype('u1'))
def titre(d,l,y,col,p=DELA,w=930,h=150,ombre=(0,0,0)):
    for t in l: f,b=fit(d,t,p,w,h); x=W/2-(b[0]+b[2])/2; d.text((x+7,y-b[1]+7),t,font=f,fill=ombre); d.text((x,y-b[1]),t,font=f,fill=col); y+=b[3]-b[1]+30
    return y
def ell(d,cx,cy,rx,ry,**k): d.ellipse([cx-rx,cy-ry,cx+rx,cy+ry],**k)
def pub(i):
    if i==0:
        im=fond(W,H,(255,60,120),(120,0,60),1); d=ImageDraw.Draw(im)
        for s in(-1,1): cx=W/2+s*225; ell(d,cx,700,185,270,fill=(150,10,20)); ell(d,cx-20,660,140,215,fill=(215,35,45)); ell(d,cx-s*150,700,95,130,fill=(218,38,96)); ell(d,cx-60,560,40,60,fill=(255,150,150)); d.line([(cx-s*70,720),(cx-s*150,900),(W/2,1010)],fill=(255,210,60),width=26)
        titre(d,['UN REIN ACHETÉ'],70,(255,255,255)); titre(d,['LE DEUXIÈME','EST À VOUS'],1060,(255,235,60)); titre(d,['腎臓二個で一個'],1395,(255,255,255),h=90)
    elif i==1:
        im=fond(W,H,(20,220,255),(0,60,150),2); d=ImageDraw.Draw(im); [d.polygon([(90+k*180,1130),(180+k*180,1130),(150+k*190,820),(80+k*190-40,820)],fill=(245,250,255)) for k in range(-1,5)]
        ell(d,520,330,62,62,fill=(10,10,20)); d.line([(520,390),(500,610)],fill=(10,10,20),width=86); d.line([(500,600),(380,800)],fill=(10,10,20),width=52); d.line([(500,600),(640,790)],fill=(10,10,20),width=52); d.line([(515,430),(350,540)],fill=(10,10,20),width=42); d.line([(515,430),(700,500)],fill=(10,10,20),width=42)
        d.rounded_rectangle([660,600,1100,790],50,fill=(220,20,40)); d.polygon([(760,610),(830,500),(1100,500),(1100,610)],fill=(220,20,40)); ell(d,800,790,62,62,fill=(10,10,20)); ell(d,690,680,30,24,fill=(255,250,180)); titre(d,['TRAVERSEZ !'],60,(255,240,40),h=190); titre(d,['L’ASSURANCE','ADORE ÇA'],1180,(255,255,255))
    elif i==2:
        im=fond(W,H,(30,0,8),(90,0,14),3); m=Image.new('L',(W,H)); d=ImageDraw.Draw(m); d.polygon([(250,420),(700,300),(800,560),(330,720)],fill=255); d.line([(560,650),(640,1010)],fill=255,width=56); im=tube(im,m,(255,40,50),16); d=ImageDraw.Draw(im); m=Image.new('L',(W,H)); centre(ImageDraw.Draw(m),'肉',DELA,(330,360,700,660),255); im.paste(Image.new('RGB',(W,H),(30,0,6)),(0,0),m); d=ImageDraw.Draw(im); titre(d,['NÉO-BOUCHERIE'],70,(255,255,255)); titre(d,['FRAIS. LOCAL.','HURLANT.'],1080,(255,60,70),h=190)
    elif i==3:
        im=fond(W,H,(255,205,20),(255,110,0),4); d=ImageDraw.Draw(im)
        for s,x in((0,360),(1,640)): d.line([(x,380),(x+60*s,680)],fill=(60,65,80),width=110); ell(d,x+60*s,700,72,72,fill=(20,220,255)); d.line([(x+60*s,720),(x+150*s-20,1000)],fill=(95,100,120),width=80); d.rounded_rectangle([x+150*s-90,980,x+150*s+130,1050],30,fill=(30,30,40)); [d.line([(x-40+q*26,400),(x-40+q*26+50*s,640)],fill=(20,22,30),width=6) for q in range(4)]
        titre(d,['JAMBES +'],70,(20,10,30),h=210); titre(d,['MARCHEZ MÊME','SANS VOUS'],1130,(20,10,30),h=160,ombre=(255,230,120))
    elif i==4:
        im=fond(W,H,(8,30,14),(0,8,4),5); m=Image.new('L',(W,H)); d=ImageDraw.Draw(m); d.polygon([(W/2+440*math.cos(t),700+250*math.sin(t)*abs(math.sin(t))**.35) for t in np.linspace(0,2*math.pi,80)],outline=255,width=26); ell(d,W/2,700,190,190,outline=255,width=22); ell(d,W/2,700,92,92,fill=255); [d.line([(W/2+230*math.cos(t),700+230*math.sin(t)),(W/2+200*math.cos(t),700+200*math.sin(t))],fill=255,width=10) for t in np.linspace(0,6.28,24)]; im=tube(im,m,(50,255,90),14); d=ImageDraw.Draw(im); titre(d,['OBÉISSEZ'],80,(60,255,100),h=230); titre(d,['C’EST BON','POUR LA PEAU'],1110,(220,255,225),h=150)
    elif i==5:
        im=fond(W,H,(90,20,200),(20,0,70),6); d=ImageDraw.Draw(im); [d.line([(W/2,740),(W/2+1300*math.cos(t),740+1300*math.sin(t))],fill=(125,45,235),width=60) for t in np.linspace(0,6.28,17)]
        d.rounded_rectangle([340,330,690,1080],60,fill=(225,20,45)); d.rounded_rectangle([340,330,440,1080],50,fill=(255,75,90)); ell(d,515,340,170,46,fill=(200,205,215)); ell(d,515,330,150,34,fill=(150,155,165)); m=Image.new('L',(660,240)); centre(ImageDraw.Draw(m),'SANG+',DELA,(10,10,650,230),255); m=m.rotate(90,expand=True); im.paste(Image.new('RGB',m.size,(255,255,255)),(410,380),m); d=ImageDraw.Draw(im); titre(d,['SOIF ?'],60,(40,240,255),h=230); titre(d,['0 % D’EAU','100 % VOISIN'],1160,(255,240,60),h=140)
    elif i==6:
        im=fond(W,H,(235,238,245),(150,160,185),7); d=ImageDraw.Draw(im); d.rounded_rectangle([250,340,774,960],70,fill=(45,50,70)); d.rounded_rectangle([300,470,724,660],80,fill=(10,10,16)); ell(d,400,565,58,58,fill=(255,30,40)); ell(d,624,565,58,58,fill=(255,30,40)); [d.rectangle([330+q*62,770,372+q*62,860],fill=(230,235,245)) for q in range(6)]; d.line([(512,340),(512,250)],fill=(45,50,70),width=18); ell(d,512,240,32,32,fill=(255,30,40)); titre(d,['VOTEZ ROBOT'],60,(225,20,45),h=150,ombre=(255,255,255)); titre(d,['IL SAIT OÙ','VOUS HABITEZ'],1060,(25,30,50),h=170,ombre=(255,255,255))
    else:
        im=fond(W,H,(255,140,0),(180,20,60),8); d=ImageDraw.Draw(im); ell(d,W/2,680,250,300,fill=(255,225,190)); ell(d,W/2-95,650,50,38,fill=(255,255,255)); ell(d,W/2+95,650,50,38,fill=(255,255,255)); ell(d,W/2-95,655,20,20,fill=(0,0,0)); ell(d,W/2+95,655,20,20,fill=(0,0,0)); ell(d,W/2,830,70,40,fill=(110,0,10)); d.polygon([(W/2-110,950),(W/2+110,950),(W/2+130,1050),(W/2+70,1000),(W/2+30,1080),(W/2-20,1000),(W/2-70,1060),(W/2-130,1010)],fill=(200,10,20)); ell(d,W/2,430,255,110,fill=(40,20,30)); titre(d,['TÊTE PERDUE'],70,(255,255,255),h=170); titre(d,['MERCI DE LA','RAPPORTER'],1130,(255,255,255),h=150)
    return trame(im,i)
A=Image.new('RGB',(W*4,H*2))
for i in range(8): A.paste(pub(i),((i%4)*W,(i//4)*H))
A.resize((2048,1536),Image.LANCZOS).save(D+'/pubs.png')
# --- interieurs de boutiques : 4 x 2 cases de 256
S=512; A=Image.new('RGB',(S*4,S*2)); r=rs(77)
pal=[(255,60,90),(40,220,255),(255,200,40),(80,255,120),(255,90,220),(255,240,220)]
for i in range(8):
    im=fond(S,S,[(70,30,40),(20,50,60),(70,50,20),(20,55,35),(55,20,60),(60,55,50),(25,30,70),(70,20,20)][i],(16,12,18),200+i); d=ImageDraw.Draw(im)
    if i in(0,1,3,5): # etageres de bocaux
        for y in range(5):
            Y=96+y*92; d.rectangle([16,Y,S-16,Y+9],fill=(150,130,115)); x=26
            while x<S-60: w=int(r.uniform(22,52)); h=int(r.uniform(34,74)); c=np.array(pal[int(r.integers(6))])*r.uniform(.5,1); d.rounded_rectangle([x,Y-h,x+w,Y-1],7,fill=tuple(c.astype(int)),outline=(230,235,240),width=2); ell(d,x+w/2,Y-h*.45,w*.26,h*.22,fill=tuple((c*.35).astype(int))); x+=w+int(r.uniform(5,16))
    elif i==2: # comptoir de nouilles
        d.rectangle([0,330,S,S],fill=(120,60,24)); d.rectangle([0,322,S,338],fill=(250,190,90)); [d.rectangle([14+k*84,40,80+k*84,150],fill=(245,235,215)) for k in range(6)]; [centre(d,g,DELA,(22+k*84,50,72+k*84,140),(170,20,20)) for k,g in enumerate('麺肉骨血脳汁')]; [(d.pieslice([40+k*120,250,130+k*120,350],0,180,fill=(200,30,40)),ell(d,85+k*120,300,45,11,fill=(250,215,120))) for k in range(4)]
    elif i==4: # bornes de jeu
        for k in range(4): x=18+k*124; d.rounded_rectangle([x,120,x+104,S-10],12,fill=(28,24,60)); d.rectangle([x+12,176,x+92,280],fill=pal[k+1]); d.rectangle([x+8,134,x+96,164],fill=pal[(k+3)%6]); [ell(d,x+30+q*22,320,8,8,fill=pal[(q+k)%6]) for q in range(3)]; [d.rectangle([x+20+int(a),190+int(b),x+30+int(a),200+int(b)],fill=(10,5,20)) for a,b in r.uniform(0,58,(9,2))]
    elif i==6: # bras et jambes suspendus
        d.rectangle([10,60,S-10,72],fill=(190,195,205))
        for k in range(7): x=46+k*70; c=[(230,170,140),(165,175,190),(200,140,110)][k%3]; L=int(r.uniform(150,260)); d.line([(x,72),(x,110)],fill=(200,200,210),width=5); d.line([(x,110),(x+8,110+L*.55)],fill=c,width=34); d.line([(x+8,110+L*.55),(x-6,110+L)],fill=tuple(int(q*.9) for q in c),width=26); ell(d,x-6,116+L,17,20,fill=c); ell(d,x,108,19,9,fill=(190,20,30))
    else: # carcasses
        d.rectangle([0,40,S,54],fill=(190,195,205))
        for k in range(5): x=60+k*98; ell(d,x,240,40,150,fill=(190,40,45)); ell(d,x+8,250,22,110,fill=(240,180,160)); [d.line([(x-12,170+q*28),(x+28,162+q*28)],fill=(120,10,20),width=7) for q in range(6)]; d.line([(x,54),(x,95)],fill=(210,215,225),width=6)
    A.paste(im,((i%4)*S,(i//4)*S))
A.resize((1024,512),Image.LANCZOS).save(D+'/vitrines.png')
# --- dalles de trottoir (rgb + rugosite) et tole a relief
N=1024; y,x=np.mgrid[0:N,0:N]/N; k=4; gx,gy=x*k,y*k*2; row=gy.astype(int); xs=gx+(row%2)*.5; bx=(xs%k).astype(int); fx,fy=xs%1,gy%1; e=np.minimum(np.minimum(fx,1-fx)*2,np.minimum(fy,1-fy)); t=np.clip((e-.012)/.03,0,1); tone=rs(12).random((k*2,k))[row%(k*2),bx]; n1,n2=fbm(N,14,.9),fbm(N,15,1.6)
grille=((bx+row*3)%7==0); fente=(np.abs(((fy*9)%1)-.5)<.24)&(fx>.08)&(fx<.92)&(fy>.12)&(fy<.88); c=(.10+.055*tone+.018*n1+.02*n2)*mix(.35,1,t); c=np.where(grille,.07-.055*fente,c); h=t*.8+n1*.03+tone*.1-1.6*(grille&fente); joint=(np.abs(gy%4-3.98)<.05)
sv('dalles',np.dstack([c*1.0,c*1.02,c*1.12,np.where(grille,.35,mix(.85,.52+.12*tone+.05*n1,t))])); sv('dalles_n',nrm(h,4))
u=x*16; v=y*16; a=(u.astype(int)+v.astype(int))%2; pu,pv=u%1-.5,v%1-.5; q=np.where(a==0,(pu+pv)/1.414,(pu-pv)/1.414); w=np.where(a==0,(pu-pv)/1.414,(pu+pv)/1.414); b=np.clip((1-np.hypot(q/.40,w/.10))*3,0,1); seam=np.clip(np.minimum(np.minimum(x%.5,.5-x%.5),np.minimum(y%.5,.5-y%.5))/.006,0,1); c=(.15+.05*b+.02*n1+.02*n2)*mix(.3,1,seam); sv('tole',np.dstack([c,c*1.01,c*1.06,.42-.10*b+.06*n1])); sv('tole_n',nrm(b*.9+seam*.7+n1*.02,3.5))
print('textures ville ok')
