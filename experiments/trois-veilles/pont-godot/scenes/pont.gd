extends Node3D
const LAND=preload("res://art/salines.glb")
const KNIGHT=preload("res://art/cavalier.glb")
const LANCER=preload("res://art/lancier.glb")
const HEAVY=preload("res://art/briseur.glb")
const GUARD=preload("res://art/garde.glb")
const HUD=preload("res://scenes/commandes.gd")
const WATER=preload("res://scenes/riviere.gdshader")
const SOIL=preload("res://scenes/sol.gdshader")
const BRIDGE_X=-1.60
const BRIDGE_Z=1.07
const INITIAL=Vector3(-4.00,0,1.07)
var actor:Node3D
var bones:Dictionary={}
var hud:Control
var camera:Camera3D
var environment:Environment
var sun:DirectionalLight3D
var fill:DirectionalLight3D
var water:ShaderMaterial
var soil:ShaderMaterial
var contact_light:OmniLight3D
var contact_pulse:=0.0
var lumieres:Array[Dictionary]=[]
var moods:Array[Dictionary]=[]
var smoke:Array[Dictionary]=[]
var troops:Array[Dictionary]=[]
var fx:Array[Dictionary]=[]
var time:=0.0
var dusk:=0.0
var at_night:=false
var wave_sent:=0
var anticipation:=0.0
var poised:Dictionary={}
var night_age:=0.0
var swing:=0.0
var cooldown:=0.0
var hurt:=0.0
var shake:=0.0
var pace:=0.0
var gait:=0.0
var face:=PI/2
var arrow_tick:=0.0
var travel:=0.0
var bridge_seen:=false
var crossed:=false
var hits:=0
var defeated:=0
var mode:=""
var output:=""
var web_audit:=false
var next_report:=.0
var cam_focus:=Vector3(-.77,.25,.10)
var last_usecs:=0
var intervals:Array[float]=[]
var bench_done:=false
var flash:StandardMaterial3D

func _ready()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("mode="): mode=arg.trim_prefix("mode=")
        if arg.begins_with("out="): output=arg.trim_prefix("out=")
    if OS.has_feature("web"):
        web_audit=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('audit')==='1'",true))
    var landscape=LAND.instantiate()
    add_child(landscape)
    soil=ShaderMaterial.new();soil.shader=SOIL
    for o in landscape.find_children("*","MeshInstance3D",true,false):
        if o.name.begins_with("Terrain"):o.material_override=soil
    create_lights()
    create_river()
    flash=material(Color(.79,.88,1.0,.50),.28,true)
    create_atmosphere()
    contact_light=OmniLight3D.new();contact_light.light_color=Color("#dceaff")
    contact_light.light_energy=0.0;contact_light.omni_range=1.47;contact_light.omni_attenuation=1.7
    add_child(contact_light)
    actor=KNIGHT.instantiate()
    actor.position=INITIAL
    actor.position.y=surface(actor.position.x,actor.position.z)
    actor.rotation.y=face
    add_child(actor)
    for k in ["Corps","Tete","Cape","Drapeau","AntG","AntD","PostG","PostD","BasAntG","BasAntD","BasPostG","BasPostD","Queue","Buste","BrasD","BrasG","JambeD","JambeG","Visage"]:
        bones[k]=actor.find_child(k,true,false)
    var cl:=CanvasLayer.new();add_child(cl)
    hud=HUD.new();cl.add_child(hud);hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.basculer.connect(toggle)
    camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.keep_aspect=Camera3D.KEEP_HEIGHT
    camera.far=54.0;camera.current=true;add_child(camera);view(1.0)
    if mode=="bench":
        at_night=true
        for i in range(20):
            create_troop(i%3,Vector3(-3.53+float(i%5)*1.44,0,-.8+floorf(float(i)/5.)*1.04),i)
            troops.back().n.scale=Vector3.ONE*.66
    else:
        create_troop(2,Vector3(3.21,0,-2.39),0)
        create_troop(2,Vector3(3.58,0,1.65),1)
    if mode in ["proof","movie"]:
        call_deferred("scripted_walk")
