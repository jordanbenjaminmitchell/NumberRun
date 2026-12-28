extends Control
## The car wash. First the hand wash: a finger sprays off the mud, rubs on soap and rinses it.
## Then the ride: whatever they were driving rolls through the tunnel with the lights, the spray and the big rollers.
## Nothing here has a clock, and nothing can go wrong.
const Dirt=preload("res://siren/scripts/Dirt.gd")
const Cab=preload("res://siren/scripts/Cab.gd")
const PaperMat=preload("res://siren/scripts/PaperMat.gd")
const HOME:=Vector3(-900,0,0)
const REACH:=92.0
const LONG:=65.5
const SOAK:=10.0
const FOAM:=19.0
const BRUSH:=[29.0,37.0]
const RINSE:=44.0
const DRY:=51.0
const CREAM:=Color("fbf3e0")
const SUDS:=[Color("ffffff"),Color("eaf5fb"),Color("f6fbff"),Color("dcecf6")]
const CANDY:=[Color("f29bb8"),Color("f7d774"),Color("8ccbe8"),Color("ffffff")]
const BULBS:=[Color("ff5a4a"),Color("ffd23f"),Color("5fd07a"),Color("4aa8ff")]
var game
var part:=""                 # menu, spray, soap, rinse, after, ride, out
var t:=0.0
var part_t:=0.0
var idle:=0.0
var told:=0.0
var pause:=0.0
var next:=""
var muddy:=false
var bay:Node3D
var stand:Node3D
var model:Node3D
var skin
var k:=1.0
var cam:=Camera3D.new()
var fingers:={}
var before:={}
var soap:Array=[]            # where soap goes: {p, n, a, at, bub}
var suds:MultiMesh
var air:=Soapy.new()         # bubbles that came loose and float in front of everything
var bits:Array=[]
var loops:={}
var btns:={}
var shine:=0.0
var most:=1.0
# The ride
var gone:=0.0
var pace:=0.0
var seat:=false              # looking out from the driver's seat
var drops:MultiMesh
var wet:Array=[]
var rolls:Array=[]           # {node, z, side, spin}
var strips:Array=[]
var fans:Array=[]
var lamps:Array=[]
var halos:Array=[]
var glow:OmniLight3D
var said:={}
var glass:Array=[]           # soap on the windshield
var wiper:=0.0
var sun:=0.54
var look:=1.22
var hubs:Array=[]
var cab                      # what the driver sees

func open(g,mud:int):
	game=g
	muddy=mud>0
	mouse_filter=Control.MOUSE_FILTER_STOP
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("9fcbe2")
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("cfe2f2")
	cam.environment.ambient_light_energy=0.42
	cam.far=160.0
	cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	game.add_child(cam)
	cam.make_current()
	sun=game.light.light_energy
	game.light.light_energy=0.5
	for n in ["spray","scrub","rollers","dryer"]:
		var a:=AudioStreamPlayer.new()
		var st:AudioStreamWAV=load("res://siren/audio/sfx/wash_%s.wav"%n).duplicate()
		st.loop_mode=AudioStreamWAV.LOOP_FORWARD
		st.loop_end=roundi(st.get_length()*st.mix_rate)
		a.stream=st
		a.volume_db=-60
		add_child(a)
		loops[n]=a
	hand_bay()
	if muddy:
		lay_mud(clampi(mud,12,26))
		go("spray")
	else:go("menu")
func _exit_tree():
	if is_instance_valid(bay):bay.queue_free()
	if is_instance_valid(cam):cam.queue_free()

# ---------------------------------------------------------------- the place
func fresh_bay():
	if is_instance_valid(bay):
		bay.hide()
		bay.queue_free()
	bay=Node3D.new()
	bay.position=HOME
	bay.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	game.add_child(bay)
	stand=Node3D.new()
	bay.add_child(stand)
	model=Node3D.new()
	stand.add_child(model)
	var kind:String=game.car.vehicle_type
	game.toys.truck(model,kind,game.gm.skin(kind))
	game.toys.decorate(model,kind)
	if model.has_node("RotorBlur"):model.get_node("RotorBlur").hide()
	skin=Dirt.new(model)
	soap.clear()
	suds=null
	wet.clear()
	drops=null
	rolls.clear()
	strips.clear()
	fans.clear()
	lamps.clear()
	halos.clear()
func fit(long:float,high:float,broad:float):
	var b:AABB=skin.box
	k=minf(minf(long/b.size.z,high/b.size.y),broad/b.size.x)
	model.scale=Vector3.ONE*k
	model.position=-Vector3(b.get_center().x,b.position.y,b.get_center().z)*k
	game.toys.add_shadow(stand,b.size.x*k*1.25,b.size.z*k*1.12,0.03)
func hand_bay():
	fresh_bay()
	fit(5.1,3.15,4.2)
	stand.rotation.y=PI/2-0.5
	var y=game.toys
	for gx in range(-8,9):
		for gz in range(-3,4):y.part(bay,Vector3(gx*1.6,-0.1,gz*1.6),Vector3(1.57,0.2,1.57),"cfdde4" if (gx+gz)%2==0 else "b3c8d3")
	y.part(bay,Vector3(0,3.5,-4.9),Vector3(30,8,0.4),"2f6f8f")
	y.part(bay,Vector3(0,0.9,-4.65),Vector3(30,1.8,0.2),"f2ead6")
	y.part(bay,Vector3(0,1.85,-4.6),Vector3(30,0.18,0.3),"e9b23b")
	# Painted bubbles on the wall
	for q in [[-7.4,4.3,1.1],[-5.7,5.3,0.6],[-3.9,3.7,0.45],[3.2,5.2,0.7],[5.0,4.0,1.0],[7.0,5.3,0.55],[-0.6,4.9,0.5],[8.6,3.3,0.8]]:
		y.part(bay,Vector3(q[0],q[1],-4.66),Vector3(q[2]*1.6,0.06,q[2]*1.6),"8fc0d4",2).rotation.x=PI/2
		y.part(bay,Vector3(q[0]-q[2]*0.24,q[1]+q[2]*0.26,-4.6),Vector3(q[2]*0.42,0.06,q[2]*0.42),"eef7fb",2).rotation.x=PI/2
	# A shelf with soap, a bucket, a hose on its reel and a drain
	y.part(bay,Vector3(-6.6,2.5,-4.2),Vector3(3.6,0.18,1.0),"8a5a3a")
	for i in 4:
		var c:String=["c4472d","4e7f4b","e9b23b","b0476a"][i]
		y.part(bay,Vector3(-7.8+i*0.8,3.0,-4.2),Vector3(0.5,0.8,0.5),c,2)
		y.part(bay,Vector3(-7.8+i*0.8,3.5,-4.2),Vector3(0.2,0.25,0.2),"fbf3e0",2)
	y.part(bay,Vector3(6.5,1.75,-4.3),Vector3(1.9,0.5,1.9),"c4472d",2).rotation.x=PI/2
	y.part(bay,Vector3(6.5,1.75,-4.0),Vector3(1.3,0.3,1.3),"3d4350",2).rotation.x=PI/2
	y.part(bay,Vector3(-4.7,0.45,-2.4),Vector3(1.0,0.9,1.0),"2f5d8a",2)
	y.part(bay,Vector3(-4.7,0.93,-2.4),Vector3(0.86,0.1,0.86),"eef7fb",2)
	for q in [[-4.9,1.05,-2.3,0.4],[-4.5,1.1,-2.5,0.46],[-4.7,1.2,-2.2,0.34]]:y.part(bay,Vector3(q[0],q[1],q[2]),Vector3.ONE*q[3],"ffffff",1)
	y.part(bay,Vector3(0,0.012,2.7),Vector3(2.6,0.02,0.5),"59606e")
	cam.position=HOME+Vector3(0.0,3.5,13.2)
	look=1.22 if muddy else 0.62
	cam.look_at(HOME+Vector3(0,look,0))
	aim_lens()
