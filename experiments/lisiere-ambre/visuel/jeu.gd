extends "res://visuel/minage.gd"
## Jouable : le décor et l’éclairage restent ceux du diorama parent.
const HUD=preload("res://visuel/jeu_hud.gd")
const MOB=preload("res://art/rochepince.glb")
const SAVE="user://veine-bleue-v1.cfg"
const SAVE_WEB="lisiere.veine-bleue.v1"
const START=Vector2(-.56,.54)
const FORGE=Vector2(2.62,-.54)
const BOSS=Vector2(-.50,-4.05)
const POSITIONS=[Vector2(2.25,2.75),Vector2(-2.87,.05)]
const COLORS=[Color("#dabc79"),Color("#7fe4f2"),Color("#edc975")]
var ui:Control
var xy:=START
var facing:=Vector2(0,-1)
var velocity:=Vector2.ZERO
var atk:=0.0
var atk_queued:=0.0
var struck:=false
var flash:=0.0
var fx_at:=Vector3.ZERO
var hp_game:=5
var bag:Array[int]=[0,0,0]
var forged:=false
var won:=false
var moved:=false
var dodge:=0.0
var evade:=0.0
var recover:=0.0
var can_save:=true
var touch_marker:Node3D
var have_sound:=true
var known:=false
var resources:Array[Dictionary]=[]
var foes:Array[Dictionary]=[]
var drops:Array[Dictionary]=[]
var floating:Array[Dictionary]=[]
var blockers:Array[Dictionary]=[]
var labels:Array[Label3D]=[]
var projections:Array[Node3D]=[]
var piv:Dictionary={}
var crowd:Array[Node3D]=[]
var audit_charge:=0
var audit_persist:=false
var audit:=false
var arc_time:=0.0
var mist_clock:=0.0
var hero_shadow:Node3D
var audio:AudioStreamPlayer

func _ready()->void:
	super._ready()
	if OS.has_feature("web"):
		audit=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('audit')",true))
		if audit:
			audit_charge=clampi(int(JavaScriptBridge.eval("Number(new URLSearchParams(location.search).get('charge')) || 0",true)),0,30)
			audit_persist=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('persist') === '1'",true)) and audit_charge==0
	else:
		audit="--audit" in OS.get_cmdline_user_args()
	can_save=not audit or audit_persist
	if can_save:load_game()
	for n in ["BrasLibre","JambeD","JambeG","Corps","Foulard","Outil"]:
		piv[n]=protagonist.find_child(n,true,false)
	# Le diorama place son ombre à la main : elle suit ici le personnage.
	var q:=p(-.51,.60,.012)
	for n in art.get_children():
		if n is MeshInstance3D and n.mesh is PlaneMesh and n.position.distance_to(q)<.015:
			hero_shadow=n;break
	install()
	for i in audit_charge:
		var n:Node3D=MOB.instantiate();art.add_child(n);crowd.append(n)
		n.scale=Vector3.ONE*.66
	var c:=CanvasLayer.new();c.layer=2;add_child(c)
	ui=HUD.new();c.add_child(ui);ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.commande.connect(command_game)
	audio=AudioStreamPlayer.new();add_child(audio)
	cam.size=20.
	sync_hud()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.lisiereAudit={};window.veineReady=true;")

func load_game()->void:
	if OS.has_feature("web"):
		var raw=JavaScriptBridge.eval("(()=>{try{return localStorage.getItem("+JSON.stringify(SAVE_WEB)+");}catch(e){return null;}})()",true)
		if raw is String:
			var parsed=JSON.parse_string(raw)
			if parsed is Dictionary and parsed.get("v",0)==1:
				apply_save(parsed)
				return
	# Compatibilité native et migration des éventuelles sauvegardes Web de l’essai précédent.
	var c:=ConfigFile.new()
	if c.load(SAVE)!=OK or c.get_value("partie","v",0)!=1:return
	var data:Dictionary={}
	for k in c.get_section_keys("partie"):data[k]=c.get_value("partie",k)
	apply_save(data)
	if OS.has_feature("web"):save_game()