func altitude(x:float,z:float)->float:
    var y:=-z
    var sh:=-1.68+.46*sin(.36*y)+.15*cos(.57*y)
    var d:=absf(x-sh)
    var east:=maxf(0,x-(2.95+.51*sin(y*.51)))
    var west:=maxf(0,-x-(5.06+.40*sin(y*.43)))
    var back:=maxf(0,y-3.1)
    var base:=.11+.13*sin(x*.53+y*.36)+.098*cos(y*.58-x*.46)
    base+=minf(east*.41,2.25)+minf(west*.53,2.38)+minf(back*.47,3.54)
    if d<1.38:return -.96
    var t:=smoothstep(1.38,2.53,d)
    return -.96+(base+.96)*t
func surface(x:float,z:float)->float:
    if absf(z-BRIDGE_Z)<.84 and absf(x-BRIDGE_X)<2.78:
        return .19+.31*pow(cos((x-BRIDGE_X)*PI/5.70),2)
    return altitude(x,z)
func river_x(z:float)->float:
    return -1.68+.46*sin(-.36*z)+.15*cos(.57*z)
func floor_ok(p:Vector3)->bool:
    if absf(p.x-river_x(p.z))<2.10 and absf(p.z-BRIDGE_Z)>.68:return false
    for v in [Vector2(.24,-1.59),Vector2(3.16,-.19),Vector2(2.99,-3.77),Vector2(1.64,-2.31)]:
        if Vector2(p.x,p.z).distance_to(v)<.69:return false
    return true
func create_lights()->void:
    environment=Environment.new()
    environment.background_mode=Environment.BG_COLOR
    environment.background_color=Color("#b69e89")
    environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color=Color("#dfded0")
    environment.ambient_light_energy=.39
    environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    environment.fog_enabled=true
    environment.fog_density=.004
    environment.fog_light_color=Color("#a3b2a1")
    var world_env:=WorldEnvironment.new();world_env.environment=environment;add_child(world_env)
    sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-37,-31,0);sun.light_color=Color("#ffe3b9");sun.light_energy=.66
    sun.shadow_enabled=true
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_max_distance=24
    sun.shadow_bias=.48;sun.shadow_normal_bias=1.14;add_child(sun)
    fill=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-38,115,0);fill.light_color=Color("#b4ded9");fill.light_energy=.12;add_child(fill)
func create_river()->void:
    var n:=MeshInstance3D.new();var pl:=PlaneMesh.new();pl.size=Vector2(33,38);pl.subdivide_width=28;pl.subdivide_depth=40
    n.mesh=pl;water=ShaderMaterial.new();water.shader=WATER;n.material_override=water
    n.position=Vector3(-3,-.54,0);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)
func material(color:Color,emission:float=0,transp:bool=false)->StandardMaterial3D:
    var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=.83
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    if transp:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    if emission>0:m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=emission
    return m
func meshprop(me:Mesh,m:Material,p:Vector3)->MeshInstance3D:
    var n:=MeshInstance3D.new();n.mesh=me;n.material_override=m;n.position=p;add_child(n)
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return n
func create_atmosphere()->void:
    var data=JSON.parse_string(FileAccess.get_file_as_string("res://art/points.json"))
    if typeof(data)!=TYPE_DICTIONARY:return
    var warm:=material(Color("#ffc573"),.68)
    var sq:=BoxMesh.new();sq.size=Vector3(.14,.11,.041)
    for i in range(data.lumieres.size()):
        var v:Array=data.lumieres[i]
        var p:=Vector3(v[0],v[1],v[2]);var n:=meshprop(sq,warm,p);n.hide()
        var ob:OmniLight3D=null
        if i%2==0 or i>=data.lumieres.size()-4:
            ob=OmniLight3D.new();ob.position=p+Vector3(0,.09,.38);ob.light_color=Color("#ffae56");ob.omni_range=2.24
            ob.omni_attenuation=1.75;ob.light_energy=0.0;add_child(ob)
        lumieres.append({"n":n,"light":ob,"at":float(i)*.83,"force":.58 if p.z < -1.60 else .93})
    var sphere:=SphereMesh.new();sphere.radial_segments=7;sphere.rings=4;sphere.radius=.15;sphere.height=.30
    for i in range(data.fumees.size()):
        var v:Array=data.fumees[i]
        var p:=Vector3(v[0],v[1],v[2])
        for j in range(3):
            var m:=material(Color(.47,.43,.38,.16),0,true)
            var o:=meshprop(sphere,m,p)
            smoke.append({"n":o,"home":p,"phase":float(i)*.31+float(j)*.34})
