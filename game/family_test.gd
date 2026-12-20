extends SceneTree
var game
func _initialize():call_deferred("run")
func click(prefix):
	for b in game.list.get_children():
		if b is Button and b.text.begins_with(prefix):
			b.pressed.emit();return
	assert(false,"missing "+prefix+" "+game.d.step)
func run():
	var o=preload("res://family_order.gd").new()
	o.d.material=85;o.mix();assert(o.d.material==70 and o.d.note.contains("Перегрев"))
	o.d.material=45;o.mix();assert(o.d.note.contains("густо"))
	o.d.material=70;o.d.b=350;o.mix();assert(o.d.note.contains("схватилась"))
	o.d.b=250;o.transfer();assert(o.d.step=="oven")
	o.d.temp=79;o.transfer();assert(o.d.failures==2)
	for temp in [80,105,130]:
		o.d.temp=temp;o.transfer();assert(o.d.step=="cure")
	for p in [1.,2.]:
		o.d.pressure=p;o.seat();assert(o.d.step=="ready")
	o.d.pressure=.5;o.seat();assert(o.d.step=="loose")
	o.d.color=1;o.advance("qc");o.inspect_batch();o.inspect_batch();assert(o.d.count==1 and o.d.fine==240)
	o.d.pressure=2.5
	for m in 3:
		o.d.metal=m;o.seat();assert(o.d.step==("bar" if m==2 else "broken"))
	o.d.chips=6;o.clean();o.truck();o.truck();assert(o.d.scrap==0 and o.d.cash==760)
	var scene=load("res://family.tscn")
	DirAccess.remove_absolute("user://family_01.save")
	game=scene.instantiate();root.add_child(game);await process_frame
	click("Рассмотреть ключ");assert(game.cam.position.x < -9.);click("Вернуться")
	click("Ответить");click("Вернуться")
	click("Играть за Алексея");click("Кто спит");click("Пусть спит");click("Цвет шкафчика");assert(game.d.locker_finish==1);click("Открыть шкаф");click("Забрать");click("Открыть инвентарь")
	for i in 3:click("Надеть")
	assert(game.shop.vest.visible and game.shop.avatar.glasses.visible)
	click("Вернуться")
	assert(game.walker.active)
	game.walker.position=Vector3(3,0,1.74);game.walker.use()
	var did_drop=false
	for i in 240:
		await process_frame
		if game.motion>0 or game.job!="":game._process(10.);continue
		if game.d.step=="report":
			assert(game.d.fine==0)
			if game.d.count==3:break
		if game.d.step=="saw" and not did_drop:
			click("Уронить");await physics_frame;assert(game.dropped);click("Подобрать");did_drop=true
		assert(is_instance_valid(game.main_button),game.d.step)
		game.main_button.pressed.emit()
	assert(game.shop.keepsakes[2].visible and game.d.has("sample_2"))
	assert(game.d.count==3 and game.d.cash==2100)
	game.queue_free();await process_frame
	game=scene.instantiate();root.add_child(game);await process_frame
	assert(game.shop.keepsakes[2].visible and game.d.has("sample_2"))
	assert(game.d.count==3 and game.d.step=="report" and game.d.name=="Алексей")
	game.order.advance("turn");game.d.clamp=false;game.post=3;game.refresh()
	click("Пуск без")
	for i in 42:await physics_frame
	assert(game.d.step in ["lost","dead"])
	click("Повторить");assert(game.d.step=="lathe" and game.shop.body.freeze)
	game.d.chips=6;game.d.scrap=6;game.d.clamp=true;game.d.center=true;game.order.advance("turn");game.refresh()
	click("Пуск");assert(game.d.note.contains("стружку"))
	click("Вызвать");click("Собрать");assert(game.d.chips==0 and game.d.scrap==6)
	game.order.advance("seat");game.post=6;game.d.metal=0;game.d.pressure=2.5;game.refresh()
	click("Запрессовать");assert(game.d.step=="broken")
	click("Нести");click("Идти");game._process(10.);click("Восстановить");game._process(10.);click("Взять");assert(game.d.step=="lathe")
	var drain_until=Time.get_ticks_msec()+250
	while Time.get_ticks_msec()<drain_until:await process_frame
	game.queue_free();await process_frame;await process_frame
	print("PASS family: three orders, equipment, drop, rework, quality, persistence")
	quit()
