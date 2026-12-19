extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var s=load("res://Main.tscn").instantiate()
	root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	var p:CharacterBody3D=s.player
	s.advance()
	assert(s.step==0)
	for w in [[0,10.3,1],[0,6.6],[-6.2,6.6,2],[0,6.6],[0,13.95],[5.55,13.95,3],[1.42,13.95],[1.42,4.45],[4.75,4.45,4],[6.65,4.45],[6.65,3.4,5],[6.65,4.45],[1.42,4.45],[1.42,33.15],[2.35,33.15,6],[4.2,33.15,7],[2.7,33.15],[2.7,28],[5.1,28,8],[1.42,28],[1.42,3.1],[-5.5,3.1,9]]:
		for i in range(900):
			await physics_frame
			var d=Vector3(w[0]-p.position.x,0,-w[1]-p.position.z)
			if d.length()<.05:break
			p.velocity=d.normalized()*2.5
			p.velocity.y=-.3
			p.move_and_slide()
			if i==899:
				print("BLOCK ",w,p.position)
				quit(1)
				return
		s.show_job()
		if w.size()==3:
			if w[2]==1:
				for id in ["load","guard","start"]:assert(s.saw.operate(id))
				s.saw.tick(5.)
				for id in ["guard","unload"]:assert(s.saw.operate(id))
			elif w[2]==3:
				for id in ["door","load","door","start"]:assert(s.prep.operate(id))
				s.prep.tick(5.)
				for id in ["door","unload"]:assert(s.prep.operate(id))
			elif w[2]==4:
				s.advance()
				assert(s.step==3)
				assert(s.forms.operate("take:125","interact"))
				assert(s.forms.operate("mount","place"))
				for id in ["check","prepare","dose","dose","dose","dose","finish","prepare","dose","dose","dose","dose","finish"]:assert(s.production.operate("manual:"+id))
			elif w[2]==5:
				s.production.state.shield=true
				for n in 2:
					for id in ["check","door","load","door","start"]:assert(s.production.operate("oven%d:"%n+id))
				s.production.tick(6.)
				for n in 2:
					for id in ["door","unload","door"]:assert(s.production.operate("oven%d:"%n+id))
			elif w[2]==6:
				for id in ["check","on"]:assert(s.production.operate("air:"+id))
				s.production.tick(3.)
			elif w[2]==7:
				assert(s.production.operate("press:check"))
				for i in 4:
					assert(s.production.operate("press:align"));assert(s.production.operate("press:start"));s.production.tick(2.)
			elif w[2]==8:
				for id in ["check","bush","bush","assemble","assemble","measure","measure"]:assert(s.production.operate("assembly:"+id))
			elif w[2]==9:
				for id in ["check","pack","label","ship"]:assert(s.production.operate("dispatch:"+id))
			else:s.advance()
			if s.busy>0:
				for tick in 245:s.update_shift(1.0/60)
			print("Step ",s.step," at ",p.position)
			if s.step!=w[2]:
				quit(1)
				return
	s.show_job()
	print(s.order.text)
	quit()
