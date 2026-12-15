extends Node3D
const MODEL=preload("res://art/ensemble.glb")
const UI=preload("res://scenes/cartel.gd")
var rider:Node3D
var study:Node3D
var mount:Node3D
var cam:Camera3D
var hud:Control
var skin:Array[MeshInstance3D]=[]
var flora:Array[MeshInstance3D]=[]
var tack:Array[MeshInstance3D]=[]
var bare:=StandardMaterial3D.new()
var coat:=ShaderMaterial.new()
var eye:=ShaderMaterial.new()
var mode:=""
var out:=""
var at:=0.
var current_view:=2
var drag_index:=-1
var target_angle:=1.00
var yaw:=1.00
var frame_size:=10.15
var target_size:=10.15
var report_t:=.0
var count_steps:=0
var web_audit:=false
var captures:Array[String]=[]

func _ready()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("mode="):mode=arg.trim_prefix("mode=")
        if arg.begins_with("out="):out=arg.trim_prefix("out=")
    if OS.has_feature("web"):
        web_audit=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('audit')==='1'",true))
    var group:=MODEL.instantiate()
    add_child(group)
    rider=group.find_child("Chevalier",true,false) as Node3D
    study=group.find_child("ArgileChevalier",true,false) as Node3D
    mount=group.find_child("Monture",true,false) as Node3D
    if not is_instance_valid(rider) or not is_instance_valid(study) or not is_instance_valid(mount):
        push_error("Il manque Monture, Chevalier ou ArgileChevalier.");get_tree().quit(1);return
    for value in mount.find_children("*","MeshInstance3D",true,false):
        var m:=value as MeshInstance3D
        var n:=str(m.name).to_lower()
        if n.begins_with("cheval") or n.begins_with("monture"):skin.append(m)
        elif n.begins_with("crins"):flora.append(m)
        else:tack.append(m)
    if mode=="test":
        print("GARDE_ASSETS surface_yeux_sabots=%d crins=%d harnachement=%d chevalier=%d argile=%d" % [skin.size(),flora.size(),tack.size(),rider.find_children("*","MeshInstance3D",true,false).size(),study.find_children("*","MeshInstance3D",true,false).size()])
        get_tree().quit(0 if skin.size()==7 and tack.size()>12 else 1);return
    build_surfaces();studio();make_floor()
    cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.keep_aspect=Camera3D.KEEP_HEIGHT
    cam.current=true;cam.far=64;add_child(cam)
    var layer:=CanvasLayer.new();add_child(layer)
    hud=UI.new();hud.instructions=mode.is_empty();layer.add_child(hud);hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.vue.connect(switch_view)
    switch_view(2);render_pose(yaw,frame_size)

func build_surfaces()->void:
    bare.albedo_color=Color("#b2a59a");bare.roughness=.82
    var hide_src:=Shader.new()
    hide_src.code="""shader_type spatial;
      varying vec3 pos;
      void vertex(){pos=VERTEX;}
      void fragment(){
        vec3 dye=COLOR.rgb;
        if(dye.r+dye.g+dye.b>1.82){
          float muzzle=smoothstep(1.38,1.88,pos.z);
          dye=mix(vec3(.267,.126,.074),vec3(.232,.180,.150),muzzle*.70);
        }
        float grain=(sin(pos.x*243.+pos.z*.9)*sin(pos.y*388.+pos.z*11.))* .009;
        ALBEDO=max(vec3(.022),dye*vec3(1.12,1.26,1.32)+grain);
        ROUGHNESS=.62+grain*.90;
        SPECULAR=.26;
      }"""
    coat.shader=hide_src
    var eye_src:=Shader.new()
    eye_src.code="""shader_type spatial;
      void fragment(){
        vec3 c=COLOR.rgb;
        if(c.r+c.g+c.b>1.7)c=vec3(.082,.042,.022);
        ALBEDO=c;
        ROUGHNESS=.27;
        SPECULAR=.49;
      }"""
    eye.shader=eye_src

func studio()->void:
    var e:=Environment.new()
    e.background_mode=Environment.BG_COLOR;e.background_color=Color("#0b1318")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#c1cbd2");e.ambient_light_energy=.55
    e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    var stage:=WorldEnvironment.new();stage.environment=e;add_child(stage)
    var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-39,-45,0);sun.light_color=Color("#fae2c6");sun.light_energy=.86
    sun.shadow_enabled=true;sun.directional_shadow_max_distance=25;sun.shadow_bias=.20;sun.shadow_normal_bias=.85;add_child(sun)
    var bk:=DirectionalLight3D.new();bk.rotation_degrees=Vector3(-23,136,0);bk.light_color=Color("#badce9");bk.light_energy=.61;add_child(bk)
    var f:=DirectionalLight3D.new();f.rotation_degrees=Vector3(-26,-170,0);f.light_color=Color("#d1c5af");f.light_energy=.24;add_child(f)

