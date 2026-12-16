extends Node3D
const HERO=preload("res://art/oree.glb")
const BEAST=preload("res://art/brumecoque.glb")
const GUARD=preload("res://art/rochepince.glb")
const VILLAGER=preload("res://art/villageois.glb")
const FORGE=preload("res://art/forge.glb")
const TREE=preload("res://art/arbre-miel.glb")
const ORE=preload("res://art/minerai-ivoire.glb")
const HUD=preload("res://scenes/interface.gd")
const CAM_SIZE:=12.5
const HEARTS:=5
const START=Vector3(.34,0,3.54)
const WOOD=Vector3(-1.91,0,.24)
const AMBER=Vector3(2.27,0,-1.42)
const HEARTH=Vector3(-.72,0,4.76)
const HOUSE=Vector3(-1.28,0,5.68)
const FIRST=Vector3(.25,0,.33)
const LAST=Vector3(.35,0,-5.22)
const ORDER:=["bois","ambre"]
var hero:Node3D
var joints:Dictionary={}
var rest:Dictionary={}
var camera:Camera3D
var hud:Control
var focus:=Vector3.ZERO
var stage:=0
var hp:=HEARTS
var wood:=0
var ore:=0
var gold:=0
var power:=1
var hits:=0
var dealt:=0
var harvested:=0
var kills:=0
var crafted:=0
var dist:=0.0
var tick:=0.0
var gait:=0.0
var wobble:=0.0
var facing:=0.0
var look:=Vector3(0,0,-1)
var velocity:=Vector3.ZERO
var attack_age:=-1.0
var committed:=false
var dash_age:=.0
var dash_left:=.0
var dash_dir:=Vector3.ZERO
var invincible:=.0
var respawn_at:=.0
var panel:=""
var message:=""
var message_time:=0.0
var auto_done:=false
var mode:=""
var output:=""
var webwatch:=false
var hud_tick:=0.0
var guard_count:=0
var first_count:=0
var mobs:Array[Dictionary]=[]
var loot:Array[Dictionary]=[]
var sparks:Array[Dictionary]=[]
var villagers:Array[Dictionary]=[]
var sites:Dictionary={}
var obstacles:Array[Vector3]=[]
var palette:Dictionary={}
var numbers:Array[Dictionary]=[]
var marker:Node3D
var ring:MeshInstance3D
var trail:MeshInstance3D
var slash:MeshInstance3D
var blade_overlay:MeshInstance3D
var rng:=RandomNumberGenerator.new()
var sample_ms:Array[float]=[]
var last_micros:=0

func _ready()->void:
	rng.seed=34124
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mode="):mode=a.trim_prefix("mode=")
		if a.begins_with("out="):output=a.trim_prefix("out=")
	if OS.has_feature("web"):
		webwatch=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('audit')==='1'",true))
		if webwatch and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('bench')==='1'",true)):mode="webbench"
	lighting()
	world()
	hero=HERO.instantiate()
	add_child(hero)
	hero.position=at(START)
	for key in ["Corps","Tete","BrasOutil","BrasLibre","JambeD","JambeG","Foulard","Outil"]:
		var o:Node3D=hero.find_child(key,true,false) as Node3D
		assert(o!=null,key)
		joints[key]=o;rest[key]=o.rotation
	camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=CAM_SIZE;camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.far=57;camera.current=true
	add_child(camera);focus=hero.position+Vector3(0,.15,-.83);update_camera(1)
	var layer:=CanvasLayer.new()
	add_child(layer);hud=HUD.new();layer.add_child(hud);hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.commande.connect(command)
	marker=Node3D.new();add_child(marker)
	var pm:=TorusMesh.new();pm.inner_radius=.37;pm.outer_radius=.49;pm.rings=28;pm.ring_segments=9
	ring=MeshInstance3D.new();ring.mesh=pm;ring.material_override=surface(Color("#ffed9a"),true);ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(ring);marker.hide()
	if mode in ["bench","webbench"]:
		stage=5
		for i in 20:
			spawn(Vector3(-1.94+float(i%5)*.86,0,.4+floorf(float(i)/5.0)*1.11),false)
	else:spawn(FIRST,false)
	update_hud()
	if mode in ["test","movie"]:call_deferred("walkthrough")

func ground(x:float,z:float)->float:
	var rise:=.045*sin(x*.70+z*.51)+.035*cos(z*.86-x*.25)
	return rise+.16*smoothstep(3.0,7.2,absf(x))+.18*smoothstep(4.0,8.0,-z)
