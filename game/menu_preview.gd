extends SceneTree
# Export Control rectangles and theme values; an external static layout preview can
# be rendered even on servers without a graphics context.
func _initialize():call_deferred("run")
func rect_data(r:Rect2)->Array:return [r.position.x,r.position.y,r.size.x,r.size.y]
func nodes(n:Node,result:Array)->void:
	if n is Control and n.is_visible_in_tree():
		var entry:Dictionary={"rect":rect_data(n.get_global_rect())}
		if n is ColorRect:
			entry.kind="rect";entry.color=n.color.to_html();result.append(entry)
		elif n is TextureRect:
			entry.kind="gradient" if n.texture is GradientTexture2D else "photo";result.append(entry)
		elif n is PanelContainer:
			entry.kind="panel";entry.color=n.get_theme_stylebox("panel").bg_color.to_html();result.append(entry)
		elif n is HSeparator:
			entry.kind="rule";result.append(entry)
		elif n is HSlider:
			entry.kind="slider";entry.value=(n.value-n.min_value)/(n.max_value-n.min_value);result.append(entry)
		elif n is Label or n is Button:
			entry.kind="button" if n is Button else "label"
			entry.text=n.text;entry.font_size=n.get_theme_font_size("font_size")
			entry.bold="Bold" in n.get_theme_font("font").resource_path
			entry.color=n.get_theme_color("font_disabled_color" if n is Button and n.disabled else "font_color").to_html()
			entry.align=n.alignment if n is Button else n.horizontal_alignment
			if n is Button:
				var style:StyleBox=n.get_theme_stylebox("disabled" if n.disabled else "normal")
				entry.bg=style.bg_color.to_html() if style is StyleBoxFlat else "e6ded2ff"
				entry.left=style.get_content_margin(SIDE_LEFT)
			result.append(entry)
	for child in n.get_children():nodes(child,result)
func run():
	root.size=Vector2i(1440,900)
	var game=load("res://Main.tscn").instantiate();root.add_child(game)
	await process_frame
	game.menu.open_menu("home")
	await process_frame;await process_frame
	var data:Dictionary={}
	var pages:=["home","display","audio"]
	if "enterprise" in OS.get_cmdline_user_args():
		game.menu.front=false
		game.facility.management.start(0)
		game.facility.management.search(0,game.session.minutes)
		game.facility.management.enqueue(game.facility.management.offers[0].id,game.session.minutes)
		game.facility.business.order_from("electrode",5,game.session.minutes,"economy")
		pages=["market","queue","enterprise_supply","finance"]
	for page in pages:
		game.menu.show_tab(page)
		await process_frame;await process_frame
		var items:Array=[];nodes(game.menu,items);data[page]=items
	var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_string(JSON.stringify(data));f.close()
	print("Layout exported.")
	quit()