func make_floor()->void:
    var p:=PlaneMesh.new();p.size=Vector2(210,210)
    var ground:=MeshInstance3D.new();ground.mesh=p;ground.position.y=.019
    var m:=ShaderMaterial.new();var sh:=Shader.new()
    sh.code="""shader_type spatial;
      render_mode specular_disabled;
      varying vec3 wp;
      void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
      void fragment(){
        float pool=1.-smoothstep(.15,8.6,length(wp.xz*vec2(.8,.71)));
        float flecks=(sin(wp.x*218.)*sin(wp.z*178.))* .0011;
        ALBEDO=mix(vec3(.051,.077,.090),vec3(.095,.137,.151),pool)+vec3(flecks);
        ROUGHNESS=1.;
      }"""
    m.shader=sh;ground.material_override=m;add_child(ground)

func switch_view(index:int)->void:
    current_view=index;count_steps+=1
    rider.visible=index>=2
    study.visible=index==0
    for m in skin:
        var n:=str(m.name).to_lower()
        m.material_override=bare if index==0 else (coat if n.begins_with("cheval") else (eye if n.contains("oeil") else null))
    for m in flora:m.visible=index!=0
    for m in tack:m.visible=index!=0 and (index!=1 or not str(m.name).to_lower().begins_with("bard_renes"))
    target_size=17.6 if index==3 else 10.15
    if hud!=null:hud.update_mode(index)

func render_pose(bearing:float,framing:float)->void:
    var a:=get_viewport().get_visible_rect().size.aspect()
    cam.size=maxf(framing*.51,4.42) if a>1.0 and framing<13.0 else maxf(framing,4.61/maxf(.25,a))
    var c:=Vector3(.0,1.47,-.15)
    if current_view==1:c=Vector3(.0,1.20,-.15)
    cam.position=c+Vector3(sin(bearing)*16.8,4.28,cos(bearing)*16.8)
    cam.look_at(c)

func shot(n:String)->void:
    if captures.has(n):return
    captures.append(n)
    if mode!="proof" or out.is_empty():return
    await RenderingServer.frame_post_draw
    var im:=get_viewport().get_texture().get_image()
    var e:=im.save_png(out.path_join(n+".png"))
    if e!=OK:push_error("Capture non écrite : "+n)

func _unhandled_input(e:InputEvent)->void:
    if mode!="":return
    if e is InputEventScreenTouch:
        if e.pressed:drag_index=e.index
        elif e.index==drag_index:drag_index=-1
    elif e is InputEventScreenDrag and e.index==drag_index:
        target_angle=clampf(target_angle-e.relative.x*.012,.35,1.98)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        drag_index=1000 if e.pressed else -1
    elif e is InputEventMouseMotion and drag_index==1000:
        target_angle=clampf(target_angle-e.relative.x*.012,.35,1.98)

func _process(d:float)->void:
    if mode=="test":return
    var dt:=minf(d,.048);at+=dt
    if mode in ["proof","movie"]:
        if at<2.8:
            if current_view!=0:switch_view(0)
            render_pose(lerpf(1.45,1.22,smoothstep(.55,2.4,at)),10.15)
            if at>.65:shot("01-argile")
        elif at<5.55:
            if current_view!=1:switch_view(1)
            render_pose(lerpf(1.22,1.03,smoothstep(2.8,5.25,at)),10.15)
            if at>4.4:shot("02-monture")
        elif at<10.15:
            if current_view!=2:switch_view(2)
            render_pose(lerpf(1.03,.82,smoothstep(5.55,9.3,at)),10.15)
            if at>8.3:shot("03-monte")
        else:
            if current_view!=3:switch_view(3)
            render_pose(.82,lerpf(10.15,17.6,smoothstep(10.15,11.8,at)))
            if at>12.5:shot("04-echelle-jeu")
        if at>14.1:
            print("GARDE_NATIVE durée=%.2f vues=%d" % [at,captures.size()])
            get_tree().quit(0)
    else:
        yaw=lerpf(yaw,target_angle,minf(1,dt*11))
        frame_size=lerpf(frame_size,target_size,minf(1,dt*7))
        render_pose(yaw,frame_size)
        if web_audit and at>=report_t:
            report_t=at+.15
            JavaScriptBridge.eval("window.gardeAudit="+JSON.stringify({"mode":current_view,"camera":cam.size,"angle":yaw,"etapes":count_steps,"pret":true}),true)
