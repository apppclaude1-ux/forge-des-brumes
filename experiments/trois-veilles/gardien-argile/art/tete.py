"""Original 1:1 clay study. World Z up, face along -Y. No imported geometry.
Bone terminology: OpenStax Anatomy & Physiology 2e, §7.2 The Skull.
"""
import bpy
import math

def _material(name, color, rough=.82):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*color,1)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Roughness'].default_value=rough
    p.inputs['Specular IOR Level'].default_value=.20
    return m

# z, half width, anterior radius, posterior radius, section axis Y.
_SECTIONS=[
(1.502,.052,.045,.054,.009),(1.524,.054,.049,.057,.009),
(1.555,.056,.049,.057,.012),(1.592,.049,.043,.058,.015),
(1.624,.058,.030,.061,.014),(1.644,.064,.067,.068,.011),
(1.655,.073,.102,.069,.009),(1.674,.076,.110,.075,.007),
(1.697,.081,.112,.081,.005),(1.724,.094,.108,.088,.003),
(1.752,.098,.105,.094,.001),(1.780,.091,.102,.096,.001),
(1.802,.092,.110,.095,.001),(1.826,.094,.110,.090,.001),
(1.852,.092,.105,.085,.003),(1.875,.082,.092,.072,.005),
(1.897,.061,.074,.056,.008),(1.913,.040,.048,.036,.008),
(1.920,.027,.032,.024,.008),(1.924,.012,.014,.010,.008),(1.925,.003,.004,.004,.008)]

def _interp(z):
    p=_SECTIONS
    for i in range(len(p)-1):
        a,b=p[i],p[i+1]
        if z<=b[0]+1e-8:
            dz=b[0]-a[0]; t=min(1.,max(0.,(z-a[0])/dz)); q=p[max(i-1,0)]; r=p[min(i+2,len(p)-1)]
            return tuple((2*t**3-3*t*t+1)*a[j]+(t**3-2*t*t+t)*(b[j]-q[j])*dz/(b[0]-q[0])+(-2*t**3+3*t*t)*b[j]+(t**3-t*t)*(r[j]-a[j])*dz/(r[0]-a[0]) for j in range(1,5))
    return p[-1][1:]

def _g(x,z,cx,cz,sx,sz):
    return math.exp(-((x-cx)/sx)**2-((z-cz)/sz)**2)

def _face(x,z):
    a=abs(x)
    f=0.
    # Frontal eminences, supraorbital rim, glabella and temples
    f+=.006*_g(a,z,.036,1.846,.044,.035)
    f+=.014*_g(a,z,.038,1.802-.18*max(0,a-.038),.032,.010)
    f+=.010*_g(x,z,0,1.798,.018,.018)
    f-=.008*_g(a,z,.081,1.801,.013,.024)
    # Orbital cavity, malar shelf and the hollow below it.
    f-=.007*_g(a,z,.040,1.783,.022,.010)
    t=(a-.040)/.0135
    h=max(0,1-t*t)
    axis=1.7841+.0017*t
    top=axis+.00370*h**.72
    bottom=axis-.0024*h**.73
    g=lambda mu,sd: math.exp(-((z-mu)/sd)**2)
    if abs(t)<1:
        f-=.0097*h**.69*g(axis,.0022)
        f+=.0040*h**.48*g(top+.0006,.0023)+.0023*h**.58*g(bottom-.0009,.0019)
    f+=.0023*_g(a,z,.035,1.789,.018,.006)
    f-=.0021*_g(a,z,.044,1.793,.018,.0027)
    f+=.012*_g(a,z,.056,1.757,.032,.014)
    f-=.014*_g(a,z,.064,1.711,.024,.021)
    # Nasal dorsum widens inferiorly; tip, alae, columella and small folds.
    f+=.025*_g(x,z,0,1.766,.012,.029)
    f+=.023*_g(x,z,0,1.743,.013,.010)
    f+=.014*_g(a,z,.014,1.736,.007,.0065)
    f+=.009*_g(x,z,0,1.733,.005,.006)
    f-=.008*_g(a,z,.010,1.733,.004,.0028)
    f-=.005*_g(a,z,.022,1.729,.004,.009)
    # Buccal and lip form; a continuous asymmetric, slightly bowed seam.
    f+=.009*_g(x,z,0,1.709,.032,.017)
    f+=.0026*_g(a,z,.005,1.716,.0035,.009)
    f-=.0023*_g(x,z,0,1.717,.0035,.009)
    lip=1.697+.0021*math.exp(-((a-.008)/.006)**2)-.0018*(a/.030)**2+.0013*x/.030
    f+=.007*_g(x,z,0,lip+.0045,.025,.0045)
    f+=.008*_g(x,z,0,lip-.0054,.023,.0048)
    f-=.0038*_g(x,z,0,lip,.026,.00160)
    f-=.004*_g(a,z,.028,lip,.0045,.004)
    f-=.005*_g(x,z,0,1.678,.029,.0055)
    f+=.010*_g(x,z,0,1.663,.035,.012)
    f+=.004*_g(a,z,.071,1.668,.017,.017)
    return f

