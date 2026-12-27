"""Textures de la cuisine geante : granit, bois debout du billot, inox brosse, etiquettes des produits, ardoise du menu."""
import numpy as np, os, math, re, urllib.request, tempfile
from PIL import Image, ImageDraw, ImageFont
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/tex'); P=os.path.join(tempfile.gettempdir(),'polices'); os.makedirs(P,exist_ok=True)
rs=np.random.default_rng; mix=lambda a,b,t:a+(b-a)*t
def police(nom): # polices libres (OFL) de Google Fonts, seulement pour dessiner les images
    f=P+'/'+re.sub('[^A-Za-z0-9]','_',nom)+'.ttf'
    if not os.path.exists(f):
        q=urllib.request.Request('https://fonts.googleapis.com/css2?family='+nom,headers={'User-Agent':'curl/7'}); u=re.search('https://fonts.gstatic.com[^)]*',urllib.request.urlopen(q,timeout=30).read().decode())[0]; open(f,'wb').write(urllib.request.urlopen(u,timeout=60).read())
    return f
_f={}
def F(p,s):
    if (p,s) not in _f: _f[p,s]=ImageFont.truetype(p,s)
    return _f[p,s]
def sv(n,a): Image.fromarray((np.clip(a,0,1)*255+.5).astype('u1')).save(f'{D}/{n}.png')
def fbm(n,seed,beta=1.0,lo=2,hi=1e9):
    f=np.fft.rfft2(rs(seed).normal(size=(n,n)).astype('f4')); k=np.hypot(np.fft.fftfreq(n)[:,None],np.fft.rfftfreq(n)[None])*n; k[0,0]=1; f*=k**-beta*(k>=lo)*(k<=hi); o=np.fft.irfft2(f,s=(n,n)); o-=o.mean(); return (o/o.std()).astype('f4')
def nrm(h,s):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*s; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*s; l=1/np.sqrt(gx*gx+gy*gy+1); return np.stack([-gx*l,gy*l,l],-1)*.5+.5
def fit(d,t,p,w,h,s=400):
    while s>8:
        b=d.textbbox((0,0),t,font=F(p,s))
        if b[2]-b[0]<=w and b[3]-b[1]<=h: return F(p,s),b
        s=int(s*.94)
    return F(p,8),d.textbbox((0,0),t,font=F(p,8))
def centre(d,t,p,box,col,**k):
    x0,y0,x1,y1=box; f,b=fit(d,t,p,x1-x0,y1-y0); d.text(((x0+x1)/2-(b[0]+b[2])/2,(y0+y1)/2-(b[1]+b[3])/2),t,font=f,fill=col,**k)
def cells(n,m,seed,jit=.9):
    """voronoi periodique : d1, d2-d1, id"""
    r=rs(seed); g=(np.arange(m)); px=(g[None]+.5+jit*(r.random((m,m))-.5)); py=(g[:,None]+.5+jit*(r.random((m,m))-.5)); y,x=np.mgrid[0:n,0:n]/n*m; cx,cy=x.astype(int),y.astype(int)
    d=np.full((3,3,n,n),9.,'f4'); ids=np.zeros((3,3,n,n),int)
    for i in range(-1,2):
        for j in range(-1,2):
            a=(cy+i)%m;b=(cx+j)%m; qx=px[a,b]+(cx+j-b);qy=py[a,b]+(cy+i-a); d[i+1,j+1]=np.hypot(qx-x,qy-y); ids[i+1,j+1]=a*m+b
    d=d.reshape(9,n,n); ids=ids.reshape(9,n,n); o=d.argsort(0); d1=np.take_along_axis(d,o[:1],0)[0]; d2=np.take_along_axis(d,o[1:2],0)[0]; return d1,d2-d1,np.take_along_axis(ids,o[:1],0)[0]
