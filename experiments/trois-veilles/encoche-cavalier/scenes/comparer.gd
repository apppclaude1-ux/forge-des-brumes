extends Node3D
## Banc indépendant : charge deux GLB sans leurs caméras ni lumières.
## Boutons de style propres au projet ne font pas partie de cette preuve.
var paths:Dictionary={"a":"","b":""}
var output:=""
var cam:Camera3D
var figures:Dictionary={}
var scopes:Dictionary={}
var clay:=StandardMaterial3D.new()

func _ready()->void:
    for arg in OS.get_cmdline_user_args():
        for key in ["a","b"]:
            if arg.begins_with(key+"="):paths[key]=arg.trim_prefix(key+"=")
        if arg.begins_with("out="):output=arg.trim_prefix("out=")
    if output.is_empty() or paths.a.is_empty() or paths.b.is_empty():
        push_error("Arguments requis : a=fichier.glb b=fichier.glb out=dossier");get_tree().quit(2);return
    clay.albedo_color=Color("#b7ad9e");clay.roughness=.83
    for key in ["a","b"]:
        var doc:=GLTFDocument.new()
        var gltf:=GLTFState.new()
        var res:=doc.append_from_file(paths[key],gltf)
        if res!=OK:
            push_error("GLB non importé : "+key);get_tree().quit(2);return
        var root:=doc.generate_scene(gltf) as Node3D
        if not is_instance_valid(root):
            push_error("Scène sans racine 3D : "+key);get_tree().quit(2);return
        add_child(root)
        for node in root.find_children("*","Node",true,false):
            if node is Light3D or node is Camera3D or node is WorldEnvironment:node.free()
            elif node is Node3D and str(node.name).to_lower().begins_with("argilechevalier"):node.hide()
        var b:=bounds(root)
        if b.size.y<.15:
            push_error("Échelle de modèle invalide : "+key);get_tree().quit(2);return
        # Alignement optique annoncé : même hauteur totale du duo, rien ne force
        # ses proportions internes ni n’étire la monture.
        var ratio:=2.99/b.size.y
        root.scale=Vector3.ONE*ratio
        root.position=Vector3(-b.get_center().x*ratio,-b.position.y*ratio,-b.get_center().z*ratio)
        root.hide();figures[key]=root
        scopes[key]={"min":[b.position.x,b.position.y,b.position.z],"dimensions":[b.size.x,b.size.y,b.size.z],"ratio":ratio}
    light_and_floor();take.call_deferred()

func visible_in(node:Node3D,root:Node3D)->bool:
    var leaf:Node=node
    while leaf!=null and leaf!=root:
        if leaf is Node3D and not leaf.visible:return false
        leaf=leaf.get_parent()
    return true

func bounds(root:Node3D)->AABB:
    var bb:=AABB()
    var seeded:=false
    for q in root.find_children("*","MeshInstance3D",true,false):
        var m:=q as MeshInstance3D
        if not visible_in(m,root):continue
        var ab:AABB=m.global_transform*m.get_aabb()
        bb=ab if not seeded else bb.merge(ab)
        seeded=true
    return bb

func light_and_floor()->void:
    var e:=Environment.new()
    e.background_mode=Environment.BG_COLOR;e.background_color=Color("#17282e")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d4d7d6");e.ambient_light_energy=.48
    var w:=WorldEnvironment.new();w.environment=e;add_child(w)
    var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-45,-42,0);key.light_color=Color("#ffe7cb")
    key.light_energy=.77;key.shadow_enabled=true;key.directional_shadow_max_distance=25;key.shadow_bias=.20;key.shadow_normal_bias=.85;add_child(key)
    var rim:=DirectionalLight3D.new();rim.rotation_degrees=Vector3(-20,138,0);rim.light_color=Color("#c1ddea");rim.light_energy=.51;add_child(rim)
    var plane:=PlaneMesh.new();plane.size=Vector2(300,300)
    var p:=MeshInstance3D.new();p.mesh=plane
    var pm:=StandardMaterial3D.new();pm.albedo_color=Color("#38474a");pm.roughness=.94;p.material_override=pm;add_child(p)
    cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.keep_aspect=Camera3D.KEEP_HEIGHT
    cam.current=true;cam.far=54;add_child(cam)

func take()->void:
    var a:=get_viewport().get_visible_rect().size.aspect()
    var close:=maxf(4.45,4.90/a)
    for view in [{"name":"profil","yaw":1.5708,"size":close},{"name":"3-quarts","yaw":.87,"size":close},
                 {"name":"argile","yaw":.87,"size":close},{"name":"jeu","yaw":.87,"size":17.6}]:
        var at:=Vector3(0,1.46,0)
        cam.size=view.size;cam.position=at+Vector3(sin(view.yaw)*16.8,4.0,cos(view.yaw)*16.8);cam.look_at(at)
        for key in ["a","b"]:
            var own:Node3D=figures[key]
            var other:Node3D=figures["b" if key=="a" else "a"]
            other.hide();own.show()
            for node in own.find_children("*","MeshInstance3D",true,false):
                node.material_override=clay if view.name=="argile" else null
            await RenderingServer.frame_post_draw
            var res:=get_viewport().get_texture().get_image().save_png(output.path_join(key+"-"+view.name+".png"))
            if res!=OK:push_error("Capture comparative non écrite");get_tree().quit(1);return
    var f:=FileAccess.open(output.path_join("alignement.json"),FileAccess.WRITE)
    if f!=null:f.store_string(JSON.stringify(scopes,"  ")+"\n")
    print("BANC_3D preuves=8 largeur=",get_viewport().size.x," hauteur=",get_viewport().size.y," modèle=",scopes)
    get_tree().quit(0)