## The same picture on a long phone and on a square tablet.
func aim_lens():
	var tall:=22.5
	if part in ["ride","out"]:tall=64.0 if seat else 50.0
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	var wide:=size.x/maxf(1.0,size.y)
	if wide<1.72:tall=rad_to_deg(2.0*atan(tan(deg_to_rad(tall/2))*1.72/maxf(0.5,wide)))
	cam.fov=tall
## What a finger on the screen touches on the vehicle.
func touch(at:Vector2)->Dictionary:
	var from:=cam.project_ray_origin(at)
	var way:=cam.project_ray_normal(at)
	var into:=model.global_transform.affine_inverse()
	var d:=(into.basis*way).normalized()
	var h:Dictionary=skin.hit(into*from,d)
	if h.is_empty() or -h.normal.normalized().dot(d)<0.26:return {}
	return h
func seen(p:Vector3)->Vector2:return cam.unproject_position(model.global_transform*p)
## The part of the screen that the vehicle fills.
func frame()->Rect2:
	var b:AABB=skin.box
	var r:=Rect2(seen(b.get_endpoint(0)),Vector2.ZERO)
	for i in 8:r=r.expand(seen(b.get_endpoint(i)))
	return r
func lay_mud(n:int):
	var r:=frame()
	for i in 700:
		if skin.spots.size()>=n:break
		var h:=touch(r.position+r.size*Vector2(randf(),randf()))
		if h.is_empty() or not skin.room(h.position,0.36/k):continue
		var s:Dictionary=skin.spot(h,randf_range(0.27,0.46)/k)
		s.at=seen(s.p)
		skin.spots.append(s)
		skin.show_spot(s)
func lay_soap():
	var r:=frame()
	soap.clear()
	for gy in 9:
		for gx in 15:
			var h:=touch(r.position+r.size*Vector2((gx+0.5+randf_range(-0.2,0.2))/15.0,(gy+0.5+randf_range(-0.2,0.2))/9.0))
			if h.is_empty() or soap.size()>=46:continue
			var far:=true
			for s in soap:
				if s.p.distance_to(h.position)<0.44/k:
					far=false
					break
			if far:soap.append(bubbles(h.position,h.normal.normalized(),SUDS,7,0.34/k))
	make_suds()
func bubbles(p:Vector3,n:Vector3,cols:Array,count:int,far:float)->Dictionary:
	var u:Vector3=(Vector3.UP if absf(n.y)<0.8 else Vector3.RIGHT).cross(n).normalized()
	var v:=n.cross(u)
	var out:=[]
	for i in count:
		var a:=randf()*TAU
		var d:=sqrt(randf())*far
		# where, how big, color, how big it is right now, how fast that changes, seconds until it bursts
		out.append([p+u*cos(a)*d+v*sin(a)*d+n*randf_range(0.0,0.07)/k,randf_range(0.2,0.42)/k*(far*k/0.34),cols.pick_random(),0.0,0.0,randf_range(1.0,9.0)])
	# down: the way soap runs on this piece of the vehicle. Flat on top it hardly runs at all
	var down:=Vector3.DOWN-n*Vector3.DOWN.dot(n)
	return {"p":p,"n":n,"a":0.0,"at":Vector2.ZERO,"bub":out,"down":down,"o":Vector3.ZERO,"v":Vector3.ZERO,"sag":0.0,"wet":0.0}
func make_suds():
	suds=MultiMesh.new()
	var total:=0
	for s in soap:total+=s.bub.size()
	var node:=round_things(suds,maxi(1,total))
	model.add_child(node)
	fill_suds()
## Many round paper balls in one go: soap suds, or drops of water.
func round_things(mm:MultiMesh,n:int)->MultiMeshInstance3D:
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=game.toys._get_shared_mesh(1).duplicate()
	var m:=PaperMat.new(Color.WHITE,0,0.0)
	m.set_shader_parameter("tinted",true)
	m.set_shader_parameter("glow",0.3)
	m.set_shader_parameter("soap",1.0)
	mm.mesh.material=m
	mm.instance_count=n
	var node:=MultiMeshInstance3D.new()
	node.name="Suds"
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in n:mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*0.0001),Vector3.ZERO))
	return node
## Every bubble in the foam is on a spring of its own: it puffs up, jiggles, bursts now and then and grows back.
## The whole dab slides: a finger drags it along, it sags down the side, and water washes it off downhill.
func fill_suds(dt:=0.0):
	if suds==null:return
	var i:=0
	for s in soap:
		if s.a<=0.0 and s.get("still",false):
			i+=s.bub.size()
			continue
		var pull:Vector3=s.down*(minf(s.sag,0.16)+s.wet*0.55)/k
		s.sag+=dt*0.035*s.a
		s.v+=((pull-s.o)*(46.0 if s.wet<=0.0 else 16.0)-s.v*(5.5 if s.wet<=0.0 else 3.0))*dt
		s.o=(s.o+s.v*dt).limit_length(0.75/k)
		var awake:=false
		for j in s.bub.size():
			var b:Array=s.bub[j]
			var want:=clampf(s.a*1.7-j*0.1,0.0,1.0)
			if s.a>0.0 and dt>0.0 and not Art.calm():
				b[5]-=dt
				if b[5]<0.0:
					b[5]=randf_range(3.0,10.0)
					b[3]*=0.25
			b[4]+=((want-b[3])*210.0-b[4]*9.0)*dt
			b[3]=clampf(b[3]+b[4]*dt,0.0,1.35)
			if b[3]>0.004 or want>0.0:awake=true
			# Squeezed a little while it slides
			var go_:float=minf(s.v.length()*k*0.12,0.3)
			var big:float=maxf(0.0001,b[1]*b[3])
			suds.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(big*(1.0-go_*0.5),big*(1.0+go_),big*(1.0-go_*0.5))),b[0]+s.o*(1.0+0.12*sin(j*2.4))))
			suds.set_instance_color(i,b[2])
			i+=1
		s.still=not awake
		if not awake:
			s.o=Vector3.ZERO
			s.v=Vector3.ZERO
			s.wet=0.0
			s.sag=0.0
