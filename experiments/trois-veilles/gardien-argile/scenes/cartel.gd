extends Control
signal vue(index:int)
var mode:=0
var instructions:=true
var buttons:Array[Button]=[]
@onready var f:=ThemeDB.fallback_font
const IVORY=Color("#efdfca")
const MUTED=Color("#b9c3c4")
func _ready()->void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    var names:=["Assise","Visage","Main G","Main D"]
    for i in range(4):
        var b:=Button.new();b.text=names[i]
        b.add_theme_font_size_override("font_size",15)
        var style:=StyleBoxFlat.new(); style.bg_color=Color("#203039ed")
        style.border_color=Color("#687578");style.set_border_width_all(1);style.set_corner_radius_all(7)
        var active:=style.duplicate() as StyleBoxFlat;active.bg_color=Color("#57676a");active.border_color=Color("#dec2a1")
        b.add_theme_stylebox_override("normal",style);b.add_theme_stylebox_override("pressed",active)
        b.add_theme_stylebox_override("hover",active);b.add_theme_color_override("font_color",IVORY)
        b.add_theme_color_override("font_pressed_color",IVORY)
        b.toggle_mode=true;b.button_pressed=i==0;b.mouse_filter=Control.MOUSE_FILTER_STOP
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
    draw_string(f,Vector2(24,44),"G A R D I E N   /   É T U D E   A N A T O M I Q U E",HORIZONTAL_ALIGNMENT_LEFT,w-47,12,Color("#aabfc4"))
    draw_string(f,Vector2(24,75),"Atelier d’argile",HORIZONTAL_ALIGNMENT_LEFT,w-47,28,IVORY)
    var label:String=["01  /  ASSISE","02  /  VISAGE","03  /  MAIN GAUCHE","04  /  MAIN DROITE"][mode]
    var desc:String=["Poids, ligne du dos et volume du torse.","Oreille, orbite, bouche et mandibule.","Doigts relâchés, paume au-dessus du genou.","Pouce et doigts dans une autre orientation."][mode]
    var start:=h-112 if instructions else h-50
    draw_line(Vector2(24,start-53),Vector2(w-24,start-53),Color("#71828ba8"),1)
    draw_string(f,Vector2(24,start-28),label,HORIZONTAL_ALIGNMENT_LEFT,w-48,14,IVORY)
    draw_string(f,Vector2(24,start-5),desc,HORIZONTAL_ALIGNMENT_LEFT,w-48,14,MUTED)