func at(p:Vector3)->Vector3:return Vector3(p.x,ground(p.x,p.z),p.z)
func plain(v:Vector3)->Vector3:return Vector3(v.x,0,v.z)
func surface(col:Color,unlit:=false)->StandardMaterial3D:
	var key:=str(col)+str(unlit)
	if palette.has(key):return palette[key]
	var m:=StandardMaterial3D.new();m.albedo_color=col;m.roughness=.91
	if unlit:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if col.a<.999:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	palette[key]=m
	return m
func lighting()->void:
	var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#97ad7d")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#dce8f0")
	e.ambient_light_energy=.44;e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	e.fog_enabled=true;e.fog_light_color=Color("#adbb81");e.fog_density=.009
	var sky:=WorldEnvironment.new();sky.environment=e;add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-50,-37,0);sun.light_color=Color("#ffe7c0");sun.light_energy=.65;sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS;sun.directional_shadow_max_distance=16
	sun.shadow_bias=.075;sun.shadow_normal_bias=.78
	add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-25,140,0);fill.light_color=Color("#8fd6d3");fill.light_energy=.12
	add_child(fill)
func segment(p:Vector2,a:Vector2,b:Vector2)->float:
	var d:=b-a;return p.distance_to(a+d*clampf((p-a).dot(d)/d.length_squared(),0,1))
func color_land(x:float,z:float)->Color:
	var p:=Vector2(x,z)
	var d:=minf(segment(p,Vector2(.16,8),Vector2(.55,3.4)),minf(segment(p,Vector2(.55,3.4),Vector2(-.36,-.45)),segment(p,Vector2(-.36,-.45),Vector2(.6,-7.5))))
	d=minf(d,segment(p,Vector2(-.32,4.58),Vector2(1.7,3.45))+.19)
	var noise:=.50+.33*sin(x*.94+z*.27)+.12*sin(z*1.63-x*.64)
	var grass:=Color("#8da14d").lerp(Color("#77994c"),clampf(noise,0,1))
	var dry:=Color("#cba670").lerp(Color("#b69657"),clampf(noise,0,1))
	var trail_factor:=1-smoothstep(.57,.98,d+.082*sin(z*2.9+x*3.1))
	return grass.lerp(dry,trail_factor)
func instance(p:PackedScene,pos:Vector3,sc:=1.0,yaw:=0.0)->Node3D:
	var n:Node3D=p.instantiate()
	add_child(n);n.position=at(pos);n.scale=Vector3.ONE*sc;n.rotation.y=yaw
	return n
func label_at(s:String,pos:Vector3,color:Color=Color("#fff0b5"),size_px:int=33)->Label3D:
	var l:=Label3D.new();l.text=s;l.position=pos;l.modulate=color;l.outline_modulate=Color("#213324")
	l.outline_size=9;l.font_size=size_px;l.pixel_size=.0073;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test=true;add_child(l);return l
func terrain()->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in range(-39,40):
		for xi in range(-37,38):
			var x:=float(xi)*.38;var z:=float(zi)*.38
			var c:=[Vector2(x,z),Vector2(x,z+.38),Vector2(x+.38,z+.38),Vector2(x+.38,z)]
			for i in [0,2,1,0,3,2]:
				var p:Vector2=c[i]
				st.set_color(color_land(p.x,p.y));st.add_vertex(at(Vector3(p.x,0,p.y)))
	st.generate_normals()
	var land:=MeshInstance3D.new();land.mesh=st.commit()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.roughness=.97
	land.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.material_override=mat;add_child(land)
func reeds(p:Vector3,i:int)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 5+i%4:
		var angle:=j*2.4+i*.44
		var b:=p+Vector3(cos(angle)*.10,0,sin(angle)*.12)
		var drift:=Vector3(cos(angle)*.27,.20+.25*rng.randf(),sin(angle)*.25)
		var side:=Vector3(-sin(angle),0,cos(angle))*(.045+rng.randf()*.025)
		for v in [b+side,b+drift*.52+side*.42,b+drift,b+side,b+drift,b-side]:
			st.add_vertex(v)
	st.generate_normals()
	var m:=MeshInstance3D.new();m.mesh=st.commit()
	var col:=Color("#577844").lerp(Color("#c5c674"),float(i%5)/6)
	var material:=surface(col);material.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.material_override=material;m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
