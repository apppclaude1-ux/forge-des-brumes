extends Node3D
const HERO = preload("res://art/vigie.glb")
const ENEMY = preload("res://art/rochepince.glb")
const RESIDENT = preload("res://art/habitante.glb")
const WORLD = preload("res://art/village.glb")
const HUD = preload("res://scenes/commandes.gd")
const WATER = preload("res://scenes/eau.gdshader")
const DUR := .43
const HIT_AT := .15
const MAX_HP := 5
const BODY_GAP := 1.35
const SCREEN_GAP_X := .97
const CAMERA_X := 2.15
const CAMERA_H := 15.9
const ROOFS := [
    [-1.42,3.70,1.47,1.61,1.27,-.12], [.42,5.48,1.52,1.53,1.26,.08],
    [2.14,3.60,1.30,1.49,1.11,.13], [1.86,6.42,1.27,1.34,1.22,.10],
    [-1.91,6.36,1.20,1.38,1.08,-.12], [-.57,8.01,1.30,1.30,1.18,.12]
]
var roof_points: Array[Vector3]=[]
var actor: Node3D
var joints := {}
var camera: Camera3D
var hud: Control
var mobs: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var clock := 0.0
var atk := -1.0
var hit_committed := false
var hurt := 0.0
var frozen := 0.0
var shake := 0.0
var gait := 0.0
var killed := 0
var hearts := MAX_HP
var goal := Vector3()
var aim_dir := Vector3(0,0,1)
var moving := 0.0
var facing := 0.0
var test_mode := ""
var output := ""
var bench_last_usec := 0
var stats: Array[float] = []
var capture_busy := false
var captured := {}
var evidence_done := false
var attack_count := 0
var received_count := 0
var motion_distance := 0.0
var telegraph: MeshInstance3D
var glows: Array[Node3D] = []
var shadow_sun: DirectionalLight3D
var camera_base := Vector3()
var recording := false
var stage_s := 0.0
var end_time := 0.0
var flash_material: StandardMaterial3D
var web_audit := false
var web_next := .0
var residents: Array[Dictionary] = []
var cape_mesh: MeshInstance3D
var phase_idle := 0.0
var min_gap := 99.0
var sampled_gaps := 0
var max_npcs_walked := 0
var roof_all_frames := true
var roof_frames := 0
var bounce_cut := 0.0

func _ready() -> void:
    rng.seed = 9486
    if OS.has_feature("web"):
        web_audit=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('audit')==='1'",true))
    var args := OS.get_cmdline_user_args()
    for arg in args:
        if arg.begins_with("mode="): test_mode = arg.trim_prefix("mode=")
        if arg.begins_with("out="): output = arg.trim_prefix("out=")
    add_child(WORLD.instantiate())
    create_lighting()
    create_water()
    collect_roof_points()
    flash_material=flat(Color(1.0,.76,.53,.43),.16,true)
    actor = HERO.instantiate()
    add_child(actor)
    actor.position = Vector3(.22,elevation(.22,1.72),1.72)
    for name in ["Corps","Tete","Cape","BrasG","BrasD","AvantG","AvantD","JambeG","JambeD","TibiaG","TibiaD","OeilG","OeilD","SourcilG","SourcilD","ExpressionBouche"]:
        joints[name] = actor.find_child(name,true,false)
    cape_mesh=actor.find_child("Tissu",true,false) as MeshInstance3D
    add_resident(Vector3(-2.04,0,-1.89),Vector3(-1.18,0,-2.36),0)
    add_resident(Vector3(.29,0,-3.04),Vector3(-.69,0,-3.33),1)
    add_resident(Vector3(1.37,0,-2.24),Vector3(1.71,0,-3.14),2)
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = HUD.new()
    layer.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.swing.connect(attack)
    camera = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = CAMERA_H
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.current = true
    camera.far = 85.0
    add_child(camera)
    camera_base = Vector3(.10,.24,-2.50)
    move_camera(1.0)
    if test_mode == "bench":
        for i in range(20):
            create_mob(Vector3(-2.08+(i%5)*1.03,0,-2.1+floorf(float(i)/5.0)*1.28),i)
        hud.hint = "Charge : 20 Rochepinces animés"
    else:
        create_mob(Vector3(-1.55,0,.27),0)
        create_mob(Vector3(1.60,0,-1.34),1)
    if test_mode in ["proof","movie","test"]:
        call_deferred("scripted_walk")