## A bubble comes loose and floats off.
func let_loose(at:Vector2,r:float,v:Vector2):
	if air.list.size()>=(8 if Art.calm() else 22):return
	var b:=air.add(at,r,v)
	b.life=randf_range(4.0,9.0)

# ---------------------------------------------------------------- one thing after another
func go(what:String):
	part=what
	part_t=0.0
	idle=0.0
	told=0.0
	next=""
	fingers.clear()
	before.clear()
	if what=="soap":lay_soap()
	if what=="ride":tunnel()
	most=maxf(1.0,skin.spots.size() if what=="spray" else soap.size())
	place_buttons()
	match what:
		"menu":Sound.say(["wa_menu"])
		"spray":Sound.say(["wa_spray"])
		"soap":Sound.say(["wa_soap"])
		"rinse":Sound.say(["wa_rinse"])
		"after":
			shine=1.0
			Sound.play("win")
			Sound.say(["wa_clean"])
		"ride":Sound.say(["wa_ride"])
		"out":
			shine=1.0
			Sound.play("win")
			game.car.play_horn()
			Sound.say(["wa_done"])
	queue_redraw()
func add(key:String,r:Rect2,icon:String,words:String,c:Color,act:Callable,pic:="")->Btn:
	var b:=Btn.make(r,icon,words,c,act)
	b.picture=pic
	add_child(b)
	btns[key]=b
	# While the screen is being taken down nothing can be added, and then nobody else would clean it up
	if b.get_parent()==null:b.queue_free()
	return b
func place_buttons():
	for b in btns.values():
		b.hide()
		b.queue_free()
	btns.clear()
	var w:=size.x
	var h:=size.y
	if part!="out":add("back",Rect2(24,20,88,88),"back","",Color("2a7f7a"),back)
	match part:
		"menu","after":
			var hand:=part=="menu"
			add("hand" if hand else "done",Rect2(w/2-394,h-172,380,148),"","Wash by hand" if hand else "All done",Color("4e7f4b"),go.bind("soap") if hand else leave,"e_sponge" if hand else "e_star")
			add("ride",Rect2(w/2+14,h-172,380,148),"","Ride through",Color("c4472d"),start_ride,"e_carwash")
		"spray","soap","rinse":add("ride",Rect2(w-270,20,246,88),"","Ride through",Color("c4472d"),start_ride,"e_carwash").size_px=26
		"ride":
			add("view",Rect2(w-250,20,226,88),"","Outside" if seat else "Inside",Color("2f5d8a"),swap_view,"e_carwash" if seat else "e_steering").size_px=30
			# Inside, everything at the bottom belongs to the dash
			var b:=add("horn",Rect2(w-116,120,92,92) if seat else Rect2(w-140,h-140,116,116),"","",Color("e9b23b"),game.car.play_horn)
			b.set_meta("read","Horn")
			b.draw_more=func(q:Btn,c:Vector2):q.draw_texture_rect(game.art("📣"),Rect2(c-Vector2(40,40),Vector2(80,80)),false)
func start_ride():
	game.veil=1.0
	go("ride")
func swap_view():
	seat=not seat
	if seat and not said.has("honk") and cab.plan.has("wheel"):
		said.honk=true
		Sound.say(["wa_honk"])
	game.veil=0.7
	glass.clear()
	place_buttons()
	move_camera(0.0)
func back():leave()
## Hands the light and the camera back before the town sets its own weather again.
func close():
	set_process(false)
	game.light.light_energy=sun
	hide()
	if is_instance_valid(bay):bay.hide()
	queue_free()
func leave():
	for a in loops.values():a.stop()
	game.wash_over(not muddy)

# ---------------------------------------------------------------- fingers
func _gui_input(e):
	if e is InputEventScreenTouch:
		if e.pressed:press(e.index,e.position)
	elif e is InputEventScreenDrag:
		if fingers.has(e.index):fingers[e.index]=e.position
	elif e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:press(-1,e.position)
	elif e is InputEventMouseMotion and e.device!=InputEvent.DEVICE_ID_EMULATION and fingers.has(-1):fingers[-1]=e.position
func _input(e):
	# A finger can be lifted anywhere, also above a button
	if e is InputEventScreenTouch and not e.pressed:fingers.erase(e.index)
	elif e is InputEventMouseButton and not e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION:fingers.erase(-1)
func press(id:int,at:Vector2):
	fingers[id]=at
	before.erase(id)
	var loose:=air.at(at,16.0)
	if not loose.is_empty():
		Sound.play("pop",Soapy.pitch(loose))
		air.pop(loose,at)
		if part=="ride":return
	if part=="ride" and seat and cab.horn_at(size,at):
		cab.pushed=1.0
		game.car.play_horn()
	elif part=="ride":
		Sound.play("pop",randf_range(0.9,1.3))
		for i in 7:fly(at,CANDY.pick_random(),260.0)
func fly(at:Vector2,c:Color,fast:float,up:=-120.0):
	if bits.size()>130:return
	bits.append({"p":at,"v":Vector2(randf_range(-1,1)*fast,randf_range(-1,0.5)*fast+up),"c":c,"r":randf_range(5,13),"t":0.0})

# ---------------------------------------------------------------- every moment
func _process(dt):
	dt=minf(dt,0.1)
	t+=dt
	part_t+=dt
	idle+=dt
	shine=maxf(0.0,shine-dt*0.16)
	for b in bits:
		b.t+=dt
		b.v.y+=900.0*dt
		b.p+=b.v*dt
	bits=bits.filter(func(b):return b.t<1.1 and b.p.y<size.y+30)
	if next!="":
		pause-=dt
		if pause<=0.0:go(next)
	elif part in ["spray","soap","rinse"]:hand_work(dt)
	elif part in ["ride","out"]:ride(dt)
	if not part in ["ride","out"]:
		# The big buttons stand at the bottom, so look a little lower while they are there
		look=move_toward(look,0.62 if part in ["menu","after"] else 1.22,dt*1.6)
		cam.look_at(HOME+Vector3(0,look,0))
	if part in ["soap","rinse","after"]:fill_suds(minf(dt,0.034))
	air.room=Rect2(Vector2(0,112),size-Vector2(0,112))
	air.gust=70.0
	air.lift=64.0
	air.sticky=true
	air.step(dt)
	noises(dt)
	queue_redraw()