norm01=lambda a:(a-a.min())/(a.max()-a.min())
BANG=police('Bangers'); LOB=police('Lobster'); CHEW=police('Chewy'); PAC=police('Pacifico'); CREP=D+'/../fonts/Creepster-Regular.ttf'; RYE=D+'/../fonts/Rye-Regular.ttf'; BAR=D+'/../fonts/BarlowCondensed-Bold.ttf'; PERM=police('Permanent+Marker')
N=1024
# granit moucheté : rgb + rugosite
d1,cr,id1=cells(N,70,1,1.); d2,_,id2=cells(N,130,2,1.); t1=rs(3).random(70*70)[id1]; t2=rs(4).random(130*130)[id2]; g=.055+.035*t1+.05*(t2>.72)+.16*((t2>.955)*(d2<.33))+.09*((t1>.93)*(d1<.42)); b=fbm(N,5,1.5)*.010
sv('granit',np.dstack([g*1.0+b+.05*((t1>.60)&(t1<.70)),g*.92+b+.012*((t1>.60)&(t1<.70)),g*.90+b,.16+.10*t2]))
# bois debout : damier de blocs, cernes, fentes, taches
K=8; y,x=np.mgrid[0:N,0:N]/N*K; bi=(y.astype(int)*K+x.astype(int)); r=rs(6); cx,cy=r.uniform(-.8,1.8,K*K)[bi],r.uniform(-.8,1.8,K*K)[bi]; fx,fy=x%1,y%1; ra=np.hypot(fx-cx,fy-cy)+fbm(N,7,1.6)*.012; cer=.5+.5*np.sin(ra*rs(8).uniform(60,95,K*K)[bi]); por=fbm(N,9,.4); ton=rs(10).random(K*K)[bi]; e=np.minimum(np.minimum(fx,1-fx),np.minimum(fy,1-fy)); j=np.clip(e/.022,0,1)
c=(.52+.26*ton-.15*cer**2+.03*por)*(.35+.65*j); sv('billot',np.dstack([c*.74,c*.47,c*.27,.62-.10*ton+.06*por])); sv('billot_n',nrm(j*1.6-cer*.25+por*.10,1.8))
# inox brosse
f=np.fft.rfft2(rs(11).normal(size=(N,N)).astype('f4')); f*=np.exp(-(np.fft.rfftfreq(N)[None]*N/5)**2)*(np.abs(np.fft.fftfreq(N)[:,None]*N)+3)**-.25; s=np.fft.irfft2(f,s=(N,N)); s/=s.std(); b=fbm(N,12,1.6); sv('inox',np.dstack([.52+.035*s+.03*b,.53+.035*s+.03*b,.55+.035*s+.03*b,.30+.05*s+.06*b])); sv('inox_n',nrm(s*.10,1.2))
# ---------------------------------------------------------------- etiquettes : 4 x 4 cases de 512
im=Image.new('RGB',(2048,2048)); d=ImageDraw.Draw(im); W=(250,246,232)
def rayons(b,c1,c2,n=22):
    x0,y0,x1,y1=b; q=Image.new('RGB',(x1-x0,y1-y0),c1); e=ImageDraw.Draw(q); mx,my=(x1-x0)/2,(y1-y0)*.56
    for k in range(0,n,2): a=k*2*math.pi/n; e.polygon([(mx,my),(mx+900*math.cos(a),my+900*math.sin(a)),(mx+900*math.cos(a+2*math.pi/n),my+900*math.sin(a+2*math.pi/n))],fill=c2)
    im.paste(q,(x0,y0))
