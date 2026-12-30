extends Node3D
## Three firing lanes between the pillars. Each Collector takes a turn
## sighting a shot. Once fired it travels to the old position, never homes.
const Bird := preload("res://shift/collector.gd")
const FX := preload("res://shift/duel_fx.gd")
const LOCK := 0.73
const SPEED := 8.7
const LIVES := 3
const HIT_RADIUS := 0.406
var birds: Array[Bird] = []
var plates := [LIVES,LIVES,LIVES]
var recoil := [0.0,0.0,0.0]
var age := 0.0
var next_shot := 1.26
var shooter := -1
var cursor := 0
var remaining := 3
var bolts: Array[Node3D] = []
var laser: MeshInstance3D
var fx: FX
var exclude: Array[RID] = []
var returns := 0
var direct_hits := 0

func build(room, effects: FX):
	fx = effects
	exclude.append(room.player.get_rid())
	laser = fx.line(Color(FX.HOT,0.72),0.009)
	laser.hide()
	for i in 3:
		var bird := Bird.new()
		add_child(bird)
		bird.build(room)
		bird.position = _lane(i,1.0,0.0)
		birds.append(bird)

func _lane(i: int, side: float, t: float) -> Vector3:
	if i == 0:
		return Vector3(0.32*sin(t*2.9),3.04+0.23*sin(3.5*t),side*(2.72+0.92*sin(t*1.9)))
	var k := -1 if i == 1 else 1
	var a := t*2.1+0.64*k
	return Vector3(k*(3.44+0.34*sin(a)),2.0+0.47*sin(1.5*a),side*(2.18+1.63*cos(a)))

func _wall(a: Vector3, b: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(a,b,3,exclude)
	ray.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(ray)

func target(origin: Vector3, direction: Vector3) -> int:
	var best := -1
	var depth := 20.0
	for i in 3:
		if plates[i] <= 0: continue
		var offset := birds[i].position-origin
		var d := offset.dot(direction)
		if d <= 0 or d >= depth: continue
		if (offset-direction*d).length_squared() > HIT_RADIUS*HIT_RADIUS: continue
		if not _wall(origin,birds[i].position).is_empty(): continue
		best = i
		depth = d
	return best

func _hit(i: int, reflected: bool):
	var bird := birds[i]
	plates[i] = 0 if reflected else plates[i]-1
	recoil[i] = 1.0
	if reflected: returns += 1
	else: direct_hits += 1
	fx.sparks(bird.position,FX.GOLD if reflected else FX.COOL,plates[i] == 0)
	if plates[i] > 0: return
	bird.hide()
	remaining -= 1
	fx.play("shatter")
	if shooter == i:
		laser.hide()
		shooter = -1
		next_shot = 1.1
	if remaining == 0:
		for bolt in bolts: bolt.queue_free()
		bolts.clear()

func fire(origin: Vector3, direction: Vector3, muzzle: Vector3) -> bool:
	var i := target(origin,direction)
	fx.play("snap")
	var point: Vector3 = birds[i].position if i >= 0 else _wall(origin,origin+direction*18).get("position",origin+direction*18)
	# Do not fire around corners by sticking a wrist through the pillar.
	var obstruction := _wall(muzzle,point)
	if not obstruction.is_empty() and obstruction.position.distance_to(point) > 0.05:
		point = obstruction.position
		i = -1
	fx.beam(muzzle,point,FX.GOLD)
	if i >= 0: _hit(i,false)
	else: fx.sparks(point,FX.GOLD)
	return i >= 0

func _select_shooter(head: Vector3):
	for j in 3:
		var i := (cursor+j)%3
		if plates[i] > 0 and _wall(birds[i].position,head).is_empty():
			shooter = i
			cursor = (i+1)%3
			return

func _launch(head: Vector3):
	var bolt := fx.missile()
	bolt.position = birds[shooter].position
	bolt.name = "Writ"+str(shooter)
	bolt.set_meta("source",shooter)
	bolt.set_meta("velocity",bolt.position.direction_to(head)*SPEED)
	bolt.look_at(head,Vector3.FORWARD if absf(bolt.position.direction_to(head).y) > 0.98 else Vector3.UP)
	bolts.append(bolt)
	fx.play("launch")

func advance(dt: float, head: Vector3, awake: bool):
	age += dt if awake else dt*0.21
	if remaining == 0: return
	if awake:
		next_shot -= dt
		if next_shot <= LOCK and shooter < 0:
			_select_shooter(head)
			# A new sightline always grants the full tell.
			next_shot = LOCK
	var side := clampf(head.z/2.6,-1,1)
	for i in 3:
		if plates[i] <= 0: continue
		var bird := birds[i]
		var charge := 1.0-next_shot/LOCK if i == shooter else 0.0
		var dest := _lane(i,side,age)
		var pace := 4.8 if remaining > 1 else 6.0
		bird.position = bird.position.move_toward(dest,dt*pace*(1.0-charge*0.9))
		var view := head-bird.position
		bird.rotation.y = atan2(view.x,view.z)
		bird.rotation.x = -clampf(atan2(view.y,Vector2(view.x,view.z).length()),-0.75,0.75)
		recoil[i] = maxf(0,recoil[i]-dt*5.0)
		bird.animate(age+0.48*i,charge,recoil[i])
	if shooter >= 0:
		var point := birds[shooter].position
		var end := point.move_toward(head,maxf(0.0,point.distance_to(head)-0.66))
		fx.stretch(laser,point,_wall(point,end).get("position",end))
		if next_shot <= 0.0:
			_launch(head)
			shooter = -1
			laser.hide()
			next_shot = 1.04+remaining*0.14

func incoming(head: Vector3) -> bool:
	if shooter >= 0 and next_shot + maxf(0,birds[shooter].position.distance_to(head)-0.42)/SPEED <= 0.30: return true
	for bolt in bolts:
		var v: Vector3 = bolt.get_meta("velocity")
		var near := Geometry3D.get_closest_point_to_segment(head,bolt.position,bolt.position+v*0.31)
		if head.distance_to(near) < 0.46: return true
	return false

# Resolve a swept segment, nearest obstruction first. The caller supplies
# whether a brief parry or step is actually live at the moment of contact.
func resolve(dt: float, head: Vector3, guarding: bool, evading: bool, facing: Vector3) -> String:
	var result := ""
	for i in range(bolts.size()-1,-1,-1):
		var bolt := bolts[i]
		var v: Vector3 = bolt.get_meta("velocity")
		var end := bolt.position+v*dt
		var hit := _wall(bolt.position,end)
		var near := Geometry3D.get_closest_point_to_segment(head,bolt.position,hit.get("position",end))
		if near.distance_to(head) <= 0.42:
			var source: int = bolt.get_meta("source")
			bolts.remove_at(i)
			bolt.queue_free()
			if guarding and -v.normalized().dot(facing) > 0.91:
				fx.play("catch")
				result = "catch"
				if plates[source] > 0:
					var point := birds[source].position
					var block := _wall(near,point)
					fx.beam(near,block.get("position",point),FX.COOL,0.19)
					if block.is_empty(): _hit(source,true)
					if remaining == 0: break
			elif not evading:
				result = "hit"
		elif not hit.is_empty() or end.length() > 18:
			if not hit.is_empty(): fx.sparks(hit.position,FX.HOT)
			bolts.remove_at(i)
			bolt.queue_free()
		else:
			bolt.position = end
	return result
