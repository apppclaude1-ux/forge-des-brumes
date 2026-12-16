extends Control
signal commande(action:String)
var direction:=Vector2.ZERO
var touch_id:=-1
var panel:="";var stage:=0
var hp:=5;var wood:=0;var ore:=0;var gold:=0
var dash_left:=0.0;var interact_label:="";var context_hint:=""
var ping:="";var ping_time:=0.0
const IVORY=Color("#fff6e2")
const MOSS=Color("#bec399")
const SHADE=Color("#1d2b2be9")
const GOLD=Color("#edc97e")
const CORAL=Color("#a9523f")
const TEAL=Color("#3a766c")
var objectives:=["Explore la clairière","Repousse le Brumecoque","Coupe du bois","Extrais de l’ambre","Retourne à la forge","Repousse le gardien","La lisière est sûre"]
var sub:=["Pousse le joystick pour avancer.","Approche-toi, puis touche Frapper.","Frappe près de l’arbre marqué.","Frappe le filon clair, près des fougères.","Approche du foyer puis touche Forger.","Ton arme est prête. Suis la lisière vers le nord.","Tu as terminé la boucle de la démo."]
@onready var f:Font=ThemeDB.fallback_font

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	process_mode=Node.PROCESS_MODE_ALWAYS
func joy()->Vector2:return Vector2(63,size.y-72)
func attack()->Vector2:return Vector2(size.x-56,size.y-68)
func dash()->Vector2:return Vector2(size.x-59,size.y-150)
func accept()->Rect2:return Rect2(size.x*.5-108,size.y*.50+92,216,54)
func close_rect()->Rect2:return Rect2(size.x*.5-106,size.y*.50+155,212,48)
func key_panel()->bool:return panel in ["Forge","Rejouer","Encore"]
func down(p:Vector2,id:int)->void:
	if key_panel():
		if accept().has_point(p):commande.emit("confirmer")
		elif close_rect().has_point(p):commande.emit("fermer")
		return
	if p.distance_to(attack())<47:
		commande.emit("frapper")
	elif p.distance_to(dash())<37:
		commande.emit("esquiver")
	elif p.distance_to(joy())<63 and touch_id<0:
		touch_id=id;drag(p,id)
func drag(p:Vector2,id:int)->void:
	if touch_id==id:
		direction=(p-joy()).limit_length(39)/39
		if direction.length()<.10:direction=Vector2.ZERO
func up(id:int)->void:
	if touch_id==id:touch_id=-1;direction=Vector2.ZERO
func _input(e:InputEvent)->void:
	if e is InputEventScreenTouch:
		if e.pressed:down(e.position,e.index)
		else:up(e.index)
	elif e is InputEventScreenDrag:drag(e.position,e.index)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:down(e.position,1000)
		else:up(1000)
	elif e is InputEventMouseMotion:drag(e.position,1000)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode==KEY_SPACE:commande.emit("frapper")
		elif e.physical_keycode==KEY_SHIFT:commande.emit("esquiver")
		elif e.physical_keycode==KEY_E:commande.emit("confirmer" if key_panel() else "frapper")
		elif e.physical_keycode==KEY_ESCAPE:commande.emit("fermer")
func _process(d:float)->void:
	ping_time=maxf(0,ping_time-d)
	queue_redraw()

func box(r:Rect2,c:Color,radius:int=13,line:Color=Color("#f4d89948"))->void:
	var s:=StyleBoxFlat.new();s.bg_color=c;s.border_color=line;s.set_border_width_all(1);s.set_corner_radius_all(radius)
	draw_style_box(s,r)
func txt(p:Vector2,s:String,k:int,c:Color=IVORY)->void:draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,k,c)
func centered(c:Vector2,s:String,k:int,col:Color=IVORY)->void:
	var w:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,k).x
	txt(c-Vector2(w*.5,0),s,k,col)
func sym(c:Vector2,kind:String,col:Color)->void:
	if kind=="bois":
		draw_line(c+Vector2(-6,6),c+Vector2(6,-6),col,7,true)
		draw_arc(c+Vector2(-5,5),4,.1,TAU,18,IVORY,1.3,true)
	elif kind=="ambre":
		draw_colored_polygon(PackedVector2Array([c+Vector2(0,-8),c+Vector2(8,-1),c+Vector2(3,8),c+Vector2(-5,6),c+Vector2(-8,-2)]),col)
		draw_line(c+Vector2(-1,-6),c+Vector2(3,-1),IVORY,1.5,true)
	else:
		draw_circle(c,7,col);draw_arc(c,5.0,.0,TAU,20,IVORY,1.25,true)
