extends Node2D
var meta: Dictionary
var sheets: Dictionary = {}
var age := 0.0
var frame_idx := 0
var selected := -1
var capture_dir := ""
var frames_drawn := 0
var background := Color("#e1c8a4")
var fond: Texture2D
var shadow_offset := Vector2(0,0)
var stop_at := 0
var deterministic := false
func _ready() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("frame="): selected=int(arg.trim_prefix("frame="))
        if arg.begins_with("out="): capture_dir=arg.trim_prefix("out=")
        if arg.begins_with("stop="): stop_at=int(arg.trim_prefix("stop="))
        if arg=="movie":deterministic=true
    var path:="res://build/poses.json"
    if not FileAccess.file_exists(path):
        push_error("Il manque les atlas de poses.")
        get_tree().quit(2)
        return
    meta=JSON.parse_string(FileAccess.get_file_as_string(path))
    if FileAccess.file_exists("res://build/fond.png"):
        fond=ImageTexture.create_from_image(Image.load_from_file("res://build/fond.png"))
    for f in meta.frames:
        if not sheets.has(f.file):
            var im:=Image.load_from_file("res://build/"+f.file)
            sheets[f.file]=ImageTexture.create_from_image(im)
func _process(dt: float) -> void:
    if meta.is_empty():return
    frame_idx=clampi(selected,0,meta.frames.size()-1) if selected>=0 else (frames_drawn if deterministic else int(age*float(meta.fps)))%meta.frames.size()
    age+=dt
    queue_redraw()
    frames_drawn+=1
    if stop_at>0 and frames_drawn>stop_at:
        get_tree().quit()
    if not capture_dir.is_empty() and frames_drawn==8:
        await RenderingServer.frame_post_draw
        var im:=get_viewport().get_texture().get_image()
        get_tree().quit(im.save_png(capture_dir))
func _draw() -> void:
    if is_instance_valid(fond):
        draw_texture(fond,Vector2.ZERO)
    else:
        draw_rect(Rect2(0,0,390,844),background)
    if meta.is_empty():return
    var f: Dictionary=meta.frames[frame_idx]
    var offset:=Vector2(meta.offset[0],meta.offset[1])
    var r:=Rect2(f.rect[0],f.rect[1],f.rect[2],f.rect[3])
    var under:=Vector2(f.sabot[0],f.sabot[1]-1)
    # Trois glacis mats, allongés derrière les sabots ; dessin par polygones.
    for i in range(3):
        var shape:=PackedVector2Array()
        var radius:=Vector2(92.0-float(i)*13.0,12.0-float(i)*2.1)
        for k in range(26):
            var angle:=float(k)*TAU/26.0
            shape.append(under+Vector2(12+i*3,2)+Vector2(cos(angle)*radius.x,sin(angle)*radius.y))
        draw_colored_polygon(shape,Color(.11,.15,.19,.075+float(i)*.041))
    draw_texture_rect_region(sheets[f.file],Rect2(offset,r.size),r)
