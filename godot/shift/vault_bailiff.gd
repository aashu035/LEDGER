extends "res://shift/construct.gd"
## Vault scale. Keep the swivel on the same cuff for forehand and backhand.
## The tabletop rig and its dodge animation are independent.

func pose(f: Fight, _dt: float):
	# A cast starts and ends in the same guard. Finish recoil before the
	# earliest successful extraction so a fall also starts in that pose.
	var cock := 0.0
	var strike := 0.0
	var fall := 0.0
	match f.phase:
		"windup": cock = smoothstep(0.0,0.8*Fight.WINDUP,f.t)
		"sweep":
			strike = smoothstep(0.0,Fight.SWEEP,f.t)
			cock = 1.0-strike
		"brace","hit": strike = 1.0-smoothstep(0.0,0.64,f.t)
		"fall": fall = smoothstep(0.0,1.2,f.t)
	body.position.y = 0.454+0.018*cock-0.26*fall
	body.position.z = 0.24*(strike+fall)
	body.rotation.x = 0.28*strike+0.77*fall
	body.rotation.y = -0.24+(0.51 if f.side > 0 else -0.94)*cock-0.21*(strike+fall)
	mask.rotation.y = -body.rotation.y*0.88
	mask.rotation.x = -0.09+fall*0.82
	gear.basis = Basis(Vector3.RIGHT,PI/2)*Basis(Vector3.UP,cock*1.8+(strike+fall)*2.96)
	rear.rotation.z = -0.22-0.21*(cock+strike+fall)
	rear.rotation.x = -0.14+0.35*cock+0.19*(strike+fall)
	shoulder.rotation.x = -1.01*cock-0.29*(strike+fall)
	shoulder.rotation.z = (1.44 if f.side > 0 else -0.39)*cock+0.27*(strike+fall)
	chain.rotation = Vector3(-0.17*cock-1.22*strike-0.39*fall,0,
			f.side*0.27*cock+0.52*(strike+fall))
	_constrain_flail(1)
	light.light_energy = (0.008+0.016*(cock+strike))*(1.0-fall)
	eye.visible = fall < 0.35
