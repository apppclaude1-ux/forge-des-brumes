extends Node3D
const MODEL=preload("res://art/buste.glb")
const UI=preload("res://scenes/cartel.gd")
var animal:Node3D
var cam:Camera3D
var hud:Control
var stage:WorldEnvironment
var stand:Node3D
var bare:StandardMaterial3D
var clay_eyes:StandardMaterial3D
var coat:=ShaderMaterial.new()
var eye_surface:=ShaderMaterial.new()
var skin:Array[MeshInstance3D]=[]
var flora:Array[MeshInstance3D]=[]
var steel:Array[MeshInstance3D]=[]
var hidden_rest:Array[MeshInstance3D]=[]
var mode:=""
var out:=""
var at:=0.
var current_view:=0
var drag_index:=-1
var target_angle:=.975
var yaw:=.975
var close_size:=7.15
var wanted_size:=7.15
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
    animal=MODEL.instantiate()
    add_child(animal)
    var model_meshes:=animal.find_children("*","MeshInstance3D",true,false)
    for value in model_meshes:
        var m:=value as MeshInstance3D
        var n:=str(m.name).to_lower()
        if n.begins_with("cheval") or n.begins_with("œil") or n.begins_with("oeil") or n.begins_with("il_"):
            skin.append(m)
        elif n.begins_with("crins"):flora.append(m)
        else:steel.append(m)
    if skin.is_empty() or steel.size()<2:
        push_error("Sculpture ou plaques non importées : "+str(model_meshes))
        get_tree().quit(1);return
    if mode=="test":
        print("ENCOCHE_ASSETS peau_yeux=%d crins=%d armure_fixations=%d" % [skin.size(),flora.size(),steel.size()])
        get_tree().quit(0);return
    bare=mat(Color("#aca59b"),.81)
    clay_eyes=mat(Color("#6d655e"),.57)
    build_surfaces()
    studio_lights();floor_space()
    cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.keep_aspect=Camera3D.KEEP_HEIGHT
    cam.current=true;cam.far=54;add_child(cam)
    var layer:=CanvasLayer.new();add_child(layer)
    hud=UI.new();hud.instructions=mode.is_empty();layer.add_child(hud);hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.vue.connect(switch_view)
    switch_view(0);render_pose(.975,7.15)

func mat(col:Color,rough:float=.80)->StandardMaterial3D:
    var m:=StandardMaterial3D.new();m.albedo_color=col;m.roughness=rough
    return m

