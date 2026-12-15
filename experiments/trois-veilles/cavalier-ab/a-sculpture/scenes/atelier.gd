extends Node3D
const GLB=preload("res://art/cavalier-plans.glb")
const Motion=preload("res://scenes/mouvement.gd")
const DURATION=6.0
const ATLAS_FPS=12
var actor:Node3D
var cam:Camera3D
var rig:=Motion.new()
var mode:=""
var out:=""
var variant:=""
var old_path:=""
var time:=0.0
var frame_idx:=0
var rendering:=false
var roots:Array[Node3D]=[]
var reached:Array[String]=[]

func _ready()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("mode="):mode=arg.trim_prefix("mode=")
        if arg.begins_with("out="):out=arg.trim_prefix("out=")
        if arg.begins_with("variant="):variant=arg.trim_prefix("variant=")
        if arg.begins_with("old="):old_path=arg.trim_prefix("old=")
    actor=GLB.instantiate();add_child(actor)
    if variant=="original":
        var doc:=GLTFDocument.new();var state:=GLTFState.new()
        if doc.append_from_file(old_path,state)!=OK:
            push_error("Base de comparaison introuvable")
            get_tree().quit(1)
            return
        actor.free();actor=doc.generate_scene(state) as Node3D;add_child(actor)
    rig.setup(actor)
    var absent:PackedStringArray=rig.missing_pivots()
    if not absent.is_empty():
        push_error("Articulations manquantes : "+str(absent));get_tree().quit(1);return
    if mode=="test":
        rig.pose(.91,2.1,-1.0);rig.pose(0.,4.7,.58)
        var good:=actor.find_child("PointeLame",true,false)!=null and actor.find_child("TeteMonture",true,false)!=null
        print("A pivots=%d maillages=%d coupe_scriptée=%s" % [rig.PIVOTS.size(),actor.find_children("*","MeshInstance3D",true,false).size(),good])
        get_tree().quit(0 if good else 1);return
    stage(mode=="atlas")
    cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.keep_aspect=Camera3D.KEEP_HEIGHT
    cam.current=true;cam.far=45;add_child(cam)
    pose(0.0)

func stage(transparent:bool)->void:
    get_viewport().transparent_bg=transparent
    var e:=Environment.new()
    e.background_mode=Environment.BG_COLOR;e.background_color=Color("#dacbb8")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("#e4d9c8");e.ambient_light_energy=.42
    e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    var wr:=WorldEnvironment.new();wr.environment=e;add_child(wr)
    var key:=DirectionalLight3D.new()
    key.rotation_degrees=Vector3(-44,-57,0);key.light_color=Color("#ffead1");key.light_energy=.77
    key.shadow_enabled=true;key.directional_shadow_max_distance=17;key.shadow_bias=.14;key.shadow_normal_bias=.85
    add_child(key)
    var bounce:=DirectionalLight3D.new()
    bounce.rotation_degrees=Vector3(-19,142,0);bounce.light_color=Color("#c3e4ff");bounce.light_energy=.52;add_child(bounce)
    var face:=DirectionalLight3D.new()
    face.rotation_degrees=Vector3(-21,191,0);face.light_color=Color("#fff4d8");face.light_energy=.09;add_child(face)
    if transparent:return
    var p:=PlaneMesh.new();p.size=Vector2(180,180)
    var floor_node:=MeshInstance3D.new();floor_node.mesh=p
    var m:=StandardMaterial3D.new();m.roughness=1.
    m.albedo_color=Color("#938774");floor_node.material_override=m;add_child(floor_node)

func pose(t:float)->void:
    var go:=smoothstep(.15,.55,t)*(1.0-smoothstep(3.0,3.39,t))
    actor.position.z=clampf(t-.27,0.0,2.99)*1.13-1.6
    var slash:=-1.0
    if t>=3.65 and t<=5.31:slash=(t-3.65)/1.66
    rig.pose(go,t,slash)
    var dist:float=get_viewport().get_visible_rect().size.aspect()
    cam.size=maxf(8.42,4.52/maxf(.25,dist))
    if mode=="detail":cam.size=maxf(4.10,2.43/maxf(.25,dist))
    var c:=Vector3(-.06,1.43,actor.position.z+.02)
    if mode=="detail":c=Vector3(.0,2.25,actor.position.z+.94)
    cam.position=c+Vector3(7.06,2.30,4.14)*1.8;cam.look_at(c)

func capture(name_key:String)->void:
    if reached.has(name_key):return
    reached.append(name_key)
    await RenderingServer.frame_post_draw
    var im:=get_viewport().get_texture().get_image()
    var err:=im.save_png(out.path_join(name_key+".png"))
    if err!=OK:push_error("Échec capture "+name_key)

func atlas_tick()->void:
    if rendering or frame_idx>=int(DURATION*ATLAS_FPS):return
    rendering=true
    pose(float(frame_idx)/ATLAS_FPS)
    await RenderingServer.frame_post_draw
    var im:=get_viewport().get_texture().get_image()
    if not im.detect_alpha():
        push_error("Atlas refuse un fond opaque.");get_tree().quit(1);return
    var err:=im.save_png(out.path_join("%04d.png"%frame_idx))
    if err!=OK:push_error("Échec export atlas");get_tree().quit(1);return
    frame_idx+=1;rendering=false
    if frame_idx>=int(DURATION*ATLAS_FPS):
        print("A_ATLAS frames=%d fps=%d dimensions=%s" % [frame_idx,ATLAS_FPS,im.get_size()])
        get_tree().quit(0)

func _process(d:float)->void:
    if mode=="test":return
    if mode=="atlas":
        atlas_tick();return
    time+=minf(d,.045)
    pose(time if mode!="detail" else 3.47)
    if mode=="detail":
        capture("detail")
        if time>.5:get_tree().quit(0)
        return
    if mode=="proof":
        if time>=1.68:capture("marche")
        if time>=3.45:capture("arret")
        if time>=4.63:capture("coupe")
    if time>=DURATION:
        if mode in ["proof","movie"]:
            print("A_NATIVE durée=%.2f vues=%d" % [time,reached.size()])
            get_tree().quit(0)
        else:time=0.
