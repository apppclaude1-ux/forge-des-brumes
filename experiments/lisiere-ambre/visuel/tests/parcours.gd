extends SceneTree
# Run with isolated XDG_DATA_HOME: this exercises and then removes the actual save.
const PLAY=preload("res://visuel/jeu.tscn")
var n:Node3D
var ticks:=0
var rows:Array[String]=[]
var pulled:=false
func _initialize()->void:call_deferred("run")
func pump(count:int)->void:
	for i in count:
		n._process(1./60.);n.ui._process(1./60.);ticks+=1
func touch(q:Vector2,id:int,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.position=q;e.index=id;e.pressed=down
	n.ui._input(e)
func drag(q:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.position=q;e.index=0;n.ui._input(e)
func joystick(dir:Vector2)->void:
	if dir.length()<.05:
		if pulled:touch(n.ui.joy(),0,false);pulled=false
	else:
		if not pulled:touch(n.ui.joy(),0,true);pulled=true
		drag(n.ui.joy()+dir.limit_length()*39)
func press(q:Vector2)->void:
	touch(q,1,true);touch(q,1,false)
func chk(ok:bool,msg:String)->bool:
	rows.append(("OK " if ok else "ÉCHEC ")+msg)
	print(rows[-1])
	return ok
func go(to:Vector2,tol:=.27)->bool:
	var waited:=0
	while n.xy.distance_to(to)>tol and waited<190:
		joystick((to-n.xy).normalized());pump(1);waited+=1
	joystick(Vector2.ZERO);pump(3)
	return n.xy.distance_to(to)<tol+.21
func route(to:Vector2)->bool:
	var span:=.24
	var a:=Vector2i((n.xy/span).round())
	var b:=Vector2i((to/span).round())
	var q:Array[Vector2i]=[a]
	var visited:Dictionary={a:a}
	var k:=0
	while k<q.size() and not visited.has(b):
		var c:=q[k];k+=1
		for v in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]:
			var z:Vector2i=c+v
			if visited.has(z):continue
			var w:=Vector2(z)*span
			if w.x< -4.13 or w.x>4.34 or w.y< -4.80 or w.y>5.74 or n.blocked(w) or n.blocked((Vector2(c)+Vector2(z))*span*.5):continue
			visited[z]=c;q.append(z)
	if not visited.has(b):
		print("Sans chemin : ",n.xy," → ",to);return false
	var path:Array[Vector2i]=[b]
	while b!=a:
		b=visited[b];path.push_front(b)
	print("TRACÉ ",to," : ", path)
	for j in range(1,path.size()):
		var c:=Vector2(path[j])*span
		if j<path.size()-1 and n.xy.distance_to(c)<.44 and not n.blocked(n.xy.lerp(Vector2(path[j+1])*span,.5)):continue
		if not go(c,.105):
			print("Coincé ",n.xy," → ",c," pour ",to);return false
	return n.xy.distance_to(to)<.45
func attack_at(to:Vector2)->void:
	joystick((to-n.xy).normalized());pump(1)
	press(n.ui.attack());pump(4)
	joystick(Vector2.ZERO);pump(25)
func run()->void:
	if not "isolated" in OS.get_environment("XDG_DATA_HOME"):
		printerr("Refus d’utiliser la sauvegarde du joueur : XDG_DATA_HOME doit pointer vers un dossier isolé.");quit(9);return
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://veine-bleue-v1.cfg"))
	n=PLAY.instantiate();root.add_child(n);current_scene=n;await process_frame
	n.set_process(false);n.ui.set_process(false);n.ui.size=Vector2(390,844)
	var ok:=true
	ok=chk(go(Vector2(-.18,1.42)) and n.moved,"joystick tactile") and ok
	attack_at(n.foes[0].q)
	ok=chk(n.foes[0].hp==2,"frappe déclenchée par le second doigt pendant la course") and ok
	for i in 3:
		if n.foes[0].hp>0:attack_at(n.foes[0].q)
	pump(70)
	ok=chk(n.bag[2]==1,"Rochepince, écaille ramassée") and ok
	ok=chk(go(Vector2(1.37,2.38)),"trajet vers l’arbre") and ok
	for i in 2:attack_at(Vector2(2.25,2.75))
	pump(60)
	ok=chk(n.bag[0]==2,"2 bois par l’arbre, collecte tactile") and ok
	go(Vector2(-2.01,1.03))
	for i in 2:attack_at(Vector2(-2.87,.05))
	pump(60)
	ok=chk(n.bag[1]==2,"2 minerais par le filon, ressources distinctes") and ok
	route(Vector2(1.68,.22))
	print("forge arrivée ",n.xy," → ",n.xy.distance_to(Vector2(2.62,-.54)))
	press(n.ui.attack());pump(1)
	ok=chk(n.ui.panel=="Forge","ouverture forge à portée") and ok
	press(n.ui.accept().get_center());pump(1)
	ok=chk(n.forged and n.bag==[0,0,0],"recette : 2 bois, 2 minerais, 1 écaille, dépensés une fois") and ok
	route(Vector2(.72,-4.08))
	var seen:=false
	for i in 12:
		if n.won:break
		if n.foes[-1].wind>0:
			seen=true;press(n.ui.dash());pump(4)
		if n.xy.distance_to(n.foes[-1].q)>1.65:route(n.foes[-1].q+Vector2(1.19,0))
		attack_at(n.foes[-1].q)
	ok=chk(seen,"télégraphe du gardien rencontré") and ok
	ok=chk(n.won and n.ui.panel=="Encore","gardien vaincu, écran de victoire") and ok
	print("SIMULATION totale : ",ticks," pas, ",float(ticks)/60.," s (différent d’une partie humaine) ; ",n.game_status())
	var old=n;current_scene=null;root.remove_child(old);old.free()
	n=PLAY.instantiate();root.add_child(n);current_scene=n;await process_frame
	ok=chk(n.won and n.forged and n.bag==[0,0,0],"rechargement de scène, sauvegarde v1 persistante") and ok
	var c:=ConfigFile.new()
	ok=chk(c.load("user://veine-bleue-v1.cfg")==OK and c.get_value("partie","v",0)==1,"fichier ConfigFile, format v1 sur disque") and ok
	press(Vector2(n.ui.size.x-39,100))
	ok=chk(n.ui.panel=="Rejouer" and n.won,"le bouton Rejouer demande confirmation sans effacer") and ok
	press(n.ui.close_rect().get_center())
	ok=chk(n.ui.panel=="" and n.won,"annuler préserve la sauvegarde") and ok
	press(Vector2(n.ui.size.x-39,100))
	press(n.ui.accept().get_center())
	await process_frame
	await process_frame
	n=current_scene
	ok=chk(is_instance_valid(n) and not n.won and not n.forged,"confirmer recommence une partie sans forge ni victoire") and ok
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://veine-bleue-v1.cfg"))
	quit(0 if ok else 1)
