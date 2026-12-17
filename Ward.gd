extends Node3D
const MAP=[
"###############",
"#A....#......B#",
"#.###.#.#####.#",
"#...#...#.....#",
"###.###.###.#.#",
"#...#...#...#.#",
"#.#...#...#...#",
"#.###.#####.#.#",
"#C....#S......#",
"#######X#######"]
const DIR=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var cam=Camera3D.new()
var torch=SpotLight3D.new()
var beast=Node3D.new()
var shock=Node3D.new()
var hud=Label.new()
var center=Label.new()
var hint=Label.new()
var veil=ColorRect.new()
var sites=[]
var lights=[]
var solved=[]
var mode="title"
var player=Vector3(22.5,1.55,25.5)
var target=Vector3.ZERO
var yaw= -PI/2
var pitch=0.0
var t=0.0
var scare=0.0
var fatal=false
var feed= -1
var code=[]
var entry=""
var message=""
var until=0.0
var charge=100.0
var stamina=100.0
var next_event=14.0
var beat=0.0
var steps=0.0
var volume=0.65
var flicker=true
var sounds={}
var mats={}
func cube(parent,p,s,col,glow=false):
	var n=MeshInstance3D.new()
	n.mesh=BoxMesh.new()
	n.mesh.size=s
	var k=col+str(glow)
	if not mats.has(k):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(col)
		m.roughness=0.64
		m.emission_enabled=glow
		m.emission=Color(col)
		mats[k]=m
	n.material_override=mats[k]
	parent.add_child(n)
	n.position=p
	return n
func face(root):
	for i in range(12):
		var w=0.39-0.013*abs(i-4)-0.017*max(0,i-7)
		cube(root,Vector3(0,0.26-i*.045,0),Vector3(w,.047,.27+randf()*.02),"99897b")
	for signum in [-1,1]:
		var x=signum*.102
		cube(root,Vector3(x,.069,.155),Vector3(.144,.106,.05),"090409",true).rotation.z=signum*.21
		cube(root,Vector3(x,.061,.185),Vector3(.017,.025,.02),"fff8de",true)
		for j in range(4):
			cube(root,Vector3(x+randf_range(-.05,.05),-.024,.151),Vector3(.009,randf_range(.1,.24),.018),"421415")
	cube(root,Vector3(0,-.135,.16),Vector3(.176,.216,.05),"080308",true)
	for j in range(10):
		for side in [-1,1]:
			cube(root,Vector3(j*.017-.077,-.135+side*.088,.19),Vector3(.014,randf_range(.03,.092),.015),"c9ba97",true).rotation.z=randf_range(-.2,.2)
func voice(kind,duration):
	var bytes=PackedByteArray()
	var phase=0.0
	var noise=0.0
	for i in range(int(duration*22050)):
		var a=i/22050.0
		var u=a/duration
		noise=lerp(noise,randf_range(-1,1),.24)
		var v=0.0
		match kind:
			"cry":
				phase+=TAU*(440+330*sin(u*3)+55*sin(a*95)+randf()*60)/22050
				v=(.31*sin(phase)+.24*sin(phase*1.49)+noise*1.5+.22*sin(a*308))*(1-u*u)
			"hum": v=.085*sin(a*TAU*49)+.05*sin(a*TAU*51)+noise*.03
			"ping": v=sin(a*5300)*.35*exp(-u*6)
			"breath": v=noise*sin(u*PI)*(.5+.42*sin(a*23))*sin(a*4150)
			_: v=(sin(a*310)+noise)*exp(-u*7)*.6
		bytes.append(int(clamp(v,-1,1)*127)&255)
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate=22050
	wav.data=bytes
	if kind=="hum":
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=bytes.size()
	sounds[kind]=wav