func elevation(x: float, z: float) -> float:
    var y := -z
    var shore := -3.4+.55*sin(.48*y)+.33*cos(.88*y)
    if x < shore: return -.56+minf(0,x-shore)*.16
    if x < shore+1.3: return -.40+.40*(x-shore)/1.3
    return maxf(0,y-1.6)*.080+maxf(0,x-3)*.10+.14*sin(x*.59+y*.36)+.077*cos(y*1.10-x*.42)-.045
func create_lighting() -> void:
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color("#7dabb0")
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color("#bfdae5")
    e.ambient_light_energy = .35
    e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
    e.fog_enabled = true
    e.fog_light_color = Color("#9fc6b9")
    e.fog_density = .010
    var env := WorldEnvironment.new()
    env.environment = e
    add_child(env)
    shadow_sun = DirectionalLight3D.new()
    shadow_sun.rotation_degrees = Vector3(-48.0,-29.0,0)
    shadow_sun.light_color = Color("#ffdeae")
    shadow_sun.light_energy = .76
    shadow_sun.shadow_enabled = true
    shadow_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    shadow_sun.directional_shadow_max_distance = 32.0
    shadow_sun.shadow_bias = .075
    add_child(shadow_sun)
    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-31,131,0)
    fill.light_color = Color("#a3dad8")
    fill.light_energy = .14
    add_child(fill)
func create_water() -> void:
    var water := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(39,44)
    plane.subdivide_width = 28
    plane.subdivide_depth = 31
    water.mesh = plane
    var material := ShaderMaterial.new()
    material.shader = WATER
    water.material_override = material
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(water)
    water.position = Vector3(-8,-.321,0)
func create_mob(p: Vector3,i: int) -> void:
    var node := ENEMY.instantiate() as Node3D
    add_child(node)
    p.y = elevation(p.x,p.z)
    node.position = p
    if test_mode == "bench":
        node.scale = Vector3.ONE*.65
        node.rotation.y = -1.1+float(i%5)*.49
    else:
        node.scale = Vector3.ONE*.93
    var parts := {}
    for key in ["Carapace","PinceG","PinceD","PatteG0","PatteG1","PatteG2","PatteD0","PatteD1","PatteD2"]:
        parts[key] = node.find_child(key,true,false)
    mobs.append({"n":node,"parts":parts,"shell":parts.Carapace.find_children("*","MeshInstance3D",true,false),"lit":false,"hp":3,"time":0.0,"phase":float(i)*.83,"mode":0,"home":p,"hurt":0.0,"aim":Vector3(0,0,1),"ring":null})
func keyboard() -> Vector2:
    return Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_Q)),float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_Z)))
func walk(vec: Vector2,dt: float) -> void:
    var v := vec.limit_length()
    if v.length() <= .08:
        moving = move_toward(moving,0.0,dt*9.0)
        return
    var right := camera_right()
    var south := Vector3(-right.z,0,right.x)
    var dir := (v.x*right+v.y*south).normalized()
    if atk < 0:
        aim_dir = dir
        facing = atan2(dir.x,dir.z)
    var speed := 2.95 if atk < 0 else .7
    var dest := actor.position+dir*dt*speed
    if test_mode!="bench":
        for monster in mobs:
            if monster.hp>0 and Vector2(dest.x-monster.n.position.x,dest.z-monster.n.position.z).length()<.73:
                return
    dest.x = clampf(dest.x,-2.30,5.40)
    dest.z = clampf(dest.z,-2.7,5.9)
    for q in [Vector2(-1.35,-3.7),Vector2(1.13,-5.25),Vector2(3.43,-3.58),Vector2(3.8,1.7),Vector2(4.1,2.6)]:
        if Vector2(dest.x,dest.z).distance_to(q)<.55: return
    dest.y = elevation(dest.x,dest.z)
    motion_distance += actor.position.distance_to(dest)
    actor.position = dest
    moving = move_toward(moving,1.0,dt*11.0)
