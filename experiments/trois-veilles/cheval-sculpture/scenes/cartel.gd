extends Control
signal vue(index:int)
var mode:=0
var instructions:=true
var playing:=false
var angle:=0.0
const IVORY=Color("#efdfca")
const MUTED=Color("#b9bfc2")
const METAL=Color("#9db2b7")
var buttons:Array[Button]=[]
@onready var f:=ThemeDB.fallback_font
func _ready()->void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    var names:=["Argile","Armure","Échelle jeu"]
    for i in range(3):
        var b:=Button.new()
        b.text=names[i];b.add_theme_font_size_override("font_size",15)
        var style:=StyleBoxFlat.new(); style.bg_color=Color("#172a34ed")
        style.border_color=Color("#536971");style.set_border_width_all(1);style.set_corner_radius_all(7)
        var active:=style.duplicate() as StyleBoxFlat;active.bg_color=Color("#526269");active.border_color=Color("#dec2a1")
        b.add_theme_stylebox_override("normal",style);b.add_theme_stylebox_override("pressed",active)
        b.add_theme_stylebox_override("hover",active);b.add_theme_color_override("font_color",IVORY)
        b.add_theme_color_override("font_pressed_color",IVORY)
        b.toggle_mode=true;b.button_pressed=i==0;b.mouse_filter=Control.MOUSE_FILTER_STOP
        add_child(b);buttons.append(b);b.pressed.connect(func():vue.emit(i))
        b.visible=instructions
    resized.connect(layout)
    layout()
func layout()->void:
    var w:=size.x-30
    var v:=(w-14.)/3.0
    for i in range(3):
        buttons[i].position=Vector2(15+(v+7)*i,size.y-81)
        buttons[i].size=Vector2(v,56)
func update_mode(i:int)->void:
    mode=i
    for j in range(3):buttons[j].set_pressed_no_signal(i==j)
    queue_redraw()
func _draw()->void:
    var w:=size.x;var h:=size.y
    draw_line(Vector2(24,93),Vector2(w-24,93),Color("#71828ba8"),1.0)
    draw_string(f,Vector2(24,44),"É T U D E   É Q U E S T R E    /    0 1",HORIZONTAL_ALIGNMENT_LEFT,w-47,12,METAL)
    draw_string(f,Vector2(24,76),"Encoche",HORIZONTAL_ALIGNMENT_LEFT,w-47,29,IVORY)
    var label:String=["01  /  ARGILE NUE","02  /  DEUX LAMES","03  /  CAMÉRA DE JEU"][mode]
    var desc:String=["Un seul volume, du naseau à l’encolure.","Acier noirci, filets de laiton, attaches en cuir.","La finesse visible à la distance du jeu."][mode]
    var start:=h-112 if instructions else h-50
    draw_line(Vector2(24,start-53),Vector2(w-24,start-53),Color("#71828ba8"),1)
    draw_string(f,Vector2(24,start-28),label,HORIZONTAL_ALIGNMENT_LEFT,w-48,14,IVORY)
    draw_string(f,Vector2(24,start-5),desc,HORIZONTAL_ALIGNMENT_LEFT,w-48,14,MUTED)
