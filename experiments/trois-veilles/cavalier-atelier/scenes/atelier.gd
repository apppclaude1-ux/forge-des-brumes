extends Node3D
const GLB=preload("res://art/eperon.glb")
const Motion=preload("res://scenes/mouvement.gd")
const Titles=preload("res://scenes/cartel.gd")
const DURATION=10.82
var mode:=""
var target_dir:=""
var t:=0.0
var actor:Node3D
var cam:Camera3D
var rig:=Motion.new()
var ink:=StandardMaterial3D.new()
var meshes:Array[Node]=[]
var cartel:Control
var previous_silhouette:=false
var start_key:=false
var reached:Array[String]=[]
var passes:=[]
var tracked:Dictionary={}
var bind_basis:Dictionary={}
var proven:Dictionary={}
var pending_capture:=""
var done:=false
var previous_path:=""
var spy:Node3D
var edge_tip:Node3D
var edge_heel:Node3D
var filament:MeshInstance3D
var streak:=ImmediateMesh.new()
var thread_material:=StandardMaterial3D.new()
var trace:Array[Dictionary]=[]
var web_audit:=false
var next_report:=.0
var replay_count:=0

func _ready()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("mode="):mode=arg.trim_prefix("mode=")
        if arg.begins_with("out="):target_dir=arg.trim_prefix("out=")
        if arg.begins_with("compare="):previous_path=arg.trim_prefix("compare=")
    if OS.has_feature("web"):
        web_audit=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('audit')==='1'",true))
    ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    ink.albedo_color=Color("#1c2a30")
    actor=GLB.instantiate();add_child(actor)
    meshes=actor.find_children("*","MeshInstance3D",true,false)
    rig.setup(actor)
    edge_tip=actor.find_child("PointeLame",true,false) as Node3D
    edge_heel=actor.find_child("TalonLame",true,false) as Node3D
    filament=MeshInstance3D.new();filament.mesh=streak;add_child(filament)
    filament.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    thread_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    thread_material.cull_mode=BaseMaterial3D.CULL_DISABLED
    thread_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    thread_material.vertex_color_use_as_albedo=true
    thread_material.no_depth_test=false
    var absent:PackedStringArray=rig.missing_pivots()
    for name_key in ["AvantG","GenouAvantG","AvantD","CapeA","CapeC","BrasD","PoignetD","Buste"]:
        var part:=actor.find_child(name_key,true,false) as Node3D
        if part!=null:
            tracked[name_key]=part
            bind_basis[name_key]=part.transform.basis
    if not absent.is_empty():
        push_error("Articulations manquantes : "+str(absent))
        get_tree().quit(1)
        return
    set_stage_lights()
    make_floor()
    cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.keep_aspect=Camera3D.KEEP_HEIGHT
    cam.current=true;cam.far=45;add_child(cam)
    var ui:=CanvasLayer.new();add_child(ui)
    cartel=Titles.new();ui.add_child(cartel);cartel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cartel.portable=mode.is_empty()
    run_pose(0.0)
    if mode=="test":
        verify_rig()
        return
    if mode=="compare":
        cartel.no_titles=true
        bake_comparison()

func bounds_of(root:Node3D)->AABB:
    var box:=AABB()
    var seeded:=false
    for bit in root.find_children("*","MeshInstance3D",true,false):
        var b:MeshInstance3D=bit
        var piece: AABB=b.global_transform*b.get_aabb()
        box=piece if not seeded else box.merge(piece)
        seeded=true
    return box

func bake_comparison()->void:
    var doc:=GLTFDocument.new();var share:=GLTFState.new()
    var err:=doc.append_from_file(previous_path,share)
    if err!=OK:
        push_error("Comparatif : modèle précédent indisponible")
        get_tree().quit(1)
        return
    spy=doc.generate_scene(share) as Node3D;add_child(spy)
    run_pose(.46)
    var a:=bounds_of(actor);var b:=bounds_of(spy)
    var ratio:=a.size.y/maxf(.05,b.size.y)
    spy.scale=Vector3.ONE*ratio
    spy.position=Vector3(a.get_center().x-b.get_center().x*ratio,a.position.y-b.position.y*ratio,a.get_center().z-b.get_center().z*ratio)
    for part in spy.find_children("*","MeshInstance3D",true,false):part.material_override=ink
    spy.hide()
    await RenderingServer.frame_post_draw
    get_viewport().get_texture().get_image().save_png(target_dir.path_join("comparatif-nouveau.png"))
    actor.hide();spy.show()
    await RenderingServer.frame_post_draw
    get_viewport().get_texture().get_image().save_png(target_dir.path_join("comparatif-ancien.png"))
    print("Comparatif : ancienne échelle × %.4f, même cadrage et hauteur." % ratio)
    get_tree().quit(0)

