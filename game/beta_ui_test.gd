extends SceneTree
# Inspect actual Control layout, including pages that can be scrolled vertically.
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL beta UI: "+msg);quit(1)
	return ok
func run():
	root.size=Vector2i(1440,900)
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await process_frame;await process_frame
	g.set_physics_process(false)
	var menu=g.menu
	var visited:=0
	menu.open_menu("home")
	for page in ["home","profile","display","audio","settings","general","access","load","quit"]:
		menu.show_tab(page);await process_frame;await process_frame
		if not check(page=="home" or menu.center.visible,"front "+page):return
		if page!="home" and not check(layout(menu,page),"layout front "+page):return
		visited+=1
	menu.close_menu()
	g.career.start("ШирокоеИмяСотрудника",1)
	var q=g.career.state;var p=g.probation
	for i in 3:q.finish()
	for i in [0,1,0]:q.answer(i)
	for id in q.SIGNS:q.sign(id)
	q.take_kit();q.deliver_kit();q.finish();q.settle(0)
	p.choose(true);p.finish();p.observe(1,0,500.);p.observe(2,0,500.);p.observe(9,3,510.);p.choose(true);p.begin_urgent(520.,3);p.observe(9,4,530.)
	for i in [0,1,0]:p.answer(i)
	g.facility.management.start(0)
	g.facility.management.search(0,g.session.minutes)
	g.facility.management.enqueue(g.facility.management.offers[0].id,g.session.minutes)
	g.facility.business.order_from("steel",5,g.session.minutes,"economy")
	menu.open_menu("pause")
	for page in ["pause","save","load","inventory","journal","settings","general","audio","access","leave","quit","display","catalog","orders","intro","missions","campaign","side","events","achievements","tender","briefing","skills","metal","probation","incidents","gate_shift","enterprise","enterprise_orders","enterprise_supply","enterprise_machines","enterprise_report","staff","management","market","queue","team","finance","logistics","upgrades","maintenance","stock_audit","advanced","vending","cooler"]:
		menu.show_tab(page);await process_frame;await process_frame
		if not check(menu.body.get_child_count()>0 and layout(menu,page),"layout in-game "+page):return
		visited+=1
	print("PASS beta UI: ",visited," page layouts at 1440x900, scroll containers and horizontal bounds");quit()
func layout(menu:Control,page:String)->bool:
	var clip:Rect2=menu.body_scroll.get_global_rect()
	var viewport:=root.get_visible_rect()
	var panel:Rect2=menu.card.get_parent().get_global_rect()
	if panel.position.x<-.5 or panel.end.x>viewport.end.x+.5 or panel.position.y<-.5 or panel.end.y>viewport.end.y+.5:
		printerr("Panel bounds ",page," ",panel," viewport ",viewport);return false
	for node in menu.body.find_children("*","Control",true,false):
		if not node.is_visible_in_tree() or not (node is Label or node is Button or node is OptionButton or node is LineEdit):continue
		var r:Rect2=node.get_global_rect()
		if r.position.x<clip.position.x-.5 or r.end.x>clip.end.x+.5:
			printerr("Horizontal clip ",page,": ",node.text if node is Label or node is Button else node.name," ",r," vs ",clip);return false
	return true
