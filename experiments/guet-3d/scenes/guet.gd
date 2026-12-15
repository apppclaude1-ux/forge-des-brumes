extends Node3D
const HERO = preload("res://art/vigie.glb")
const ENEMY = preload("res://art/rochepince.glb")
const WORLD = preload("res://art/village.glb")
const HUD = preload("res://scenes/commandes.gd")
const WATER = preload("res://scenes/eau.gdshader")
const DUR := .43
const HIT_AT := .15
const MAX_HP := 5
const SEA := Vector3(-3.2,0,0)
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
    flash_material=flat(Color(1.0,.76,.53,.43),.16,true)
    actor = HERO.instantiate()
    add_child(actor)
    actor.position = Vector3(.22,elevation(.22,1.72),1.72)
    for name in ["Corps","Tete","Cape","BrasG","BrasD","AvantG","AvantD","JambeG","JambeD","TibiaG","TibiaD"]:
        joints[name] = actor.find_child(name,true,false)
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = HUD.new()
    layer.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.swing.connect(attack)
    camera = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 14.15
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.current = true
    camera.far = 85.0
    add_child(camera)
    camera_base = Vector3(-.84,.22,-.94)
    move_camera(1.0)
    if test_mode == "bench":
        for i in range(20):
            create_mob(Vector3(-2.08+(i%5)*1.03,0,-2.1+floorf(float(i)/5.0)*1.28),i)
        hud.hint = "Charge : 20 Rochepinces animés"
    else:
        create_mob(Vector3(-1.43,0,.37),0)
        create_mob(Vector3(1.48,0,-1.73),1)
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
    var right := Vector3(.94,0,-.34)
    var south := Vector3(.34,0,.94)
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
    var close := 1.85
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
        if r>1.63 or (r>.66 and aim_dir.dot(delta.normalized())<.18): continue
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
        if r<.86: hit_actor(m)
        if m.time<=0:
            m.mode=3
            m.time=.44
    elif m.mode!=3 or m.time<=0:
        m.mode=0
        var dir:=Vector3(d.x,0,d.z).normalized()
        if r<4.2 and clock>.98:
            n.rotation.y=lerp_angle(n.rotation.y,atan2(dir.x,dir.z),dt*8)
            if r<1.25 and clock>1.32:
                m.mode=1
                m.time=.68
                m.aim=dir
                warn(m)
            elif r>1.17:
                n.position+=dir*dt*1.36
                gait_now=1.0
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
func animate_actor(dt: float) -> void:
    if moving>.03: gait+=dt*12.2
    var w:=sin(gait)*moving
    var bob:=absf(w)*.075+sin(clock*3.2)*.018
    var swing:=0.0
    if atk>=0:
        var t:=clampf(atk/DUR,0.0,1.0)
        swing=lerpf(-1.3,2.05,smoothstep(.0,.54,t))*(1-smoothstep(.55,1.0,t))
    actor.rotation.y=lerp_angle(actor.rotation.y,facing,minf(1,dt*22.0))
    joints.Corps.position.y=1.08+bob
    joints.Corps.rotation=Vector3(w*.055-hurt*.75, -swing*.32, w*.065+hurt*.35)
    joints.Tete.rotation=Vector3(-w*.035,.07*cos(clock),-w*.04)
    joints.Cape.rotation=Vector3(.22*moving+.10*sin(gait*.56),0,.085*cos(clock*3.0)-swing*.18)
    joints.BrasG.rotation.x=-w*.49+swing*.27
    joints.BrasD.rotation.x=w*.49-swing*.81
    joints.BrasD.rotation.z=-swing*.78
    joints.AvantD.rotation.x=.22+swing*.29
    joints.AvantG.rotation.x=.16+maxf(0,w)*.28
    for i in range(2):
        var tag: String=["G","D"][i]
        var phase:=w*(-1 if i==0 else 1)
        joints["Jambe"+tag].rotation.x=phase*.64
        joints["Tibia"+tag].rotation.x=maxf(0,-phase)*.71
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
func move_camera(dt: float) -> void:
    var q:=actor.position
    var target:=Vector3(-.54+q.x*.19,.20,-1.66+q.z*.19)
    camera_base=camera_base.lerp(target,minf(1,dt*3.4))
    var shift:=Vector3(sin(clock*157)*shake*.22,cos(clock*134)*shake*.14,0)
    camera.position=camera_base+Vector3(3.70,7.85,13.4)+shift
    camera.look_at(camera_base+Vector3.UP*.07)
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
    if planar<1.17: return
    var right:=Vector3(.94,0,-.34)
    var south:=Vector3(.34,0,.94)
    var v:=Vector2(d.dot(right),d.dot(south)).normalized()*35
    await gesture(v.x,v.y,clampf((planar-1.11)/2.95,.10,.9))
func scripted_walk() -> void:
    await delay(.75)
    await snap("01-village")
    await gesture(-24,-24,.30)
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
    var passed: bool=motion_distance>3.0 and attack_count>=6 and killed==2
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
