extends "res://scenes/interface.gd"
var goal:="Découvre la clairière"
var hint:="Déplace-toi avec le joystick."
var targets:Array[Dictionary]=[]
var weapon:=false
var sound:=true
var safe_top:=0.0
var safe_bottom:=0.0
func joy()->Vector2:return Vector2(63,size.y-67-safe_bottom)
func attack()->Vector2:return Vector2(size.x-54,size.y-66-safe_bottom)
func dash()->Vector2:return Vector2(size.x-54,size.y-146-safe_bottom)
func down(q:Vector2,id:int)->void:
	if Rect2(size.x-72,11+safe_top,64,56).has_point(q):
		commande.emit("son");return
	if not key_panel() and Rect2(size.x-76,77+safe_top,66,56).has_point(q):
		commande.emit("reset");return
	super.down(q,id)
func _process(d:float)->void:
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		var a:=DisplayServer.get_display_safe_area()
		var h:=maxf(1,DisplayServer.window_get_size().y)
		safe_top=clampf(float(a.position.y)*size.y/h,0,45)
		safe_bottom=clampf((h-a.end.y)*size.y/h,0,45)
	super._process(d)
func _draw()->void:
	var t:=12.0+safe_top
	box(Rect2(10,t,size.x-20,122),Color("#142d40eb"),13,Color("#b7ece254"))
	draw_rect(Rect2(22,t+13,3,44),Color("#78dfd8"))
	txt(Vector2(33,t+23),"LA VEINE BLEUE",14,Color("#a3e6e3"))
	txt(Vector2(33,t+50),goal,20)
	txt(Vector2(22,t+72),hint,14,Color("#c1ded8"))
	for i in 5:draw_circle(Vector2(26+i*13,t+99),4.3,Color("#f18e78") if i<hp else Color("#52636a"))
	sym(Vector2(113,t+100),"bois",Color("#dca66e"))
	txt(Vector2(128,t+105),str(wood),15)
	sym(Vector2(171,t+100),"ambre",Color("#81e2ed"))
	txt(Vector2(185,t+105),str(ore),15)
	sym(Vector2(228,t+100),"écu",Color("#efc66c"))
	txt(Vector2(243,t+105),str(gold),15)
	txt(Vector2(size.x-64,t+25),"Son" if sound else "Muet",14,IVORY)
	txt(Vector2(size.x-72,t+105),"Rejouer",14,Color("#c1ded8"))
	for a in targets:
		var q:Vector2=a.pos
		if q.x<14 or q.x>size.x-14 or q.y<t+148 or q.y>size.y-200-safe_bottom:continue
		draw_line(q-Vector2(12,1),q+Vector2(12,-1),Color("#142638"),5,true)
		draw_line(q-Vector2(11,1),q+Vector2(-11+22*a.pct,1),a.col,2,true)
	var c:=joy()
	draw_circle(c,45,Color("#132d40c0"));draw_arc(c,44,0,TAU,48,Color("#8fcbccad"),1.4,true)
	draw_circle(c+direction*28,22,Color("#9dd2cdd8"));draw_arc(c+direction*28,21,0,TAU,40,IVORY,1.3,true)
	c=attack()
	draw_circle(c,42,Color("#af5549") if interact_label.is_empty() else Color("#338875"))
	draw_arc(c,41,0,TAU,48,Color("#eed1a3"),1.8,true)
	if interact_label.is_empty():
		draw_colored_polygon(PackedVector2Array([c+Vector2(-10,6),c+Vector2(6,-15),c+Vector2(16,-17),c+Vector2(11,-9),c+Vector2(-2,8)]), IVORY)
		draw_line(c+Vector2(-12,1),c+Vector2(-1,11),GOLD,3,true)
	else:
		draw_line(c+Vector2(-9,-12),c+Vector2(9,-12),IVORY,5,true);draw_line(c+Vector2(0,-12),c+Vector2(0,7),GOLD,3,true)
	centered(c+Vector2(0,28),interact_label if not interact_label.is_empty() else "Frapper",14)
	c=dash()
	draw_circle(c,31,Color("#28535fcf"));draw_arc(c,30,0,TAU,36,Color("#8fcbccad"),1.3,true)
	for j in 2:
		var q:=c+Vector2(-9+j*10,-6)
		draw_line(q+Vector2(-4,-7),q+Vector2(4,0),IVORY,2.4,true)
		draw_line(q+Vector2(4,0),q+Vector2(-4,7),IVORY,2.4,true)
	if dash_left>0:draw_arc(c,27,-PI/2,-PI/2+TAU*(1-minf(1,dash_left/.9)),40,GOLD,2,true)
	centered(c+Vector2(0,21),"Esquive",14)
	if ping_time>0 and not key_panel():
		box(Rect2(size.x*.5-134,size.y-210-safe_bottom,268,37),SHADE,10)
		centered(Vector2(size.x*.5,size.y-186-safe_bottom),ping,15,GOLD)
	if not key_panel():return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#102735e0"))
	var y:=size.y*.5-136
	var m:=size.x*.5
	box(Rect2(m-145,y,290,355),Color("#183649"),15)
	var title:="La forge" if panel=="Forge" else ("Le gardien est vaincu" if panel=="Encore" else "Recommencer ?")
	var body_text:=["Le foyer trempe ton outil.","Tu infligeras 2 dégâts au lieu de 1.","2 bois   ·   2 minerais   ·   1 écaille"] if panel=="Forge" else (["La galerie est de nouveau sûre.","Ton exploit est sauvegardé.",""] if panel=="Encore" else ["Effacer cette progression ?","Tes ressources seront perdues.",""])
	centered(Vector2(m,y+31),"LA VEINE BLEUE",14,Color("#83e4e0"))
	centered(Vector2(m,y+68),title,25)
	for i in body_text.size():centered(Vector2(m,y+108+29*i),body_text[i],15,IVORY)
	box(accept(),Color("#277a69"),11);box(close_rect(),Color("#26495e"),11)
	centered(accept().get_center()+Vector2(0,6),"Forger" if panel=="Forge" else "Recommencer",17)
	centered(close_rect().get_center()+Vector2(0,6),"Retour",16)