func play(kind,pos=null,speed=1.0):
	var n=AudioStreamPlayer.new() if pos==null else AudioStreamPlayer3D.new()
	add_child(n)
	if pos!=null:
		n.position=pos
		n.unit_size=4
	n.stream=sounds[kind]
	n.pitch_scale=speed
	n.finished.connect(n.queue_free)
	n.play()
func world(c):
	return Vector3(c.x*3+1.5,0,c.y*3+1.5)
func cell(p):
	return Vector2i(floor(p.x/3),floor(p.z/3))
func open(c):
	return c.x>=0 and c.y>=0 and c.y<MAP.size() and c.x<15 and MAP[c.y][c.x] not in ["#","X"]
func lamp(p,col,power,r):
	var n=OmniLight3D.new()
	add_child(n)
	n.position=p
	n.light_color=Color(col)
	n.light_energy=power
	n.omni_range=r
	return n
func ward():
	for y in MAP.size():
		for x in 15:
			var c=Vector2i(x,y)
			var p=world(c)
			var id=MAP[y][x]
			if not open(c): continue
			for i in 3:
				for j in 3:
					cube(self,p+Vector3(i-1,-.05,j-1),Vector3(.994,.1,.994),["535958","646967","495354"].pick_random())
			cube(self,p+Vector3.UP*3.05,Vector3(3,.1,3),"343b39")
			if (x+y)%3==0:
				cube(self,p+Vector3.UP*2.95,Vector3(1.4,.08,.23),"a5dcd1",true)
				lights.append(lamp(p+Vector3.UP*2.62,"9adbd1",1.35,5.4))
			for d in DIR:
				if open(c+d): continue
				var wall=Node3D.new()
				add_child(wall)
				wall.position=p+Vector3(d.x,0,d.y)*1.5
				wall.rotation.y=atan2(-d.x,-d.y)
				cube(wall,Vector3(0,1.5,-.1),Vector3(3,3,.2),"86877c")
				cube(wall,Vector3(0,.58,0),Vector3(3,1.16,.04),"284344")
				cube(wall,Vector3(0,1.18,.02),Vector3(3,.09,.05),"111b1b")
				cube(wall,Vector3(0,2.82,.08),Vector3(3,.082,.09),"394040")
				for i in 6:
					cube(wall,Vector3(randf_range(-1.45,1.45),2.5,.012),Vector3(randf_range(.01,.08),randf_range(.15,.97),.012),"686e63")
				var exit_gate=MAP[y+d.y][x+d.x]=="X"
				var panel=id in ["A","B","C"] and d.y==0
				if panel or exit_gate or randf()<.22:
					cube(wall,Vector3(0,1.12,.05),Vector3(1.43,2.24,.1),"192226")
					cube(wall,Vector3(0,1.11,.11),Vector3(1.26,2.19,.04),"403836")
					cube(wall,Vector3(0,1.58,.15),Vector3(.84,.43,.04),"070a0a")
					var tag=Label3D.new()
					wall.add_child(tag)
					tag.position=Vector3(0,1.58,.19)
					tag.font_size=44
					tag.text="EXIT" if exit_gate else ("FUSE "+id if panel else str(100+y*15+x))
					tag.modulate=Color("ff6453" if panel or exit_gate else "849795")
					tag.no_depth_test=false
					if panel or exit_gate:
						lamp(p+Vector3.UP*2,"ff3021",2,4)
						if panel: sites.append(p)