func world()->void:
	terrain()
	obstacles.append(Vector3(HOUSE.x,1.22,HOUSE.z+.31))
	instance(FORGE,HOUSE,1.04,-.26)
	var lumen:=OmniLight3D.new();lumen.position=at(HOUSE)+Vector3(-.36,1.05,1.15);lumen.light_color=Color("#ffc382");lumen.light_energy=.76;lumen.omni_range=3.0;add_child(lumen)
	var wood_model:=instance(TREE,WOOD,.93,-.31)
	var ore_model:=instance(ORE,AMBER,1.0,.38)
	sites["bois"]={"kind":"bois","p":WOOD,"node":wood_model,"capacity":3,"stock":3,"hurt":.0,"used":0}
	sites["ambre"]={"kind":"ambre","p":AMBER,"node":ore_model,"capacity":3,"stock":3,"hurt":.0,"used":0}
	obstacles.append(Vector3(WOOD.x,.50,WOOD.z))
	obstacles.append(Vector3(AMBER.x,.46,AMBER.z))
	# Bordures végétales en groupes, chemins de jeu lisibles au milieu.
	var groups:=[
		[-3.73,.24,.92,.6],[-3.95,-1.5,1.18,.2],[-3.16,2.52,1.0,-.8],[-4.90,1.81,1.23,.9],
		[-2.50,-3.6,1.03,-.7],[-4.10,-4.42,1.25,1.5],[-3.14,-5.2,.82,-1.1],
		[3.57,2.93,1.13,1.2],[4.4,1.11,1.10,1.7],[3.42,-.45,.75,.3],[4.93,-1.97,.91,-.6],
		[3.45,-3.68,1.22,1.2],[4.97,-4.72,1.21,.55],[2.67,-6.29,.87,-.25],[-3.56,-7.57,1.25,.84],
		[-1.78,-8.7,1.15,.22],[.30,-9.6,.93,.62],[2.21,-8.42,1.19,.33],[-5.65,4.8,1.13,.77],[4.37,5.41,1.13,-.78]]
	for e in groups:
		var p:=Vector3(e[0],0,e[1]);instance(TREE,p,e[2],e[3])
		if absf(p.x)<4:obstacles.append(Vector3(p.x,.39,p.z))
	for e in [[-2.85,3.7,.51],[-2.84,-1.8,.51],[2.91,3.5,.57],[3.62,-2.14,.67],
		[-3.12,-6.56,.90],[3.35,-7.47,.72],[1.75,-6.55,.59],[2.57,.82,.39],[-2.5,-4.82,.70]]:
		instance(ORE,Vector3(e[0],0,e[1]),e[2],rng.randf_range(-PI,PI))
	for i in 130:
		var p:=Vector3(rng.randf_range(-6,6),0,rng.randf_range(-10,7))
		if absf(p.x)<1.8 or p.distance_to(HOUSE)<1.8:continue
		if sin(p.z*2.15+p.x*.78)<-.16:continue
		reeds(at(p),i)
	for e in [[1.89,5.38],[-2.68,3.45]]:
		var v:=instance(VILLAGER,Vector3(e[0],0,e[1]),.82,.6)
		villagers.append({"n":v,"home":v.position,"offset":rng.randf()*TAU})
	label_at("FORGE",at(HEARTH)+Vector3.UP*.13,Color("#fff3c9"),23).no_depth_test=false
func spawn(p:Vector3,big:bool)->void:
	var node:=instance(GUARD if big else BEAST,p,1.10 if big else .54,0.0)
	var mesh_nodes:=node.find_children("*","MeshInstance3D",true,false)
	var legs:Array[Node3D]=[]
	for e in mesh_nodes:
		if e is Node3D and ("patte" in str(e.name).to_lower() or "pince" in str(e.name).to_lower()):
			legs.append(e)
	var offsets:=[]
	for l in legs:offsets.append(l.rotation)
	mobs.append({"n":node,"home":p,"face":0.0,"big":big,"max":7 if big else 3,"hp":7 if big else 3,"mode":0,"time":0.0,"hurt":0.0,"run":0.0,"angle":float(mobs.size())*1.03,"ring":null,"strike":Vector3.ZERO,"parts":legs,"offsets":offsets,"death":0.0})
func key_input()->Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_Q)),float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_Z)))
func camera_dir(q:Vector2)->Vector3:
	var r:=plain(camera.global_basis.x).normalized();var s:=Vector3(-r.z,0,r.x)
	return r*q.x+s*q.y
