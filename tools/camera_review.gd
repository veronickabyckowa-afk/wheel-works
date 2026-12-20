extends SceneTree
# Run in a disposable profile only. Captures the game viewport including the HUD.
var g
func _initialize():call_deferred("run")
func frame(id):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.save_jpg("/tmp/review/"+id+".jpg",.94)!=OK:quit(1)
func run():
	if FileAccess.file_exists("user://family_01.save"):quit(2);return
	g=load("res://family.tscn").instantiate();root.add_child(g)
	await frame("01-call")
	g.screen="memory";g.refresh();await frame("06-key")
	g.screen="cat";g.refresh();await frame("07-cat")
	g.screen="";g.d.count=3;g.refresh();await frame("09-lockers");g.d.count=0
	g.begin(1,"Анна");g.d.kit=7;g.order.start_order();g.refresh();g.walker.enter()
	await frame("02-walk")
	g.walker.position=Vector3(9.2,0,3.54);g.walker.yaw=-.73;g.walker.third=false;await frame("08-hall")
	g.walker.position=Vector3(10,0,2.52);g.walker.yaw=-1.24;g.walker.third=false;g.order.advance("table");g.refresh()
	await frame("03-carry")
	g.walker.active=false;g.order.advance("turn");g.post=3;g.refresh()
	await frame("04-turn")
	g.order.advance("pour");g.post=5;g.start("pour",3.2);g.clock=1.6;g.refresh()
	await frame("05-pour")
	g.queue_free();await process_frame
	var title=load("res://Main.tscn").instantiate();root.add_child(title);title.menu.open_menu("home");await frame("10-title")
	quit()