func attack() -> void:
    if atk >= 0.0: return
    atk = 0.0
    hit_committed = false
    var close := 2.22
    for m in mobs:
        if m.hp<=0: continue
        var distance: float = actor.position.distance_to(m.n.position)
        if distance<close:
            close=distance
            aim_dir=(m.n.position-actor.position)*Vector3(1,0,1)
            aim_dir=aim_dir.normalized()
    facing=atan2(aim_dir.x,aim_dir.z)
func strike() -> void:
    hit_committed=true
    blade_fx(actor.position+aim_dir*.32+Vector3.UP*1.02,aim_dir,false)
    for m in mobs:
        if m.hp<=0: continue
        var delta: Vector3=m.n.position-actor.position
        var r:=Vector2(delta.x,delta.z).length()
        if r>2.05 or (r>.66 and aim_dir.dot(delta.normalized())<.18): continue
        m.hp-=1
        attack_count+=1
        m.hurt=.31
        if is_instance_valid(m.ring):m.ring.queue_free()
        m.ring=null
        m.time=.30
        m.mode=3
        var p: Vector3 = m.n.position
        m.n.position += aim_dir*.36
        m.n.position.y = elevation(m.n.position.x,m.n.position.z)
        number("24",p+Vector3.UP*1.61+aim_dir*.6+Vector3(.32,0,-.08),Color("#ffe0a2"))
        sparks(p+Vector3.UP*.80,aim_dir,Color("#ffe19a"),12)
        frozen=.034
        shake=.16
        if m.hp==0:
            killed+=1
            m.time=.54
            m.mode=4
            if killed==2:
                hud.objective="Le passage est sûr"
                hud.hint="La vigie peut souffler"
            else:
                hud.hint="Encore un Rochepince"
func flat(tone: Color,brightness: float = .0,alpha: bool = false) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color=tone
    if alpha:
        m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    if brightness>0:
        m.emission_enabled=true
        m.emission=tone
        m.emission_energy_multiplier=brightness
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    return m
func arc_mesh(rad: float,start: float,end: float,rim: float) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(26):
        var a := lerpf(start,end,float(i)/26)
        var b := lerpf(start,end,float(i+1)/26)
        var v := Vector3(sin(a),0,cos(a))
        var w := Vector3(sin(b),0,cos(b))
        st.add_vertex(v*rad);st.add_vertex(w*rad);st.add_vertex(w*(rad-rim))
        st.add_vertex(v*rad);st.add_vertex(w*(rad-rim));st.add_vertex(v*(rad-rim))
    return st.commit()
func blade_fx(p: Vector3,dir: Vector3,foe: bool) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh=arc_mesh(1.27,-1.29,1.17,.23)
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var m:=flat(Color("#ffcf80") if not foe else Color("#ff9677"),.55,true)
    m.no_depth_test=true
    n.material_override=m
    add_child(n)
    n.position=p
    n.rotation=Vector3(.34,atan2(dir.x,dir.z),-.28 if not foe else .11)
    effects.append({"n":n,"kind":0,"t":.22,"max":.22})
    return n
func warn(m: Dictionary) -> void:
    var ring := MeshInstance3D.new()
    ring.mesh=arc_mesh(1.08,-1.28,1.28,.19)
    ring.material_override=flat(Color("#ee865e65"),.2,true)
    ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(ring)
    ring.position=m.n.position+Vector3.UP*.058
    ring.rotation.y=atan2(m.aim.x,m.aim.z)
    m.ring=ring