func near_forge()->bool:return plain(hero.position-HEARTH).length()<1.45
func resource_near()->String:
	var key:="bois" if stage==2 else ("ambre" if stage==3 else "")
	if key.is_empty():return ""
	if plain(hero.position-sites[key].p).length()<=1.50 and sites[key].stock>0:return key
	return ""
func announce(s:String)->void:
	message=s;message_time=1.5
func command(action:String)->void:
	if action=="fermer":panel="";return
	if action=="confirmer":
		if panel=="Forge":forge()
		elif panel=="Rejouer":wake()
		elif panel=="Encore":reset()
		return
	if hp<=0 or not panel.is_empty():return
	if action=="esquiver":
		if dash_left<=.0:
			dash_left=.90;dash_age=.23;dash_dir=look;invincible=.26
			var d:=camera_dir(hud.direction+key_input())
			if d.length()>.12:dash_dir=d.normalized()
			particles(hero.position+.11*Vector3.UP,Color("#e4bf82"),7,.46)
		return
	if action!="frapper":return
	if stage==6:
		panel="Encore";return
	if stage==4 and near_forge():
		panel="Forge";return
	if attack_age>=0:return
	committed=false;attack_age=.0
	var key:=resource_near()
	var target:=Vector3.ZERO
	if not key.is_empty():target=plain(sites[key].p-hero.position)
	else:
		var best:=1.98
		for m in mobs:
			if m.hp<=0:continue
			var d:=plain(m.n.position-hero.position)
			if d.length()<best:best=d.length();target=d
	if target.length()>.05:look=target.normalized()
	facing=atan2(look.x,look.z)
func forge()->void:
	if stage!=4 or wood<2 or ore<2 or not near_forge():return
	stage=5;wood-=2;ore-=2;power=2;crafted+=1;panel=""
	announce("Lame d’ambre forgée · puissance ×2")
	particles(HEARTH+Vector3.UP*.90,Color("#ffd38b"),22,1.0)
	var part:Node3D=joints.Outil
	for node in part.find_children("*","MeshInstance3D",true,false):
		node.material_override=surface(Color("#efba62"))
	if blade_overlay==null:
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(-.076,.12,.19),Vector3(.072,.12,.19),Vector3(.047,.105,.62),Vector3(-.076,.12,.19),Vector3(.047,.105,.62),Vector3(0,.105,.76),Vector3(-.076,.12,.19),Vector3(0,.105,.76),Vector3(-.072,.105,.57)]:
			st.add_vertex(v)
		st.generate_normals()
		blade_overlay=MeshInstance3D.new();blade_overlay.mesh=st.commit();blade_overlay.material_override=surface(Color("#ffda71"),true)
		part.add_child(blade_overlay)
	spawn(LAST,true)
func reset()->void:
	get_tree().reload_current_scene()
func wake()->void:
	panel="";hero.position=at(START);hp=HEARTS;invincible=1.35;attack_age=-1
	announce("De retour au hameau")
func free_way(p:Vector3)->bool:
	for d in obstacles:
		if plain(p-Vector3(d.x,0,d.z)).length()<d.y+.16:return false
	for m in mobs:
		if m.hp>0 and plain(p-m.n.position).length()<(.64 if m.big else .55):return false
	return true
func move_hero(dir:Vector2,dt:float)->void:
	var p:=hero.position
	var direction:=camera_dir(dir.limit_length())
	var speed:=4.0
	if attack_age>=0:speed=.91
	if dash_age>0:
		direction=dash_dir;speed=8.6
	elif direction.length()>.1 and attack_age<0:
		look=direction.normalized();facing=atan2(look.x,look.z)
	var delta:=dir.length()
	velocity=velocity.lerp(direction*speed,minf(1,dt*15.0))
	if dash_age>0:velocity=direction*speed
	var v:=p+velocity*dt
	v.x=clampf(v.x,-3.7,3.75);v.z=clampf(v.z,-7.4,7.0)
	var c:=p
	if free_way(Vector3(v.x,0,p.z)):c.x=v.x
	if free_way(Vector3(c.x,0,v.z)):c.z=v.z
	c=at(c)
	dist+=plain(p-c).length()
	hero.position=c
	gait+=plain(p-c).length()*4.9
	wobble=lerpf(wobble,minf(1,plain(p-c).length()/maxf(.01,dt*3.25)),dt*11)
	if stage==0 and dist>1.17:stage=1