func noises(dt):
	var want:={"spray":-60.0,"scrub":-60.0,"rollers":-60.0,"dryer":-60.0}
	if not fingers.is_empty() and next=="":
		if part in ["spray","rinse"]:want.spray=-9.0
		elif part=="soap":want.scrub=-9.0
	if part=="ride":
		if near(SOAK,4.5) or near(RINSE,4.5):want.spray=-10.0
		for z in BRUSH:
			if near(z,6.0):want.rollers=-8.0
		if near(DRY,5.0):want.dryer=-8.0
	for n in loops:
		var a:AudioStreamPlayer=loops[n]
		if want[n]>-59 and not a.playing:a.play()
		a.volume_db=move_toward(a.volume_db,want[n],dt*(260.0 if want[n]>-59 else 90.0))
		if a.volume_db<=-59 and a.playing:a.stop()
func near(z:float,far:float)->bool:return absf(gone-z)<far
func left()->Array:
	if part=="spray":return skin.spots.filter(func(s):return s.a>0.0)
	if part=="soap":return soap.filter(func(s):return s.a<1.0)
	if part=="rinse":return soap.filter(func(s):return s.a>0.0)
	return []
func share()->float:
	var n:=0.0
	if part=="spray":for s in skin.spots:n+=1.0-s.a
	elif part=="soap":for s in soap:n+=s.a
	elif part=="rinse":for s in soap:n+=1.0-s.a
	return clampf(n/most,0.0,1.0)
func hand_work(dt):
	var list:Array=skin.spots if part=="spray" else soap
	for s in list:s.at=seen(s.p)
	for id in fingers:
		var at:Vector2=fingers[id]
		var from:Vector2=before.get(id,at)
		var moved:=from.distance_to(at)
		before[id]=at
		var worked:=false
		if moved>2.0:air.breeze(at,(at-from)/maxf(dt,0.008)*0.6,130.0)
		# The same push, on the vehicle: right and up as the camera sees it
		var rub:Vector3=stand.global_transform.basis.inverse()*(cam.global_transform.basis*Vector3(at.x-from.x,from.y-at.y,0.0))
		for s in list:
			var d:float=Geometry2D.get_closest_point_to_segment(s.at,from,at).distance_to(s.at)
			if d>REACH:continue
			var had:float=s.a
			var hard:=1.0-0.55*d/REACH
			match part:
				"spray":s.a=maxf(0.0,s.a-hard*(dt*2.3+moved*0.0016))
				"soap":s.a=minf(1.0,s.a+hard*(dt*1.2+moved*0.0042))
				"rinse":s.a=maxf(0.0,s.a-hard*(dt*2.6+moved*0.002))
			if part!="spray" and s.a>0.0:
				var slide:Vector3=(rub-s.n*rub.dot(s.n))*hard*(0.05 if part=="soap" else 0.02)/k
				s.v=(s.v+slide).limit_length(3.2/k)
				if part=="rinse":s.wet=minf(1.0,s.wet+dt*3.0)
			if s.a!=had:
				worked=true
				if part=="spray":
					skin.show_spot(s)
					if randf()<dt*16:fly(s.at,Color("7a5236"),190.0)
					if s.a<=0.0:Sound.play("pop",randf_range(0.85,1.15))
				elif part=="rinse" and randf()<dt*10:fly(s.at,SUDS.pick_random(),200.0)
				elif part=="soap":
					if randf()<dt*7:fly(s.at,SUDS.pick_random(),150.0,-200.0)
					if randf()<dt*1.6:let_loose(s.at,randf_range(15.0,42.0),(at-from)*3.0+Vector2(randf_range(-60,60),-110))
					if s.a>=1.0 and had<1.0:Sound.play("pop",randf_range(1.2,1.6))
		if part!="soap" and randf()<dt*40:fly(at,Color("a9d3ea"),230.0)
		if worked:idle=0.0
	if left().is_empty():
		if part=="spray":muddy=false
		GameManager.haptic(30)
		Sound.play("sparkle")
		next={"spray":"soap","soap":"rinse","rinse":"after"}[part]
		pause=0.9
		fingers.clear()
	elif idle>9.0+told*6.0 and told<3 and Sound.quiet():
		told+=1
		Sound.say(["wa_missed" if share()>0.4 else "wa_"+part])