func _ready():
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("040708")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("8ca5ae")
	env.ambient_light_energy=.14
	env.fog_enabled=true
	env.fog_density=.082
	env.fog_light_color=Color("081113")
	cam.environment=env
	add_child(cam)
	cam.make_current()
	cam.add_child(torch)
	torch.spot_range=16
	torch.spot_angle=32
	torch.light_energy=6
	torch.shadow_enabled=true
	ward()
	fit_out()
	add_child(beast)
	beast.position=world(Vector2i(7,1))
	target=beast.position
	cube(beast,Vector3(0,1.31,0),Vector3(.52,1.18,.34),"171416")
	for s in [-1,1]:
		cube(beast,Vector3(s*.16,.45,0),Vector3(.13,.9,.13),"140e11")
		var arm=Node3D.new()
		beast.add_child(arm)
		arms.append(arm)
		arm.position=Vector3(s*.36,1.84,0)
		cube(arm,Vector3(0,-.76,0),Vector3(.11,1.52,.13),"756055")
		for j in 4:
			cube(arm,Vector3(j*.038-.06,-1.63,.05),Vector3(.027,.31,.033),"b39078").rotation.x=-.36
		for j in 6:
			cube(beast,Vector3(s*.135,1.67-j*.105,.18),Vector3(.24,.036,.07),"7b6657").rotation.z=s*.27
	var head=Node3D.new()
	neck=head
	beast.add_child(head)
	head.position.y=2.07
	head.rotation.z=.31
	face(head)
	for skull in [head,shock]:
		for j in 18:
			var a=j*TAU/18
			if cos(a)>.56: continue
			cube(skull,Vector3(.195*sin(a),-.09,.15*cos(a)),Vector3(.032,randf_range(.56,.94),.04),"150f11").rotation.z=.09*sin(a)
	cam.add_child(shock)
	face(shock)
	shock.visible=false
	var l=OmniLight3D.new()
	shock.add_child(l)
	l.position=Vector3(.15,-.25,.35)
	l.omni_range=1
	l.light_color=Color("ff654a")
	l.light_energy=2.4
	var layer=CanvasLayer.new()
	add_child(layer)
	veil.color=Color.TRANSPARENT
	layer.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for label in [hud,center,hint]:
		layer.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER if label==center else (VERTICAL_ALIGNMENT_TOP if label==hud else VERTICAL_ALIGNMENT_BOTTOM)
		label.add_theme_font_size_override("font_size",20)
		label.add_theme_constant_override("outline_size",5)
		label.modulate=Color("d7e7db")
	menu()
	voice("hum",2)
	voice("cry",1.1)
	voice("beat",.45)
	voice("breath",1.6)
	voice("ping",.3)
	play("hum")
	cam.position=player
	cam.rotation.y=yaw
	menu()
func menu():
	AudioServer.set_bus_volume_db(0,linear_to_db(volume))
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	veil.color=Color(.015,.025,.025,.78)
	hud.text="\n+    ST. ORRA MEMORIAL     /     THE UNCLAIMED   v0.2     /     03 NOV 1998"
	center.add_theme_font_size_override("font_size",53)
	center.text={"title":"T H E   L A S T   S H I F T","pause":"SIGNAL PAUSED","dead":"YOUR SHIFT NEVER ENDS","win":("06:00    /    CASE 17B CLOSED" if found.size()==3 else "06:00    /    DISCHARGED")}[mode]
	hint.text="WASD   Move     •     Mouse / arrows   Look     •     Shift   Run     •     F   Light     •     C   CCTV     •     E   Use\n\nENTER   Start / resume / retry        M   Volume %d%%        L   Flicker %s\nSudden loud sounds, flashing lights and jumpscares. Start at low volume.    •    G  Engine credits\n" %[roundi(volume*100),"ON" if flicker else "OFF"]
func say(s):
	message=s
	until=t+4