func pose_hero()->void:
	hero.rotation.y=lerp_angle(hero.rotation.y,facing,.25)
	var t:=sin(gait)*wobble
	joints.JambeD.rotation.x=rest.JambeD.x+t*.57
	joints.JambeG.rotation.x=rest.JambeG.x-t*.57
	joints.Corps.rotation.z=rest.Corps.z+.058*sin(gait*.5)*wobble
	joints.Corps.rotation.x=rest.Corps.x-.11*wobble
	joints.Tete.rotation.z=rest.Tete.z+.02*sin(tick*2.5)
	joints.Foulard.rotation.x=rest.Foulard.x+sin(tick*5.2+gait*.5)*(.08+.18*wobble)
	var swing:=0.0
	var arc:=0.0
	if attack_age>=0:
		var prep:=smoothstep(.0,.13,attack_age)*(1-smoothstep(.14,.20,attack_age))
		var follow:=smoothstep(.13,.21,attack_age)*(1-smoothstep(.21,.41,attack_age))
		swing=1.13*prep-1.36*follow;arc=.49*prep-.66*follow
		joints.Corps.rotation.y=rest.Corps.y+.27*prep-.45*follow
	else:joints.Corps.rotation.y=rest.Corps.y
	joints.BrasOutil.rotation.x=rest.BrasOutil.x+swing+.22*t
	joints.BrasOutil.rotation.z=rest.BrasOutil.z+arc
	joints.BrasLibre.rotation.x=rest.BrasLibre.x-.27*t-.44*swing
func update_camera(dt:float)->void:
	var village_pan:=-.60*smoothstep(1.7,3.8,hero.position.z)
	var target:=hero.position+Vector3(.04+village_pan,.31,-.57)
	focus=focus.lerp(target,1-exp(-8*dt))
	camera.position=focus+Vector3(2.22,11.9,8.8)
	camera.look_at(focus,Vector3.UP)
func try_hit()->void:
	committed=true; slash_fx()
	var key:=resource_near()
	if not key.is_empty():
		var s:Dictionary=sites[key];s.stock-=1;s.used+=1;s.hurt=.31;harvested+=1
		var col:=Color("#e6bc7e") if key=="bois" else Color("#ffdb91")
		particles(at(s.p)+Vector3.UP*.44,col,11,.77)
		make_loot(s.p,key,2 if s.used==1 else 1)
		show_float(at(s.p)+Vector3.UP*1.08,"%d / %d" % [s.stock,s.capacity],col)
		return
	for m in mobs:
		if m.hp<=0:continue
		var d:=plain(m.n.position-hero.position)
		var len:=d.length()
		if len>1.69 or (len>.58 and d.normalized().dot(look)<.15):continue
		m.hp=maxi(0,m.hp-power);hits+=1;m.hurt=.30;m.mode=0;m.time=.0
		if is_instance_valid(m.ring):m.ring.queue_free();m.ring=null
		m.n.position=at(m.n.position+d.normalized()*(.31 if m.big else .51))
		var col:=Color("#ffecaf")
		show_float(m.n.position+Vector3.UP*(1.71 if m.big else 1.28),str(power),col)
		particles(m.n.position+Vector3.UP*.53,col,13,.83)
		if m.hp==0:
			kills+=1;m.death=.30
			make_loot(m.n.position,"écu",2 if m.big else 1)
			if m.big and mode!="bench":guard_count+=1;stage=6;announce("Gardien repoussé")
			elif not m.big and stage==1:
				first_count+=1;stage=2;announce("Va à l’arbre marqué")
func ring_shape(origin:Vector3,big:bool)->MeshInstance3D:
	var q:=MeshInstance3D.new()
	var tor:=TorusMesh.new();tor.inner_radius=.81 if big else .58;tor.outer_radius=tor.inner_radius+.080;tor.rings=40;tor.ring_segments=7
	q.mesh=tor;q.material_override=surface(Color("#ef8b4d"),true);q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q);q.position=at(origin)+Vector3.UP*.034
	return q
