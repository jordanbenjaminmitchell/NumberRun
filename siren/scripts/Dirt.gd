extends RefCounted
## The outside of one vehicle, so that mud, soap and water land on its real shape.
## A spot is {p, n, u, r, seed, a}: where it is, which way it faces, its size, and how much is left (1 to 0).
const PaperMat=preload("res://siren/scripts/PaperMat.gd")
const SKIP:=["MainRotor","TailRotor","RotorBlur","BlobShadow","Mud","ShuttleFlames","CableMesh"]
const ROUND:=15
const RINGS:=[0.0,0.42,0.78,1.0]
var root:Node3D
var skin:=TriangleMesh.new()
var nodes:Array=[]
var ends:=PackedInt32Array()
var box:=AABB()
var spots:Array=[]
static var mat:PaperMat

func _init(m:Node3D):
	root=m
	var all:=PackedVector3Array()
	_walk(m,Transform3D.IDENTITY,all)
	if all.is_empty():return
	skin.create_from_faces(all)
	box=AABB(all[0],Vector3.ZERO)
	for p in all:box=box.expand(p)
	if mat==null:
		mat=PaperMat.new(Color.WHITE,0,0.0)
		mat.set_shader_parameter("tinted",true)
func _walk(n:Node,xf:Transform3D,all:PackedVector3Array):
	for c in n.get_children():
		if not c is Node3D or not c.visible or SKIP.has(str(c.name)) or c.has_meta("mud") or c.is_queued_for_deletion():continue
		var at:Transform3D=xf*c.transform
		if c is MeshInstance3D and c.mesh!=null and not (c.material_override is BaseMaterial3D and c.material_override.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED):
			var f:PackedVector3Array=c.mesh.get_faces()
			if not f.is_empty():
				all.append_array(at*f)
				nodes.append(c)
				ends.append(all.size()/3)
		_walk(c,at,all)
## Where a line meets the vehicle, or nothing. Both are measured from the vehicle itself.
func hit(from:Vector3,way:Vector3)->Dictionary:
	if nodes.is_empty():return {}
	var h:Dictionary=skin.intersect_ray(from,way)
	if h.is_empty():return {}
	if h.normal.dot(way)>0:h.normal=-h.normal
	return h
func node_of(face:int)->Node3D:
	return nodes[clampi(ends.bsearch(face,false),0,nodes.size()-1)]
func spot(h:Dictionary,r:float)->Dictionary:
	var n:Vector3=h.normal.normalized()
	var u:Vector3=(Vector3.UP if absf(n.y)<0.8 else Vector3.RIGHT).cross(n).normalized()
	return {"p":h.position,"n":n,"u":u,"r":r,"seed":randi(),"a":1.0,"drawn":-1,"on":node_of(h.face_index),"mesh":null}
func room(p:Vector3,far:float)->bool:
	for s in spots:
		if s.p.distance_to(p)<far:return false
	return true
## Mud thrown up from the road: mostly low and on the sides.
func splash(count:int,most:=34):
	var mid:=box.get_center()
	var tries:=0
	while count>0 and spots.size()<most and tries<160:
		tries+=1
		var a:=randf()*TAU
		var aim:=Vector3(mid.x+randf_range(-0.48,0.48)*box.size.x,box.position.y+box.size.y*pow(randf(),1.25)*0.94,mid.z+randf_range(-0.47,0.47)*box.size.z)
		# Some of it lands on top, where it can be seen from above
		var way:=Vector3(cos(a),-(randf_range(1.0,2.6) if tries%2 else randf_range(0.05,0.75)),sin(a)*0.5).normalized()
		if tries%5==0:way=Vector3(randf_range(-0.2,0.2),-0.2,1.0 if tries%2 else -1.0).normalized()
		var h:=hit(aim-way*12.0,way)
		if h.is_empty() or not room(h.position,0.3):continue
		var s:=spot(h,randf_range(0.27,0.52))
		spots.append(s)
		show_spot(s)
		count-=1