func number(value: String,p: Vector3,color: Color) -> void:
    var n := Label3D.new()
    n.text=value
    n.font_size=64
    n.outline_size=16
    n.outline_modulate=Color("#442c49")
    n.modulate=color
    n.pixel_size=.0076
    n.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    n.no_depth_test=true
    add_child(n)
    n.position=p
    effects.append({"n":n,"kind":1,"t":.61,"max":.61})
func sparks(p: Vector3,dir: Vector3,tone: Color,n: int) -> void:
    for i in range(n):
        var o:=MeshInstance3D.new()
        var c:=BoxMesh.new()
        c.size=Vector3(.078,.039,.127)*rng.randf_range(.60,1.26)
        o.mesh=c
        o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        o.material_override=flat(tone,.6)
        o.position=p
        add_child(o)
        effects.append({"n":o,"kind":2,"t":.31,"max":.31,"v":Vector3(rng.randf_range(-2.7,2.7),rng.randf_range(.9,3.6),rng.randf_range(-2.7,2.7))+dir*1.9})
func hit_actor(m: Dictionary) -> void:
    if hurt>0.0: return
    hearts-=1
    received_count+=1
    hurt=.53
    shake=.18
    number("–1",actor.position+Vector3.UP*2.35,Color("#ffb095"))
    sparks(actor.position+Vector3.UP*1.1,m.aim,Color("#ff9d87"),8)
    if hearts<=0:
        hearts=MAX_HP
        actor.position=Vector3(.3,elevation(.3,2.1),2.1)
        hud.hint="La vigie se relève"
func update_mob(m: Dictionary,dt: float) -> void:
    var n: Node3D=m.n
    var part: Dictionary=m.parts
    if not n.visible: return
    m.hurt=maxf(0,m.hurt-dt)
    m.time=maxf(0,m.time-dt)
    var lit: bool = m.hurt>.21
    if lit!=m.lit:
        m.lit=lit
        for piece in m.shell: piece.material_overlay=flash_material if lit else null
    if m.mode==4:
        n.rotation.z=lerpf(n.rotation.z,1.35,dt*7)
        n.scale*=1-dt*3.0
        if m.time<=0.0: n.hide()
        return
    var d: Vector3=actor.position-n.position
    var r:=Vector2(d.x,d.z).length()
    var gait_now:=0.0
    if test_mode=="bench":
        gait_now=1
        n.position.x=m.home.x+sin(clock*1.3+m.phase)*.13
        n.position.z=m.home.z+cos(clock*1.5+m.phase)*.09
    elif m.mode==1:
        if m.time<=0:
            m.mode=2
            m.time=.22
            if is_instance_valid(m.ring):m.ring.queue_free()
            m.ring=null
            blade_fx(n.position+m.aim*.35+Vector3.UP*.34,m.aim,true)
    elif m.mode==2:
        n.position+=m.aim*dt*2.7
        gait_now=1.0
        if r<1.62: hit_actor(m)
        if m.time<=0:
            m.mode=3
            m.time=.44
    elif m.mode!=3 or m.time<=0:
        m.mode=0
        var dir:=Vector3(d.x,0,d.z).normalized()
        if r<4.2 and clock>.98:
            n.rotation.y=lerp_angle(n.rotation.y,atan2(dir.x,dir.z),dt*8)
            if r<1.69 and clock>1.32:
                m.mode=1
                m.time=.68
                m.aim=dir
                warn(m)
            elif r>1.60:
                n.position+=dir*dt*1.36
                gait_now=1.0
    if test_mode!="bench":
        separate_enemy(m)
    n.position.y=elevation(n.position.x,n.position.z)
    var pulse:= sin(clock*14+m.phase)*gait_now
    for i in range(3):
        part["PatteG"+str(i)].rotation.x=sin(clock*14+m.phase+i*2.1)*.34*gait_now
        part["PatteD"+str(i)].rotation.x=-sin(clock*14+m.phase+i*2.1)*.34*gait_now
    part.Carapace.position.y=.64+absf(pulse)*.083
    part.Carapace.rotation.x=-m.hurt*2.0+(.28 if m.mode==1 else -.27 if m.mode==2 else .0)
    part.PinceD.rotation.x=pulse*.17+(.73 if m.mode==1 else -1.03 if m.mode==2 else .0)
    part.PinceG.rotation.x=-pulse*.14+(.42 if m.mode==1 else -.78 if m.mode==2 else .0)
    part.PinceD.rotation.y=-.44 if m.mode==1 else .27 if m.mode==2 else .0
    part.PinceG.rotation.y=.35 if m.mode==1 else -.23 if m.mode==2 else .0
    part.Carapace.scale=Vector3.ONE*(1.0+m.hurt*.46)