func mood(dt:float)->void:
    dusk=move_toward(dusk,1.0 if at_night else .0,dt*.81)
    var n:=smoothstep(0,1,dusk)
    sun.rotation_degrees=Vector3(-37,-31,0).lerp(Vector3(-48,-53,0),n)
    sun.light_energy=lerpf(.66,.36,n)
    sun.light_color=Color("#ffe3b9").lerp(Color("#a2bcfa"),n)
    environment.ambient_light_color=Color("#dfded0").lerp(Color("#86aacc"),n)
    environment.ambient_light_energy=lerpf(.31,.36,n)
    environment.fog_light_color=Color("#a3b2a1").lerp(Color("#354578"),n)
    environment.background_color=Color("#b69e89").lerp(Color("#253252"),n)
    fill.light_energy=lerpf(.087,.075,n);water.set_shader_parameter("veille",n);soil.set_shader_parameter("veille",n)
    for q in lumieres:
        q.n.visible=n>.38
        if is_instance_valid(q.light):
            q.light.light_energy=q.force*n*(.73+.10*sin(time*11.7+q.at)+.07*sin(time*18.1-q.at))
    contact_pulse=maxf(0.0,contact_pulse-dt*4.2)
    contact_light.light_energy=contact_pulse*.74*dusk
    for q in smoke:
        var t:=fmod(time*.37+q.phase,1.0)
        q.n.position=q.home+Vector3(-t*.46,t*.92,t*.11+sin(t*5+q.phase)*.13)
        q.n.scale=Vector3.ONE*(.31+t*1.05)
        q.n.material_override.albedo_color=Color(.56-n*.24,.49-n*.21,.41-n*.06,sin(t*PI)*(.24-n*.09))
func create_troop(kind:int,p:Vector3,i:int)->void:
    var scene:PackedScene=[LANCER,HEAVY,GUARD][kind]
    var n:=scene.instantiate() as Node3D;add_child(n)
    n.position=p;n.position.y=surface(p.x,p.z)
    var b:Dictionary={}
    for k in ["Corps","Tete","Drapeau","BrasD","BrasG","JambeD","JambeG","AvantD","AvantG","TibiaD","TibiaG","Arme"]:
        b[k]=n.find_child(k,true,false)
    troops.append({"n":n,"b":b,"kind":kind,"home":n.position,"hp":5 if kind==1 else 3,"phase":i*.74,"swing":0.0,"cd":.0,"hit":.0,"dead":.0,"pieces":n.find_children("*","MeshInstance3D",true,false),"lit":false})
func toggle()->void:
    at_night=not at_night;night_age=0;arrow_tick=0;poised={};anticipation=0
    if at_night:
        wave_sent=0
        hud.annonce="Protège le pont"
    else:
        for i in range(troops.size()-1,-1,-1):
            if troops[i].kind!=2:
                troops[i].n.queue_free();troops.remove_at(i)
        hud.annonce="Traverse jusqu’à la porte"
    hud.veille=at_night

func place_wave()->void:
    # Entrées individuelles : le premier coup se lit avant que la foule arrive.
    const DELAYS=[.54,3.98,5.08,6.20]
    const STAGING=[Vector3(1.66,0,-.55),Vector3(2.94,0,3.62),Vector3(1.03,0,3.35),Vector3(2.78,0,2.79)]
    if wave_sent<DELAYS.size() and night_age>=DELAYS[wave_sent]:
        create_troop(wave_sent%2,STAGING[wave_sent],wave_sent+2)
        wave_sent+=1