## Draws one spot the size that is left of it.
func show_spot(s:Dictionary):
	var step:=ceili(s.a*6)
	if step==s.drawn:return
	s.drawn=step
	if s.mesh!=null and is_instance_valid(s.mesh):s.mesh.free()
	s.mesh=null
	if step<=0 or not is_instance_valid(s.on):return
	var m:=MeshInstance3D.new()
	m.name="Mud"
	m.set_meta("no_bevel",true)
	m.set_meta("mud",true)
	var home:Node3D=s.on.get_parent()
	var xf:=Transform3D.IDENTITY
	var up:Node=home
	while up!=root and up is Node3D:
		xf=up.transform*xf
		up=up.get_parent()
	m.mesh=blob(s,sqrt(s.a),xf.affine_inverse())
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	home.add_child(m)
	s.mesh=m
func clear():
	for s in spots:
		if s.mesh!=null and is_instance_valid(s.mesh):s.mesh.free()
	spots.clear()
## A flat splash with a wavy edge and a few drops around it, laid over whatever is under it.
func blob(s:Dictionary,k:float,into:Transform3D)->ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=s.seed
	var pts:=PackedVector3Array()
	var ns:=PackedVector3Array()
	var cols:=PackedColorArray()
	var idx:=PackedInt32Array()
	var parts:=[[Vector2.ZERO,1.0]]
	for i in 3:
		var a:=rng.randf()*TAU
		parts.append([Vector2(cos(a),sin(a))*rng.randf_range(1.12,1.45),rng.randf_range(0.14,0.27)])
	var v:Vector3=s.n.cross(s.u)
	for pi in parts.size():
		var c:Vector2=parts[pi][0]*s.r*k
		var r:float=parts[pi][1]*s.r*k
		var w1:=rng.randf()*TAU
		var w2:=rng.randf()*TAU
		var first:=pts.size()
		var mid:Dictionary=_laid(s,v,c)
		if mid.is_empty():continue
		var dark:=Color("5a3d28").lerp(Color("6d4a30"),rng.randf())
		var light:=dark.lightened(0.13)
		pts.append(mid.p)
		ns.append(mid.n)
		cols.append(light)
		for ri in range(1,RINGS.size()):
			for j in ROUND:
				var a:=TAU*j/ROUND
				var edge:=0.84+0.17*sin(a*3+w1)+0.12*sin(a*5+w2)
				var q:=_laid(s,v,c+Vector2(cos(a),sin(a))*r*edge*RINGS[ri])
				if q.is_empty():
					# Nothing under it here, so the mud stops at the last place that had something
					var back:=first if ri==1 else pts.size()-ROUND
					q={"p":pts[back],"n":ns[back]}
				pts.append(q.p)
				ns.append(q.n)
				cols.append(light if ri==1 else dark)
		for j in ROUND:
			idx.append_array([first,first+1+(j+1)%ROUND,first+1+j])
			for ri in range(1,RINGS.size()-1):
				var a0:=first+1+(ri-1)*ROUND+j
				var a1:=first+1+(ri-1)*ROUND+(j+1)%ROUND
				idx.append_array([a0,a1,a0+ROUND,a1,a1+ROUND,a0+ROUND])
	var mesh:=ArrayMesh.new()
	if pts.is_empty():return mesh
	var ar:=[]
	ar.resize(Mesh.ARRAY_MAX)
	for i in ns.size():ns[i]=(into.basis*ns[i]).normalized()
	ar[Mesh.ARRAY_VERTEX]=into*pts
	ar[Mesh.ARRAY_NORMAL]=ns
	ar[Mesh.ARRAY_COLOR]=cols
	ar[Mesh.ARRAY_INDEX]=idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	return mesh
func _laid(s:Dictionary,v:Vector3,at:Vector2)->Dictionary:
	var top:Vector3=s.p+s.u*at.x+v*at.y+s.n*0.45
	var h:=hit(top,-s.n)
	if h.is_empty() or h.position.distance_to(top)>0.85 or h.normal.dot(s.n)<0.12:return {}
	return {"p":h.position+(h.normal+s.n)*0.014,"n":h.normal}