def _mesh(name,verts,faces,mat,coll):
    m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update()
    o=bpy.data.objects.new(name,m);coll.objects.link(o);o.data.materials.append(mat)
    for p in m.polygons:p.use_smooth=True
    return o

def _ball(name,center,scale,mat,coll):
    X,Y,Z=center; a,b,c=scale; V=[];F=[];n=40;nr=26
    for row in range(1,nr):
        phi=math.pi*row/nr
        for j in range(n):
            t=2*math.pi*j/n; V.append((X+a*math.sin(phi)*math.cos(t),Y+b*math.sin(phi)*math.sin(t),Z+c*math.cos(phi)))
    for i in range(nr-2):
        for j in range(n):
            k=(j+1)%n; F.append((i*n+j,(i+1)*n+j,(i+1)*n+k,i*n+k))
    V.extend([(X,Y,Z+c),(X,Y,Z-c)])
    for j in range(n):
        k=(j+1)%n;F.extend([(len(V)-2,j,k),(len(V)-1,(nr-2)*n+k,(nr-2)*n+j)])
    return _mesh(name,V,F,mat,coll)

def _eye(side,orb,coll):
    # Matte globe buried behind the orbital shelf; molded lids are part of the face.
    X=side*.040; Z=1.7838+(.0008 if side>0 else 0); Y=-.0708
    R=.0118
    return [_ball('HEAD_Globe_'+str(side),(X,Y,Z),(R,R,R),orb,coll)]


def _ear(side,clay,coll):
    # Raised helix and triangular antihelix, recessed concha and tragus on a single surface.
    V=[];F=[];n=88; nr=29
    for row in range(nr+1):
        r=.0003+.9997*row/nr
        for j in range(n):
            t=2*math.pi*j/n; u=r*math.cos(t);v=r*math.sin(t)
            z=1.752+v*.028; y=.016+u*.013+v*.009
            bump=.007*math.exp(-((r-.78)/.12)**2)*(.72+.28*v)
            fold=.006*_g(u,v,.16,.12,.17,.55)+.004*_g(u,v,.32,.41,.19,.21)
            tragus=.010*_g(u,v,-.59,-.19,.17,.23)
            x=.084+.015*(1-r*r)+bump+fold+tragus-.008*_g(u,v,-.21,-.19,.35,.40)
            V.append((side*x,y,z))
    for i in range(nr):
        for j in range(n):
            k=(j+1)%n;c=(i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j)
            F.append(c if side>0 else c[::-1])
    o=_mesh('HEAD_Oreille_'+str(side),V,F,clay,coll)
    so=o.modifiers.new('Épaisseur anatomique','SOLIDIFY');so.thickness=.003
    return o

def build_head():
    coll=bpy.data.collections.new('HEAD_Argile');bpy.context.scene.collection.children.link(coll)
    clay=_material('HEAD_Terre_sienne',(.34,.21,.148))
    globe=_material('HEAD_Argile_orbites',(.28,.164,.112),.92)
    V=[];F=[];n=240; nr=280
    for i in range(nr+1):
        z=1.502+(1.925-1.502)*i/nr
        w,fr,bo,Y=_interp(z)
        for t in range(n):
            theta=t*2*math.pi/n; x=w*math.sin(theta); c=math.cos(theta)
            y=Y-(fr if c>0 else bo)*c
            if c>0:
                y-=_face(x,z)*c**.55
                # Sternocleidomastoids from mastoid downward medially.
                yc=.025+.16*(z-1.55)
                y-=.006*math.exp(-((abs(x)-yc)/.008)**2-((z-1.57)/.071)**4)*c
            V.append((x,y,z))
    for i in range(nr):
        for j in range(n):
            jn=(j+1)%n;F.append((i*n+j,i*n+jn,(i+1)*n+jn,(i+1)*n+j))
    F.append(tuple(range(n-1,-1,-1)));F.append(tuple(nr*n+j for j in range(n)))
    out=[_mesh('HEAD_Anatomie',V,F,clay,coll)]
    for s in [-1,1]:
        out.extend(_eye(s,globe,coll));out.append(_ear(s,clay,coll))
    return out