func update_mobs(dt:float)->void:
	for m in mobs:
		var n:Node3D=m.n
		if m.hp<=0:
			if m.death>.0:
				m.death-=dt;n.scale*=.96
				if m.death<=0:n.hide()
			continue
		var d:=plain(hero.position-n.position)
		var distance:=d.length()
		m.time+=dt;m.hurt=maxf(0,m.hurt-dt)
		var active:=stage==1 or stage==5
		if mode in ["bench","webbench"]:active=false
		if active and hp>0 and distance<5.4 and m.mode==0 and m.hurt<=0:
			if distance>(1.31 if m.big else 1.10):
				n.position=at(n.position+d.normalized()*dt*(1.56 if m.big else 1.95))
				m.run+=dt*8.6
			elif m.time>.56:
				m.mode=1;m.time=.0;m.strike=hero.position
				m.ring=ring_shape(m.strike,m.big)
		if m.mode==1 and m.time>(.66 if m.big else .60):
			if hp>0 and invincible<=0 and plain(hero.position-m.strike).length()<(.94 if m.big else .71):
				hp-=1;dealt+=1;invincible=.93
				particles(hero.position+Vector3.UP*.72,Color("#e7805f"),10,.67)
				show_float(hero.position+Vector3.UP*1.84,"–1",Color("#ffba9a"))
				if hp<=0:panel="Rejouer";dash_age=.0
			if is_instance_valid(m.ring):m.ring.queue_free()
			m.ring=null;m.mode=2;m.time=.0
		if m.mode==2 and m.time>.56:m.mode=0;m.time=.0
		if m.mode in [0,1] and distance<5.5:n.rotation.y=lerp_angle(n.rotation.y,atan2(d.x,d.z),dt*8.1)
		var pulse:=sin(tick*3.8+m.angle+m.run)
		var blink:=maxf(0,m.hurt*2.9)
		var s:=1.10 if m.big else .54
		n.scale=Vector3(s*(1.0+.037*pulse+.10*blink),s*(1.0-.032*pulse-.12*blink),s*(1.0+.034*pulse+.09*blink))
		n.rotation.z=.034*sin(m.run)+blink*.19
		if m.mode==1:n.rotation.x=-.19*smoothstep(.03,.64,m.time)
		else:n.rotation.x=.040*pulse
		for j in m.parts.size():
			var l:Node3D=m.parts[j];var v:Vector3=m.offsets[j]
			l.rotation=v+Vector3(sin(m.run+j*1.7)*.21+float(m.mode==1)*.20*sin(m.time*5),0,0)
		if m.big and active and distance<5.4 and m.hp<m.max and m.hp>0:
			pass
func slash_fx()->void:
	var p:=hero.position+look*.22+Vector3.UP*.73
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var scale:=1.0 if power==1 else 1.16
	for j in 28:
		var a:=facing-1.04+float(j)/28.0*2.15
		var b:=a+2.15/28.0
		var v:=Vector3(sin(a),.10*cos(a),cos(a));var w:=Vector3(sin(b),.10*cos(b),cos(b))
		var rr:=(1.34+.16*sin(j*PI/28))*scale
		var r2:=(1.08+.20*sin(j*PI/28))*scale
		for q in [v*r2,w*r2,w*rr,v*r2,w*rr,v*rr]:st.add_vertex(q)
	st.generate_normals()
	var m:=MeshInstance3D.new();m.mesh=st.commit()
	var ma:=surface(Color("#ffde83dc"),true);ma.cull_mode=BaseMaterial3D.CULL_DISABLED;m.material_override=ma
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;m.position=p;add_child(m)
	sparks.append({"n":m,"time":.13,"v":Vector3.ZERO,"g":0.0,"s":1.0,"mesh":false})
func particle_mesh(color:Color)->MeshInstance3D:
	var o:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=Vector3(.088,.077,.082)
	o.mesh=b;o.material_override=surface(color,true);o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o
func particles(p:Vector3,color:Color,n:int,force:float)->void:
	for i in n:
		var o:=particle_mesh(color.lerp(Color("#fff1b7"),rng.randf()*.42))
		add_child(o);o.position=p+Vector3(rng.randf_range(-.15,.15),0,rng.randf_range(-.15,.15))
		o.rotation=Vector3(rng.randf()*TAU,rng.randf()*TAU,rng.randf()*TAU)
		sparks.append({"n":o,"time":rng.randf_range(.27,.58),"v":Vector3(rng.randf_range(-2.2,2.2),rng.randf_range(1.35,3.2),rng.randf_range(-2.2,2.2))*force,"g":5.0,"s":1.0,"mesh":true})