func add_resident(home: Vector3,end: Vector3,i: int) -> void:
    var node := RESIDENT.instantiate() as Node3D
    add_child(node)
    node.scale=Vector3.ONE*(.73+.065*i)
    var parts := {}
    for key in ["Corsage","Visage","MancheG","MancheD","MainG","MainD","PiedG","PiedD","Cabas"]:
        parts[key]=node.find_child(key,true,false)
    residents.append({"n":node,"parts":parts,"home":home,"end":end,"phase":float(i)*.97,"path":i,"traveled":0.0})
func update_residents(dt: float) -> void:
    var active := 0
    for v in residents:
        var n: Node3D=v.n
        var p: Dictionary=v.parts
        var rate := .78+float(v.path)*.12
        var phase: float=clock*rate+v.phase
        var t := .5+.5*sin(phase)
        var dest: Vector3=v.home.lerp(v.end,smoothstep(.15,.83,t))
        dest.y=elevation(dest.x,dest.z)
        var direction := dest-n.position
        var moving_now:=absf(cos(phase)) if t>.15 and t<.83 else .0
        if clock>.08:
            v.traveled+=direction.length()
            if v.traveled>.25:active+=1
        n.position=dest
        if moving_now>.10:
            n.rotation.y=lerp_angle(n.rotation.y,atan2(direction.x,direction.z),dt*8)
        elif v.path!=1:
            n.rotation.y=lerp_angle(n.rotation.y,.22 if v.path==0 else -.40,dt*4)
        var gait_now:=sin(clock*10.4+v.phase)*moving_now
        var work_now:=sin(clock*5.7+v.phase)*(1-moving_now)
        p.Corsage.position.y=.78+absf(gait_now)*.04
        p.Corsage.rotation.x=.07*sin(clock*2.7+v.phase)+maxf(0,work_now)*.18
        p.Visage.rotation.z=work_now*.11
        p.PiedG.rotation.x=gait_now*.68
        p.PiedD.rotation.x=-gait_now*.68
        p.MancheG.rotation.x=-.44-gait_now*.18-work_now*.27
        p.MancheD.rotation.x=-.53+gait_now*.16+work_now*.31
        p.MainG.rotation.x=-.37+work_now*.11
        p.MainD.rotation.x=-.43-work_now*.23
        p.Cabas.rotation.z=gait_now*.15+work_now*.11
    max_npcs_walked=maxi(max_npcs_walked,active)
func camera_right() -> Vector3:
    return Vector3(13.45,0,-CAMERA_X).normalized()
func separate_enemy(m: Dictionary) -> void:
    var n: Node3D=m.n
    var g := (n.position-actor.position)*Vector3(1,0,1)
    var right := camera_right()
    var sign_side := signf(g.dot(right))
    if absf(g.dot(right))<.035:
        sign_side=1.0 if m.phase>0.1 else -1.0
    if g.length()<BODY_GAP:
        g=(g.normalized() if g.length()>.015 else right*sign_side)*BODY_GAP
    var floor_depth := absf(g.dot(Vector3(-right.z,0,right.x)))
    if g.length()<2.3 and floor_depth<1.71 and absf(g.dot(right))<SCREEN_GAP_X:
        g+=right*(SCREEN_GAP_X*sign_side-g.dot(right))
    n.position.x=actor.position.x+g.x
    n.position.z=actor.position.z+g.z
    if g.length()<2.30:
        min_gap=minf(min_gap,g.length())
        sampled_gaps+=1
