from common import *
from skimage.measure import marching_cubes
def cone(a,b,ra,rb=None): return('c',np.array(a,float),np.array(b,float),ra,ra if rb is None else rb)
def ell(c,r,R=None): return('e',np.array(c,float),np.array(r if hasattr(r,'__len__') else (r,)*3,float),None if R is None else np.array(R))
def rbox(c,h,r,R=None): return('b',np.array(c,float),np.array(h,float),r,None if R is None else np.array(R))
def tor(c,R,r,ax=2): return('t',np.array(c,float),R,r,ax)
def dist(P,s):
    k=s[0]
    if k=='c':
        ba=s[2]-s[1]; pa=P-s[1]; h=np.clip(pa@ba/max(ba@ba,1e-9),0,1); return np.linalg.norm(pa-h[...,None]*ba,axis=-1)-(s[3]+(s[4]-s[3])*h)
    if k=='e':
        q=P-s[1]; 
        if s[3] is not None: q=q@s[3]
        k0=np.linalg.norm(q/s[2],axis=-1); k1=np.linalg.norm(q/s[2]**2,axis=-1); return k0*(k0-1)/np.maximum(k1,1e-6)
    if k=='b':
        q=P-s[1]
        if s[4] is not None: q=q@s[4]
        q=np.abs(q)-(s[2]-s[3]); return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-s[3]
    if k=='t':
        q=P-s[1]; a=s[4]; o=[i for i in range(3) if i!=a]; d=np.hypot(q[...,o[0]],q[...,o[1]])-s[2]; return np.hypot(d,q[...,a])-s[3]
def bounds(s):
    k=s[0]
    if k=='c': r=max(s[3],s[4]); return np.minimum(s[1],s[2])-r,np.maximum(s[1],s[2])+r
    if k=='e': m=s[2] if s[3] is None else np.full(3,s[2].max()); return s[1]-m,s[1]+m
    if k=='b': m=s[2] if s[4] is None else np.full(3,np.linalg.norm(s[2])); return s[1]-m,s[1]+m
    m=np.full(3,s[2]+s[3]); m[s[4]]=s[3]; return s[1]-m,s[1]+m
def smin(a,b,k):
    if k<=0: return np.minimum(a,b)
    h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def mesh(add,sub=(),k=.03,ks=.02,vox=.014,clip=None,ratio=None,tris=None,bones=None):
    lo=np.min([bounds(s)[0] for s in add],0)-3*vox; hi=np.max([bounds(s)[1] for s in add],0)+3*vox
    n=np.ceil((hi-lo)/vox).astype(int)+1; ax=[lo[i]+np.arange(n[i])*vox for i in range(3)]
    P=np.stack(np.meshgrid(*ax,indexing='ij'),-1); D=None
    for s in add: d=dist(P,s); D=d if D is None else smin(D,d,k)
    for s in sub: D=-smin(-D,dist(P,s),ks)
    if clip: D=np.maximum(D,clip(P))
    v,f,_,_=marching_cubes(D,0,spacing=(vox,)*3); v=v+lo; f=f[:,::-1]
    me=bpy.data.meshes.new('s'); me.from_pydata(v.tolist(),[],f.tolist()); o=bpy.data.objects.new('s',me); bpy.context.collection.objects.link(o)
    r=ratio if ratio else (min(1,tris/len(f)) if tris else 1)
    if r<1: mod(o,'DECIMATE',ratio=r); apply(o)
    # orientation : normales vers l'exterieur
    me=o.data; V=np.array([x.co for x in me.vertices]); F=[list(p.vertices) for p in me.polygons]
    vol=sum(np.dot(V[a],np.cross(V[b],V[c])) for a,b,c in F)
    if vol<0: F=[t[::-1] for t in F]
    bpy.data.objects.remove(o); return V,F