def main(x,y,s,c=(238,176,140),sang=True): # une main coupee, tenue vers le haut
    for k,(a,l) in enumerate(((-.62,.62),(-.20,.92),(.03,1.0),(.25,.90),(.98,.55))):
        ox=(-.26,-.09,.08,.24,.30)[k]*s; oy=(-.25,-.38,-.40,-.34,.02)[k]*s; ex,ey=x+ox+math.sin(a)*l*s*.75,y+oy-math.cos(a)*l*s*.75; d.line([x+ox,y+oy,ex,ey],fill=(20,8,8),width=int(s*.27)); d.ellipse([ex-s*.135,ey-s*.135,ex+s*.135,ey+s*.135],fill=(20,8,8))
    d.rounded_rectangle([x-s*.42,y-s*.50,x+s*.42,y+s*.52],s*.2,fill=(20,8,8))
    for k,(a,l) in enumerate(((-.62,.62),(-.20,.92),(.03,1.0),(.25,.90),(.98,.55))):
        ox=(-.26,-.09,.08,.24,.30)[k]*s; oy=(-.25,-.38,-.40,-.34,.02)[k]*s; ex,ey=x+ox+math.sin(a)*l*s*.75,y+oy-math.cos(a)*l*s*.75; d.line([x+ox,y+oy,ex,ey],fill=c,width=int(s*.20)); d.ellipse([ex-s*.10,ey-s*.10,ex+s*.10,ey+s*.10],fill=c)
    d.rounded_rectangle([x-s*.37,y-s*.45,x+s*.37,y+s*.48],s*.17,fill=c)
    if sang:
        d.rectangle([x-s*.37,y+s*.34,x+s*.37,y+s*.52],fill=(170,8,12))
        for k in range(5): q=x-s*.30+k*s*.15; d.line([q,y+s*.45,q,y+s*(.60+.13*((k*7)%4))],fill=(170,8,12),width=int(s*.08))
def os_(x,y,l,a,c=(245,238,210)):
    dx,dy=math.cos(a)*l/2,math.sin(a)*l/2; w=l*.16
    for r,co in((1.35,(25,15,10)),(1.0,c)):
        d.line([x-dx,y-dy,x+dx,y+dy],fill=co,width=int(w*r))
        for s in(-1,1):
            for t in(-1,1): qx,qy=x+s*dx-t*dy/l*w*1.5,y+s*dy+t*dx/l*w*1.5; d.ellipse([qx-w*.62*r,qy-w*.62*r,qx+w*.62*r,qy+w*.62*r],fill=co)
def toque(x,y,s,crane=True):
    d.rounded_rectangle([x-s*.42,y-s*.75,x+s*.42,y-s*.25],s*.08,fill=(20,12,12)); [d.ellipse([x+q*s-s*.30,y-s*1.25,x+q*s+s*.30,y-s*.62],fill=(20,12,12)) for q in(-.32,0,.32)]
    d.rounded_rectangle([x-s*.38,y-s*.78,x+s*.38,y-s*.28],s*.06,fill=W); [d.ellipse([x+q*s-s*.26,y-s*1.21,x+q*s+s*.26,y-s*.68],fill=W) for q in(-.32,0,.32)]
    d.ellipse([x-s*.44,y-s*.34,x+s*.44,y+s*.46],fill=(20,12,12)); d.ellipse([x-s*.40,y-s*.30,x+s*.40,y+s*.40],fill=(245,238,215)); d.rounded_rectangle([x-s*.26,y+s*.22,x+s*.26,y+s*.66],s*.07,fill=(20,12,12)); d.rounded_rectangle([x-s*.23,y+s*.2,x+s*.23,y+s*.62],s*.06,fill=(245,238,215))
    for q in(-1,1): d.ellipse([x+q*s*.18-s*.12,y-s*.08,x+q*s*.18+s*.12,y+s*.18],fill=(20,8,8))
    d.polygon([(x,y+s*.14),(x-s*.06,y+s*.27),(x+s*.06,y+s*.27)],fill=(20,8,8)); [d.line([x+q*s,y+s*.40,x+q*s,y+s*.62],fill=(20,8,8),width=max(2,int(s*.03))) for q in(-.14,-.05,.05,.14)]
def case(c,l): return (c*512,l*512,c*512+512,l*512+512)
# ligne 0 et 1 : boites et bocaux (l'etiquette fait le tour)
def tour(c,l,fond,fond2,t1,t2,t3,pol,col,dess):
    x,y,_,_=case(c,l); rayons((x,y,x+512,y+512),fond,fond2); d.rectangle([x,y,x+512,y+26],fill=col); d.rectangle([x,y+486,x+512,y+512],fill=col); dess(x+256,y+330); centre(d,t1,pol,(x+22,y+36,x+490,y+150),W,stroke_width=9,stroke_fill=(20,8,8)); centre(d,t2,BAR,(x+30,y+158,x+482,y+206),col); d.rectangle([x+40,y+440,x+472,y+482],fill=(20,8,8)); centre(d,t3,BAR,(x+52,y+444,x+460,y+478),W)