func apply_save(data:Dictionary)->void:
	bag.assign([clampi(int(data.get("bois",0)),0,99),clampi(int(data.get("minerai",0)),0,99),clampi(int(data.get("ecailles",0)),0,99)])
	forged=bool(data.get("forge",false));won=bool(data.get("victoire",false));moved=bool(data.get("bouge",false));have_sound=bool(data.get("son",true))

func save_game()->void:
	if not can_save:return
	var data:={"v":1,"bois":bag[0],"minerai":bag[1],"ecailles":bag[2],"forge":forged,"victoire":won,"bouge":moved,"son":have_sound}
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(()=>{try{localStorage.setItem("+JSON.stringify(SAVE_WEB)+","+JSON.stringify(JSON.stringify(data))+");}catch(e){}})()",true)
		return
	var c:=ConfigFile.new()
	for k in data:c.set_value("partie",k,data[k])
	c.save(SAVE)

func erase_game()->void:
	if not can_save:return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(()=>{try{localStorage.removeItem("+JSON.stringify(SAVE_WEB)+");}catch(e){}})()",true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))

func mark(s:String,at:Vector3,col:Color,font:=28)->Label3D:
	var n:=Label3D.new();art.add_child(n);n.text=s;n.position=at;n.font_size=font;n.pixel_size=.0076;n.billboard=BaseMaterial3D.BILLBOARD_ENABLED;n.modulate=col;n.outline_size=8;n.outline_modulate=Color("#162c3c");n.no_depth_test=true;return n

func place_resource(i:int)->void:
	var q:Vector2=POSITIONS[i];var r:=Node3D.new();art.add_child(r);r.position=p(q.x,q.y)
	if i==0:
		var tree:Node3D=TREE.instantiate();r.add_child(tree);tree.scale=Vector3.ONE*.72;tree.rotation.y=.63
		shade(q.x,q.y,.78,.70,.48)
	else:
		var before:=art.get_children()
		rock(q.x,q.y,.60,.73)
		for n in art.get_children():
			if n!=r and not before.has(n):n.reparent(r,true)
	var l:=mark("Bois" if i==0 else "Filon",r.position+Vector3.UP*(2.25 if i==0 else 1.15),COLORS[i],27)
	resources.append({"node":r,"label":l,"q":q,"hp":2,"t":0.0,"kind":i,"cool":0.0})

func install()->void:
	place_resource(0);place_resource(1)
	for b in [[Vector2(-.94,-2.30),.76],[Vector2(-1.88,-1.56),.83],[Vector2(.06,-2.97),.69],[Vector2(.94,-1.98),.47],[Vector2(-.60,-.82),.57],[Vector2(-2.64,-2.69),.38],[FORGE,.84],[Vector2(3.55,-2.33),.47]]:
		blockers.append({"q":b[0],"r":b[1]})
	labels.append(mark("Forge",p(FORGE.x,FORGE.y,2.57),Color("#ffd694")))
	if not forged and bag[2]==0:
		spawn_foe(Vector2(.76,2.25),false)
	if not won:
		spawn_foe(BOSS,true)
	labels.append(mark("Gardien",p(BOSS.x,BOSS.y,1.85),Color("#a5c4ff")))
	if won:labels[1].text="Galerie sûre"

func spawn_foe(q:Vector2,big:bool)->void:
	var rig:=Node3D.new();art.add_child(rig)
	var n:Node3D=MOB.instantiate();rig.add_child(n)
	var s:=1.14 if big else .85
	n.scale=Vector3.ONE*s;rig.position=p(q.x,q.y,.02)
	var sh:=TorusMesh.new();sh.inner_radius=.93;sh.outer_radius=1.0;sh.ring_segments=32;sh.rings=6
	var ring:=put(sh,p(q.x,q.y,.06),mat(Color("#ffac72"),true))
	ring.visible=false
	var plate:=CylinderMesh.new()
	plate.top_radius=1;plate.bottom_radius=1;plate.height=.028;plate.radial_segments=40
	var warning:=put(plate,p(q.x,q.y,.034),mat(Color("#e56b5180"),true));warning.visible=false
	foes.append({"q":q,"home":q,"rig":rig,"node":n,"size":s,"hp":12 if big else 3,"max":12 if big else 3,"big":big,"wind":0.,"rest":1.0,"ring":ring,"warning":warning,"kick":Vector2.ZERO,"flash":0.,"mode":0,"target":q})