func build_surfaces()->void:
    var hide_src:=Shader.new()
    hide_src.code="""shader_type spatial;
      varying vec3 pos;
      void vertex(){pos=VERTEX;}
      void fragment(){
        vec3 dye=COLOR.rgb;
        if(dye.r+dye.g+dye.b>1.82){
          float muzzle=smoothstep(1.31,1.81,pos.z);
          float freckles=sin(pos.x*119.)*sin(pos.y*162.+pos.z*103.);
          dye=mix(vec3(.263,.119,.060),vec3(.225,.179,.147),muzzle*.70)+vec3(freckles*.009);
        }
        float grain=(sin(pos.x*243.+pos.z*.9)*sin(pos.y*388.+pos.z*11.))* .009;
        ALBEDO=max(vec3(.022),dye*vec3(1.13,1.26,1.33)+grain);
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
    eye_surface.shader=eye_src

func studio_lights()->void:
    var e:=Environment.new()
    e.background_mode=Environment.BG_COLOR;e.background_color=Color("#080e15")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("#bdc6cd");e.ambient_light_energy=.49
    e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    stage=WorldEnvironment.new();stage.environment=e;add_child(stage)
    var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-38,-51,0)
    key.light_color=Color("#ffe3ca");key.light_energy=.79
    key.shadow_enabled=true;key.directional_shadow_max_distance=24
    key.shadow_bias=.21;key.shadow_normal_bias=.87;add_child(key)
    var rim:=DirectionalLight3D.new();rim.rotation_degrees=Vector3(-24,135,0)
    rim.light_color=Color("#badbeb");rim.light_energy=.56;add_child(rim)
    var b:=DirectionalLight3D.new();b.rotation_degrees=Vector3(-25,-172,0)
    b.light_color=Color("#d1c5af");b.light_energy=.16;add_child(b)

func floor_space()->void:
    var p:=PlaneMesh.new();p.size=Vector2(170,170)
    var ground:=MeshInstance3D.new();ground.mesh=p;ground.position.y=.17
    var m:=ShaderMaterial.new();var sh:=Shader.new()
    sh.code="""shader_type spatial;
      render_mode specular_disabled;
      varying vec3 wp;
      void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
      void fragment(){
        float pool=1.-smoothstep(.2,6.6,length(wp.xz*vec2(.8,.71)));
        float flecks=(sin(wp.x*218.)*sin(wp.z*178.))* .0011;
        ALBEDO=mix(vec3(.029,.049,.066),vec3(.060,.084,.103),pool)+vec3(flecks);
        ROUGHNESS=1.;
      }"""
    m.shader=sh;ground.material_override=m;add_child(ground)
    stand=Node3D.new();stand.position=Vector3(0,.141,-.66);add_child(stand)
    var base_mesh:=CylinderMesh.new()
    base_mesh.top_radius=.79;base_mesh.bottom_radius=.83;base_mesh.height=.078;base_mesh.radial_segments=72
    var foot:=MeshInstance3D.new();foot.mesh=base_mesh;foot.scale.z=1.07
    foot.material_override=mat(Color("#243137"),.67);stand.add_child(foot)
    var rim_mesh:=CylinderMesh.new()
    rim_mesh.top_radius=.835;rim_mesh.bottom_radius=.86;rim_mesh.height=.022;rim_mesh.radial_segments=72
    var lip:=MeshInstance3D.new();lip.mesh=rim_mesh;lip.position.y=-.046;lip.scale.z=1.07
    lip.material_override=mat(Color("#40505a"),.57);stand.add_child(lip)

func switch_view(index:int)->void:
    current_view=index;count_steps+=1
    for i in range(skin.size()):
        var main:=str(skin[i].name).to_lower().begins_with("cheval")
        skin[i].material_override=(bare if main else clay_eyes) if index==0 else (coat if main else eye_surface)
    for i in flora:i.visible=index>0
    for i in steel:i.visible=index>0
    if is_instance_valid(stand):stand.visible=index!=2
    wanted_size=17.6 if index==2 else (6.71 if index==1 else 7.15)
    if hud!=null:hud.update_mode(index)

func render_pose(bearing:float,framing:float)->void:
    var a:=get_viewport().get_visible_rect().size.aspect()
    cam.size=maxf(framing*.60,3.8) if a>1.0 and framing<10.0 else maxf(framing,2.18/maxf(.25,a))
    var c:=Vector3(.0,1.38,.27)
    if framing>9:c=Vector3(.0,1.35,.17)
    cam.position=c+Vector3(sin(bearing)*15.8,3.98,cos(bearing)*15.8)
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
        target_angle=clampf(target_angle-e.relative.x*.012,.35,1.97)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        drag_index=1000 if e.pressed else -1
    elif e is InputEventMouseMotion and drag_index==1000:
        target_angle=clampf(target_angle-e.relative.x*.012,.35,1.97)

func _process(d:float)->void:
    if mode=="test":return
    var dt:=minf(d,.048);at+=dt
    if mode in ["proof","movie"]:
        if at<2.30:
            render_pose(1.63,7.15)
            if at>.65:shot("01-profil-argile")
        elif at<5.0:
            var u:=smoothstep(2.30,4.24,at)
            render_pose(lerpf(1.63,.93,u),lerpf(7.15,6.71,u))
            if at>4.46:shot("02-trois-quarts-argile")
        elif at<8.60:
            if current_view!=1:switch_view(1)
            render_pose(lerpf(.93,1.13,smoothstep(5.18,8.35,at)),6.71)
            if at>7.93:shot("03-trois-quarts-armure")
        else:
            if current_view!=2:switch_view(2)
            render_pose(1.13,lerpf(6.71,17.6,smoothstep(8.60,10.10,at)))
            if at>10.9:shot("04-echelle-jeu")
        if at>12.2:
            print("ENCOCHE_NATIVE durée=%.2f vues=%d" % [at,captures.size()])
            get_tree().quit(0)
    else:
        yaw=lerpf(yaw,target_angle,minf(1,dt*11))
        close_size=lerpf(close_size,wanted_size,minf(1,dt*7))
        render_pose(yaw,close_size)
        if web_audit and at>=report_t:
            report_t=at+.15
            JavaScriptBridge.eval("window.encocheAudit="+JSON.stringify({"mode":current_view,"camera":cam.size,"angle":yaw,"etapes":count_steps,"pret":true}),true)
