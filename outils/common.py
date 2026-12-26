import bpy, bmesh, math, tempfile, numpy as np
from mathutils import Vector, Matrix
APERCU=tempfile.gettempdir() # images de controle
MATS={ # apercu Blender uniquement ; le jeu remplace par nom
'paint':(.5,.02,.02,.6,.3),'paint2':(.02,.02,.02,.5,.3),'glass':(.05,.08,.1,0,.05),'chrome':(.8,.8,.8,1,.1),
'dark':(.02,.02,.02,0,.6),'metal':(.35,.35,.38,1,.35),'rust':(.25,.1,.05,.5,.8),'headlight':(1,.95,.8,0,.1),
'taillight':(1,.02,.02,0,.2),'neon':(.1,1,.9,0,.3),'neon2':(1,.1,.7,0,.3),'leather':(.12,.02,.02,0,.5),'gauge':(.9,.9,.8,0,.4),
'rubber':(.03,.03,.03,0,.85),'bone':(.85,.8,.65,0,.5),'gore':(.35,.0,.0,0,.2),'wood':(.35,.2,.1,0,.8),'white':(.85,.85,.82,0,.5),
'red':(.7,.03,.03,0,.5),'yellow':(.9,.6,.05,0,.5),'blue':(.05,.15,.6,0,.5),'bulb':(1,.8,.4,0,.3),'concrete':(.4,.4,.4,0,.9),
'skin':(.8,.55,.45,0,.6),'canvas_r':(.6,.03,.03,0,.8),'canvas_w':(.85,.8,.7,0,.8),'black':(.0,.0,.0,0,.9),'gold':(.9,.6,.2,1,.25),'green':(.05,.35,.1,0,.6),'pink':(.9,.25,.5,0,.6)}
def mat(n):
    m=bpy.data.materials.get(n)
    if m: return m
    m=bpy.data.materials.new(n); m.use_nodes=True
    c=MATS[n]; b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value=(*c[:3],1); b.inputs['Metallic'].default_value=c[3]; b.inputs['Roughness'].default_value=c[4]
    if n in('neon','neon2','bulb','headlight','taillight'):
        b.inputs['Emission Color'].default_value=(*c[:3],1); b.inputs['Emission Strength'].default_value=2
    m.use_backface_culling=False
    return m
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
class MB:
    """accumulateur de geometrie"""
    def __init__(s): s.v=[];s.f=[];s.m=[];s.sm=[];s.names=[]
    def mi(s,n):
        if n not in s.names: s.names.append(n)
        return s.names.index(n)
    def add(s,vs,fs,m,smooth=True,M=None):
        o=len(s.v)
        for v in vs:
            v=Vector(v); s.v.append(tuple(M@v if M else v))
        k=s.mi(m) if isinstance(m,str) else None
        for i,f in enumerate(fs):
            s.f.append([a+o for a in f]); s.m.append(k if k is not None else s.mi(m[i])); s.sm.append(smooth)
    def box(s,c,d,m,R=None,bev=0,M=None):
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts: v.co=Vector((v.co.x*d[0],v.co.y*d[1],v.co.z*d[2]))
        if bev: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=min(bev,min(d)*.45),segments=2,profile=.5,affect='EDGES')
        T=Matrix.Translation(c)@(R.to_4x4() if R else Matrix())
        if M: T=M@T
        s.bm(bm,m,T,smooth=False)
    def bm(s,bm,m,T=None,smooth=True):
        bm.verts.index_update(); s.add([v.co for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces],m,smooth,T); bm.free()
    def cyl(s,a,b,r,m,r2=None,n=16,caps=True,smooth=True):
        a=Vector(a);b=Vector(b);r2=r if r2 is None else r2
        z=(b-a).normalized(); x=z.orthogonal().normalized(); y=z.cross(x)
        vs=[];fs=[]
        for p,rr in((a,r),(b,r2)):
            for i in range(n):
                t=2*math.pi*i/n; vs.append(p+(x*math.cos(t)+y*math.sin(t))*rr)
        for i in range(n): fs.append([i,(i+1)%n,n+(i+1)%n,n+i])
        s.add(vs,fs,m,smooth)
        if caps:
            s.add(vs[:n],[list(range(n))[::-1]],m,False)
            if r2>1e-4: s.add(vs[n:],[list(range(n))],m,False)
    def tube(s,pts,r,m,n=8,closed=False,caps=True):
        P=[Vector(p) for p in pts]; k=len(P); vs=[];fs=[]
        up=None
        for i,p in enumerate(P):
            t=((P[(i+1)%k] if closed or i<k-1 else p)-(P[i-1] if closed or i>0 else p)).normalized()
            x=t.orthogonal().normalized() if up is None else (up-t*up.dot(t)).normalized()
            up=x; y=t.cross(x)
            rr=r[i] if hasattr(r,'__len__') else r
            for j in range(n):
                a=2*math.pi*j/n; vs.append(p+(x*math.cos(a)+y*math.sin(a))*rr)
        for i in range(k if closed else k-1):
            for j in range(n):
                a=i*n+j;b=i*n+(j+1)%n;c=((i+1)%k)*n+(j+1)%n;d=((i+1)%k)*n+j; fs.append([a,b,c,d])
        if caps and not closed: fs+= [list(range(n))[::-1],[(k-1)*n+j for j in range(n)]]
        s.add(vs,fs,m)
    def lathe(s,prof,m,n=32,axis='Z',c=(0,0,0),arc=1.0,smooth=True):
        """prof=[(r,h)] ; m str ou liste par segment"""
        vs=[];fs=[];mm=[];k=len(prof);nn=n if arc==1 else n+1
        for i in range(nn):
            t=2*math.pi*arc*i/n
            for r,h in prof:
                x,y=r*math.cos(t),r*math.sin(t)
                vs.append({'Z':(x,y,h),'X':(h,x,y),'Y':(y,h,x)}[axis])
        for i in range(n):
            for j in range(k-1):
                a=i*k+j;b=((i+1)%nn)*k+j; fs.append([a,b,b+1,a+1]); mm.append(m if isinstance(m,str) else m[j])
        s.add([Vector(v)+Vector(c) for v in vs],fs,mm,smooth)
    def sph(s,c,r,m,n=16,R=None):
        r=r if hasattr(r,'__len__') else (r,r,r)
        bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=n,v_segments=max(6,n//2),radius=1)
        s.bm(bm,m,Matrix.Translation(c)@(R.to_4x4() if R else Matrix())@Matrix.Diagonal((*r,1)))
    def obj(s,name,bevel=0,weld=False,recalc=True):
        me=bpy.data.meshes.new(name); me.from_pydata(s.v,[],s.f); 
        for n in s.names: me.materials.append(mat(n))
        me.polygons.foreach_set('material_index',s.m); me.polygons.foreach_set('use_smooth',s.sm); me.update()
        o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
        bm=bmesh.new(); bm.from_mesh(me)
        if weld: bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0005)
        bmesh.ops.dissolve_degenerate(bm,dist=1e-5,edges=bm.edges)
        if recalc: bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        bm.to_mesh(me); bm.free()
        return o