func input_keyboard()->Vector2:
    var right:=Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
    var left:=Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_A)
    var down:=Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
    var up:=Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_Z) or Input.is_physical_key_pressed(KEY_W)
    return Vector2(float(right)-float(left),float(down)-float(up))
func walk(dt:float)->void:
    var v:Vector2=(hud.axe+input_keyboard()).limit_length()
    if v.length()<.10:
        pace=move_toward(pace,0,dt*7);return
    var direction:=(Vector3(.958,0,.286)*v.x+Vector3(-.286,0,.958)*v.y).normalized()
    var old:=actor.position
    var q:=old+direction*dt*3.47*v.length()
    q.x=clampf(q.x,-5.35,4.0);q.z=clampf(q.z,-2.25,4.25)
    if not floor_ok(q):
        q=Vector3(q.x,old.y,old.z) if floor_ok(Vector3(q.x,old.y,old.z)) else Vector3(old.x,old.y,q.z)
    if not floor_ok(q):q=old
    face=atan2(direction.x,direction.z)
    pace=move_toward(pace,1,dt*8.6)
    q.y=surface(q.x,q.z)
    travel+=old.distance_to(q)
    actor.position=q
    if absf(q.x-BRIDGE_X)<.61 and absf(q.z-BRIDGE_Z)<.65:bridge_seen=true
    if bridge_seen and q.x>.92:crossed=true
func closest(p:Vector3,r:float)->Dictionary:
    var t:Dictionary={}
    for m in troops:
        if m.kind==2 or m.hp<=0:continue
        var d:=p.distance_to(m.n.position)
        if d<r:r=d;t=m
    return t
func strike(m:Dictionary,dir:Vector3,damage:int,source:Vector3,from_arrow:bool=false,from_guard:bool=false)->void:
    if m.hp<=0:return
    m.hp-=damage;m.hit=.29
    var recoil:Vector3=m.n.position+dir*(.15 if from_arrow or from_guard else .30)
    if floor_ok(recoil):m.n.position=recoil
    hits+=1
    if m.hp<=0:defeated+=1
    var p:Vector3=m.n.position+Vector3.UP*.94
    if hits>1:number(str(damage),p+Vector3.UP*.43)
    particles(p,dir,Color("#ffd6a2") if from_arrow or from_guard else Color("#e8f4ff"),5 if from_arrow or from_guard else 9)
    if from_arrow:arrow(source,p)
    elif not from_guard:
        arc(source+dir*.41+Vector3.UP*.90,dir,Color("#eaf4ff"))
        ground_ring(m.n.position,Color("#e7f2ff"),.34)
        contact_light.position=m.n.position+Vector3(.10,.90,.38);contact_pulse=1.0
func arc(p:Vector3,dir:Vector3,tint:Color)->void:
    var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(18):
        var a:=lerpf(-1.16,1.25,float(i)/18.0)
        var b:=lerpf(-1.16,1.25,float(i+1)/18.0)
        var u:=Vector3(sin(a),0,cos(a));var v:=Vector3(sin(b),0,cos(b))
        st.add_vertex(u*1.30);st.add_vertex(v*1.30);st.add_vertex(v*1.09)
        st.add_vertex(u*1.30);st.add_vertex(v*1.09);st.add_vertex(u*1.09)
    var m:=material(tint,.12,true);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.no_depth_test=true
    var o:=meshprop(st.commit(),m,p);o.rotation=Vector3(.28,atan2(dir.x,dir.z),-.24)
    fx.append({"n":o,"kind":0,"t":.22,"max":.22})
func ground_ring(p:Vector3,tint:Color,lifetime:float)->void:
    var g:=TorusMesh.new()
    g.inner_radius=.42;g.outer_radius=.49;g.rings=18;g.ring_segments=5
    var m:=material(tint,.15,true);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    var o:=meshprop(g,m,Vector3(p.x,surface(p.x,p.z)+.066,p.z))
    fx.append({"n":o,"kind":4,"t":lifetime,"max":lifetime})
