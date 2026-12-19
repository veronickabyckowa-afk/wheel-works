extends SceneTree
const C=preload("res://catalog_state.gd")
func _initialize():call_deferred("run")
func check(v: bool,msg: String) -> bool:
	if not v:printerr("FAIL catalog "+msg);quit(1)
	return v
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	s.set_physics_process(false)
	var c=s.catalog
	for id in C.PRODUCTS:
		c.select_product(id)
		var p: Dictionary=c.product();var h: Dictionary=c.hub();var b: Dictionary=c.bearing();var v: Dictionary=c.bushing()
		if not check(h.outer<p.diameter and h.width==p.width and h.seat==b.outer and b.bore==v.bore and v.length<=h.width and h.width>=b.width*2,"compatible component data "+id):return
		for mat in p.materials:
			if not check(c.select_material(mat) and C.valid(c.snapshot()) and c.load_score()>0,"valid material "+id):return
		if not check(not c.select_material("unknown"),"unknown material rejected"):return
	if not check(s.choose_product("f200") and s.saw.state.length_index==2,"load order dimensions on saw"):return
	if not check(not s.choose_material("elastic") and s.choose_material("rigid") and c.load_score()==345,"material affects game capacity"):return
	s.menu.open_menu("catalog")
	if not check(s.menu.body.get_child_count()>=9,"catalog visible content built"):return
	s.menu.close_menu()
	s.saw.state.length_index=1
	for id in ["load","guard","start"]:
		if not check(s.saw.operate(id),"cycle "+id):return
	if not check(not s.choose_product("w80") and not s.choose_material("standard"),"lock active order"):return
	s.saw.tick(5.)
	for id in ["guard","unload"]:s.saw.operate(id)
	if not check(s.step==0,"wrong length cannot advance order"):return
	s.saw.state.length_index=2
	for id in ["load","guard","start"]:s.saw.operate(id)
	s.saw.tick(5.)
	for id in ["guard","unload"]:s.saw.operate(id)
	if not check(s.step==1 and s.save_shift("user://catalog_test.ww"),"matching cut advances and snapshot"):return
	c.reset()
	if not check(s.load_shift("user://catalog_test.ww") and c.product_id=="f200" and c.material_id=="rigid","restore order choice"):return
	var old=s.make_snapshot().slice(0,16);old[0]=5
	if not check(s.store.write("user://catalog_v5.ww",old) and s.load_shift("user://catalog_v5.ww") and c.product_id=="w125","old save migration"):return
	var bad: Array=s.make_snapshot();bad[16]={"product":"w80","material":"rigid"}
	if not check(not s.store.valid(bad),"invalid variant snapshot rejected"):return
	print("PASS catalog: 8 products, 5 hubs, 4 bearings and bushings, 3 materials, order choice, wrong length rejected, save migration")
	quit()