def mod(o,t,**k):
    m=o.modifiers.new(t,t)
    for a,b in k.items(): setattr(m,a,b)
    return m
def apply(o):
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=me; return o
def autosmooth(o,deg=35):
    me=o.data
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(deg))
def rot(ax,deg): return Matrix.Rotation(math.radians(deg),3,ax)
def export(path,objs=None):
    if objs is not None:
        for o in bpy.context.scene.objects: o.select_set(o in objs)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=objs is not None,export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_vertex_color='ACTIVE',export_all_vertex_colors=True)
def render(path,cam=(5,6,2.6),tgt=(0,0,.6),lens=45,res=(960,540),samples=24):
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=samples; sc.cycles.use_denoising=True; sc.render.resolution_x,sc.render.resolution_y=res
    if not sc.world:
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
        bg=next(x for x in w.node_tree.nodes if x.type=='BACKGROUND'); bg.inputs[0].default_value=(.5,.55,.65,1); bg.inputs[1].default_value=.7
        for p,e in(((4,3,6),500),((-6,2,4),400),((0,-7,5),400)):
            l=bpy.data.lights.new('a','AREA'); l.energy=e; l.size=3; lo=bpy.data.objects.new('a',l); lo.location=p; lo.rotation_euler=(-Vector(p)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(lo)
    c=bpy.data.cameras.new('c'); c.lens=lens; co=bpy.data.objects.new('c',c); co.location=cam; co.rotation_euler=(Vector(tgt)-Vector(cam)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(co); sc.camera=co
    sc.render.filepath=path; bpy.ops.render.render(write_still=True); bpy.data.objects.remove(co)