func tell(s:String)->void:
	ui.ping=s;ui.ping_time=2.2
func sound_game(kind:int)->void:
	if not have_sound:return
	var count:=2600 if kind!=4 else 7800
	var stream:=AudioStreamWAV.new();stream.mix_rate=22050;stream.format=AudioStreamWAV.FORMAT_16_BITS
	var d:=PackedByteArray();d.resize(count*2)
	for i in count:
		var t:=float(i)/22050.;var u:=float(i)/count
		var hz:float=[150.,250.,480.,310.,620.][clampi(kind,0,4)]
		var v:=sin(TAU*(hz*t+45*t*t))*.57+sin(TAU*hz*1.73*t)*.21
		d.encode_s16(i*2,int(v*8700*pow(1-u,2)*minf(1,i*.065)))
	stream.data=d;audio.stream=stream;audio.play()

func command_game(action:String)->void:
	match action:
		"son":
			have_sound=not have_sound;save_game()
		"reset":
			ui.panel="Rejouer"
		"fermer":
			ui.panel=""
		"confirmer":
			if ui.panel in ["Rejouer","Encore"]:
				erase_game()
				get_tree().reload_current_scene()
			elif ui.panel=="Forge" and affordable():
				bag[0]-=2;bag[1]-=2;bag[2]-=1;forged=true;ui.panel=""
				hp_game=5;save_game();sound_game(3);tell("Outil trempé  ·  dégâts ×2")
		"esquiver":
			if not ui.key_panel() and dodge<=0:
				dodge=.9;evade=.20;ui.ping_time=0.
		"frapper":
			if ui.key_panel():return
			if xy.distance_to(FORGE)<1.50 and not forged and affordable():
				ui.panel="Forge";ui.direction=Vector2.ZERO
			else:
				atk_queued=.14

func affordable()->bool:return bag[0]>=2 and bag[1]>=2 and bag[2]>=1
func movement_keys()->Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W))).limit_length()
func blocked(q:Vector2)->bool:
	for a in blockers:
		if q.distance_to(a.q)<a.r+.16:return true
	for a in resources:
		if a.hp>0 and q.distance_to(a.q)<.63:return true
	for a in foes:
		if a.hp>0 and (not a.big or forged) and q.distance_to(a.q)<(.66 if a.big else .45):return true
	return false
func tick_move(d:float)->void:
	var dir:Vector2=ui.direction if ui.direction.length()>.07 else movement_keys()
	if ui.key_panel():dir=Vector2.ZERO
	if dir.length()>.08:
		facing=dir.normalized()
		if not moved:moved=true;save_game()
	var wanted:=dir*4.12
	if evade>0:wanted=facing*8.15
	velocity=velocity.lerp(wanted,1-exp(-d*20))
	var next:=xy+velocity*d
	next.x=clampf(next.x,-4.15,4.35);next.y=clampf(next.y,-4.82,5.75)
	if not blocked(Vector2(next.x,xy.y)):xy.x=next.x
	if not blocked(Vector2(xy.x,next.y)):xy.y=next.y

func target_ok(q:Vector2,reach:float)->bool:
	var v:=q-xy
	return v.length()<reach and (v.length()<.48 or facing.dot(v.normalized())>-.30)