func arrow(start_pos:Vector3,end_pos:Vector3)->void:
    var q:=BoxMesh.new();q.size=Vector3(.044,.045,.62)
    var o:=meshprop(q,material(Color("#f7d8a1"),.61),start_pos)
    o.look_at(end_pos)
    fx.append({"n":o,"kind":3,"t":.24,"max":.24,"from":start_pos,"to":end_pos})
func particles(p:Vector3,dir:Vector3,tint:Color,n:int)->void:
    var m:=material(tint,.3)
    var q:=BoxMesh.new();q.size=Vector3(.059,.045,.119)
    for i in range(n):
        var a:=float(i)*2.399
        var v:=Vector3(cos(a)*(1.2+float(i%3)*.51),.83+float(i%5)*.49,sin(a)*(1.4+float(i%4)*.43))+dir*1.8
        var o:=meshprop(q,m,p);o.rotation=Vector3(a*.32,a,a*.7)
        fx.append({"n":o,"kind":1,"t":.31,"max":.31,"v":v})
func number(msg:String,p:Vector3)->void:
    var n:=Label3D.new();n.text=msg;n.font_size=62;n.outline_size=16;n.outline_modulate=Color("#43323e")
    n.modulate=Color("#ffe9a8");n.pixel_size=.0081;n.billboard=BaseMaterial3D.BILLBOARD_ENABLED;n.no_depth_test=true
    n.position=p;add_child(n);fx.append({"n":n,"kind":2,"t":.57,"max":.57})
func process_fx(dt:float)->void:
    for i in range(fx.size()-1,-1,-1):
        var f:=fx[i];f.t-=dt
        if f.t<=0:
            f.n.queue_free();fx.remove_at(i);continue
        var t:float=f.t/f.max
        if f.kind==0:
            f.n.rotation.y+=dt*5.7
            var c:Color=f.n.material_override.albedo_color;c.a=t*.94;f.n.material_override.albedo_color=c
        elif f.kind==1:
            f.v.y-=dt*7.9;f.n.position+=f.v*dt;f.n.rotation.z+=dt*5.8;f.n.scale=Vector3.ONE*maxf(.14,t)
        elif f.kind==2:
            f.n.position.y+=dt*.69
            var c:Color=f.n.modulate;c.a=minf(1,t*3);f.n.modulate=c
        elif f.kind==4:
            var c:Color=f.n.material_override.albedo_color;c.a=minf(1.0,t*1.9);f.n.material_override.albedo_color=c
            f.n.scale=Vector3.ONE*(1.0+(.26*(1.0-t)))
        else:
            f.n.position=f.from.lerp(f.to,1-t)+Vector3.UP*sin(t*PI)*.44
func rotate_bone(d:Dictionary,key:String,r:Vector3)->void:
    var j:Node3D=d.get(key)
    if is_instance_valid(j): j.rotation=r