func _input(e):
	if e is InputEventMouseMotion and mode=="run" and not hidden and feed<0 and scare<=0:
		yaw-=e.relative.x*.0025
		pitch=clamp(pitch-e.relative.y*.0025,-1.3,1.3)
	if not (e is InputEventKey and e.pressed and not e.echo): return
	var k=e.keycode
	if mode!="run":
		if k==KEY_G:
			OS.shell_open("https://godotengine.org/license/")
			return
		if k==KEY_M: volume=fmod(volume+.25,1.0)
		if k==KEY_L: flicker=not flicker
		if k==KEY_ENTER:
			if mode in ["dead","win"]:
				get_tree().reload_current_scene()
				return
			if mode=="title": say("Previous guard:  I locked it in here.  Don't turn the power back on.")
			mode="run"
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			center.add_theme_font_size_override("font_size",23)
			return
		menu()
		return
	if scare>0: return
	if k in [KEY_ESCAPE,KEY_P]:
		mode="pause"
		menu()
		return
	if hidden:
		if k==KEY_E: interact()
		return
	if k==KEY_E and feed<0 and near()<0:
		interact()
		return
	if k==KEY_C:
		feed=(feed+2)%4-1
		play("ping",null,.55)
	if k==KEY_F: torch.visible=not torch.visible
	if feed>=0: return
	var i=near()
	if k==KEY_E and i>=0 and not solved.has(i):
		solved.append(i)
		code.append(str(randi_range(1,9)))
		play("ping")
		say("Relay restored.  Remember the digits in repair order.")
		if solved.size()==1: jump(false)
		elif solved.size()==3: say("It can hear you now.  RUN TO EXIT.")
	if solved.size()==3 and at_exit() and k>=KEY_0 and k<=KEY_9:
		entry+=str(k-KEY_0)
		play("ping")
		if entry.length()==3:
			if entry=="".join(code):
				mode="win"
				menu()
			else:
				entry=""
				jump(false)
func near():
	for i in sites.size():
		if sites[i].distance_to(player*Vector3(1,0,1))<2: return i
	return -1
func at_exit():
	return cell(player)==Vector2i(7,8)
func jump(kill):
	fatal=kill
	scare=1.05 if kill else .65
	feed= -1
	play("cry",null,randf_range(.85,1.12))
func route():
	var start=cell(beast.position)
	var end=patrol if hidden else cell(player)
	if hidden and start==end:
		patrol=Vector2i(7,1) if patrol!=Vector2i(7,1) else Vector2i(7,8)
		return world(start)
	if start==end: return player*Vector3(1,0,1)
	var q=[start]
	var prev={start:start}
	while q.size():
		var c=q.pop_front()
		for d in DIR:
			var v=c+d
			if not open(v) or prev.has(v): continue
			prev[v]=c
			if v==end:
				while prev[v]!=start: v=prev[v]
				return world(v)
			q.append(v)
	return beast.position
func walk(v):
	for delta in [Vector3(v.x,0,0),Vector3(0,0,v.z)]:
		var ok=true
		for x in [-.32,.32]:
			for z in [-.32,.32]:
				if not open(cell(player+delta+Vector3(x,0,z))): ok=false
		if ok and not blocked(player+delta): player+=delta
func key(k):
	return float(Input.is_key_pressed(k))