func strike_game()->void:
	var hit_any:=false
	var nearest:Dictionary={}
	var dist:=1.9
	for a in foes:
		if a.hp>0 and target_ok(a.q,1.92) and xy.distance_to(a.q)<dist:
			nearest=a;dist=xy.distance_to(a.q)
	if not nearest.is_empty():
		var a:=nearest
		if a.big and not forged:
			tell("Sa carapace résiste. Forge d’abord.");effect(p(a.q.x,a.q.y,.82),Color("#c5dced"))
		else:
			var power:=2 if forged else 1
			a.hp=maxi(0,a.hp-power);a.flash=.17;a.kick=(a.q-xy).normalized()*(.65 if a.big else 2.9)
			effect(p(a.q.x,a.q.y,.75),Color("#f3baa1"))
			number_at(a.q,"−"+str(power),Color("#ffc194"))
			if a.hp==0:
				a.rig.visible=false;a.ring.visible=false;a.warning.visible=false
				if a.big:
					won=true;labels[1].text="Galerie sûre";save_game();sound_game(4);ui.panel="Encore"
				else:loot(a.q,2,1)
		hit_any=true
	else:
		for a in resources:
			if a.hp>0 and target_ok(a.q,1.73):
				a.hp-=1;a.t=.30;effect(p(a.q.x,a.q.y,.65),COLORS[a.kind])
				if a.hp==0:
					a.cool=7.;loot(a.q,a.kind,2);a.node.visible=false;a.label.visible=false
				hit_any=true;break
	if hit_any and not won:sound_game(2)
	elif not hit_any:sound_game(0)

func effect(pos:Vector3,tone:Color)->void:
	flash=.55;fx_at=pos
	for n in sparks:n.material_override=mat(tone,true)

func number_at(q:Vector2,s:String,tone:Color)->void:
	var n:=mark(s,p(q.x,q.y,1.3),tone,31)
	floating.append({"node":n,"age":.75})
func loot(q:Vector2,i:int,count:int)->void:
	for u in count:
		var sh:=BoxMesh.new();sh.size=Vector3(.17,.21,.17)
		var n:=put(sh,p(q.x,q.y,.36),mat(COLORS[i],true));n.rotation=Vector3(.3,.4*u,.38)
		drops.append({"node":n,"q":q+Vector2(-.28+.5*u,-.08),"t":0.,"kind":i})

func tick_collect(d:float)->void:
	for a in resources:
		a.t=maxf(0,a.t-d);a.node.rotation.z=sin(a.t*85)*a.t*.39
		if a.hp==0:
			a.cool-=d
			if a.cool<=0:
				a.hp=2;a.node.visible=true;a.label.visible=true
	for i in range(drops.size()-1,-1,-1):
		var a:=drops[i];a.t+=d
		if a.t>.27 and (a.q.distance_to(xy)<3.15 or a.t>1.8):
			a.q=a.q.move_toward(xy,(3.4+minf(1.,a.t)*5)*d)
		a.node.position=p(a.q.x,a.q.y,.20+maxf(0.,sin(minf(1.,a.t*2.35)*PI))*.54)
		a.node.rotate_y(d*6)
		if a.t>.24 and a.q.distance_to(xy)<.28:
			bag[a.kind]+=1;a.node.queue_free();drops.remove_at(i);save_game()
			sound_game(1)
	for i in range(floating.size()-1,-1,-1):
		var a:=floating[i];a.age-=d;a.node.position.y+=d*1.40
		if a.age<=0:a.node.queue_free();floating.remove_at(i)