func animate_knight(dt:float)->void:
    gait+=dt*(2+pace*11.3)
    actor.rotation.y=lerp_angle(actor.rotation.y,face,minf(1,dt*11.8))
    # Les quatre jambes ne battent pas en même temps : appuis diagonaux et
    # délai au genou, puis transfert du bassin et de la bannière.
    var step:=sin(gait)*pace
    for i in range(4):
        var k:String=["AntG","AntD","PostG","PostD"][i]
        var phase:=gait+(0.0 if i==0 or i==3 else PI)
        var v:=sin(phase)*pace
        rotate_bone(bones,k,Vector3(v*.52,0,cos(phase)*.07*pace))
        rotate_bone(bones,"Bas"+k,Vector3(maxf(0.0,-v)*.64,0,0))
    var action:=sin(swing*PI) if swing>.0 else .0
    var torso:Node3D=bones.get("Buste")
    if is_instance_valid(torso):
        torso.rotation=Vector3(step*.058-action*.19-hurt*.75,-action*.40,step*.071)
    rotate_bone(bones,"Tete",Vector3(step*.065,cos(time*.74)*.06*(1-pace),step*.042))
    rotate_bone(bones,"Visage",Vector3(-step*.039,.08*cos(time*.6),action*.09))
    rotate_bone(bones,"Queue",Vector3(.34*pace+.15*sin(gait+.5),.17*sin(time*3.2),.12*sin(gait)))
    rotate_bone(bones,"Cape",Vector3(.23*pace+.09*sin(time*3.7),.09*cos(gait*.61)-action*.31,-.17*sin(gait*.52)-action*.17))
    rotate_bone(bones,"Drapeau",Vector3(.09*sin(time*4.1)+pace*.09,.24*sin(time*3.4-gait*.23),.14*step))
    rotate_bone(bones,"BrasD",Vector3(-action*1.39+.10*step,-action*.82,action*.43))
    rotate_bone(bones,"BrasG",Vector3(.32+action*.32-step*.12,.02,step*.09))
    rotate_bone(bones,"JambeD",Vector3(.08*step,0,-.08*action))
    rotate_bone(bones,"JambeG",Vector3(-.08*step,0,.06*action))
func update_troop(m:Dictionary,dt:float)->void:
    var n:Node3D=m.n;var b:Dictionary=m.b
    if not n.visible:return
    m.swing=maxf(0,m.swing-dt*3.5)
    m.cd=maxf(0,m.cd-dt)
    m.hit=maxf(0,m.hit-dt)
    var lit:bool=m.hit>.18
    if lit!=m.lit:
        m.lit=lit
        for mesh in m.pieces:mesh.material_overlay=flash if lit else null
    if m.hp<=0:
        m.dead+=dt
        n.rotation.z=lerpf(n.rotation.z,1.33,minf(1,dt*5.7))
        n.position.y-=dt*.34
        if m.dead>.51:n.scale*=maxf(0.0,1.0-dt*3.0)
        if m.dead>.91:n.hide()
        return
    var moving:=.0
    if mode=="bench":
        n.position.x=m.home.x+sin(time*2.7+m.phase)*.18
        n.position.z=m.home.z+cos(time*2.2+m.phase)*.14
        moving=1
    elif m.kind==2:
        if at_night and (night_age>3.74 or wave_sent>1):
            var enemy:=closest(n.position,3.8)
            if not enemy.is_empty():
                var d:Vector3=(enemy.n.position-n.position)*Vector3(1,0,1)
                var range_now:=d.length()
                if range_now>.9:
                    n.position+=d.normalized()*dt*1.08;moving=.79
                elif m.cd<=0:
                    m.cd=1.19
                    m.swing=1.0
                    strike(enemy,d.normalized(),1,n.position,false,true)
                n.rotation.y=lerp_angle(n.rotation.y,atan2(d.x,d.z),minf(1,dt*12))
        else:
            var z:float=m.home.z+.24*sin(time*1.25+m.phase)
            var x:float=m.home.x+.27*cos(time*.72+m.phase)
            n.position.x=x;n.position.z=z
            moving=.30
            n.rotation.y=.5*sin(time*.78+m.phase)
    elif at_night:
        var goal:=actor.position
        var traversing:=goal.x<.88 and n.position.x>.88 and absf(n.position.z-BRIDGE_Z)>.23
        if traversing:goal=Vector3(1.12,n.position.y,BRIDGE_Z)
        var d:Vector3=(goal-n.position)*Vector3(1,0,1)
        if traversing or d.length()>1.14:
            var walk_to:=n.position+d.normalized()*dt*(1.82 if m.kind==0 else 1.24)
            if floor_ok(walk_to):n.position=walk_to;moving=1
            elif floor_ok(Vector3(n.position.x,n.position.y,walk_to.z)):n.position.z=walk_to.z;moving=1
            elif floor_ok(Vector3(walk_to.x,n.position.y,n.position.z)):n.position.x=walk_to.x;moving=1
        elif m.cd<=0:
            m.cd=1.28;m.swing=1.0;hurt=.35;shake=.095
            particles(actor.position+Vector3.UP*.94,d.normalized(),Color("#ffac72"),5)
        n.rotation.y=lerp_angle(n.rotation.y,atan2(d.x,d.z),minf(1,dt*11))
    if at_night and mode!="bench":
        var spacing:=Vector3.ZERO
        for other in troops:
            if other.n==n or other.hp<=0:continue
            var away:Vector3=(n.position-other.n.position)*Vector3(1,0,1)
            var gap:=away.length()
            if gap<.78 and gap>.005:spacing+=away/gap*(.78-gap)*5.1
        var from_horse:=(n.position-actor.position)*Vector3(1,0,1)
        if from_horse.length()<.94:
            spacing+=from_horse.normalized()*(.94-from_horse.length())*6.7
        var separated:=n.position+spacing.limit_length(1.7)*dt
        if floor_ok(separated):n.position=separated
    n.position.y=surface(n.position.x,n.position.z)
    var w:=sin(time*12.6+m.phase)*moving
    var s:=sin(m.swing*PI)
    rotate_bone(b,"JambeD",Vector3(w*.58,0,0))
    rotate_bone(b,"JambeG",Vector3(-w*.58,0,0))
    rotate_bone(b,"TibiaD",Vector3(maxf(0,-w)*.63,0,0))
    rotate_bone(b,"TibiaG",Vector3(maxf(0,w)*.63,0,0))
    rotate_bone(b,"BrasD",Vector3(-w*.47-s*(1.26 if m.kind==1 else 1.0),s*.32,s*.18))
    rotate_bone(b,"BrasG",Vector3(w*.43+s*.23,0,-s*.13))
    rotate_bone(b,"AvantD",Vector3(.12+s*.75,0,0))
    rotate_bone(b,"Corps",Vector3(w*.062+s*.14-m.hit*.90,0,-w*.06+m.hit*.68))
    rotate_bone(b,"Tete",Vector3(-w*.055,.045*cos(time+m.phase),-s*.08))
    rotate_bone(b,"Drapeau",Vector3(moving*.12+.10*sin(time*4+m.phase),.17*sin(time*2.8+m.phase),.09*w))