func set_stage_lights()->void:
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR;env.background_color=Color("#d3b797")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("#e4d9c8");env.ambient_light_energy=.42
    env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    var world_env:=WorldEnvironment.new();world_env.environment=env;add_child(world_env)
    var key:=DirectionalLight3D.new()
    key.rotation_degrees=Vector3(-44,-57,0);key.light_color=Color("#ffead1");key.light_energy=.77
    key.shadow_enabled=true;key.directional_shadow_max_distance=17;key.shadow_bias=.14;key.shadow_normal_bias=.85
    add_child(key)
    var bounce:=DirectionalLight3D.new()
    bounce.rotation_degrees=Vector3(-19,142,0);bounce.light_color=Color("#c3e4ff");bounce.light_energy=.52;add_child(bounce)
    var face:=DirectionalLight3D.new()
    face.rotation_degrees=Vector3(-21,191,0);face.light_color=Color("#fff4d8");face.light_energy=.09;add_child(face)

func make_floor()->void:
    var p:=PlaneMesh.new();p.size=Vector2(300,300)
    var ground:=MeshInstance3D.new();ground.mesh=p
    var mat:=ShaderMaterial.new()
    var shader:=Shader.new()
    shader.code="""shader_type spatial;
      render_mode cull_disabled, specular_disabled;
      varying vec3 world_p;
      void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
      void fragment(){
        float v=clamp(length(world_p.xz*vec2(.8,.49))*.057,0.,1.);
        float paper=(sin(world_p.z*231.72)*sin(world_p.x*215.72))*.0023;
        vec3 color=mix(vec3(.64,.526,.407),vec3(.486,.367,.274),v)+vec3(paper);
        float lane=1.-smoothstep(.059,.086,abs(world_p.x-1.11));
        float marks=1.-smoothstep(.016,.038,abs(fract(world_p.z*1.7+.5)-.5));
        float range_mask=1.-smoothstep(2.8,4.2,abs(world_p.z-.41));
        ALBEDO=mix(color,vec3(.467,.376,.271),lane*marks*range_mask*.61);
        ROUGHNESS=1.;
      }"""
    mat.shader=shader;ground.material_override=mat;add_child(ground)

func stage_ease(a:float,b:float,x:float)->float:
    var q:=clampf((x-a)/(b-a),0,1)
    return q*q*(3.0-2.0*q)

func run_pose(at:float)->void:
    var small:=stage_ease(8.15,9.42,at)
    var orbit:=stage_ease(1.48,3.54,at)
    var profile_again:=stage_ease(5.15,5.75,at)
    var bearing:=lerpf(1.46,0.94,orbit)+profile_again*.19
    var distance:float=get_viewport().get_visible_rect().size.aspect()
    var framing:=lerpf(4.53,7.36,small)
    cam.size=maxf(8.4,framing/maxf(.25,distance))
    var p:=stage_ease(1.48,1.89,at)*(1.0-stage_ease(4.64,5.22,at))
    var walk_dist:=clampf(at-1.6,0.0,3.30)*1.13
    actor.position.z=walk_dist-1.63
    var attack:=-1.0
    if at>=5.37 and at<=7.03:
        attack=(at-5.37)/1.66
    elif at>=9.06 and at<=10.63:
        attack=(at-9.06)/1.57
    rig.pose(p,at,maxf(-1,attack))
    blade_trace(at,attack)
    var mask:=at<1.53
    if mask!=previous_silhouette:
        for i in meshes:i.material_override=ink if mask else null
        previous_silhouette=mask
    var c:=Vector3(-.065,1.43,actor.position.z+.02)
    cam.position=c+Vector3(sin(bearing)*8.0,2.52-.44*small,cos(bearing)*8.0)
    cam.look_at(c,Vector3.UP)
    cartel.temps=at;cartel.queue_redraw()

