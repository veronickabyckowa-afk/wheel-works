extends Label
var samples=PackedFloat64Array()
var stalls=[]
var last=0
var next=0
var count=0
var worst=0.
var slow=0
var enabled=false
var output=""
func _ready():
	position=Vector2(18,82);add_theme_font_size_override("font_size",16)
	var bg=StyleBoxFlat.new();bg.bg_color=Color("0c1226ef");bg.set_content_margin_all(10);add_theme_stylebox_override("normal",bg);hide()
func toggle():
	enabled=not enabled;visible=enabled
	if enabled:
		count=0;worst=0.;slow=0;last=0;next=0;samples.clear();stalls.clear();text="Замер…"
	else:write_report()
func record(operation):
	if not enabled:return
	var now=Time.get_ticks_usec()
	if last:
		var ms=(now-last)*.001;count+=1;worst=maxf(worst,ms)
		samples.append(ms)
		if ms>=50:
			slow+=1
			if stalls.size()<1000:stalls.append([count,operation,snappedf(ms,.01)])
		if now>=next:
			var fps=samples.size()*1000./maxf(.001,sum_ms())
			text="%.0f FPS   /   макс. %.1f мс   /   ≥50 мс  %d"%[fps,worst,slow]
			next=now+500000;samples.clear()
	last=now
func sum_ms():
	var total=0.
	for value in samples:total+=value
	return total
func write_report():
	var f=FileAccess.open("user://frames.csv",FileAccess.WRITE)
	if not f:output="Ошибка записи";return
	f.store_csv_line(["frames","max_ms","over_50ms"]);f.store_csv_line([str(count),str(worst),str(slow)])
	f.store_csv_line(["frame","step","ms"])
	for r in stalls:f.store_csv_line([str(r[0]),str(r[1]),str(r[2])])
	f.close();output="Замер сохранён в frames.csv"
func _exit_tree():
	if enabled:write_report()