func view(dt:float)->void:
    var p:=actor.position
    var aspect:=get_viewport().get_visible_rect().size.aspect()
    camera.size=maxf(16.0,7.88/maxf(.25,aspect)) if mode!="bench" else maxf(18.6,9.33/maxf(.25,aspect))
    var target:=Vector3(.17+clampf(p.x*.28,-1.03,.86),.39,.12+clampf(p.z*.13,-.25,.25))
    if mode=="bench":target=Vector3(-.13,.26,-.21)
    cam_focus=cam_focus.lerp(target,minf(1,dt*3.45))
    var j:=Vector3(sin(time*154)*shake*.13,cos(time*131)*shake*.088,0)
    camera.position=cam_focus+Vector3(-4.65,7.90,12.85)+j
    camera.look_at(cam_focus+Vector3.UP*.11)
func _process(delta:float)->void:
    if mode=="bench" and last_usecs>0:
        intervals.append(float(Time.get_ticks_usec()-last_usecs)/1000.0)
    var dt:=minf(delta,.045)
    time+=dt
    if mode=="bench" and time>1.3:last_usecs=Time.get_ticks_usec()
    if mode=="bench" and intervals.size()>=300:
        if not bench_done:
            bench_done=true
            benchmark()
        return
    walk(dt)
    swing=maxf(0,swing-dt*2.8)
    cooldown=maxf(0,cooldown-dt)
    hurt=maxf(0,hurt-dt)
    shake=maxf(0,shake-dt)
    if at_night and mode!="bench":
        night_age+=dt
        place_wave()
        arrow_tick-=dt
        anticipation=maxf(0,anticipation-dt)
        if night_age>.98:
            var opponent:=closest(actor.position,1.77)
            if not poised.is_empty():
                if anticipation==0:
                    if poised.hp>0 and actor.position.distance_to(poised.n.position)<2.06:
                        var direction:Vector3=(poised.n.position-actor.position)*Vector3(1,0,1)
                        face=atan2(direction.x,direction.z)
                        swing=1;shake=.081
                        strike(poised,direction.normalized(),2,actor.position)
                    poised={};cooldown=.51
            elif not opponent.is_empty() and cooldown<=0:
                poised=opponent;anticipation=.21
                var approach:Vector3=(opponent.n.position-actor.position)*Vector3(1,0,1)
                face=atan2(approach.x,approach.z)
                ground_ring(opponent.n.position,Color("#d7b4ff"),.19)
            if arrow_tick<=0 and night_age>3.75:
                var t:=closest(Vector3(1.40,0,.8),4.8)
                if not t.is_empty():
                    arrow_tick=1.75
                    strike(t,Vector3(.06,0,.89),1,Vector3(1.64,2.1,-2.31),true)
            if wave_sent==4 and closest(Vector3(1,0,2),19).is_empty():hud.annonce="Le passage est libre"
    elif not at_night and crossed:
        hud.annonce="La porte des salines"
    for m in troops:update_troop(m,dt)
    animate_knight(dt)
    process_fx(dt);mood(dt);view(dt)
    if web_audit and time>next_report:
        next_report=time+.12
        var state:Dictionary={"distance":travel,"pont":crossed,"nuit":at_night,"touches":hits,"vaincus":defeated,"pret":true}
        JavaScriptBridge.eval("window.pontEtat="+JSON.stringify(state),true)