# ---------------------------------------------------------------- the ride
func tunnel():
	fresh_bay()
	fit(4.7,2.75,3.0)
	gone=0.0
	pace=0.0
	hubs=model.find_children("*","Node3D",true,false).filter(func(n):return n.has_meta("hub"))
	said.clear()
	glass.clear()
	var y=game.toys
	var shell:=Node3D.new()
	bay.add_child(shell)
	# Outside: the street, the grass and the front of the building
	y.part(shell,Vector3(0,-0.3,45),Vector3(120,0.3,150),"79cf82")
	y.part(shell,Vector3(0,-0.16,40),Vector3(6.4,0.2,140),"546982")
	for z in range(-24,3,4):y.part(shell,Vector3(0,-0.05,z),Vector3(0.16,0.03,2),"fbf3e0")
	for z in range(60,108,4):y.part(shell,Vector3(0,-0.05,z),Vector3(0.16,0.03,2),"fbf3e0")
	for side in [-1,1]:
		y.part(shell,Vector3(side*5.6,2.6,3),Vector3(5.6,5.4,0.7),"2f6f8f")
		y.part(shell,Vector3(side*3.0,2.1,2.6),Vector3(0.6,4.4,0.6),"c4472d")
		for i in 5:y.part(shell,Vector3(side*3.0,0.4+i*0.86,2.6),Vector3(0.64,0.3,0.64),"fbf3e0")
		for q in [[62,9],[70,7],[78,11],[88,8],[-4,11]]:
			y.part(shell,Vector3(side*q[1],0.9,q[0]),Vector3(0.6,2,0.6),"915839")
			y.part(shell,Vector3(side*q[1],3.0,q[0]),Vector3(3.4,4.0,3.4),"26a263",1)
	y.part(shell,Vector3(0,5.0,3),Vector3(16.8,1.7,0.8),"e9b23b")
	var name3:=Label3D.new()
	name3.text="CAR WASH"
	name3.font=Art.font
	name3.font_size=150
	name3.outline_size=0
	name3.modulate=Color("2a2622")
	name3.pixel_size=0.0092
	name3.position=Vector3(0,5.0,2.55)
	name3.rotation.y=PI
	shell.add_child(name3)
	# Inside: a wet floor with a moving belt, bright walls and a row of arches
	y.part(shell,Vector3(0,-0.1,30.5),Vector3(8.4,0.22,55),"3d4350")
	for side in [-1,1]:
		y.part(shell,Vector3(side*1.75,0.05,30.5),Vector3(0.3,0.14,55),"e9b23b")
		for i in 10:
			var z:=5.75+i*5.5
			y.part(shell,Vector3(side*4.1,2.4,z),Vector3(0.3,5.0,5.5),["2a7f7a","2f5d8a"][i%2])
			y.part(shell,Vector3(side*3.92,0.65,z),Vector3(0.14,1.3,5.5),"f2ead6")
			for q in [[-1.5,2.6,1.1],[0.4,3.5,0.7],[1.6,2.3,0.85]]:
				y.part(shell,Vector3(side*3.93,q[1],z+q[0]),Vector3(q[2],0.06,q[2]),"8fc0d4",2).rotation.z=PI/2
				y.part(shell,Vector3(side*3.89,q[1]+q[2]*0.18,z+q[0]-q[2]*0.18),Vector3(q[2]*0.3,0.06,q[2]*0.3),"eef7fb",2).rotation.z=PI/2
	y.part(shell,Vector3(0,5.0,30.5),Vector3(8.5,0.3,55),"24435c")
	for i in 4:
		var m:=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		lamps.append(m)
		var h:=StandardMaterial3D.new()
		h.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		h.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		h.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		h.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		h.albedo_texture=y.get_soft_circle_tex()
		halos.append(h)
	var flare:=QuadMesh.new()
	flare.size=Vector2(1.7,1.7)
	for i in 11:
		var z:=3.6+i*5.4
		for side in [-1,1]:y.part(shell,Vector3(side*3.72,2.4,z),Vector3(0.4,4.8,0.5),"c4472d")
		y.part(shell,Vector3(0,4.6,z),Vector3(7.8,0.44,0.5),"c4472d")
		for j in 11:
			var at:=Vector3(-3.4+(j-3)*1.36,4.6,z-0.3) if j>=3 and j<8 else Vector3((-3.45 if j<3 else 3.45),1.2+(j if j<3 else j-8)*1.25,z-0.3)
			if j>=3 and j<8:at.x=(j-5)*1.4
			var bulb:MeshInstance3D=y.part(shell,at,Vector3.ONE*0.34,"ffffff",1)
			bulb.material_override=lamps[(i+j)%4]
			var shine3:=MeshInstance3D.new()
			shine3.mesh=flare
			shine3.material_override=halos[(i+j)%4]
			shine3.position=at-Vector3(0,0,0.2)
			shell.add_child(shine3)
	# Pipes that spray
	for z in [SOAK,RINSE]:
		for side in [-1,1]:y.part(shell,Vector3(side*3.1,2.0,z),Vector3(0.3,4.0,0.3),"8fc0d4",2)
		y.part(shell,Vector3(0,4.05,z),Vector3(6.4,0.3,0.3),"8fc0d4")
		for i in 5:y.part(shell,Vector3(-2+i,3.8,z),Vector3(0.3,0.3,0.3),"e9b23b",2)
	# The soap box, with a stripe for each color
	for i in 6:y.part(shell,Vector3(-2.5+i,4.15,FOAM),Vector3(0.98,0.8,1.3),["b0476a","e9b23b","2f6f8f"][i%3])
	# Rollers: one on each side and one that climbs over the roof
	var n:=0
	for z in BRUSH:
		for side in [-1,1,0]:
			var r:=roller([["c4472d","f0a08c"],["2f5d8a","8fc0e0"],["e9b23b","fbf3e0"]][(n+side+1)%3],3.5 if side!=0 else 4.6)
			bay.add_child(r)
			if side==0:r.rotation.z=PI/2
			rolls.append({"node":r,"z":z+(0.0 if side!=0 else 2.3),"side":side,"at":(0.95 if side!=0 else 1.35)})
			if side!=0:r.position=Vector3(side*0.95,1.95,z)
			else:r.position=Vector3(0,1.35,z+2.3)
		n+=1
	# The dryer
	for side in [-1,1]:
		var f:=Node3D.new()
		bay.add_child(f)
		f.position=Vector3(side*3.35,1.9,DRY)
		f.rotation.z=PI/2
		y.part(f,Vector3.ZERO,Vector3(2.7,0.5,2.7),"3d4350",2)
		y.part(f,Vector3(0,side*0.28,0),Vector3(2.35,0.1,2.35),"8fc0d4",2)
		var b:=Node3D.new()
		f.add_child(b)
		b.position.y=side*0.4
		for i in 4:
			var blade:MeshInstance3D=y.part(b,Vector3(cos(i*PI/2)*0.55,0,sin(i*PI/2)*0.55),Vector3(1.0,0.1,0.42),"e9b23b")
			blade.rotation.y=-i*PI/2
		y.part(b,Vector3.ZERO,Vector3(0.5,0.24,0.5),"c4472d",2)
		fans.append(b)
	# Strips to push through on the way in and on the way out
	for z in [4.4,57.4]:
		for i in 8:
			var s:=Node3D.new()
			bay.add_child(s)
			s.position=Vector3(-2.45+i*0.7,4.3,z)
			y.part(s,Vector3(0,-1.75,0),Vector3(0.62,3.5,0.07),["c4472d","e9b23b","4e7f4b","2f6f8f"][i%4])
			strips.append(s)
	for m in shell.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow=OmniLight3D.new()
	glow.omni_range=10.0
	glow.light_energy=2.6
	bay.add_child(glow)
	drops=MultiMesh.new()
	bay.add_child(round_things(drops,230))
	# The tunnel is dark, so what falls there shines a little by itself
	drops.mesh.material.set_shader_parameter("glow",0.55)
	for i in 230:wet.append({"p":Vector3.ZERO,"v":Vector3.ZERO,"t":0.0,"r":0.0,"g":9.0,"foam":false,"s":randf()*TAU,"on":false})
	# Mud that is still on, and places where the candy-colored soap lands
	if muddy:skin.splash(26)
	for i in 400:
		if soap.size()>=56:break
		var a:=randf()*TAU
		var way:=Vector3(cos(a),-randf_range(0.3,2.2),sin(a)*0.6).normalized()
		if i%3==0:way=Vector3(randf_range(-0.2,0.2),-0.25,1).normalized()
		var b:AABB=skin.box
		var h:Dictionary=skin.hit(b.position+b.size*Vector3(randf_range(0.05,0.95),randf_range(0.35,1.0),randf_range(0.05,0.95))-way*12.0,way)
		if h.is_empty() or soap.any(func(s):return s.p.distance_to(h.position)<0.4/k):continue
		soap.append(bubbles(h.position,h.normal.normalized(),CANDY,5,0.3/k))
	make_suds()
	seat=false
	cab=Cab.of(game)
	aim_lens()
	move_camera(0.0)
