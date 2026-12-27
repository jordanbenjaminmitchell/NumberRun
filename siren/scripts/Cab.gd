extends RefCounted
## What the driver of each vehicle sees. The pictures come from tools/cabs.py, and everything that moves is drawn here,
## so any screen can use it: paint_outside, then whatever is on the glass, then paint_inside.
const PaperMat=preload("res://siren/scripts/PaperMat.gd")
const WIDE:=1600.0
const TALL:=380.0
const TOP:=206.0                  # where the glass meets the dash in the pictures
static var book:Dictionary={}
var kind:=""
var plan:Dictionary={}
var body:=Color.WHITE
var throttle:=0.0                 # the lever of the train, -1 to 1.8
var steer:=0.0                    # -1 to 1
var speed:=0.0                    # 0 to 1
var far:=0.0                      # 0 to 1, how much of the way is done
var name_plate:=""
var pushed:=0.0                   # the horn
var t:=0.0
var pics:Dictionary={}

static func all()->Dictionary:
	if book.is_empty():book=JSON.parse_string(FileAccess.get_file_as_string("res://siren/data/cabs.json"))
	return book
func _init(what:String,paint:Color):
	kind=what if all().has(what) else "custom_truck"
	plan=all()[kind]
	body=PaperMat.tone(paint)
func pic(n:String)->Texture2D:
	if not pics.has(n):
		var at:="res://siren/art/cabs/%s.png"%n
		pics[n]=load(at) if ResourceLoader.exists(at) else null
	return pics[n]
## The cab of what is being driven right now, in its own color.
static func of(game)->RefCounted:
	var what:String=game.car.vehicle_type
	var info:Dictionary=game.gm.get_vehicle_info(what)
	var own:Dictionary=game.gm.skin(what)
	var paint:Color=info.get("color",Color("2a7f7a"))
	for q in ["body","fill"]:
		if str(own.get(q,""))!="":paint=Color(str(own[q]))
	var c=load("res://siren/scripts/Cab.gd").new(what,paint)
	if what=="custom_truck":c.name_plate=str(info.get("name",""))
	return c
func has_wipers()->bool:return kind!="train"
func wiper_feet(size:Vector2)->Array:return [spot(size,430,TOP+24),spot(size,1170,TOP+24)]
func paint_wipers(ci:CanvasItem,size:Vector2,a:float):
	var way:=Vector2(sin(a),-cos(a))
	var h:=size.y
	for foot in wiper_feet(size):
		ci.draw_line(foot,foot+way*h*0.36,Color("2a2622"),12.0,true)
		ci.draw_line(foot+way*h*0.2,foot+way*h*0.7,Color("2a2622"),19.0,true)
		ci.draw_line(foot+way*h*0.21,foot+way*h*0.69,Color("59606e"),6.0,true)
func tick(dt:float):
	t+=dt
	pushed=maxf(0.0,pushed-dt*4.0)
func scale(size:Vector2)->float:return size.x/WIDE
## A place on the dash picture, on this screen.
func spot(size:Vector2,x:float,y:float)->Vector2:return Vector2(x*scale(size),size.y-(TALL-y)*scale(size))
func glass(size:Vector2)->Rect2:
	var foot:=spot(size,0,TOP).y
	return Rect2(size.x*0.05,size.y*0.05,size.x*0.9,foot-size.y*0.05)
## Tapping here honks the horn.
func horn_at(size:Vector2,at:Vector2)->bool:
	if not plan.has("wheel"):return false
	var w:Array=plan.wheel
	return at.distance_to(spot(size,w[1],w[2]))<w[3]*0.5*scale(size)
func paint_outside(ci:CanvasItem,size:Vector2):
	if not plan.has("hood"):return
	var big:bool=plan.hood in ["digger","hook","hook2"]
	var r:=Rect2(Vector2.ZERO,size) if big else Rect2(spot(size,0,0),Vector2(size.x,TALL*scale(size)))
	if big and plan.hood!="digger" and not Art.calm():r.position.x+=sin(t*1.4)*10.0
	var a:=pic("hood_"+plan.hood)
	if a!=null:ci.draw_texture_rect(a,r,false,body)
	var b:=pic("front_"+plan.hood)
	if b!=null:ci.draw_texture_rect(b,r,false)