func animate_actor(dt: float) -> void:
    if moving>.03:
        gait+=dt*(10.3+moving*3.1)
    phase_idle+=dt
    var w:=sin(gait)*moving
    var support:=cos(gait)*moving
    var bob:=absf(w)*.091+sin(clock*3.2)*.020
    var wind_up:=0.0
    var follow:=0.0
    var recover:=0.0
    if atk>=0:
        var t:=clampf(atk/DUR,0.0,1.0)
        wind_up=smoothstep(0,.27,t)*(1-smoothstep(.28,.47,t))
        follow=smoothstep(.25,.57,t)*(1-smoothstep(.63,1.0,t))
        recover=clampf(wind_up+follow,0,1)
    var torque:=follow*1.52-wind_up*.84
    actor.rotation.y=lerp_angle(actor.rotation.y,facing,minf(1,dt*19.0))
    joints.Corps.position=Vector3(support*.069,1.08+bob-recover*.095,-follow*.116)
    joints.Corps.rotation=Vector3(w*.064-hurt*.84+wind_up*.19-follow*.31,-torque*.42+support*.15,w*.106+hurt*.35+follow*.18)
    var glance:=sin(clock*.79)*.11*(1-moving)*(1-recover)
    joints.Tete.rotation=Vector3(-w*.058+wind_up*.12-follow*.21,glance+torque*.24,-support*.07)
    joints.Cape.rotation=Vector3(.19*moving+.105*sin(gait*.56),0,.085*cos(clock*3.0)-torque*.21)
    if is_instance_valid(cape_mesh) and cape_mesh.get_blend_shape_count()>=2:
        cape_mesh.set_blend_shape_value(0,clampf(.20+.20*sin(clock*4.4)+moving*.27+follow*.36,0,1))
        cape_mesh.set_blend_shape_value(1,clampf(.22*cos(clock*2.8)+torque*.32+support*.20,-.77,.85))
    joints.BrasG.rotation=Vector3(-w*.56+wind_up*.49-follow*.59,follow*.34,.13+recover*.45)
    joints.BrasD.rotation=Vector3(w*.54+wind_up*.99-follow*1.57,-wind_up*.91+follow*.74,-wind_up*.29+follow*.79)
    joints.AvantD.rotation=Vector3(.27-wind_up*1.29+follow*.48,wind_up*.23,-follow*.23)
    joints.AvantG.rotation=Vector3(.21+maxf(0,w)*.37+recover*.81,0,.19+wind_up*.30)
    for i in range(2):
        var tag: String=["G","D"][i]
        var phase:=w*(-1 if i==0 else 1)
        var lift:=support*(-1 if i==0 else 1)
        joints["Jambe"+tag].rotation=Vector3(phase*.75+follow*.10,phase*.075,lift*.080)
        joints["Tibia"+tag].rotation=Vector3(maxf(0,-phase)*.93+maxf(0,lift)*.16+wind_up*.17,0,lift*.032)
    var blink_time:=fmod(clock+1.03,4.2)
    var blink:=sin(blink_time/.18*PI) if blink_time<.18 else .0
    var eyes:=maxf(.14,1.0-blink*.91-hurt*.78-wind_up*.27)
    for tag in ["G","D"]:
        joints["Oeil"+tag].scale.y=eyes
        var side: float=-1.0 if tag=="G" else 1.0
        joints["Sourcil"+tag].rotation.z=side*(wind_up*.44+hurt*.59)-support*.17
        joints["Sourcil"+tag].position.y=.321+follow*.029+(1-moving)*.010*sin(clock*2+side)
    var relieved:=1.0 if killed==2 else .0
    joints.ExpressionBouche.scale=Vector3(1.0+relieved*.33,.74+follow*1.65+hurt*2.10+relieved*.14,1.0)
    joints.ExpressionBouche.rotation.z=relieved*.09