func make_loot(origin:Vector3,k:String,n:int)->void:
	var col:=Color("#cb9c62") if k=="bois" else (Color("#ffd37e") if k=="ambre" else Color("#8de0a7"))
	for i in n:
		var o:=particle_mesh(col)
		add_child(o);o.position=at(origin)+Vector3(.13*(i-1),.43,.14*(1-i));o.scale=Vector3.ONE*1.65
		loot.append({"n":o,"t":.0,"k":k,"col":col,"v":Vector3(rng.randf_range(-.72,.72),rng.randf_range(1.6,2.2),rng.randf_range(-.47,.48))})
func show_float(p:Vector3,s:String,color:Color)->void:
	var n:=label_at(s,p,color,33);numbers.append({"n":n,"t":.62})
func update_fx(dt:float)->void:
	for i in range(sparks.size()-1,-1,-1):
		var a:=sparks[i];a.time-=dt
		if a.time<=0:
			a.n.queue_free();sparks.remove_at(i);continue
		if a.mesh:
			a.n.position+=a.v*dt;a.v.y-=a.g*dt
			a.n.rotate_y(dt*8);a.n.scale=Vector3.ONE*minf(1,a.time*2.9)
	for i in range(numbers.size()-1,-1,-1):
		var a:=numbers[i];a.t-=dt
		if a.t<=0:a.n.queue_free();numbers.remove_at(i);continue
		a.n.position.y+=dt*.73;a.n.modulate.a=minf(1,a.t*4)
	for i in range(loot.size()-1,-1,-1):
		var a:=loot[i];a.t+=dt
		var p:Vector3=hero.position+Vector3.UP*.64
		if a.t<.32:
			a.n.position+=a.v*dt;a.v.y-=dt*6.4
		else:a.n.position=a.n.position.lerp(p,1-exp(-dt*(5.1+a.t*4)))
		a.n.rotation.y+=dt*8.3
		if a.t>=.36 and a.n.position.distance_to(p)<.29:
			if a.k=="bois":wood+=1
			elif a.k=="ambre":ore+=1
			else:gold+=1
			a.n.queue_free();loot.remove_at(i)
	if stage==2 and wood>=2:stage=3;announce("Bois récolté")
	if stage==3 and ore>=2:stage=4;announce("Retourne au foyer")
	for k in ORDER:
		var s:Dictionary=sites[k];s.hurt=maxf(0,s.hurt-dt)
		s.node.rotation.z=s.hurt*.44*sin(tick*45)
	for v in villagers:
		var offset:=float(v.offset)
		v.n.position=at(v.home+Vector3(.34*sin(tick*.79+offset),0,.22*cos(tick*.79+offset)))
		v.n.rotation.y=sin(tick*.72+offset)*.49
	var target:=WOOD if stage==2 else (AMBER if stage==3 else HEARTH)
	marker.visible=stage in [2,3,4];marker.position=at(target)+Vector3.UP*.037;ring.scale=Vector3.ONE*(1+.07*sin(tick*3.1))
func update_hud()->void:
	hud.stage=stage;hud.hp=hp;hud.wood=wood;hud.ore=ore;hud.gold=gold;hud.dash_left=dash_left
	hud.interact_label="Forger" if stage==4 and near_forge() else ("Récolter" if not resource_near().is_empty() else "")
	hud.ping=message;hud.ping_time=message_time;hud.panel=panel
func position_data(p:Vector3)->Array:return [p.x,p.z]
func status()->Dictionary:
	var list:=[]
	for m in mobs:
		if m.hp>0:list.append({"p":position_data(m.n.position),"hp":m.hp,"big":m.big})
	var visible_mobs:=0
	for m in mobs:
		if m.hp>0 and camera.is_position_in_frustum(m.n.position+Vector3.UP*.65):visible_mobs+=1
	return {"ui":[hud.size.x,hud.size.y],"running":true,"visible_mobs":visible_mobs,"stage":stage,"hp":hp,"wood":wood,"ore":ore,"gold":gold,"power":power,"hits":hits,"received":dealt,"harvests":harvested,"kills":kills,"crafted":crafted,"pos":position_data(hero.position),"wood_p":position_data(WOOD),"ore_p":position_data(AMBER),"forge_p":position_data(HEARTH),"mobs":list,"panel":panel,"distance":dist}
