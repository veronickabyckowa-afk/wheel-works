extends SceneTree
# Isolate files even if the script is run outside test.sh.
func _initialize():call_deferred("run")
func press_text(container:Node,value:String)->bool:
	for node in container.find_children("*","Button",true,false):
		if node.text==value and not node.disabled:
			node.pressed.emit();return true
	return false
func run():
	var game=load("res://Main.tscn").instantiate();root.add_child(game)
	await process_frame
	game.store.directory="user://front_end_test_slots/"
	game.settings.path="user://front_end_test_settings.cfg"
	for slot in 3:game.store.erase(slot)
	var menu:Control=game.menu
	menu.open_menu("home")
	await process_frame
	assert(menu.front and menu.visible and menu.title_screen.visible)
	assert(menu.title_screen.continue_button.disabled)
	menu.back();assert(menu.visible and menu.tab=="home")
	for page in ["display","audio","settings","general","access","load","quit"]:
		menu.show_tab(page);await process_frame
		assert(menu.front and menu.center.visible and not menu.nav.visible)
		assert(menu.title_screen.visible and not menu.title_screen.content.visible)
		menu.back();assert(menu.tab=="home")
	menu.show_tab("display")
	assert(press_text(menu.body,"Высокое"))
	assert(press_text(menu.body,"120 FPS"))
	assert(game.settings.window_mode==1 and press_text(menu.body,"Оконный"))
	assert(press_text(menu.body,"1920 × 1080"))
	assert(press_text(menu.body,"Полноэкранный"))
	assert(press_text(menu.body,"Вертикальная синхронизация ✓"))
	assert(game.settings.quality==2 and game.settings.frame_limit==120 and game.settings.window_mode==1 and not game.settings.vsync)
	menu.show_tab("general")
	assert(press_text(menu.body,"10 мин"))
	menu.show_tab("audio")
	for slider in menu.body.find_children("*","HSlider",true,false):slider.value=35
	menu.show_tab("access");assert(press_text(menu.body,"Крупные субтитры —"))
	menu.show_tab("settings");menu.awaiting_key="interact";assert(menu.receive_key(KEY_U))
	var restored=preload("res://game_settings.gd").new();restored.path=game.settings.path;restored.read()
	assert(restored.volume==35 and restored.autosave_minutes==10 and restored.large_subtitles and restored.bindings.interact==KEY_U)
	assert(restored.quality==2 and restored.frame_limit==120 and restored.window_mode==1 and restored.window_preset==2 and not restored.vsync)
	menu.show_tab("display")
	assert(press_text(menu.body,"Восстановить графические настройки"))
	assert(game.settings.quality==1 and game.settings.frame_limit==60 and game.settings.window_mode==1 and game.settings.window_preset==1 and game.settings.vsync)
	menu.back()
	menu.show_tab("profile")
	menu.draft_name="Мария";menu.draft_appearance=2
	assert(press_text(menu.body,"Начать первый день"))
	assert(menu.tab=="intro" and game.career.state.active and game.career.state.name_text=="Мария")
	assert(game.career.state.appearance==2 and game.slot_armed and game.settings.active_slot==0)
	assert(game.store.candidates(0)[0].data[20].name=="Мария")
	menu.back();assert(not menu.visible)
	menu.open_menu("pause");assert(press_text(menu.body,"Главное меню"))
	assert(menu.tab=="leave");menu.back();assert(menu.tab=="pause")
	assert(press_text(menu.body,"Главное меню"));assert(press_text(menu.body,"Выйти без сохранения"))
	assert(menu.tab=="home" and not game.career.state.active)
	assert(menu.title_screen.resume_slot==0 and not menu.title_screen.continue_button.disabled)
	menu.title_screen.continue_button.pressed.emit()
	assert(game.career.state.name_text=="Мария" and game.career.state.appearance==2 and not menu.visible)
	menu.open_menu("pause");assert(press_text(menu.body,"Главное меню"));assert(press_text(menu.body,"Сохранить и выйти"))
	assert(menu.tab=="save" and menu.leave_after_save)
	menu.back();assert(menu.tab=="leave")
	assert(press_text(menu.body,"Сохранить и выйти"));menu.request_slot("save",1)
	assert(menu.tab=="home" and not game.career.state.active)
	menu.title_screen.continue_button.pressed.emit();assert(game.career.state.name_text=="Мария")
	assert(game.save_to_slot(2))
	var before:Dictionary={}
	for slot in 3:before[slot]=game.store.candidates(slot)[0].data.duplicate(true)
	menu.open_menu("home");menu.show_tab("profile");menu.draft_name="Никита"
	assert(press_text(menu.body,"Начать первый день"))
	assert(menu.tab=="intro" and not game.slot_armed)
	for slot in 3:assert(game.store.candidates(slot)[0].data==before[slot])
	menu.back();menu.open_menu("home");menu.start_free()
	assert(not menu.visible and not game.career.state.active)
	for slot in 3:assert(game.store.candidates(slot)[0].data==before[slot])
	assert(game.art.design.prop_groups.size()==28)
	assert(game.art.design.find_children("*","CollisionObject3D",true,false).is_empty())
	for slot in 3:game.store.erase(slot)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.settings.path))
	print("PASS front end: 5 settings pages, persistence, remapping, home/back, new career, continue, protected full slots, free mode, 28 prop groups")
	quit()
