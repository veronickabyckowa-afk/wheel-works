extends SceneTree
const State = preload("res://session_state.gd")
const Store = preload("res://save_store.gd")
const Settings = preload("res://game_settings.gd")
func _initialize():call_deferred("run")
func require(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: "+message)
		quit(1)
	return condition
func run():
	var s=load("res://Main.tscn").instantiate()
	root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	var writing := "write" in OS.get_cmdline_user_args()
	if writing:
		# 01.07: independent slots and legacy version; 01.08: distinct auto and manual generations.
		s.step=2
		s.session.minutes=615.0
		s.session.move_item(1,8)
		if not require(s.save_to_slot(0),"slot A write"):return
		s.step=4
		s.session.minutes=720.0
		if not require(s.save_to_slot(1),"slot B write"):return
		s.step=5
		if not require(s.save_to_slot(1),"slot B second write"):return
		s.step=6
		s.autosave_deadline=0
		if not require(s.maybe_autosave(1),"autosave reaches deadline"):return
		if not require(s.store.read(s.store.path_for(1))[5]==5,"auto does not overwrite manual"):return
		s.step=7
		s.autosave_deadline=0
		if not require(s.maybe_autosave(1),"second auto write"):return
		var legacy=s.make_snapshot().slice(0,11)
		legacy[0]=1
		legacy[5]=3
		if not require(s.store.write(Store.LEGACY,legacy),"legacy fixture"):return
		if not require(s.settings.rebind("inventory",KEY_U),"rebind U"):return
		if not require(not s.settings.rebind("work",KEY_U),"reject duplicate"):return
		s.settings.autosave_minutes=10
		if not require(s.settings.save(),"persist settings"):return
		print("PASS 01.07/01.08: independent slots, manual/auto generations; settings written")
	else:
		if not require(s.settings.autosave_minutes==10 and s.settings.bindings.inventory==KEY_U,"settings persisted"):return
		if s.menu.visible:s.menu.close_menu()
		if not require(s.load_slot(0) and s.step==2 and s.session.items[8].id=="wrench","slot A restores independent inventory"):return
		if not require(s.load_slot(1) and s.step==7,"latest auto restores"):return
		if not require(s.load_slot(1,true) and s.step==5,"manual version selectable"):return
		# Simulate a damaged autosave and manual file; verified backup must survive.
		for auto in [true,false]:
			var file:=FileAccess.open(s.store.path_for(1,auto),FileAccess.WRITE)
			file.store_string("damaged")
			file.close()
		if not require(s.load_slot(1) and s.step in [4,6],"corruption fallback"):return
		if not require(s.load_slot(1,true) and s.step==4,"manual backup fallback"):return
		if not require(s.store.erase(0) and not s.store.has_files(0) and s.load_slot(1),"deletion isolated"):return
		if not require(s.load_shift(Store.LEGACY) and s.step==3 and s.session.items[1].id=="wrench","legacy restored"):return
		# 01.09-01.12: pause, calendar, light, events.
		s.session.minutes=599.0
		s.session.last_period=s.session.period()
		var n=s.session.journal.size()
		s.session.tick(2.0)
		if not require(s.session.period()=="Перерыв" and s.session.journal.size()==n+1,"break event"):return
		s.session.minutes=719.0
		s.session.last_period=s.session.period()
		s.session.tick(2.0)
		if not require(s.session.period()=="Обед","lunch period"):return
		s.session.minutes=1439.0
		s.session.tick(2.0)
		if not require(s.session.day()==1 and s.session.date_text()=="22.12.2026","date rollover"):return
		s.session.minutes=720.0
		s.update_daylight()
		var day_energy=s.daylight_sun.light_energy
		s.session.minutes=60.0
		s.update_daylight()
		if not require(s.daylight_sun.light_energy<day_energy and s.world_env.ambient_light_energy<.55,"night dims sunlight"):return
		s.menu.open_menu("pause")
		var before=s.session.minutes
		s._physics_process(3.0)
		if not require(s.session.minutes==before,"pause freezes calendar"):return
		s.menu.show_tab("inventory")
		if not require(s.menu.body.get_child_count()>1,"inventory UI exists"):return
		s.menu.show_tab("journal")
		s.menu.show_tab("settings")
		s.menu.show_tab("save")
		s.menu.show_tab("load")
		s.menu.close_menu()
		# 04.16: capacity, stacking, move, remove, no loss when full.
		var fresh=State.new()
		if not require(fresh.add_item("bolt",35)==0,"stack split"):return
		if not require(fresh.items[4].count==20 and fresh.items[5].count==15,"stack cap"):return
		if not require(fresh.move_item(5,7) and fresh.items[5]==null and fresh.remove_item(7,5) and fresh.items[7].count==10,"move and remove"):return
		if not require(fresh.add_item("bolt",999)>0 and fresh.items.size()==12,"capacity limits"):return
		if not require(fresh.add_item("not_real",2)==2,"unknown item rejected"):return
		# 01.13: binding captured in live event path.
		var ev:=InputEventKey.new()
		ev.pressed=true
		ev.physical_keycode=KEY_U
		s._unhandled_input(ev)
		if not require(s.menu.visible and s.menu.tab=="inventory","rebound inventory opens"):return
		s.menu.close_menu()
		print("PASS 01.07–01.13 / 04.16: restore, recovery, calendar, day/night, pause, events, bindings, inventory")
	quit()