func _process(dt):
	if mode!="run": return
	dt=min(dt,.06)
	t+=dt
	veil.color=Color(0,.2,.13,.23) if feed>=0 else Color.TRANSPARENT
	if scare>0:
		scare-=dt
		shock.visible=true
		shock.position=Vector3(randf_range(-.012,.012),.01,-.44-1.7*pow(clamp(scare/(1.05 if fatal else .65),0,1),4))
		shock.rotation.z=sin(t*33)*.125
		hud.text=""
		center.text=""
		hint.text=""
		if scare<=0:
			shock.visible=false
			if fatal:
				mode="dead"
				menu()
		return
	for g in gates:
		if solved.size()>0 and beast.position.distance_to(g.p)<1.36: shutter(g,true)
		g.node.position.y=move_toward(g.node.position.y,3.1 if g.raised else 0,dt*6)
	if hidden:
		var b=lockers[refuge]
		cam.position=b.to_global(Vector3(0,1.68,.43))
		cam.rotation=Vector3(0,b.rotation.y+PI,0)
		veil.color=Color(.01,.02,.02,.46)
	elif feed<0:
		yaw+=(key(KEY_LEFT)-key(KEY_RIGHT))*dt*2.4
		var dir=Vector3(key(KEY_D)-key(KEY_A),0,key(KEY_S)-key(KEY_W)).normalized().rotated(Vector3.UP,yaw)
		var run=key(KEY_SHIFT)>0 and stamina>1 and dir.length()>0
		stamina=clamp(stamina+dt*(-23 if run else 12),0,100)
		walk(dir*dt*(5.6 if run else 3.1))
		steps+=dir.length()*dt*(12 if run else 8)
		if steps>PI:
			steps-=PI
			play("beat",null,randf_range(1.4,1.65))
		cam.position=player+Vector3.UP*sin(steps)*.035
		cam.rotation=Vector3(pitch,yaw,0)
	else:
		var p=sites[feed]
		cam.position=p+Vector3(0,2.65,0)
		cam.look_at(p+Vector3(4 if p.x<20 else -4,.8,0))
	charge=clamp(charge+dt*(-1.4 if torch.visible and feed<0 else 4),0,100)
	if charge<=0: torch.visible=false
	torch.light_energy=6 if feed<0 else 0
	var dist=beast.position.distance_to(player*Vector3(1,0,1))
	if solved.size()>0:
		if beast.position.distance_to(target)<.04: target=route()
		neck.rotation.z=.32+.3*sin(t*3)
		neck.rotation.x=.17*cos(t*6)
		arms[0].rotation.x=.44*sin(t*7)
		arms[1].rotation.x=-.44*sin(t*7)
		beast.position=beast.position.move_toward(target,dt*[0,1.22,1.8,2.65][solved.size()])
		beast.rotation.y=atan2(player.x-beast.position.x,player.z-beast.position.z)
		beast.rotation.z=.08*sin(t*8)
		if t>beat:
			beat=t+clamp(dist*.11,.32,1.7)
			play("beat",beast.position,.74)
		if dist<.88 and not hidden: jump(true)
	if t>next_event and scare<=0:
		next_event=t+randf_range(17,32)
		play("breath",player+Vector3(1,0,1))
		match randi()%4:
			0:
				if not hidden: jump(false)
			1:
				blackout=t+2.8
				say("PA   /   Please return the badge.")
			2:
				play("cry",world(Vector2i(7,3)),.6)
			3:
				for g in gates:
					if abs(player.x-g.p.x)>.7: shutter(g,false)
				say("ISOLATION   /   Lockdown initiated")
	for light in lights:
		light.light_energy=.04 if t<blackout or flicker and fmod(t,12)<.36 and sin(t*34)>0 else 1.35
	var c=cell(player)
	hud.text="\nRELAYS  %d / 3      •      CODE  %s      •      LIGHT  %d      •      RUN  %d      •      P  Pause" %[solved.size(),"".join(code),charge,stamina]
	center.text="+" if feed<0 else "REC   /   WARD "+"ABC"[feed]+"     •     C  Next / return"
	var task="A  NW     B  NE     C  SW     |     Exit  South center     |     C  Cameras"
	if near()>=0 and not solved.has(near()): task="[ E ]   Restore relay "+"ABC"[near()]
	if solved.size()==3: task="Return to the south exit"
	if at_exit() and solved.size()==3: task="Type the three digits   /   "+entry
	if c==desk: task="[ E ]   Security console   /   C to cycle feeds"
	if records.has(c): task="[ E ]   Read file 17B"
	if lockers.has(c): task="[ E ]   Hide in locker"
	var gate=gate_here()
	if gate!=null:
		task="[ E ]   Open shutter" if not gate.raised else "[ E ]   Close shutter"
		if gate.raised and abs(player.x-gate.p.x)<=.48: task="Clear the shutter"
	if feed>=0: task="C   Cycle feed / return   •   Your body is exposed"
	if hidden:
		center.text="HIDDEN"
		task="[ E ]   Leave locker   /   "+("Stay still. It is close." if dist<5 else "Quiet outside.")
	hud.text+="     •     FILES "+str(found.size())+"/3"
	var compass=["N","W","S","E"][posmod(roundi(yaw/(PI/2)),4)]
	hint.text=(message if t<until else "")+"\n"+compass+"   /   "+str(c.x)+","+str(c.y)+"     •     "+task+"\n"