tour(0,0,(170,20,16),(205,40,24),'TRIPAILLES','AU NATUREL','Peut contenir des traces de plombier',BANG,(255,214,70),lambda x,y:toque(x,y+10,110))
tour(1,0,(26,92,46),(40,124,62),'SOUPE DE DOIGTS','VELOUTÉE, SANS ONGLES','Remuer avec la main fournie',CHEW,(255,226,120),lambda x,y:(main(x-90,y+26,90),main(x+90,y+26,90)))
tour(2,0,(28,46,120),(44,70,164),'OS À MOELLE','CUISINE DU TERROIR','Origine : client difficile',LOB,(255,206,90),lambda x,y:(os_(x,y,300,.45),os_(x,y+10,300,-.45)))
tour(3,0,(222,120,16),(246,152,40),'PETITS POIDS','ET GROS OS','Régime garanti définitif',BANG,(120,10,10),lambda x,y:(toque(x-100,y+20,82),os_(x+100,y+20,190,-.8)))
tour(0,1,(120,14,60),(150,26,84),'CONFITURE','DE COMMIS','Récolté à la main. La leur.',PAC,(255,220,190),lambda x,y:main(x,y+16,112))
tour(1,1,(210,190,140),(230,212,166),'MOUTARDE','QUI MONTE AU NEZ','Et qui y reste',RYE,(150,18,12),lambda x,y:toque(x,y+16,104))
tour(2,1,(40,30,26),(62,46,38),'CAFÉ','DES MORTS','Réveille même le personnel',CREP,(240,170,70),lambda x,y:toque(x,y+16,104))
tour(3,1,(150,170,60),(176,196,86),'CORNICHONS','ET AUTRES APPRENTIS','Croquants, un peu bruyants',CHEW,(110,14,14),lambda x,y:(main(x-80,y+20,90,(120,150,60)),main(x+90,y+20,84,(120,150,60))))
# ligne 2 : cereales (faces de 21 x 30)
def boite(c,fond,fond2,t1,t2,t3,pol,col,dess):
    x,y,_,_=case(c,2); rayons((x,y,x+512,y+512),fond,fond2,30); centre(d,t1,pol,(x+20,y+20,x+492,y+120),W,stroke_width=10,stroke_fill=(20,8,8)); centre(d,t2,pol,(x+40,y+122,x+472,y+196),col,stroke_width=8,stroke_fill=(20,8,8)); dess(x+256,y+330)
    for k in range(26): a=rs(k+c*50).uniform(0,6.28); q=rs(k+900+c*50).uniform(60,220); u,v=x+256+q*math.cos(a),y+420+q*.28*math.sin(a); d.ellipse([u-15,v-15,u+15,v+15],fill=(20,8,8)); d.ellipse([u-12,v-12,u+12,v+12],fill=col); d.ellipse([u-4,v-4,u+4,v+4],fill=(20,8,8))
    d.rectangle([x,y+472,x+512,y+512],fill=(20,8,8)); centre(d,t3,BAR,(x+20,y+476,x+492,y+508),W)