func blade_trace(at:float, attack:float)->void:
    if edge_tip==null or edge_heel==null:return
    var engaging:=attack>.461 and attack<.586
    while not trace.is_empty() and at-trace.front().t>.155:trace.pop_front()
    if attack<0.0:
        if not trace.is_empty():trace.clear()
    elif engaging:
        trace.append({"t":at,"tip":edge_tip.global_position,"heel":edge_heel.global_position})
    streak.clear_surfaces()
    if trace.size()<2:return
    streak.surface_begin(Mesh.PRIMITIVE_TRIANGLES,thread_material)
    for i in range(trace.size()-1):
        var q:Dictionary=trace[i];var r:Dictionary=trace[i+1]
        var qtip:Vector3=q.tip;var rtip:Vector3=r.tip
        var qinner:Vector3=qtip.lerp(q.heel,.35);var rinner:Vector3=rtip.lerp(r.heel,.35)
        var alpha:=maxf(0.0,1.0-(at-float(q.t))/.155)
        for corner in [qtip,rtip,rinner,qtip,rinner,qinner]:
            var gleam:float=alpha*(.54 if corner==qtip or corner==rtip else .12)
            streak.surface_set_color(Color(1.0,.95,.79,gleam))
            streak.surface_add_vertex(corner)
    streak.surface_end()

func record_proof(key:String)->void:
    if reached.has(key):return
    reached.append(key)
    if mode!="proof" or target_dir.is_empty():return
    var folder:=target_dir
    await RenderingServer.frame_post_draw
    var code:=get_viewport().get_texture().get_image().save_png(folder.path_join(key+".png"))
    if code!=OK:push_error("Écriture de preuve impossible : "+key)

func verify_rig()->void:
    var arot:=func(name_key:String)->float:
        var n:Node3D=tracked[name_key]
        return n.rotation.x
    rig.pose(.94,2.31,-1.0)
    proven["opposition_marche"]=absf(arot.call("AvantD")-arot.call("AvantG"))>.055
    var before:Basis=tracked["CapeC"].basis
    rig.pose(.94,2.48,-1.0)
    proven["cape_articulee"]=not before.is_equal_approx(tracked["CapeC"].basis)
    rig.pose(0.0,6.0,.43)
    var arm_up:float=arot.call("BrasD")
    rig.pose(0.0,6.0,.59)
    var arm_down:float=arot.call("BrasD")
    proven["coupe_apres_anticipation"]=arm_up-arm_down>1.3
    var pose_basis:Basis=tracked["PoignetD"].basis
    rig.pose(.60,1.2,-1)
    rig.pose(0.0,6.0,.59)
    proven["deterministe"]=pose_basis.is_equal_approx(tracked["PoignetD"].basis)
    proven["glb_articulations"]=rig.missing_pivots().is_empty()
    proven["instanciation"]=meshes.size()>40
    proven["ancres_lame"]=edge_tip!=null and edge_heel!=null
    print(JSON.stringify(proven))
    get_tree().quit(0 if not proven.values().has(false) else 1)

func _unhandled_input(event:InputEvent)->void:
    if not mode.is_empty():return
    if (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE) or (event is InputEventScreenTouch and event.pressed):
        t=0.;next_report=0.;replay_count+=1;trace.clear()

func _process(d:float)->void:
    if mode in ["test","compare"] or done:return
    var dt:=minf(d,.045)
    t+=dt
    run_pose(t)
    if web_audit and t>=next_report:
        next_report=t+.16
        JavaScriptBridge.eval("window.atelierAudit="+JSON.stringify({"t":t,"replays":replay_count,"pivots":rig.PIVOTS.size(),"calque":cartel.size}),true)
    if mode=="proof":
        if t>=.46:record_proof("01-silhouette")
        if t>=3.40:record_proof("02-allure")
        if t>=6.355:record_proof("03-coupe")
        if t>=9.33:record_proof("04-echelle")
    if t>=DURATION:
        if mode in ["proof","movie"]:
            print("ATELIER portraits=%s durée=%.2f pivots=%d maillages=%d captures=%d" % [get_viewport().get_visible_rect().size,t,rig.PIVOTS.size(),meshes.size(),reached.size()])
            done=true
            get_tree().quit(0)
        else:t=0.0;next_report=0.;trace.clear()