func tick_foes(d:float)->void:
	for a in foes:
		if a.hp<=0:continue
		a.rest-=d;a.flash=maxf(0,a.flash-d)
		var aim:Vector2=xy-a.q
		var live:bool=forged if a.big else aim.length()<3.35
		var s:float=a.size
		var r:float=[1.43,1.88,2.30][(a.mode-1)%3] if a.big and a.mode>0 else 1.14
		if a.wind>0:
			a.wind-=d;a.ring.visible=true;a.warning.visible=true
			var center:Vector2=a.target
			a.ring.position=p(center.x,center.y,.057);a.ring.scale=Vector3(r,.25,r)
			a.warning.position=p(center.x,center.y,.036);a.warning.scale=Vector3(r*(1-a.wind/.92),1,r*(1-a.wind/.92))
			a.node.rotation.x=-.19+sin(a.wind*15)*.055
			if a.wind<=0:
				a.ring.visible=false;a.warning.visible=false;a.node.rotation.x=.21
				effect(p(center.x,center.y,.12),Color("#ffc5a4"))
				if xy.distance_to(center)<r and evade<=0 and recover<=0:
					hp_game-=1;recover=1.08;number_at(xy,"−1",Color("#f49884"))
					if hp_game<=0:
						hp_game=5;xy=START;velocity=Vector2.ZERO;tell("Retour au foyer. Butin intact.")
		elif live:
			a.node.rotation.x=lerpf(a.node.rotation.x,0.,minf(1.,d*9))
			if aim.length()>(1.07 if a.big else .83):
				var t:Vector2=a.q+aim.normalized()*d*(1.70 if a.big else 1.37)
				if t.distance_to(a.home)<(2.6 if a.big else 3.6):a.q=t
				a.rig.rotation.y=atan2((p(aim.x,aim.y)).x,(p(aim.x,aim.y)).z)
			if aim.length()<(1.84 if a.big else 1.31) and a.rest<=0:
				a.mode+=1;a.wind=.92 if a.big else .64;a.rest=2.5 if a.big else 1.77
				a.target=a.q if not a.big or a.mode%3==1 else (xy if a.mode%3==2 else a.q.lerp(xy,.55))
		a.q+=a.kick*d;a.kick=a.kick.lerp(Vector2.ZERO,minf(1.,d*13))
		a.rig.position=p(a.q.x,a.q.y,.02+.11*maxf(0.,sin(clock*13))*float(live))
		a.node.scale=Vector3(s,s*(1+a.flash*.85),s)
		for m in a.node.find_children("*","MeshInstance3D",true,false):
			m.material_overlay=mat(Color("#fff3d3"),true) if a.flash>.09 else null

func draw_pose(d:float)->void:
	mist_clock+=d
	root_pos=p(xy.x,xy.y,.02)
	pose(mist_clock)
	var stride:=minf(1,velocity.length()/4.)
	var bob:=.055*stride*absf(sin(clock*13))
	protagonist.position=root_pos+Vector3.UP*bob
	protagonist.visible=recover<=.16 or fmod(clock,.105)<.072
	if hero_shadow:hero_shadow.position=root_pos-Vector3.UP*.009
	var towards:=p(facing.x,facing.y)
	protagonist.rotation.y=lerp_angle(protagonist.rotation.y,atan2(towards.x,towards.z),1-exp(-d*23))
	if piv["JambeD"]:piv["JambeD"].rotation.x=sin(clock*13)*.57*stride
	if piv["JambeG"]:piv["JambeG"].rotation.x=-sin(clock*13)*.57*stride
	if piv["BrasLibre"]:piv["BrasLibre"].rotation.x=sin(clock*13)*.38*stride-if_attack()
	if piv["Foulard"]:piv["Foulard"].rotation.x=sin(clock*10)*.19*stride
	if wrist:
		wrist.rotation.x=-.21-.37*sin(clock*13)*stride
		wrist.rotation.z=0.
		if atk>0:
			var progress:=clampf(1-atk/.40,0,1)
			wrist.rotation.x=lerpf(.88,-1.60,smoothstep(.22,.58,progress))+1.28*smoothstep(.68,1.,progress)
			wrist.rotation.z=.43*sin(progress*PI)
	if piv["Outil"]:piv["Outil"].scale=Vector3.ONE*(1.18 if forged else 1.)
	arc.visible=arc_time>0
	arc.position=root_pos+towards*.85+Vector3.UP*.20
	arc.rotation.y=atan2(towards.x,towards.z)+1.62+arc_time*5.8
	for i in sparks.size():
		var n:=sparks[i];n.visible=flash>0
		if not n.visible:continue
		var t:=.55-flash;var angle:=i*1.73
		n.position=fx_at+p(cos(angle)*t*2.45,sin(angle)*t*2.45,.17+sin(minf(1.,t*1.8)*PI)*.74)
		n.scale=Vector3.ONE*maxf(.013,flash*(.14+.055*float(i%3)))
	var focus:=p(xy.x*.64,xy.y*.76,.58)
	var wanted:=focus+p(0,14.4,15.2)
	cam.position=cam.position.lerp(wanted,1-exp(-d*5.5))