func simulation(dt:float,dir:Vector2)->void:
	tick+=dt;message_time=maxf(.0,message_time-dt);invincible=maxf(.0,invincible-dt)
	dash_age=maxf(.0,dash_age-dt);dash_left=maxf(.0,dash_left-dt)
	if hp>0 and panel.is_empty():move_hero(dir,dt)
	if attack_age>=0:
		attack_age+=dt
		if attack_age>.14 and not committed:try_hit()
		if attack_age>.40:attack_age=-1.0
	pose_hero();update_mobs(dt);update_fx(dt);update_camera(dt);update_hud()
	if stage==6 and message_time<=0 and not auto_done:
		auto_done=true
		announce("Boucle terminée · arme améliorée")
func _process(d:float)->void:
	if mode=="test" or mode=="movie":return
	var dt:=minf(d,.045)
	simulation(dt,(hud.direction+key_input()).limit_length())
	if mode=="bench":
		var now:=Time.get_ticks_usec()
		if tick>1.0 and last_micros!=0:sample_ms.append((now-last_micros)*.001)
		last_micros=now
		if sample_ms.size()>=300:
			sample_ms.sort()
			print("MESURE ",JSON.stringify({"mode":"20 mobs animés","n":sample_ms.size(),"moyenne":sample_ms.reduce(func(a,b):return a+b,0.0)/sample_ms.size(),"p95":sample_ms[284]}))
			get_tree().quit()
	if webwatch:
		hud_tick+=dt
		if hud_tick>.087:
			hud_tick=.0
			JavaScriptBridge.eval("window.lisiereAudit="+JSON.stringify(status()),true)

func step_wait(n:int,d:=Vector2.ZERO)->void:
	var subs:=3 if mode=="movie" else 999
	for i in n:
		simulation(1.0/60.0,d)
		if i%subs==0 and mode=="movie":await get_tree().process_frame
func steer(target:Vector3)->Vector2:
	var toward:=plain(target-hero.position).normalized()
	var r:=plain(camera.global_basis.x).normalized()
	var s:=Vector3(-r.z,0,r.x)
	return Vector2(toward.dot(r),toward.dot(s))
func arrive(target:Vector3, radius:=.82)->bool:
	for i in 550:
		if plain(target-hero.position).length()<radius:
			velocity=Vector3.ZERO;return true
		simulation(1.0/60.0,steer(target))
		if i%3==0 and mode=="movie":await get_tree().process_frame
	return false
func test_error(message_error:String)->void:
	push_error(message_error+" | "+JSON.stringify(status()));get_tree().quit(1)
func shoot(name:String)->void:
	if mode=="movie" and not output.is_empty():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(output.path_join(name+".png"))
func walkthrough()->void:
	await step_wait(18)
	await shoot("01-arrivee")
	if not await arrive(Vector3(.19,0,1.29),.43):test_error("approche");return
	for i in 6:
		if stage>=2:break
		command("frapper")
		await step_wait(11)
		if i==0:await shoot("02-combat")
		await step_wait(17)
	if stage!=2:test_error("combat initial");return
	if not await arrive(Vector3(-1.22,0,.72),.35):test_error("arbre");return
	command("frapper");await step_wait(12);await shoot("03-recolte");await step_wait(46)
	if wood<2 or stage!=3:test_error("récolte bois");return
	if not await arrive(Vector3(.48,0,-.80),.40):test_error("carrefour");return
	if not await arrive(Vector3(1.63,0,-1.17),.43):test_error("ambre");return
	command("frapper");await step_wait(58)
	if ore<2 or stage!=4:test_error("récolte ambre");return
	if not await arrive(Vector3(.55,0,4.05),.41):test_error("retour forge");return
	if not await arrive(HEARTH,.87):test_error("foyer");return
	command("frapper")
	if panel!="Forge":test_error("ouverture forge");return
	await step_wait(9);await shoot("04-forge");command("confirmer")
	if not (crafted==1 and power==2 and wood==0 and ore==0 and stage==5):test_error("craft");return
	if not await arrive(Vector3(.44,0,-3.97),.78):test_error("gardien");return
	for i in 8:
		if stage>=6:break
		command("frapper");await step_wait(12)
		if i==0:await shoot("05-gardien")
		await step_wait(16)
	await step_wait(28)
	if stage!=6 or guard_count!=1 or stage==6 and hp<=0 or hits<6 or harvested<2:test_error("boucle");return
	await shoot("06-victoire")
	var data:=status();data["test"]="boucle combat → récolte → forge → gardien";data["seconds_simulated"]=tick
	print("LISIERE ",JSON.stringify(data))
	get_tree().quit(0)
