extends Control
signal vue(index:int)
var mode:=0
var instructions:=true
var buttons:Array[Button]=[]
@onready var f:=ThemeDB.fallback_font
const IVORY=Color("#efdfca")
const MUTED=Color("#b9bfc2")
func _ready()->void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    var names:=["Argile","Monture","Monté","En jeu"]
    for i in range(4):
        var b:=Button.new();b.text=names[i]
        b.add_theme_font_size_override("font_size",15)
        var style:=StyleBoxFlat.new(); style.bg_color=Color("#172a34ed")
        style.border_color=Color("#536971");style.set_border_width_all(1);style.set_corner_radius_all(7)
        var active:=style.duplicate() as StyleBoxFlat;active.bg_color=Color("#526269");active.border_color=Color("#dec2a1")
        b.add_theme_stylebox_override("normal",style);b.add_theme_stylebox_override("pressed",active)
        b.add_theme_stylebox_override("hover",active);b.add_theme_color_override("font_color",IVORY)
        b.add_theme_color_override("font_pressed_color",IVORY)
        b.toggle_mode=true;b.button_pressed=i==2;b.mouse_filter=Control.MOUSE_FILTER_STOP
        add_child(b);buttons.append(b);b.pressed.connect(func():vue.emit(i))
        b.visible=instructions
    resized.connect(layout);layout()
func layout()->void:
    var w:=size.x-28
    var v:=(w-15.)/4.0
    for i in range(4):
        buttons[i].position=Vector2(14+(v+5)*i,size.y-81)
        buttons[i].size=Vector2(v,56)
func update_mode(i:int)->void:
    mode=i
    for j in range(4):buttons[j].set_pressed_no_signal(i==j)
    queue_redraw()
func _draw()->void:
    var w:=size.x;var h:=size.y
    draw_line(Vector2(24,92),Vector2(w-24,92),Color("#71828ba8"),1.0)
    draw_string(f,Vector2(24,44),"É T U D E   É Q U E S T R E    /    0 2",HORIZONTAL_ALIGNMENT_LEFT,w-47,12,Color("#aabfc4"))
    draw_string(f,Vector2(24,75),"Le Garde des Passes",HORIZONTAL_ALIGNMENT_LEFT,w-47,25,IVORY)
    var label:String=["01  /  VOLUMES","02  /  MONTURE","03  /  CHEVALIER MONTÉ","04  /  DISTANCE DE JEU"][mode]
    var desc:String=["Monture et assise, sans harnachement.","Alezan fumé, cuir et acier noirci.","Étude d’assise et de silhouettes.","Lecture à la distance du jeu."][mode]
    var start:=h-112 if instructions else h-50
    draw_line(Vector2(24,start-53),Vector2(w-24,start-53),Color("#71828ba8"),1)
    draw_string(f,Vector2(24,start-28),label,HORIZONTAL_ALIGNMENT_LEFT,w-48,14,IVORY)
    draw_string(f,Vector2(24,start-5),desc,HORIZONTAL_ALIGNMENT_LEFT,w-48,14,MUTED)
