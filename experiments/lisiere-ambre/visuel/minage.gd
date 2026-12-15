extends Node3D
## Diorama de direction artistique : aucune boucle de jeu ni interface simulée.
const OREE=preload("res://art/oree.glb")
const TREE=preload("res://art/arbre-miel.glb")
const CAM_SIZE=20.0
const RIGHT=Vector3(.945,0,-.327)
const DEPTH=Vector3(.327,0,.945)
const STONE=["#465d79","#586d86","#657f98","#809bad","#344963","#4a6682"]
const GRASS=preload("res://visuel/clairiere.gdshader")
const GLASS=preload("res://visuel/vignette.gdshader")
const SCULPT=preload("res://visuel/roches/amas-sculpte.glb")
const LIT_GROUND=preload("res://visuel/roches/clairiere_eclairee.gdshader")
var rng:=RandomNumberGenerator.new()
var clock:=0.0
var cam:Camera3D
var protagonist:Node3D
var wrist:Node3D
var arc:Node3D
var sparks:Array[Node3D]=[]
var smoke:Array[MeshInstance3D]=[]
var smoke_materials:Array[StandardMaterial3D]=[]
var ink:=Color("#132d40")
var art:=Node3D.new()
var mats:Dictionary={}
var still:=false
var audit_before:=false
var root_pos:Vector3

func p(u:float,v:float,h:=0.0)->Vector3:return RIGHT*u+DEPTH*v+Vector3.UP*h

func mat(col:Color,unlit:=false)->StandardMaterial3D:
	var key:=str(col)+str(unlit)
	if not mats.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=col;m.roughness=.92
		if unlit:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if col.a<.999:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mats[key]=m
	return mats[key]

func put(mesh:Mesh,pos:Vector3,material:Material=null,parent:Node3D=art)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	if material:n.material_override=material
	parent.add_child(n);n.position=pos;return n

func blob(pos:Vector3,sz:Vector3,col:Color,unlit:=false)->MeshInstance3D:
	var s:=SphereMesh.new();s.radial_segments=9;s.rings=5;s.height=2;s.radius=1
	var n:=put(s,pos,mat(col,unlit));n.scale=sz;return n

func _ready()->void:
	rng.seed=45123;add_child(art)
	if OS.has_feature("web"):
		still=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('still')",true))
		audit_before=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('avant')",true))
	else:
		audit_before=OS.get_cmdline_user_args().has("--avant")
	cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=CAM_SIZE
	cam.keep_aspect=Camera3D.KEEP_HEIGHT;cam.far=80;add_child(cam)
	var aim:=p(.0,.0,.58)
	cam.position=aim+p(0,14.4,15.2);cam.look_at(aim);cam.current=true
	light()
	land()
	terrace()
	dress()
	kiln(2.62,-.54,1.10)
	kiln(3.55,-2.33,.63)
	if audit_before:
		for r in [[-.94,-2.30,1.03,1.05],[-1.88,-1.56,1.23,.90],[.06,-2.97,.93,.95],[.94,-1.98,.70,.87],[-.60,-.82,.81,.76],[-2.64,-2.69,.55,.72]]:
			rock(r[0],r[1],r[2],r[3])
	else:
		sculpted_cluster()
	protagonist=OREE.instantiate();art.add_child(protagonist);root_pos=p(-.56,.54,.02)
	protagonist.position=root_pos;protagonist.rotation.y=2.62
	wrist=protagonist.find_child("BrasOutil",true,false)
	shade(-.51,.60,.77,.60,.56)
	arc=Node3D.new();art.add_child(arc)
	crescent()
	for i in 9:
		var s:=blob(p(0,0),Vector3.ONE*.085,Color("#ffd982"),true);s.rotation.z=.4;sparks.append(s)
	var canvas:=CanvasLayer.new();add_child(canvas)
	var grad:=ColorRect.new();canvas.add_child(grad);grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);grad.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var sm:=ShaderMaterial.new();sm.shader=GLASS;grad.material=sm
	pose(.53)
	if OS.has_feature("web"):JavaScriptBridge.eval("window.minageReady=true;")