func paint_inside(ci:CanvasItem,size:Vector2):
	var k:=scale(size)
	ci.draw_texture_rect(pic("frame_"+plan.frame),Rect2(Vector2.ZERO,size),false)
	ci.draw_texture_rect(pic("dash_"+kind),Rect2(spot(size,0,0),Vector2(size.x,TALL*k)),false)
	for q in plan.get("screens",[]):paint_screen(ci,Rect2(spot(size,q[0],q[1]),Vector2(q[2],q[3])*k),q[4],k)
	var i:=0
	for q in plan.get("lamps",[]):
		var on:=0.5+0.5*sin(t*(0.8 if Art.calm() else 2.2)+i*2.1)
		ci.draw_circle(spot(size,q[0],q[1]),q[2]*k,PaperMat.tone(Color(q[3])).darkened(0.45).lerp(Color(q[3]).lightened(0.35),on))
		i+=1
	i=0
	for q in plan.get("dials",[]):
		var share:float=[speed,0.25+speed*0.6,far,0.62,0.5][i%5]
		if not Art.calm():share+=sin(t*3.1+i*1.7)*0.012
		var a:=deg_to_rad(-220.0+260.0*clampf(share,0.0,1.0))
		var c:=spot(size,q[0],q[1])
		ci.draw_line(c-Vector2(cos(a),sin(a))*q[2]*0.16*k,c+Vector2(cos(a),sin(a))*q[2]*0.72*k,Color("c4472d"),maxf(3.0,q[2]*0.11*k),true)
		ci.draw_circle(c,q[2]*0.15*k,Color("2a2622"))
		i+=1
	if plan.has("name") and name_plate!="":
		var n:Array=plan.name
		var px:=46
		while px>14 and Art.font.get_string_size(name_plate,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>n[2]:px-=1
		Art.text(ci,name_plate,spot(size,n[0],n[1]),int(px*k),Art.INK)
	i=0
	for q in plan.get("sticks",[]):
		# Each stick stands on its own foot and leans a little, the way it does in a hand
		var lean:=0.0
		if q[0] in ["cyclic","joystick","handle"]:lean=steer*0.24
		elif q[0]=="throttle":lean=-throttle*0.3+0.1
		elif q[0]=="collective":lean=(speed-0.5)*0.16
		elif not Art.calm():lean=sin(t*0.9+i*1.9)*0.07
		ci.draw_set_transform(spot(size,q[1],q[2]),lean,Vector2.ONE*k*float(q[3]))
		ci.draw_texture_rect(pic("stick_"+q[0]),Rect2(-100,-290,200,320),false)
		ci.draw_set_transform(Vector2.ZERO)
		i+=1
	if plan.has("wheel"):
		var w:Array=plan.wheel
		ci.draw_set_transform(spot(size,w[1],w[2]),steer*0.6,Vector2.ONE*k*w[3]/400.0*(1.0-0.03*pushed))
		ci.draw_texture_rect(pic("wheel_"+w[0]),Rect2(-200,-200,400,400),false)
		ci.draw_set_transform(Vector2.ZERO)
## Little screens that show something: a map, a heartbeat, the horizon, bars or a sweep.
func paint_screen(ci:CanvasItem,r:Rect2,what:String,k:float):
	var line:=Color("8fe0b0")
	var c:=r.get_center()
	match what:
		"map":
			for q in [0.3,0.72]:ci.draw_line(r.position+Vector2(r.size.x*q,4),r.position+Vector2(r.size.x*q,r.size.y-4),Color("57879a"),9*k)
			for q in [0.35,0.75]:ci.draw_line(r.position+Vector2(4,r.size.y*q),r.position+Vector2(r.size.x-4,r.size.y*q),Color("57879a"),9*k)
			for q in [Vector2(0.5,0.55),Vector2(0.14,0.16),Vector2(0.86,0.16)]:ci.draw_rect(Rect2(r.position+r.size*q-Vector2(12,9)*k,Vector2(24,18)*k),Color("4e7f4b"))
			var at:=r.position+r.size*Vector2(0.3,lerpf(0.9,0.1,far))
			ci.draw_circle(at,9*k,Color("fbf3e0"))
			ci.draw_circle(at,6*k,Color("e9b23b"))
		"heart":
			var pts:=PackedVector2Array()
			for i in 41:
				var x:=i/40.0
				var beat:=fposmod(x*2.0-t*(0.4 if Art.calm() else 0.8),1.0)
				var y:=0.0
				if beat>0.44 and beat<0.5:y=-0.34*sin((beat-0.44)/0.06*PI)
				elif beat>=0.5 and beat<0.56:y=0.2*sin((beat-0.5)/0.06*PI)
				elif beat>0.66 and beat<0.78:y=-0.09*sin((beat-0.66)/0.12*PI)
				pts.append(r.position+Vector2(r.size.x*lerpf(0.05,0.95,x),r.size.y*(0.58+y)))
			ci.draw_polyline(pts,line,5*k,true)
			var h:=r.position+Vector2(26,24)*k
			for q in [-1,1]:ci.draw_circle(h+Vector2(q*6,0)*k,8*k,Color("e4848e"))
			ci.draw_colored_polygon(PackedVector2Array([h+Vector2(-13,4)*k,h+Vector2(13,4)*k,h+Vector2(0,19)*k]),Color("e4848e"))
		"horizon":
			ci.draw_rect(r,Color("57a0c4"))
			var tilt:=steer*0.2*r.size.x*0.5
			ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x,c.y+tilt),Vector2(r.end.x,c.y-tilt),r.end,Vector2(r.position.x,r.end.y)]),Color("8a5a3a"))
			ci.draw_line(Vector2(r.position.x,c.y+tilt),Vector2(r.end.x,c.y-tilt),Color("fbf3e0"),4*k)
			ci.draw_line(c-Vector2(30,0)*k,c-Vector2(10,0)*k,Color("e9b23b"),6*k)
			ci.draw_line(c+Vector2(10,0)*k,c+Vector2(30,0)*k,Color("e9b23b"),6*k)
		"bars":
			for i in 5:
				var h:=r.size.y*(0.24+0.5*absf(sin(i*1.3+(0.0 if Art.calm() else t*0.7))))
				var w:=r.size.x/7.0
				ci.draw_rect(Rect2(r.position.x+w*(0.6+i*1.2),r.end.y-h-6*k,w*0.86,h),[line,line,Color("e9b23b"),line,Color("e4848e")][i])
		"sonar":
			var far_out:=minf(r.size.x,r.size.y)*0.44
			for q in [1.0,0.55]:ci.draw_arc(c,far_out*q,0,TAU,28,Color("4e8f78"),3*k,true)
			var a:=t*(0.5 if Art.calm() else 1.3)
			ci.draw_line(c,c+Vector2(cos(a),sin(a))*far_out,line,5*k,true)
			for q in [Vector2(0.5,-0.4),Vector2(-0.3,0.5),Vector2(-0.6,-0.2)]:
				var seen:=1.0-fposmod(a-q.angle(),TAU)/TAU
				ci.draw_circle(c+q*far_out,6*k,Color("e9b23b",seen))
