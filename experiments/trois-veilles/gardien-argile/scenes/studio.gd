extends Node3D
const MODEL=preload("res://art/argile.glb")
const UI=preload("res://scenes/cartel.gd")
const AIM=[Vector3(-.015,1.059,.075),Vector3(.0,1.691,.018),Vector3(-.345,.932,.300),Vector3(.379,.940,-.071)]
const AZ=[.78,.74,-1.34,1.58]
const EL=[.14,.043,.59,.30]
const FRAME=[2.72,.64,.59,.56]
var cam:Camera3D
var hud:Control
var mode:=""
var out:=""
var at:=0.
var current_view:=0
var drag_index:=-1
var target_angle:=.78
var yaw:=.78
var height_factor:=.14
var white_height:=2.5
var focal:=Vector3(-.015,.995,.075)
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
    var main:=group.find_child("ARGILE_Corps",true,false) as MeshInstance3D
    var pieces:=group.find_children("*","MeshInstance3D",true,false)
    if main==null or pieces.size()<5:push_error("Étude non importée");get_tree().quit(1);return
    if mode=="test":
        print("ARGILE_STUDIO modèle chargé meshes=%d vues=%d" % [pieces.size(),AIM.size()])
        get_tree().quit(0);return
    studio();make_floor()
    cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.keep_aspect=Camera3D.KEEP_HEIGHT
    cam.current=true;cam.far=54;add_child(cam)
    var layer:=CanvasLayer.new();add_child(layer)
    hud=UI.new();hud.instructions=mode.is_empty();layer.add_child(hud);hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.vue.connect(switch_view)
    switch_view(0);render_pose(yaw,height_factor,white_height,focal)

func studio()->void:
    var e:=Environment.new()
    e.background_mode=Environment.BG_COLOR;e.background_color=Color("#0d171d")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#c1c6c6");e.ambient_light_energy=.54
    e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    var stage:=WorldEnvironment.new();stage.environment=e;add_child(stage)
    var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-51,0);sun.light_color=Color("#fff0da");sun.light_energy=.78
    sun.shadow_enabled=true;sun.directional_shadow_max_distance=17;sun.shadow_bias=.32;sun.shadow_normal_bias=1.02;sun.shadow_blur=1.2;add_child(sun)
    var bk:=DirectionalLight3D.new();bk.rotation_degrees=Vector3(-19,135,0);bk.light_color=Color("#d2e3f0");bk.light_energy=.52;add_child(bk)
    var f:=DirectionalLight3D.new();f.rotation_degrees=Vector3(-9,-166,0);f.light_color=Color("#d7c6b3");f.light_energy=.21;add_child(f)

func block(name:String,size:Vector3,at:Vector3,color:Color)->void:
    var box:=BoxMesh.new();box.size=size
    var b:=MeshInstance3D.new();b.name=name;b.mesh=box;b.position=at
    var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=.97;b.material_override=m;add_child(b)
func make_floor()->void:
    var p:=PlaneMesh.new();p.size=Vector2(190,190)
    var ground:=MeshInstance3D.new();ground.mesh=p;ground.position.y=.002
    var m:=ShaderMaterial.new();var sh:=Shader.new()
    sh.code="""shader_type spatial;
      render_mode specular_disabled;
      varying vec3 wp;
      void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
      void fragment(){
        float pool=1.-smoothstep(.2,4.0,length(wp.xz*vec2(.73,.63)));
        float flecks=(sin(wp.x*218.)*sin(wp.z*178.))* .0011;
        ALBEDO=mix(vec3(.028,.046,.054),vec3(.078,.106,.114),pool)+vec3(flecks);
        ROUGHNESS=1.;
      }"""
    m.shader=sh;ground.material_override=m;add_child(ground)
    block("Socle des pieds",Vector3(.85,.193,.92),Vector3(0,.099,.10),Color("#293336"))
    block("Support d’assise",Vector3(.46,.656,.528),Vector3(-.006,.516,-.148),Color("#33464a"))
    block("Assise",Vector3(.505,.041,.565),Vector3(-.007,.842,-.148),Color("#48575b"))

func switch_view(index:int)->void:
    current_view=index;count_steps+=1
    target_angle=AZ[index]
    if hud!=null:hud.update_mode(index)

func render_pose(bearing:float,lift:float,framing:float,aim:Vector3)->void:
    var a:=get_viewport().get_visible_rect().size.aspect()
    cam.size=framing*(.90 if a>1.0 else 1.0)
    cam.position=aim+Vector3(sin(bearing)*7.0,lift*7.0,cos(bearing)*7.0)
    cam.look_at(aim)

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
        target_angle=clampf(target_angle-e.relative.x*.012,-1.62,1.98)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        drag_index=1000 if e.pressed else -1
    elif e is InputEventMouseMotion and drag_index==1000:
        target_angle=clampf(target_angle-e.relative.x*.012,-1.62,1.98)

func _process(d:float)->void:
    if mode=="test":return
    var dt:=minf(d,.048);at+=dt
    if mode in ["proof","movie"]:
        if at<3.65:
            if current_view!=0:switch_view(0)
            render_pose(lerpf(.88,.52,smoothstep(.35,3.55,at)),.14,2.72,AIM[0])
            if at>.95:shot("01-assise")
        elif at<6.85:
            if current_view!=1:switch_view(1)
            render_pose(lerpf(.83,.42,smoothstep(3.65,6.70,at)),.043,.64,AIM[1])
            if at>4.55:shot("02-visage")
        elif at<10.15:
            if current_view!=2:switch_view(2)
            render_pose(lerpf(-1.19,-1.51,smoothstep(6.85,10.,at)),.59,.59,AIM[2])
            if at>8.3:shot("03-main-gauche")
        else:
            if current_view!=3:switch_view(3)
            render_pose(lerpf(1.61,1.37,smoothstep(10.15,13.50,at)),.30,.56,AIM[3])
            if at>12.:shot("04-main-droite")
        if at>13.7:
            print("ARGILE_NATIVE durée=%.2f vues=%d" % [at,captures.size()])
            get_tree().quit(0)
    else:
        yaw=lerpf(yaw,target_angle,minf(1,dt*11))
        height_factor=lerpf(height_factor,EL[current_view],minf(1,dt*8))
        focal=focal.lerp(AIM[current_view],minf(1,dt*8))
        white_height=lerpf(white_height,FRAME[current_view],minf(1,dt*7))
        render_pose(yaw,height_factor,white_height,focal)
        if web_audit and at>=report_t:
            report_t=at+.15
            JavaScriptBridge.eval("window.argileAudit="+JSON.stringify({"mode":current_view,"camera":cam.size,"angle":yaw,"etapes":count_steps,"pret":true}),true)
