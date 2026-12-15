extends Control
signal swing
var aim := Vector2.ZERO
var joystick := -1
var glow := 0.0
var life := 5
var eliminated := 0
var objective := "Repousse les Rochepinces"
var hint := "Approche puis frappe"
var benchmark := false
var mouse_mode := false
const IVORY := Color("#fff1d2")
const GOLD := Color("#ffd487")
const PANEL := Color("#162a36ed")
const TEAL := Color("#3d6569")
@onready var font: Font = ThemeDB.fallback_font

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    process_mode = Node.PROCESS_MODE_ALWAYS

func stick_center() -> Vector2:
    return Vector2(63.0, size.y-69.0)
func blade_center() -> Vector2:
    return Vector2(size.x-59.0, size.y-68.0)
func touch_down(p: Vector2, idx: int) -> void:
    if p.distance_to(blade_center()) < 50.0:
        glow = 0.24
        swing.emit()
    elif p.distance_to(stick_center()) < 61.0 and joystick == -1:
        joystick = idx
        touch_drag(p, idx)
func touch_drag(p: Vector2, idx: int) -> void:
    if joystick == idx:
        aim = (p-stick_center()).limit_length(36.0)/36.0
        if aim.length() < .13:
            aim = Vector2.ZERO
func touch_up(idx: int) -> void:
    if joystick == idx:
        joystick = -1
        aim = Vector2.ZERO
func _input(e: InputEvent) -> void:
    if e is InputEventScreenTouch:
        if e.pressed: touch_down(e.position,e.index)
        else: touch_up(e.index)
    elif e is InputEventScreenDrag:
        touch_drag(e.position,e.index)
    elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
        if e.pressed: touch_down(e.position,1000)
        else: touch_up(1000)
    elif e is InputEventMouseMotion:
        touch_drag(e.position,1000)
    elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_SPACE:
        glow = .24
        swing.emit()
func _process(dt: float) -> void:
    glow = maxf(0.0, glow-dt)
    queue_redraw()
func plate(r: Rect2, tone: Color, radius: int = 13, border: Color = Color("#d2b68680")) -> void:
    var s := StyleBoxFlat.new()
    s.bg_color = tone
    s.set_corner_radius_all(radius)
    s.set_border_width_all(1)
    s.border_color = border
    draw_style_box(s,r)
func inscription(p: Vector2, value: String, fs: int, color: Color) -> void:
    draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)
func center_text(p: Vector2, value: String, fs: int, color: Color) -> void:
    var w := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
    inscription(Vector2(p.x-w/2,p.y),value,fs,color)
func _draw() -> void:
    var safe := DisplayServer.get_display_safe_area()
    var inset := 0.0
    if OS.has_feature("mobile") and safe.position.y > 0:
        inset = minf(50.0,float(safe.position.y))
    var top := 14.0+inset
    plate(Rect2(15,top,size.x-30,102),PANEL,16)
    draw_rect(Rect2(26,top+16,3,40),GOLD)
    inscription(Vector2(37,top+28),"LE GUET DES MARÉES",15,GOLD)
    inscription(Vector2(37,top+52),objective,20,IVORY)
    inscription(Vector2(37,top+75),hint,14,Color("#d0e3de"))
    for i in range(5):
        draw_rect(Rect2(Vector2(38+i*16,top+85),Vector2(12,4)),GOLD if i<life else TEAL)
    var c := stick_center()
    draw_circle(c,50.0,Color("#172a34bd"))
    draw_arc(c,50.0,0,TAU,55,Color("#ffe6ad99"),1.8,true)
    draw_circle(c+aim*30.0,23.0,Color("#d6be94"))
    draw_arc(c+aim*30.0,22.0,0,TAU,30,IVORY,2.0,true)
    c = blade_center()
    draw_circle(c,47.0,Color("#ca854e") if glow > .0 else Color("#714e5c"))
    draw_arc(c,47,0,TAU,50,GOLD,2.0,true)
    draw_colored_polygon(PackedVector2Array([c+Vector2(-9,6),c+Vector2(9,-20),c+Vector2(15,-22),c+Vector2(13,-13),c+Vector2(-5,9)]),IVORY)
    draw_line(c+Vector2(-14,1),c+Vector2(0,12),GOLD,3.8,true)
    draw_line(c+Vector2(-7,7),c+Vector2(-13,15),Color("#efd6aa"),3.2,true)
    center_text(c+Vector2(0,30),"Frapper",15,IVORY)
