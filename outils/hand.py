import sys,os; sys.path.insert(0,os.path.dirname(__file__))
from sdf import *
# main droite gantee, semi-fermee ; doigts vers +y (avant), paume vers le bas
reset(); b=MB()
A=[ell((0,0,0),(.042,.050,.020)),cone((0,-.05,0),(0,-.10,0),.030,.034)]
for i in range(4):
    x=-.030+.020*i; L=[.9,1.05,1.0,.8][i]; A+=[cone((x,.045,.004),(x*1.05,.045+.034*L,-.004),.0125,.0118),cone((x*1.05,.045+.034*L,-.004),(x*1.05,.045+.045*L,-.036),.0118,.0108),cone((x*1.05,.045+.045*L,-.036),(x*1.02,.045+.022*L,-.055),.0108,.0095)]
A+=[cone((-.036,-.015,-.002),(-.062,.020,-.014),.0145,.0125),cone((-.062,.020,-.014),(-.052,.050,-.030),.0125,.0105)]
v,f=mesh(A,k=.010,vox=.0042,tris=2600); b.add(v,f,'white'); b.lathe([(.034,-.105),(.046,-.112),(.050,-.150),(.044,-.152)],'red',20,'Y'); b.sph((0,-.02,.021),.007,'red',8); b.lathe([(.0445,-.1515),(.030,-.158),(.001,-.156)],'gore',20,'Y'); b.sph((.004,-.154,.002),.013,'bone',10) # poignet tranche, os apparent
o=b.obj('main'); autosmooth(o,60); export(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../jeu/assets/props/main.glb'))
render(APERCU+'/hand.png',cam=(float(os.environ.get('CX','.25')),float(os.environ.get('CY','.32')),.28),tgt=(0,-.05,-.02),res=(400,300),samples=8,lens=50)