func benchmark()->void:
    intervals.sort()
    var total:=0.0
    for ms in intervals:total+=ms
    var visible:=0
    for m in troops:
        if camera.is_position_in_frustum(m.n.position+Vector3.UP*.55):visible+=1
    print("MESURE profil=390x844 n=%d instances_dans_le_champ=%d moyenne=%.2f_ms p95=%.2f_ms" % [intervals.size(),visible,total/intervals.size(),intervals[284]])
    if not output.is_empty():
        await RenderingServer.frame_post_draw
        get_viewport().get_texture().get_image().save_png(output.path_join("charge.png"))
    get_tree().quit(0 if visible==20 else 1)
func delay(t:float)->void:
    var until:=time+t
    while time<until:
        await get_tree().process_frame
func touch(p:Vector2,idx:int,pressed:bool)->void:
    var e:=InputEventScreenTouch.new()
    e.position=get_viewport().get_final_transform()*p;e.pressed=pressed;e.index=idx
    Input.parse_input_event(e)
func gesture(dx:float,dy:float,t:float)->void:
    var p:Vector2=hud.joy()+Vector2(dx,dy)
    touch(p,0,true);await delay(t);touch(p,0,false)
func snap(n:String)->void:
    if mode!="proof":return
    await RenderingServer.frame_post_draw
    var e:=get_viewport().get_texture().get_image().save_png(output.path_join(n+".png"))
    if e!=OK:push_error("Capture introuvable "+n)
func scripted_walk()->void:
    await delay(.75)
    await snap("01-jour")
    await gesture(34,-10,.87)
    await snap("02-pont")
    await gesture(34,-10,.21)
    await delay(.68)
    await snap("04-focus-jour")
    touch(hud.action(),1,true);touch(hud.action(),1,false)
    for i in range(150):
        await delay(.03)
        if hits>=1:
            await snap("03-nuit")
            break
    for i in range(65):
        await delay(.10)
        if hits>=2:break
    await gesture(34,-10,.78)
    if mode=="movie":
        await delay(2.0)
        await gesture(24,16,.47)
        await delay(.70)
        await gesture(-32,-12,.52)
        await delay(.85)
        await gesture(20,-19,.42)
        await delay(1.12)
    var passed:bool=crossed and at_night and hits>=2
    print("TACTILE dimensions=%s distance=%.2f pont=%s nuit=%s touches=%d vaincus=%d" % [get_viewport().get_visible_rect().size,travel,crossed,at_night,hits,defeated])
    if not passed:push_error("Parcours tactile incomplet")
    get_tree().quit(0 if passed else 1)