func roller(cols:Array,long:float)->Node3D:
	var r:=Node3D.new()
	var y=game.toys
	y.part(r,Vector3.ZERO,Vector3(0.5,long,0.5),"fbf3e0",2)
	for lv in 3:
		for i in 9:
			var a:=TAU*i/9.0+lv*0.23
			var f:MeshInstance3D=y.part(r,Vector3(cos(a)*0.55,(lv-1)*long/3.0,sin(a)*0.55),Vector3(0.72,long/3.0-0.04,0.13),cols[(i+lv)%2])
			f.rotation.y=-a
			f.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r
func half()->float:return skin.box.size.z*k*0.5
func ride(dt):
	var calm:=Art.calm()
	var want:=2.3
	if not fingers.is_empty():want=5.0
	if part=="out":want=7.0 if gone<73.0 else 0.0
	pace=lerpf(pace,want,1.0-exp(-dt*3.0))
	gone+=pace*dt
	stand.position.z=gone
	var windy:=near(DRY,3.6) and not calm
	stand.position.y=(0.025*absf(sin(t*9.0)) if pace>0.5 and not calm else 0.0)
	stand.rotation.z=sin(t*17.0)*0.014 if windy else 0.0
	game.toys.animate(model,dt,{"idle":true,"landed":true,"speed":pace,"siren":part=="out"})
	if model.has_node("RotorBlur"):model.get_node("RotorBlur").hide()
	for h in hubs:h.rotation.x=gone/0.48
	# Lights go round slowly enough to be easy on the eyes
	var beat:=t*(0.7 if calm else 2.4)
	for i in 4:
		var on:=0.5+0.5*cos((beat-i)*PI/2)
		lamps[i].albedo_color=BULBS[i].darkened(0.6).lerp(BULBS[i].lightened(0.55),on)
		halos[i].albedo_color=Color(BULBS[i],0.75*on)
	var c:Color=BULBS[int(beat/2)%4].lerp(BULBS[int(beat/2+1)%4],fposmod(beat/2,1.0))
	glow.light_color=c
	glow.position=Vector3(0,3.9,gone+0.5)
	glow.visible=gone>1.0 and gone<57.0
	# Darker inside, so that the lights show
	var dim:=smoothstep(1.0,8.0,gone)*(1.0-smoothstep(54.0,61.0,gone))
	game.light.light_energy=lerpf(0.5,0.13,dim)
	cam.environment.ambient_light_energy=lerpf(0.42,0.3,dim)
	# Rollers lean on the vehicle, and stay out of the way until the camera is past them
	var wide:float=skin.box.size.x*k*0.5
	for r in rolls:
		var nose:float=r.z-(gone+half())
		var over:bool=nose<0.9 and gone-half()-r.z<(8.2 if not seat else 1.2)
		var past:bool=gone-half()-r.z>0.3
		var to:float
		if r.side==0:to=(4.2 if past else maxf(2.0,skin.box.size.y*k)+0.62) if over else 1.35
		else:to=(wide+(1.45 if past else 0.78)) if over else 0.95
		r.at=lerpf(r.at,to,1.0-exp(-dt*(5.0+pace)))
		if r.side==0:
			r.node.position.y=r.at
			r.node.rotate_x(dt*(3.0 if calm else 6.5))
		else:
			r.node.position.x=r.side*r.at
			r.node.rotate_y(r.side*dt*(3.0 if calm else 6.5))
	for f in fans:f.rotate_y(dt*(22.0 if near(DRY,7.0) else 2.0))
	for s in strips:
		var d:float=gone+half()-s.position.z
		var push:=0.0
		if d>-0.2 and d<half()*2+1.0:push=-1.25*clampf((d+0.2)*1.6,0.0,1.0)
		elif d>=0 and d<half()*2+(9.0 if not seat else 1.0):push=-1.62
		s.rotation.x=lerpf(s.rotation.x,push+sin(t*4+s.position.x)*0.05,1.0-exp(-dt*9.0))
	# Each spot of mud or soap changes at the moment it passes the thing that does it
	for s in skin.spots:
		var z:float=gone+model.position.z+s.p.z*k
		s.a=minf(s.a,1.0-0.3*smoothstep(SOAK,SOAK+1.5,z)-0.35*smoothstep(BRUSH[0]-0.5,BRUSH[0]+1.5,z)-0.36*smoothstep(BRUSH[1]-0.5,BRUSH[1]+2.5,z))
		if s.a<0.02:s.a=0.0
		skin.show_spot(s)
	for s in soap:
		var z:float=gone+model.position.z+s.p.z*k
		s.a=clampf(smoothstep(FOAM-0.6,FOAM+1.0,z)-0.35*smoothstep(BRUSH[0],BRUSH[1]+2.0,z)-0.66*smoothstep(RINSE-0.6,RINSE+1.2,z),0.0,1.0)
		if z>RINSE+1.2:s.a=0.0
		if z>RINSE-0.6:s.wet=minf(1.0,s.wet+dt*2.0)
	fill_suds(minf(dt,0.034))
	# Soap in the air, from the foam to the rinse
	if gone>FOAM-3.0 and gone<RINSE and randf()<dt*(3.2 if near(FOAM,4.0) else 0.9):
		let_loose(Vector2(randf_range(size.x*0.12,size.x*0.88),size.y*randf_range(0.45,0.8)),randf_range(18.0,52.0),Vector2(randf_range(-90,90),randf_range(-160,-40)))
	# Driving on makes them come closer and slide past to the sides, and the big dryer blows them away
	for b in air.list:
		b.v+=(b.p-size*Vector2(0.5,0.45))*dt*pace*(0.16 if not near(DRY,4.0) else 1.6)
	if gone-half()>BRUSH[1]+3.0:muddy=false
	rain(dt)
	cab.tick(dt)
	cab.speed=clampf(pace/6.5,0.0,1.0)
	cab.far=clampf(gone/LONG,0.0,1.0)
	cab.steer=0.0 if calm else sin(t*1.3)*0.22
	if seat:windshield(dt)
	for q in [[FOAM-6.0,"wa_foam"],[BRUSH[0]-5.5,"wa_rollers"],[DRY-4.5,"wa_dry"]]:
		if gone>q[0] and not said.has(q[1]):
			said[q[1]]=true
			Sound.say([q[1]])
	if part=="ride" and gone>=LONG-3.5:go("out")
	elif part=="out" and part_t>4.4:
		leave()
		return
	move_camera(dt)