func if_attack()->float:return .23 if atk>0 else 0.

func sync_hud()->void:
	var text_a:="Trouve tes appuis"
	var text_b:="Joystick à gauche pour avancer."
	if moved:
		if won:text_a="La galerie est sûre";text_b="Le gardien ne menace plus le foyer."
		elif forged:text_a="Repousse le gardien";text_b="Au nord. Esquive les cercles au sol."
		elif bag[2]==0:text_a="Récupère une écaille";text_b="Approche du petit Rochepince, puis frappe."
		elif bag[0]<2:text_a="Récolte deux bois";text_b="Frappe l’arbre marqué, à droite du sentier."
		elif bag[1]<2:text_a="Extrais deux minerais";text_b="Frappe le filon bleu marqué, à gauche."
		else:text_a="Améliore ton outil";text_b="Approche du foyer puis touche Forger."
	ui.goal=text_a;ui.hint=text_b
	ui.hp=hp_game;ui.wood=bag[0];ui.ore=bag[1];ui.gold=bag[2];ui.weapon=forged;ui.sound=have_sound
	ui.dash_left=dodge
	ui.interact_label="Forger" if xy.distance_to(FORGE)<1.5 and affordable() and not forged else ""
	ui.targets.clear()
	for a in foes:
		if a.hp>0 and xy.distance_to(a.q)<4.:
			ui.targets.append({"pos":cam.unproject_position(p(a.q.x,a.q.y,1.24 if a.big else .93)),"pct":float(a.hp)/a.max,"col":Color("#eb9d8b")})
	for a in resources:
		if a.hp>0 and xy.distance_to(a.q)<2.5:
			ui.targets.append({"pos":cam.unproject_position(a.label.position-Vector3.UP*.18),"pct":float(a.hp)*.5,"col":COLORS[a.kind]})

func game_status()->Dictionary:
	var f:Array=[]
	var visible_count:=0
	for n in crowd:
		if cam.is_position_in_frustum(n.global_position+Vector3.UP*.38):visible_count+=1
	for a in foes:f.append({"x":a.q.x,"y":a.q.y,"hp":a.hp,"grand":a.big,"charge":a.wind})
	return {"x":xy.x,"y":xy.y,"bois":bag[0],"minerai":bag[1],"ecailles":bag[2],"forge":forged,"victoire":won,"bouge":moved,"vies":hp_game,"menu":ui.panel,"ennemis":f,"clock":clock,"atk":atk,"dash":dodge,"ui":[ui.size.x,ui.size.y],"charge":crowd.size(),"charge_visible":visible_count,"forge_pos":[FORGE.x,FORGE.y],"ressources":[[POSITIONS[0].x,POSITIONS[0].y],[POSITIONS[1].x,POSITIONS[1].y]]}

func _process(delta:float)->void:
	var d:=minf(.055,delta)
	clock+=d
	flash=maxf(0,flash-d);arc_time=maxf(0,arc_time-d);recover=maxf(0,recover-d);dodge=maxf(0,dodge-d);evade=maxf(0,evade-d)
	if not ui.key_panel():
		tick_move(d)
		if atk>0:
			atk=maxf(0,atk-d)
			if atk<=.22 and not struck:
				struck=true;arc_time=.25;strike_game()
		if atk<=0 and atk_queued>0:atk=.40;struck=false;atk_queued=0.
		atk_queued=maxf(0,atk_queued-d)
		tick_foes(d)
		tick_collect(d)
	draw_pose(d);sync_hud()
	for i in crowd.size():
		var n:=crowd[i]
		var phase:=clock*1.72+i*.52
		n.position=p(-3.55+float(i%6)*1.34+.16*cos(phase),-3.75+floorf(float(i)/6.)*1.68+.21*sin(phase),.045+.08*absf(sin(phase*3)))
		n.rotation.y=phase+.32
		n.scale.y=.66+.055*sin(phase*3.1)
	if OS.has_feature("web") and audit and Engine.get_process_frames()%3==0:
		JavaScriptBridge.eval("window.lisiereAudit="+JSON.stringify(game_status())+";")