func update_effects(dt: float) -> void:
    for i in range(effects.size()-1,-1,-1):
        var f:=effects[i]
        f.t-=dt
        if f.t<=0:
            f.n.queue_free()
            effects.remove_at(i)
            continue
        var t: float=f.t/f.max
        if f.kind==0:
            f.n.rotation.y+=dt*6.0
            f.n.scale=Vector3.ONE*(1.16-t*.12)
            var c: Color=f.n.material_override.albedo_color
            c.a=t*.92
            f.n.material_override.albedo_color=c
        elif f.kind==1:
            f.n.position.y+=dt*.80
            var c: Color=f.n.modulate
            c.a=minf(1,t*3.2)
            f.n.modulate=c
        else:
            f.v.y-=dt*7.0
            f.n.position+=f.v*dt
            f.n.rotation+=Vector3(3.1,8.0,4.0)*dt
            f.n.scale=Vector3.ONE*maxf(.14,t)
func collect_roof_points() -> void:
    for spec in ROOFS:
        var x: float=spec[0]
        var z: float=-spec[1]
        var width: float=spec[2]
        var depth: float=spec[3]
        var height: float=spec[4]
        var rotation_y: float=spec[5]
        for end in [-1,1]:
            for side in [-1,0,1]:
                var lx: float=side*width*.64
                var lz: float=end*depth*.69
                var y: float=elevation(x,z)+height*(.96 if side!=0 else 1.0)+(.65*width+.07 if side==0 else .03)
                roof_points.append(Vector3(x+lx*cos(rotation_y)+lz*sin(rotation_y),y,z-lx*sin(rotation_y)+lz*cos(rotation_y)))
func move_camera(dt: float) -> void:
    var q:=actor.position
    var aspect:=get_viewport().get_visible_rect().size.aspect()
    camera.size=maxf(CAMERA_H,7.45/maxf(.25,aspect))
    var target:=Vector3(.35+clampf(q.x*.083,-.18,.18),.26,-2.45+clampf(q.z*.12,-.36,.40))
    camera_base=camera_base.lerp(target,minf(1,dt*3.2))
    var shift:=Vector3(sin(clock*157)*shake*.13,cos(clock*134)*shake*.09,0)
    camera.position=camera_base+Vector3(CAMERA_X,9.20,13.45)+shift
    camera.look_at(camera_base+Vector3.UP*.09)
    if test_mode=="proof" or test_mode=="movie":
        var safe:=Rect2(Vector2(9,115),get_viewport().get_visible_rect().size-Vector2(18,245))
        for anchor in roof_points:
            if not safe.has_point(camera.unproject_position(anchor)):
                roof_all_frames=false
        roof_frames+=1
func _process(delta: float) -> void:
    var dt:=minf(delta,.045)
    clock+=dt
    if test_mode=="bench" and bench_last_usec!=0:
        stats.append(float(Time.get_ticks_usec()-bench_last_usec)/1000.0)
    if test_mode=="bench" and clock>1.8: bench_last_usec=Time.get_ticks_usec()
    if test_mode=="bench" and stats.size()>=300:
        if not evidence_done:
            evidence_done=true
            finish_bench()
        return
    shake=maxf(0,shake-dt)
    hurt=maxf(0,hurt-dt)
    frozen=maxf(0,frozen-dt)
    if frozen<=0:
        walk(hud.aim+keyboard(),dt)
        if atk>=0:
            atk+=dt
            if not hit_committed and atk>=HIT_AT: strike()
            if atk>=DUR: atk=-1
        for m in mobs: update_mob(m,dt)
        animate_actor(dt)
    update_residents(dt)
    update_effects(dt)
    move_camera(dt)
    hud.life=hearts
    hud.eliminated=killed
    if web_audit and clock>=web_next:
        web_next=clock+.12
        var info: Dictionary={"distance":motion_distance,"hits":attack_count,"cleared":killed,"hp":hearts,"running":true}
        JavaScriptBridge.eval("window.guetAudit="+JSON.stringify(info),true)