## Water and soap falling in the tunnel. The same few drops are used over and over.
func rain(dt):
	var fresh:=0
	for q in [[SOAK,0],[FOAM,1],[RINSE,0]]:
		if absf(gone-q[0])<12.0:fresh+=1
	for i in wet.size():
		var d:Dictionary=wet[i]
		d.t-=dt
		if d.t<=0.0:
			d.r=0.0
			if fresh>0 and randf()<dt*(60.0 if near(FOAM,9.0) else 34.0):new_drop(d,i)
		else:
			if d.foam:
				# Foam is mostly air: it soon falls at one slow speed, sways, and spreads out where it lands
				d.v+=(Vector3(sin(t*2.1+d.s)*0.5,-1.75-d.r,cos(t*1.7+d.s)*0.35)-d.v)*minf(1.0,dt*3.4)
				if d.on:d.v=Vector3(signf(d.p.x)*0.5,-0.5,pace*0.8)
			else:d.v.y-=d.g*dt
			d.p+=d.v*dt
			if d.p.y<0.05:
				if d.foam:
					d.p.y=0.05
					d.v=Vector3.ZERO
					d.t=minf(d.t,0.45)
				else:d.t=0.0
			elif d.foam:
				if not d.on and absf(d.p.x)<skin.box.size.x*k*0.46 and absf(d.p.z-gone)<half()*0.94 and d.p.y<skin.box.size.y*k*0.86:
					d.on=true
					d.t=minf(d.t,0.6)
			elif d.r<0.3 and absf(d.p.x)<skin.box.size.x*k*0.46 and absf(d.p.z-gone)<half()*0.94 and d.p.y<skin.box.size.y*k*0.8 and d.v.y<0:
				# Splashes off the vehicle
				d.v=Vector3(signf(d.p.x)*randf_range(1.0,2.6),randf_range(1.0,2.4),randf_range(-1,1))
				d.p.y=skin.box.size.y*k*0.82
				d.t=minf(d.t,0.5)
		# Nothing big right in front of the eyes
		var r:float=d.r*clampf(d.t*4.0,0.0,1.0)*smoothstep(1.6,4.2,(HOME+d.p).distance_to(cam.position))
		var form:=Vector3(1,1.5,1)
		if d.foam:
			# Puffs up as it comes out, stretches a little in the fall and goes flat when it lands
			r=d.r*smoothstep(1.6,4.2,(HOME+d.p).distance_to(cam.position))*clampf(d.t*5.0,0.0,1.0)*clampf((2.6-d.t)*6.0,0.0,1.0)
			var jig:=0.1*sin(t*13.0+d.s)
			form=Vector3(1.45,0.5,1.45) if d.p.y<0.06 or d.on else Vector3(1.0-jig*0.5,1.06+jig,1.0-jig*0.5)
		drops.set_instance_transform(i,Transform3D(Basis.from_scale(form*maxf(0.0001,r)),d.p))
func new_drop(d:Dictionary,i:int):
	var spots:=[]
	for q in [SOAK,FOAM,RINSE]:
		if absf(gone-q)<12.0:spots.append(q)
	var z:float=spots.pick_random()
	if z==FOAM:
		d.p=Vector3(randf_range(-2.7,2.7),3.75,z+randf_range(-0.5,0.5))
		d.v=Vector3(randf_range(-0.4,0.4),-1.2,randf_range(-0.3,0.3))
		d.foam=true
		d.on=false
		d.r=randf_range(0.13,0.34)
		drops.set_instance_color(i,CANDY[clampi(int((d.p.x+2.7)/5.4*3),0,2)].lerp(Color.WHITE,randf_range(0.15,0.65)))
		d.t=2.6
		return
	else:
		d.foam=false
		d.g=7.0
		d.r=randf_range(0.12,0.2)
		drops.set_instance_color(i,[Color("d8eef9"),Color("8cc8ea"),Color("b7def2")].pick_random())
		if i%3==0:
			d.p=Vector3(randi_range(-2,2),3.65,z)
			d.v=Vector3(randf_range(-0.6,0.6),-3.0,randf_range(-0.9,0.9))
		else:
			var side:=-1.0 if i%2 else 1.0
			d.p=Vector3(side*2.95,[0.8,1.6,2.4,3.2].pick_random(),z)
			d.v=Vector3(-side*randf_range(3.6,5.6),randf_range(0.5,2.0),randf_range(-0.7,0.7))
	d.t=1.5
func move_camera(dt:float):
	model.visible=not seat
	aim_lens()
	if seat:
		var high:=clampf(skin.box.size.y*k*0.74,1.35,2.0)
		cam.position=HOME+Vector3(0,high+stand.position.y,gone+half()-1.1)
		cam.rotation=Vector3(-0.05,PI,0.0)
		return
	# Only step to the side once the camera itself is out of the building
	var turn:=smoothstep(67.0,73.0,gone)
	var at:=HOME+Vector3(lerpf(0.0,-4.6,turn),lerpf(3.35,2.6,turn),gone+lerpf(-7.6,-5.4,turn))
	cam.position=at if dt==0.0 or cam.position.distance_to(at)>9 else cam.position.lerp(at,1.0-exp(-dt*7.0))
	cam.look_at(HOME+Vector3(0,lerpf(1.35,1.2,turn),gone+lerpf(4.0,0.3,turn)))
