extends Control
signal basculer
var axe:=Vector2.ZERO
var touch_id:=-1
var veille:bool=false
var annonce:String="Traverse jusqu’à la porte"
var etat:String=""
@onready var font:Font=ThemeDB.fallback_font

func _ready() -> void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
func joy()->Vector2:
    return Vector2(59,size.y-67)
func action()->Vector2:
    return Vector2(size.x-66,size.y-67)
func down(p:Vector2,id:int)->void:
    if absf(p.x-action().x)<55 and absf(p.y-action().y)<35:
        basculer.emit()
    elif p.distance_to(joy())<63 and touch_id<0:
        touch_id=id
        move(p,id)
func move(p:Vector2,id:int)->void:
    if touch_id==id:
        axe=(p-joy()).limit_length(36)/36
        if axe.length()<.10: axe=Vector2.ZERO
func up(id:int)->void:
    if touch_id==id:
        touch_id=-1
        axe=Vector2.ZERO
func _input(e:InputEvent)->void:
    if e is InputEventScreenTouch:
        if e.pressed:down(e.position,e.index)
        else:up(e.index)
    elif e is InputEventScreenDrag:move(e.position,e.index)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
        if e.pressed: down(e.position,1000)
        else:up(1000)
    elif e is InputEventMouseMotion:move(e.position,1000)
    elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_N:basculer.emit()
func _process(_dt:float)->void:
    queue_redraw()
func pill(rect:Rect2,bg:Color,r:int)->void:
    var s:=StyleBoxFlat.new()
    s.bg_color=bg;s.border_color=Color("#efc1828a");s.set_border_width_all(1);s.set_corner_radius_all(r)
    draw_style_box(s,rect)
func text(p:Vector2,msg:String,sz:int,col:Color)->void:
    draw_string(font,p,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func centered(p:Vector2,msg:String,sz:int,col:Color)->void:
    var w:=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
    text(p-Vector2(w*.5,0),msg,sz,col)
func _draw()->void:
    var cream:=Color("#fff0cf")
    var label:="Veille" if veille else "Jour"
    pill(Rect2(15,14,66,33),Color("#192b3adc"),10)
    centered(Vector2(48,36),label,14,cream)
    if not annonce.is_empty():
        var tw:=minf(size.x-114,font.get_string_size(annonce,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+24)
        pill(Rect2(size.x-tw-15,14,tw,33),Color("#192b3ac7"),10)
        centered(Vector2(size.x-tw*.5-15,36),annonce,14,cream)
    var c:=joy()
    draw_circle(c,46,Color("#1a3245a5"))
    draw_arc(c,46,0,TAU,48,Color("#ffdda4aa"),1.4,true)
    draw_circle(c+axe*28,20,Color("#edd5a8"))
    draw_arc(c+axe*28,20,0,TAU,30,cream,1.55,true)
    c=action();pill(Rect2(c-Vector2(49,29),Vector2(98,58)),Color("#233644df"),14)
    centered(c+Vector2(0,5),"À l’aube" if veille else "Passer la nuit",14,cream)