func delay(t: float) -> void:
    await get_tree().create_timer(t).timeout
func touch(p: Vector2,idx: int,pressed: bool) -> void:
    var e:=InputEventScreenTouch.new()
    e.position=get_viewport().get_final_transform()*p;e.pressed=pressed;e.index=idx
    Input.parse_input_event(e)
func gesture(dx: float,dy: float,t: float) -> void:
    var p: Vector2=hud.stick_center()+Vector2(dx,dy)
    touch(p,0,true)
    await delay(t)
    touch(p,0,false)
func tap_blade() -> void:
    touch(hud.blade_center(),1,true)
    touch(hud.blade_center(),1,false)
func snap(n: String) -> void:
    if test_mode!="proof": return
    await RenderingServer.frame_post_draw
    var img:=get_viewport().get_texture().get_image()
    var err:=img.save_png(output.path_join(n+".png"))
    if err!=OK: push_error("Écriture capture: "+str(err))
func move_toward_mob(m: Dictionary) -> void:
    var d: Vector3 = m.n.position-actor.position
    var planar:=Vector2(d.x,d.z).length()
    if planar<1.48: return
    var right:=camera_right()
    var south:=Vector3(-right.z,0,right.x)
    var v:=Vector2(d.dot(right),d.dot(south)).normalized()*35
    await gesture(v.x,v.y,clampf((planar-1.40)/2.95,.10,.9))
func scripted_walk() -> void:
    await delay(.75)
    await snap("01-village")
    await gesture(-24,-24,.29)
    await delay(.59)
    await snap("01b-menace")
    await delay(.37)
    for i in range(3):
        await move_toward_mob(mobs[0])
        tap_blade()
        await delay(.19)
        if i==0: await snap("02-impact")
        await delay(.42)
    await gesture(-14,-30,.49)
    await delay(.30)
    await snap("03-jetee")
    for i in range(8):
        if mobs[1].hp<=0:break
        await move_toward_mob(mobs[1])
        tap_blade()
        await delay(.59)
    await snap("04-apres")
    await gesture(12,33,.88)
    await gesture(29,-12,.51)
    if test_mode=="movie":
        await gesture(-27,20,.60)
        await delay(.75)
        await gesture(-20,-28,.70)
        await delay(.95)
        await gesture(32,0,.77)
        await delay(.36)
        await gesture(16,28,.63)
        await delay(.7)
        await gesture(-26,12,.49)
        await delay(1.4)
    print("PARCOURS rendu=%s coordonnées_logiques=%s distance=%.2f contacts=%d monstres=%d blessures=%d" % [get_viewport().get_texture().get_size(),get_viewport().get_visible_rect().size,motion_distance,attack_count,killed,received_count])
    print("AUDIT echantillons_melee=%d distance_corps_min=%.3f habitants_deplaces=%d cadres_toits=%d sommets_toits_en_zone=%s" % [sampled_gaps,min_gap,max_npcs_walked,roof_frames,roof_all_frames])
    var passed: bool=motion_distance>3.0 and attack_count>=6 and killed==2 and max_npcs_walked==3 and min_gap>=BODY_GAP-.002 and roof_all_frames
    if not passed: push_error("Parcours tactile incomplet")
    get_tree().quit(0 if passed else 1)
func finish_bench() -> void:
    stats.sort()
    var median:=(stats[149]+stats[150])*.5
    var p95:=stats[int(ceil(stats.size()*.95))-1]
    var total:=0.0
    for m in stats: total+=m
    var visible:=0
    for m in mobs:
        if camera.is_position_in_frustum(m.n.position+Vector3.UP*.7):visible+=1
    print("BENCH 300 images; %d dans le cadre; moyenne=%.2f ms; médiane=%.2f ms; p95=%.2f ms" % [visible,total/stats.size(),median,p95])
    if not output.is_empty():
        await RenderingServer.frame_post_draw
        get_viewport().get_texture().get_image().save_png(output.path_join("20-ennemis.png"))
    get_tree().quit(0 if visible==20 else 1)