## Soap on the windshield, for the wiper or a finger to wipe off.
func windshield(dt):
	var glass_box:=pane()
	if near(FOAM-1.0,4.2):
		if glass.size()<70 and randf()<dt*32:glass.append({"p":glass_box.position+glass_box.size*Vector2(randf(),randf()*0.92),"r":randf_range(24,62),"c":CANDY.pick_random(),"t":0.0})
	elif near(SOAK,4.0) or near(RINSE,3.6) or near(BRUSH[0],3.0) or near(BRUSH[1],3.0):
		if glass.size()<70 and randf()<dt*22:glass.append({"p":glass_box.position+glass_box.size*Vector2(randf(),randf()*0.7),"r":randf_range(7,15),"c":Color("d8eef9"),"t":0.0})
	var a:=wiper_angle()
	wiper+=dt if (not glass.is_empty() or fposmod(wiper,PI/1.1)>0.1) else 0.0
	var way:=Vector2(sin(a),-cos(a))*size.y*0.7
	if near(DRY,3.5):
		for g in glass:g.r-=dt*70.0
	for g in glass:
		g.t+=dt
		if g.r>20:
			# Soap creeps down, heavier dabs faster
			g.p.y+=dt*(6.0+g.r*0.28)
		else:
			# Water holds on to the glass, lets go, and runs until it gets stuck again
			g.go=g.get("go",0.0)-dt
			if g.go<-g.get("hold",0.3):
				g.go=randf_range(0.12,0.5)
				g.hold=randf_range(0.1,0.7)
			g.run=lerpf(g.get("run",0.0),randf_range(240,420) if g.go>0.0 else 6.0,minf(1.0,dt*9.0))
			g.p.y+=dt*g.run
			g.p.x+=dt*g.run*0.12*sin(g.p.y*0.05+g.r)
		var hit:=false
		for foot in wiper_feet():hit=hit or Geometry2D.get_closest_point_to_segment(g.p,foot,foot+way).distance_to(g.p)<g.r*0.5+12.0
		for f in fingers.values():hit=hit or f.distance_to(g.p)<g.r+34.0
		if hit and g.t>0.7:g.r-=dt*420.0
	glass=glass.filter(func(g):return g.r>4.0 and g.p.y<glass_box.end.y+40)
func pane()->Rect2:return cab.glass(size)
func wiper_feet()->Array:return cab.wiper_feet(size)
func wiper_angle()->float:return -1.2*cos(wiper*2.2)

# ---------------------------------------------------------------- drawing
func _draw():
	if part in ["ride","out"]:
		if seat and part=="ride":paint_seat()
	else:paint_hand()
	if not (seat and part=="ride"):air.paint(self,0.24)
	for b in bits:draw_circle(b.p,b.r*clampf(1.3-b.t,0.2,1.0),b.c)
	if shine>0.0:
		var r:=frame() if part=="after" else Rect2(size*0.3,size*0.4)
		for i in 9:
			var g:=fposmod(t*0.5+i*0.37,1.0)
			Art.star(self,r.position+r.size*Vector2(fposmod(i*0.618+0.1,1.0),fposmod(i*0.377+floorf(t*0.5+i*0.37)*0.31,1.0)),26.0*sin(g*PI)*minf(1.0,shine*3.0))
	if part=="ride" and gone<7.0:
		Art.panel(self,Rect2(size.x/2-250,24.0 if seat else size.y-104,500,76),Color("fbf3e0"))
		Art.text(self,"Hold to go faster!",Vector2(size.x/2,60.0 if seat else size.y-68),36,Art.INK)
func paint_hand():
	var w:=size.x
	if part in ["spray","soap","rinse"]:
		# How much is done, in the color of the job
		var bar:=Rect2(w/2-230,30,460,68)
		Art.panel(self,bar,CREAM)
		var pic:=Art.pic("e_sponge" if part=="soap" else "e_sprayer")
		draw_texture_rect(pic,Rect2(bar.position+Vector2(8,0),Vector2(68,68)),false)
		var run:=Rect2(bar.position+Vector2(86,20),Vector2(354,28))
		draw_rect(run,Color("d8cfbd"))
		draw_rect(Rect2(run.position,Vector2(run.size.x*(1.0 if next!="" else share()),run.size.y)),Color("e4848e") if part=="soap" else Color("57a0c4"))
		var rest:=left()
		if not rest.is_empty() and next=="" and (idle>3.0 or (rest.size()<=4 and part_t>4.0)):
			for s in rest.slice(0,3):draw_arc(s.at,34.0+(0.0 if Art.calm() else sin(t*5)*5),0,TAU,30,Color("e9b23b"),8.0,true)
		if fingers.is_empty() and next=="":
			var home:=Vector2(w-170,size.y-150)
			var to:Vector2=home
			if idle>2.2 and not rest.is_empty():to=rest[0].at
			var step:=0.0 if to==home else smoothstep(0.0,0.7,fposmod(t*0.45,1.0))
			tool(home.lerp(to,step),step>0.95)
		for at in fingers.values():tool(at,true)
func tool(at:Vector2,on:bool):
	if part=="soap":
		var rub:=Vector2.ZERO if not on or Art.calm() else Vector2(sin(t*17)*7,cos(t*13)*4)
		draw_texture_rect(Art.pic("e_sponge"),Rect2(at-Vector2(92,92)+rub,Vector2(184,184)),false)
		return
	var nozzle:=at+Vector2(96,42)
	if on:
		for i in 6:
			var end:=at+Vector2(cos(t*21+i*2.1),sin(t*17+i*1.7))*(16.0+i*6)
			draw_line(nozzle,end,Color("d8eef9") if i%2 else Color("7dbbe0"),15.0-i,true)
			draw_circle(end,10.0+4.0*sin(t*30+i*2),Color("d8eef9") if i%2==0 else Color("a9d3ea"))
	draw_texture_rect(Art.pic("e_sprayer"),Rect2(nozzle-Vector2(50,84),Vector2(216,216)),false)
func paint_seat():
	cab.paint_outside(self,size)
	for g in glass:
		if g.r>20:
			# A dab of foam: a few bubbles with one shine
			for q in [[Vector2(0.62,0.42),0.55],[Vector2(-0.66,0.3),0.48],[Vector2(0.1,-0.6),0.5],[Vector2.ZERO,0.8]]:
				draw_circle(g.p+q[0]*g.r,g.r*q[1],Color(g.c,0.9),true,-1,true)
				draw_arc(g.p+q[0]*g.r,g.r*q[1]*0.97,0,TAU,20,Color(1,1,1,0.55),2.0,true)
				draw_arc(g.p+q[0]*g.r,g.r*q[1]*0.68,PI*1.1,PI*1.45,6,Color(1,1,1,0.9),g.r*0.08,true)
		else:
			var tail:float=clampf(g.get("run",0.0)*0.09,0.0,34.0)
			if tail>4.0:draw_line(g.p-Vector2(0,tail),g.p,Color(g.c,0.45),g.r*0.9,true)
			draw_circle(g.p,g.r,Color(g.c,0.85),true,-1,true)
			draw_circle(g.p-Vector2(g.r,g.r)*0.32,g.r*0.25,Color(1,1,1,0.9),true,-1,true)
	air.paint(self,0.24)
	cab.paint_wipers(self,size,wiper_angle())
	cab.paint_inside(self,size)