boite(0,(214,24,30),(240,60,40),'CROQUE-DOIGTS','LES CÉRÉALES QUI CRIENT','Un vrai doigt dans chaque paquet',BANG,(255,214,60),lambda x,y:main(x,y+10,130))
boite(1,(24,110,190),(50,144,220),'OS-NUTS','AVEC DE VRAIS MORCEAUX','Riche en calcium des autres',CHEW,(255,170,60),lambda x,y:(os_(x,y,290,.5),toque(x,y+30,96)))
boite(2,(110,40,150),(146,66,190),'CHEF-POPS','SOUFFLÉS AU HACHOIR','Le petit déjeuner du plus fort',BANG,(120,255,120),lambda x,y:toque(x,y+44,132))
boite(3,(30,130,70),(56,164,96),'MUESLI','DU CIMETIÈRE','Bio, puisque biodégradable',CREP,(255,230,140),lambda x,y:(os_(x-60,y,220,1.1),main(x+90,y+20,96)))
# ligne 3 : lait, farine, bouteille, moutarde piquante
def lait(c,col,t1,t2,t3,dess):
    x,y,_,_=case(c,3); d.rectangle([x,y,x+512,y+512],fill=W); d.rectangle([x,y,x+512,y+190],fill=col); [d.ellipse([x+k*86-30,y+150,x+k*86+70,y+232],fill=col) for k in range(-1,7)]; centre(d,t1,LOB,(x+30,y+24,x+482,y+170),W); dess(x+256,y+336); centre(d,t2,BAR,(x+30,y+420,x+482,y+458),col); centre(d,t3,BAR,(x+30,y+464,x+482,y+498),(40,30,30))
lait(0,(30,90,190),'LAIT DE BOUCHER','DEMI-ÉCRÉMÉ, TOUT ÉCRASÉ','Agiter le livreur avant ouverture',lambda x,y:toque(x,y,100)); lait(1,(196,30,40),'SANG ENTIER','GROUPE O, LONGUE CONSERVATION','Servir à température du corps',lambda x,y:main(x,y-4,92)); lait(2,(150,96,40),"FARINE D'OS",'TYPE 55, MOUTURE FINE','Tamisée par nos soins',lambda x,y:(os_(x,y-8,190,.4),os_(x,y-8,190,-.4)))
x,y,_,_=case(3,3); d.rectangle([x,y,x+512,y+512],fill=(232,220,186)); d.rectangle([x+14,y+14,x+498,y+498],outline=(120,20,20),width=8); centre(d,'CHÂTEAU',RYE,(x+50,y+40,x+462,y+110),(60,20,20)); centre(d,'HACHOIR',RYE,(x+34,y+112,x+478,y+220),(140,14,18)); toque(x+256,y+330,96); centre(d,'Grand cru saignant',LOB,(x+50,y+408,x+462,y+470),(60,20,20))
a=np.asarray(im,'f4')/255; us=norm01(fbm(2048,20,1.4)); a=a*(.72+.36*us[...,None]); a=np.where((fbm(2048,21,1.0)>2.35)[...,None],a*.4,a); sv('etiquettes',a)
# ---------------------------------------------------------------- ardoise du menu
im=Image.new('RGB',(1024,1280),(20,24,24)); d=ImageDraw.Draw(im); C1=(236,232,220); C2=(255,196,90); C3=(255,110,100)
centre(d,'MENU DU JOUR',PERM,(60,40,964,170),C2); d.line([80,190,944,184],fill=C1,width=5)
for k,(t,p) in enumerate((('Potage de commis','4'),('Terrine de client','7'),('Pare-choc grillé','12'),("Serveur en croûte",'19'),('Langue de critique','gratis'),('Café, addition, urgences','90'))):
    y0=230+k*118; f,b=fit(d,t,PERM,690,74); d.text((70,y0),t,font=f,fill=C1); f,b=fit(d,p,PERM,150,70); d.text((950-b[2],y0),p,font=f,fill=C3)
d.line([80,950,944,956],fill=C1,width=4); centre(d,'Le chef ne prend pas les plaintes.',PERM,(60,976,964,1060),C1); centre(d,'Il prend les bras.',PERM,(160,1070,864,1170),C3)
a=np.asarray(im,'f4')/255; q=fbm(1280,22,1.3)[:,:1024]; g=fbm(1280,23,.6)[:,:1024]; a=a*np.clip(.90+.12*g,.4,1.1)[...,None]+np.clip(q*.022+.02,0,1)[...,None]; sv('ardoise_menu',a)