# 0.2 - The unclaimed
const FILES=[
 "ADMISSION  /  17B\nA patient arrived wearing a security badge.\nHe kept asking what time the next shift started.",
 "OBSERVATION  /  17B\nHe repeats the last voice he hears.\nWe stopped answering the intercom.",
 "DISCHARGE  /  17B\nNo pulse at 05:59. Badge returned to reception.\nAt 06:00 someone used it to clock in."
]
var records={}
var found=[]
var lockers={}
var hidden=false
var refuge=Vector2i.ZERO
var patrol=Vector2i(7,1)
var gates=[]
var obstacles=[]
var arms=[]
var neck
var blackout=0.0
var desk=Vector2i(8,8)
func sign_at(root,p,s,color="bdeadc"):
	var tag=Label3D.new()
	root.add_child(tag)
	tag.position=p
	tag.font_size=34
	tag.text=s
	tag.modulate=Color(color)
	return tag
func fixture(x,y,side="north"):
	var base=Node3D.new()
	add_child(base)
	base.position=world(Vector2i(x,y))
	base.rotation.y=PI if side=="south" else 0
	base.position.z+=1.08 if side=="south" else -1.08
	obstacles.append(Rect2(base.position.x-.66,base.position.z-.4,1.32,.8))
	return base
func fit_out():
	var steel="485655"
	var ink="121a1b"
	var office=fixture(8,8,"south")
	cube(office,Vector3(0,.78,0),Vector3(1.58,.1,.75),steel)
	for s in [-1,1]:
		cube(office,Vector3(.6*s,.38,0),Vector3(.08,.76,.66),ink)
	for j in 3:
		var x=(j-1)*.51
		cube(office,Vector3(x,1.12,0),Vector3(.49,.44,.32),ink)
		cube(office,Vector3(x,1.12,.17),Vector3(.43,.34,.02),"154438",true)
		sign_at(office,Vector3(x,1.13,.19),"CAM "+"ABC"[j])
	sign_at(office,Vector3(0,1.65,0),"SECURITY   /   17B")
	var keylight=lamp(office.position+Vector3(0,2,-.42),"74e9ca",1.4,3)
	keylight.shadow_enabled=true
	for c in [Vector2i(4,1),Vector2i(10,1),Vector2i(3,8),Vector2i(11,8)]:
		var b=fixture(c.x,c.y,"south" if c.y==8 else "north")
		lockers[c]=b
		cube(b,Vector3(0,1.1,0),Vector3(1,2.2,.68),ink)
		cube(b,Vector3(0,1.1,.35),Vector3(.91,2.09,.045),"375456")
		for j in 6: cube(b,Vector3(0,1.82-j*.049,.38),Vector3(.62,.026,.024),ink)
		cube(b,Vector3(.32,1.07,.41),Vector3(.045,.27,.07),"a58655")
		sign_at(b,Vector3(0,1.37,.39),"HIDE")
	for c in [Vector2i(2,1),Vector2i(12,1),Vector2i(2,8)]:
		var b=fixture(c.x,c.y,"south" if c.y==8 else "north")
		records[c]=b
		cube(b,Vector3(0,1.36,0),Vector3(.57,.79,.05),"492f20")
		cube(b,Vector3(0,1.36,.04),Vector3(.49,.68,.02),"bfab84",true)
		for j in 8: cube(b,Vector3(0,1.48-j*.047,.06),Vector3(randf_range(.18,.39),.015,.01),ink)
		sign_at(b,Vector3(0,1.59,.08),"17B","75151a")
		lamp(b.position+Vector3.UP*1.95,"ffd78a",.9,2.4)
	for c in [Vector2i(3,1),Vector2i(11,1),Vector2i(4,8),Vector2i(10,8)]:
		var p=world(c)
		var slab=Node3D.new()
		add_child(slab)
		slab.position=p
		gates.append({"node":slab,"p":p,"raised":false})
		cube(slab,Vector3(0,1.46,0),Vector3(.14,2.92,3),steel)
		for j in 10: cube(slab,Vector3(0,.15+j*.285,0),Vector3(.17,.028,3),ink)
		for s in [-1,1]:
			var tag=sign_at(slab,Vector3(s*.11,1.65,0),"ISOLATION   /   E","ffd18e")
			tag.rotation.y=s*PI/2
	for c in [Vector2i(5,1),Vector2i(9,1),Vector2i(5,8),Vector2i(12,8)]:
		var b=fixture(c.x,c.y,"south" if c.y==8 else "north")
		var bed=c.x==5
		var w=.92 if bed else .34
		obstacles[obstacles.size()-1]=Rect2(b.position.x-w-.12,b.position.z-.42,w*2+.24,.84)
		cube(b,Vector3(0,.7,0),Vector3(w*2,.14,.68),steel)
		cube(b,Vector3(0,.82,0),Vector3(w*2,.13,.65),"998f7e" if bed else ink)
		if bed:
			cube(b,Vector3(-.62,.94,0),Vector3(.45,.14,.58),"c6c1ad")
		else:
			cube(b,Vector3(0,1.08,-.3),Vector3(.68,.64,.08),ink)
		for s in [-1,1]:
			for k in [-1,1]:
				cube(b,Vector3(s*w*.84,.56,k*.3),Vector3(.038,.91,.038),steel)
				var wheel=MeshInstance3D.new()
				wheel.mesh=CylinderMesh.new()
				var r=.11 if bed or k==1 else .34
				wheel.mesh.top_radius=r
				wheel.mesh.bottom_radius=r
				wheel.mesh.height=.06
				wheel.material_override=mats[ink+"false"]
				b.add_child(wheel)
				wheel.position=Vector3(s*w*.84,r,k*.31)
				wheel.rotation.z=PI/2
			cube(b,Vector3(0,1.02,s*.3),Vector3(w*1.75,.04,.04),steel)
		for j in 26:
			var stain=cube(self,world(c)+Vector3(randf_range(-1.2,1.2),.005,randf_range(-.45,.45)),Vector3(randf_range(.03,.24),.006,randf_range(.04,.3)),"420f13")
			stain.rotation.y=randf()*PI
func gate_here():
	for g in gates:
		if (player*Vector3(1,0,1)).distance_to(g.p)<1.48: return g
	return null
func shutter(g,up):
	if up==g.raised: return
	g.raised=up
	play("beat",g.p,.45)
func interact():
	var c=cell(player)
	if hidden:
		hidden=false
		torch.visible=charge>1
		return
	if lockers.has(c):
		hidden=true
		refuge=c
		torch.visible=false
		patrol=Vector2i(13 if c.x<7 else 1,8 if c.y==1 else 1)
		play("beat",null,.7)
	elif records.has(c):
		if not found.has(c): found.append(c)
		say(FILES[records.keys().find(c)])
		until=t+7
	elif c==desk:
		feed=0
		play("ping")
	else:
		var g=gate_here()
		if g!=null and (not g.raised or abs(player.x-g.p.x)>.48): shutter(g,not g.raised)
func blocked(p):
	for rect in obstacles:
		if rect.grow(.22).has_point(Vector2(p.x,p.z)): return true
	for g in gates:
		if g.node.position.y<1.95 and abs(p.x-g.p.x)<.38 and abs(p.z-g.p.z)<1.76: return true
	return false