func _draw()->void:
	var t:=13.0
	if OS.has_feature("mobile") and DisplayServer.get_display_safe_area().position.y>0:
		t+=minf(32,float(DisplayServer.get_display_safe_area().position.y))
	var total:=size.x-28
	box(Rect2(14,t,total,88),SHADE,16)
	draw_rect(Rect2(26,t+14,3,44),GOLD)
	txt(Vector2(36,t+25),"LISIÈRE D’AMBRE",14,GOLD)
	txt(Vector2(36,t+49),objectives[mini(stage,6)],20)
	txt(Vector2(36,t+70),sub[mini(stage,6)],14,MOSS)
	var hx:=size.x-100
	for i in range(5):draw_circle(Vector2(hx+i*13,t+22),3.7,Color("#ef9178") if i<hp else Color("#675854"))
	var a:=Vector2(14,t+95)
	for u in [[wood,"bois",Color("#cfab77")],[ore,"ambre",Color("#ffd689")],[gold,"écu",Color("#8ed2b6")]]:
		box(Rect2(a,Vector2(68,31)),Color("#233635ed"),10)
		sym(a+Vector2(15,15),u[1],u[2])
		txt(a+Vector2(28,21),str(u[0]),15)
		a.x+=76
	var c:=joy()
	draw_circle(c,47,Color("#1f3030bd"))
	draw_arc(c,46,0,TAU,44,Color("#fff4d180"),1.25,true)
	draw_circle(c+direction*28,22,Color("#dbc29cbc"))
	draw_arc(c+direction*28,21,0,TAU,32,IVORY,1.7,true)
	c=attack()
	draw_circle(c,43,CORAL if interact_label.is_empty() else TEAL)
	draw_arc(c,42,0,TAU,40,GOLD,1.75,true)
	var msg:=interact_label if not interact_label.is_empty() else "Frapper"
	if msg=="Forger":
		draw_line(c+Vector2(-12,-12),c+Vector2(8,-12),IVORY,5,true);draw_line(c+Vector2(0,-12),c+Vector2(0,8),GOLD,4,true)
	else:
		draw_colored_polygon(PackedVector2Array([c+Vector2(-8,5),c+Vector2(9,-17),c+Vector2(15,-19),c+Vector2(13,-9),c+Vector2(-2,8)]),IVORY)
		draw_line(c+Vector2(-12,1),c+Vector2(2,12),GOLD,3.4,true)
	centered(c+Vector2(0,29),msg,14)
	c=dash()
	draw_circle(c,30,Color("#28504ec9"));draw_arc(c,29,0,TAU,36,Color("#ecd8af90"),1.2,true)
	for j in 2:
		var dot:=c+Vector2(-9+j*10,-6)
		draw_line(dot+Vector2(-4,-7),dot+Vector2(4,0),MOSS,2.4,true)
		draw_line(dot+Vector2(4,0),dot+Vector2(-4,7),MOSS,2.4,true)
	if dash_left>0:draw_arc(c,27,-PI/2,-PI/2+TAU*(1.0-minf(1,dash_left/.9)),40,GOLD,2,true)
	centered(c+Vector2(0,21),"Esquive",14)
	if ping_time>0 and not key_panel():
		box(Rect2(size.x*.5-133,size.y-224,266,37),SHADE,10)
		centered(Vector2(size.x*.50,size.y-200),ping,15,GOLD)
	if key_panel():
		draw_rect(Rect2(Vector2.ZERO,size),Color("#142325c4"))
		var y:=size.y*.5-142
		var m:=size.x*.5
		box(Rect2(m-144,y,288,356),Color("#263b38"),19)
		centered(Vector2(m,y+35),"LISIÈRE D’AMBRE",14,GOLD)
		var heading:="La forge" if panel=="Forge" else ("Il faut souffler" if panel=="Rejouer" else "L’atelier est terminé")
		centered(Vector2(m,y+74),heading,25)
		var lines:Array
		if panel=="Forge":lines=["Forge une lame d’ambre.","Elle inflige le double de dégâts.","2 bois  ·  2 ambres"]
		elif panel=="Rejouer":lines=["Le hameau t’a ramené.","Tu gardes tes ressources.","Repars quand tu veux."]
		else:lines=["Tu as vaincu le gardien.","Cette clairière est une démo.","Pas de zone suivante ici."]
		for i in lines.size():centered(Vector2(m,y+117+i*30),lines[i],16,MOSS if i<2 else GOLD)
		box(accept(),TEAL,12);box(close_rect(),Color("#2b4642"),11)
		centered(accept().get_center()+Vector2(0,6),"Forger" if panel=="Forge" else ("Repartir" if panel=="Rejouer" else "Rejouer"),17)
		centered(close_rect().get_center()+Vector2(0,5),"Retour",15)