func light()->void:
	var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#123549")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#b8d5ff");e.ambient_light_energy=.68
	var w:=WorldEnvironment.new();w.environment=e;add_child(w)
	var sun:=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-51,-55,0)
	sun.light_energy=.78;sun.light_color=Color("#e5f5ff");sun.shadow_enabled=not audit_before
	if not audit_before:
		sun.rotation_degrees=Vector3(-52,-53,0)
		sun.light_color=Color("#eff2ef");sun.light_energy=.66;sun.light_specular=.18
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance=24.0
		sun.shadow_bias=.060;sun.shadow_normal_bias=.55
		sun.shadow_blur=1.55;sun.shadow_opacity=.85
	var bounce:=DirectionalLight3D.new();add_child(bounce);bounce.rotation_degrees=Vector3(-37,112,0)
	bounce.light_color=Color("#7af3ce");bounce.light_energy=.15

func land()->void:
	var plane:=PlaneMesh.new();plane.size=Vector2(70,70)
	var m:=ShaderMaterial.new();m.shader=GRASS if audit_before else LIT_GROUND
	var floor_plane:=put(plane,p(0,0,-.015),m);floor_plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func shade(u:float,v:float,sx:float,sz:float,strength:float,sy:=.0)->void:
	var plane:=PlaneMesh.new();plane.size=Vector2(2,2)
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
		render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
		uniform float strength=.5;
		void fragment(){float d=length((UV-.5)*2.);ALBEDO=vec3(.014,.055,.064);ALPHA=strength*(1.-smoothstep(.17,1.,d));}"""
	var m:=ShaderMaterial.new();m.shader=sh;m.set_shader_parameter("strength",strength)
	var n:=put(plane,p(u,v,.012+sy),m);n.scale=Vector3(sx,1,sz);n.rotation.y=.333;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func ring_mesh(sides:int,loops:Array,face_colors:Array,seed:=0)->ArrayMesh:
	# Biseaux et facettes formés par les profils, pas par une texture d'image.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rr:=RandomNumberGenerator.new();rr.seed=417+seed
	var pts:Array=[]
	var jit:Array=[]
	for i in sides:jit.append(rr.randf_range(.85,1.13))
	for l in loops:
		var row:Array[Vector3]=[]
		for i in sides:
			var a:=TAU*i/sides
			var x:float=cos(a)*l[0]*jit[i]+l[3];var z:float=sin(a)*l[1]*jit[i]+l[4]
			row.append(Vector3(x,l[2],z))
		pts.append(row)
	for j in range(pts.size()-1):
		for i in sides:
			var k:=(i+1)%sides
			var c:Color=face_colors[j].lightened(.10*sin(i*2.7+seed))
			for pt in [pts[j][i],pts[j+1][k],pts[j+1][i],pts[j][i],pts[j][k],pts[j+1][k]]:
				st.set_color(c);st.add_vertex(pt)
	var j:=pts.size()-1
	for i in range(1,sides-1):
		for pt in [pts[j][0],pts[j][i],pts[j][i+1]]:
			st.set_color(face_colors.back());st.add_vertex(pt)
	st.generate_normals()
	return st.commit()

func facets(mesh:Mesh,pos:Vector3,angle:=0.0)->MeshInstance3D:
	var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.roughness=1
	var n:=put(mesh,pos,m);n.rotation.y=angle
	return n

func rock(u:float,v:float,r:float,h:float)->void:
	shade(u+.21,v+.13,r*1.52,r*1.19,.51)
	var ro:=ring_mesh(7,[[r*.67,r*.61,.02,0,0],[r*.98,r*.80,h*.24,0,0],[r*.92,r*.74,h*.67,-r*.04,r*.05],[r*.54,r*.52,h,-r*.12,r*.07]], [Color(STONE[0]),Color(STONE[1]),Color(STONE[2]),Color(STONE[3])],int((u+6.)*37))
	var body:=facets(ro,p(u,v),rng.randf_range(-.55,.55))
	var rim:=StandardMaterial3D.new();rim.albedo_color=ink;rim.cull_mode=BaseMaterial3D.CULL_FRONT;rim.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var out:=put(ro,Vector3(0,-.02,0),rim,body);out.scale=Vector3(1.055,1.036,1.055)
	# Quelques éclats couleur verre sur les arêtes exposées.
	if r>.85:
		for i in 2:
			var m:=ring_mesh(5,[[.064,.06,.02,0,0],[.09,.07,.15,0,0],[.01,.01,.27,.03,0]],[Color("#329ea6"),Color("#63c0bb"),Color("#9de8d4")],i+4)
			var n:=facets(m,p(u-r*.20+i*.2,v+.26,h*.80),-.33)
			n.rotation.z=.36+i*.1

func sculpted_cluster()->void:
	var stone:Node3D=SCULPT.instantiate()
	art.add_child(stone)
	for r in [[-.94,-2.30,1.04],[-1.92,-1.56,1.22],[.04,-3.02,1.02],[.96,-2.01,.71],[-.56,-.88,.75],[-2.65,-2.68,.56]]:
		shade(r[0]+.10,r[1]+.09,r[2]*1.18,r[2]*.94,.26)
	# Filets rares et localisés pour que le minéral reste bleu, pas phosphorescent.
	for i in 5:
		var u:float=-1.98+i*.11
		var m:=ring_mesh(5,[[.048,.042,.0,0,0],[.056,.045,.072,0,0],[.006,.007,.13,.024,0]],[Color("#308285"),Color("#57aaa9"),Color("#8ac6bb")],i+4)
		var n:=facets(m,p(u,-1.40+.072*sin(i*.88),.95),.43)
		n.rotation.z=.27+i*.09

func terrace()->void:
	var coords=[[-8.,-6.40],[-4.8,-6.32],[-3.4,-5.56],[-1.1,-5.90],[.62,-5.00],[2.5,-5.11],[4.5,-6.07],[8.,-5.62]]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(coords.size()-1):
		var a:Array=coords[i];var b:Array=coords[i+1]
		var col:=Color("#233b58").lerp(Color("#3a5b74"),.22+.22*float(i%3))
		for q in [p(a[0],a[1],.0),p(b[0],b[1],.0),p(b[0],b[1]-.25,1.90),p(a[0],a[1],.0),p(b[0],b[1]-.25,1.90),p(a[0],a[1]-.25,1.90)]:
			st.set_color(col);st.add_vertex(q)
		for q in [p(a[0],a[1]-.25,1.90),p(b[0],b[1]-.25,1.90),p(b[0],b[1]-10,1.90),p(a[0],a[1]-.25,1.90),p(b[0],b[1]-10,1.90),p(a[0],a[1]-10,1.90)]:
			st.set_color(Color("#235c57"));st.add_vertex(q)
		var bar:=BoxMesh.new();bar.size=Vector3(Vector2(a[0],a[1]).distance_to(Vector2(b[0],b[1])),.11,.16)
		var n:=put(bar,p((a[0]+b[0])*.5,(a[1]+b[1])*.5-.24,1.92),mat(Color("#516c7c")))
		var d:=p(b[0]-a[0],b[1]-a[1]);n.rotation.y=-atan2(d.z,d.x)
		for k in range(2):
			var t:float=.30+.33*k+.12*sin(i*1.3+k*2.2);var f:float=.26+.15*cos(i+k*.7)
			var u:float=lerpf(a[0],b[0],t);var z:float=lerpf(a[1],b[1],t)
			var vein:=BoxMesh.new();vein.size=Vector3(bar.size.x*f,.031,.028)
			var w:=put(vein,p(u,z-.15+.072*k,1.27-.44*k),mat(Color("#52718a"),true));w.rotation.y=n.rotation.y

	st.generate_normals();facets(st.commit(),Vector3.ZERO)
	for i in 12:
		var x:=rng.randf_range(-4.4,4.2)
		var v:=rng.randf_range(-11.0,-7.2)
		if i<4:
			var t:Node3D=TREE.instantiate();art.add_child(t);t.position=p(x,v,1.90);t.scale=Vector3.ONE*rng.randf_range(.50,.75)
			shade(x+.19,v+.22,1.08,.79,.63,1.90)
		else:
			var n:=blob(p(x,v,1.97),Vector3(.16,.09,.21),Color("#64877d"));n.rotation.y=rng.randf()*TAU
			shade(x+.05,v+.05,.25,.24,.34,1.90)

	# La crête est un second sol : joints, passages et ombres ancrent les volumes.
	for i in 37:
		var x:float=-4.80+i*.27
		var v:float=-8.55+sin(x*.55)*.76+rng.randf_range(-.44,.44)
		var a:float=rng.randf_range(.17,.30)
		var b:=ring_mesh(6,[[a,a*.80,0.,0,0],[a,a*.80,.045,0,0],[a*.89,a*.71,.052,0,0]],[Color("#315f5b"),Color("#3a6e64"),Color("#4c7f72")],i)
		facets(b,p(x,v,1.91),rng.randf()*TAU)
	for i in 16:
		var x:float=rng.randf_range(-5.0,5.0)
		var v:float=rng.randf_range(-11.2,-6.8)
		var tone:=Color("#1a594d").lerp(Color("#4b8c5a"),rng.randf())
		for j in 3:
			var size:float=.15+rng.randf()*.16
			blob(p(x+(j-1)*.15,v+.15*cos(j*2.7),1.96),Vector3(size,size*.69,size*.86),tone)
		shade(x+.06,v+.04,.39,.30,.40,1.90)
func dress()->void:
	for i in 68:
		var v:float=rng.randf_range(-.8,11.)
		var u:float=3.12-.48*v+sin(v*.5)*.49+rng.randf_range(-.88,.88)
		var size:float=rng.randf_range(.17,.39)
		var n:=facets(ring_mesh(6,[[size*.92,size*.82,.0,0,0],[size,size*.75,.04,0,0],[size*.83,size*.71,.067,0,0]], [Color("#356f69"),Color("#477f78"),Color("#559585")],i),p(u,v),rng.randf()*TAU)
		n.scale.z=.72
	for i in 33:
		var u:=rng.randf_range(-4.9,4.9);var v:=rng.randf_range(-5.1,10.5)
		if absf(u)<1.9 and absf(v)<4.0:continue
		if absf(u-(3.12-.48*v))<.8:continue
		var col:=Color("#167a54").lerp(Color("#65bb74"),rng.randf()*.65)
		for j in range(3+i%3):
			var n:=blob(p(u+rng.randf_range(-.19,.19),v+rng.randf_range(-.21,.23),.10),Vector3(.061,.18+rng.randf()*.14,.065),col)
			n.rotation.z=rng.randf_range(-.54,.56)
		if i%6==0:
			blob(p(u+.13,v+.14,.26),Vector3(.073,.055,.077),Color("#e3dcb9"),true)
	for i in 4:
		var u:=(-4.10 if i<2 else 4.65)+rng.randf_range(-.5,.4)
		var v:=(-3.64+i*.91 if i<2 else 5.85+(i-2)*1.22)
		var s:=rng.randf_range(.49,.69)
		var b:=ring_mesh(8,[[s*.6,s*.68,.03,0,0],[s,s*.81,s*.46,0,0],[s*.75,s*.75,s*.98,0,0],[s*.36,s*.41,s*1.3,0,0]],[Color("#21554e"),Color("#297c5a"),Color("#48a469"),Color("#69bc76")],i*32)
		facets(b,p(u,v),.5+i);shade(u+.18,v+.19,s*1.6,s*1.55,.34)

func block(u:float,v:float,h:float,size:Vector3,col:Color)->void:
	var b:=BoxMesh.new();b.size=size
	var n:=put(b,p(u,v,h),mat(col));n.rotation.y=.333

func kiln(u:float,v:float,s:float)->void:
	shade(u+.31,v+.33,1.65*s,1.4*s,.72)
	var a:=ring_mesh(8,[[1.04*s,.88*s,.02,0,0],[1.08*s,.93*s,.12*s,0,0],[.90*s,.80*s,.25*s,0,0],[.73*s,.65*s,.94*s,0,0],[.76*s,.66*s,1.05*s,0,0],[.56*s,.52*s,1.20*s,0,0],[.46*s,.46*s,1.72*s,0,0],[.56*s,.52*s,1.79*s,0,0],[.56*s,.52*s,1.93*s,0,0]], [Color("#20374e"),Color("#58708b"),Color("#425874"),Color("#688696"),Color("#33485f"),Color("#48617a"),Color("#222e45"),Color("#678493"),Color("#3a4850")],6)
	facets(a,p(u,v),.333)
	block(u,v+.55*s,.48*s,Vector3(.86,.64,.19)*s,Color("#172739"))
	block(u,v+.66*s,.50*s,Vector3(.65,.44,.038)*s,Color("#a95a43"))
	block(u,v+.69*s,.47*s,Vector3(.44,.26,.041)*s,Color("#f39958"))
	for i in 3:
		block(u+(i-1)*.18*s,v+.73*s,.50*s,Vector3(.035,.38,.050)*s,Color("#583b42"))
	block(u,v+.69*s,.78*s,Vector3(.92,.10,.27)*s,Color("#779197"))
	if s>.80:
		# Trouée latérale et tablier d'atelier, teinte chaude réservée au foyer.
		block(u-.64*s,v+.34*s,.27*s,Vector3(.70,.40,.65)*s,Color("#334857"))
		block(u-.68*s,v+.48*s,.49*s,Vector3(.76,.11,.69)*s,Color("#637a84"))
		block(u-.46*s,v+.47*s,.59*s,Vector3(.50,.085,.23)*s,Color("#283b47"))
		for i in range(3):
			block(u+(.49+.12*i)*s,v+.38*s,.35*s,Vector3(.095,.54,.12)*s,Color("#ba8061"))

	block(u,v,1.95*s,Vector3(.43,.025,.40)*s,Color("#201e2a"))
	var ember:=blob(p(u,v,1.97*s),Vector3(.16,.03,.13)*s,Color("#ffb44d"),true)
	var color_glow:=Color("#ffcf76")
	var light_node:=OmniLight3D.new();art.add_child(light_node);light_node.position=ember.position+Vector3.UP*.15
	light_node.light_color=color_glow;light_node.omni_range=2.3*s;light_node.light_energy=.53
	for i in 6:
		var node:=blob(p(u,v,1.92*s),Vector3.ONE*.20*s,Color("#718299"),true)
		var m:=StandardMaterial3D.new();m.albedo_color=Color("#40536736");m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		node.material_override=m;node.set_meta("origin",node.position);node.set_meta("scale",s)
		smoke.append(node);smoke_materials.append(m)

func crescent()->void:
	var sm:=SurfaceTool.new();sm.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slices:=28
	for i in slices:
		var k:=[float(i)/slices,float(i+1)/slices]
		var row:Array[Vector3]=[]
		for f in k:
			var a:float=-.92+1.77*f
			var wide:float=.43*pow(sin(PI*f),.76)+.016
			var d:=p(cos(a),sin(a))
			row.append(d*1.45+Vector3.UP*(.60+.25*f));row.append(d*(1.45-wide)+Vector3.UP*(.66+.25*f))
		for j in [0,1,2,2,1,3]:sm.add_vertex(row[j])
	sm.generate_normals()
	var warm:=StandardMaterial3D.new();warm.albedo_color=Color("#faffed");warm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;warm.cull_mode=BaseMaterial3D.CULL_DISABLED
	put(sm.commit(),Vector3.ZERO,warm,arc)
	var gold:=put(sm.commit(),Vector3(0,-.12,0),mat(Color("#ffc473"),true),arc);gold.scale=Vector3(.90,.77,.90);gold.rotation.y=-.11
	(gold.material_override as StandardMaterial3D).cull_mode=BaseMaterial3D.CULL_DISABLED

func pose(t:float)->void:
	var elapsed:=fposmod(t,4.0)
	var hit:=elapsed>.36 and elapsed<.83
	protagonist.position=root_pos+p(sin(t*1.5)*.15,.016*cos(t*3))
	if wrist:wrist.rotation.x=-.83+(.48*cos(elapsed*8) if hit else .04*sin(t*4.1))
	arc.visible=hit
	arc.position=protagonist.position+p(.06,-.31,.04)
	arc.rotation.y=-.32-(elapsed-.36)*2.3
	for i in sparks.size():
		var seen:=elapsed>.41 and elapsed<1.17
		sparks[i].visible=seen
		if seen:
			var d:=elapsed-.41;var angle:=i*1.73
			sparks[i].position=p(.52+cos(angle)*d*1.28,-.85+sin(angle)*d*1.48,.65+sin(minf(.99,d*1.5)*PI)*.78)
			sparks[i].scale=Vector3.ONE*(.046+.023*float(i%3))*(1-smoothstep(.35,.8,d))
	for i in smoke.size():
		var a:=fposmod(t*.29+float(i%6)/6.0,1.0)
		var n:=smoke[i];var s:float=n.get_meta("scale")
		n.position=n.get_meta("origin")+p(a*.51,-a*.30,(.12+a*2.42)*s)
		n.scale=Vector3(1.0,.95,.83)*(.16+.48*a)*s
		smoke_materials[i].albedo_color.a=sin(a*PI)*.22

func _process(d:float)->void:
	if still:return
	clock+=d;pose(clock+.53)
