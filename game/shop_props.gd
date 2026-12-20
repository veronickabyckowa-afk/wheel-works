extends RefCounted
## Small-scale decorative geometry attached to existing walls, racks and furniture.
## It does not create interactive objects or alter collision extents.
var d:Node3D
var groups:Array[String]=[]

func box(p:Vector3,s:Vector3,m:String,angle:=0.)->void:d.piece(p,s,m,angle)
func tube(p:Vector3,s:Vector3,m:String,angle:=0.)->void:d.piece(p,s,m,angle,true)
func group(id:String)->void:groups.append(id)
func notice_plate(p:Vector3,angle:float,w:float,h:float,title:String,rows:Array)->void:
	var b:=Basis(Vector3.UP,angle)
	box(p,Vector3(w,h,.031),"ink",angle)
	box(p+b*Vector3(0,0,.02),Vector3(w-.045,h-.045,.012),"enamel",angle)
	box(p+b*Vector3(0,h*.31,.029),Vector3(w-.055,h*.27,.013),"wine",angle)
	d.lettering(p+b*Vector3(0,h*.31,.039),angle,title,minf(.091,w/title.length()*1.25))
	for i in rows.size():
		var y:float=h*.075-i*h*.19
		d.lettering(p+b*Vector3(0,y,.034),angle,rows[i],minf(.064,w/str(rows[i]).length()*1.28),true)
	for x in [-1,1]:
		for y in [-1,1]:box(p+b*Vector3(x*(w*.5-.035),y*(h*.5-.035),.033),Vector3(.013,.013,.01),"steel",angle)
func bin(p:Vector3,w:float,h:float,l:float,m:String,title:String)->void:
	box(p+Vector3(0,.015,0),Vector3(w,.03,l),m)
	for x in [-1,1]:box(p+Vector3(x*(w*.5-.015),h*.5,0),Vector3(.03,h,l),m)
	for z in [-1,1]:box(p+Vector3(0,h*.5,z*(l*.5-.015)),Vector3(w,h,.03),m)
	box(p+Vector3(0,h*.64,l*.5+.002),Vector3(w*.58,h*.33,.008),"enamel")
	d.lettering(p+Vector3(0,h*.64,l*.5+.009),0.,title,minf(.048,w/title.length()),true)
func binder(p:Vector3,h:float,m:String,index:int)->void:
	box(p+Vector3(0,h*.5,0),Vector3(.073,h,.24),m)
	box(p+Vector3(0,h*.51,.123),Vector3(.052,h*.57,.008),"enamel")
	d.lettering(p+Vector3(0,h*.63,.13),0.,"%02d"%index,.037,true)
	box(p+Vector3(0,.061,.126),Vector3(.035,.035,.01),"shadow")
func case_box(p:Vector3,w:float,l:float,m:String,title:String)->void:
	box(p+Vector3(0,.061,0),Vector3(w,.122,l),m)
	box(p+Vector3(0,.126,0),Vector3(w+.014,.013,l+.014),"steel")
	for x in [-1,1]:box(p+Vector3(x*w*.29,.094,l*.5+.005),Vector3(.032,.039,.015),"steel")
	box(p+Vector3(0,.038,l*.5+.012),Vector3(w*.48,.037,.006),"enamel")
	d.lettering(p+Vector3(0,.038,l*.5+.017),0.,title,minf(.031,w/title.length()),true)
func setup(owner:Node3D)->void:
	d=owner
	d.finish("kraft","ae8a66",.0,.87)
	d.finish("rubber","272d33",.0,.9)
	d.finish("bare","b3b0a7",.72,.38)
	# Lathe service information mounted above the reach envelope, not on moving heads.
	group("lathe_service_cards")
	for i in 3:
		var z:float=-8.-4.*i-1.42
		notice_plate(Vector3(-8.79,1.55,z),PI/2,.44,.53,"ПОСТ %02d"%(i+1),["ОСМОТР","СМАЗКА","ЖУРНАЛ"])
	group("lathe_conduit_clips")
	for z in [-5.5,-9.6,-13.6,-17.6,-21.7,-26.3]:
		for y in [.49,1.1,2.38,3.15]:
			box(Vector3(-8.72,y,z),Vector3(.145,.044,.13),"steel")
	group("mill_drawings")
	notice_plate(Vector3(-8.79,1.96,-20.3),PI/2,.65,.49,"ФРЕЗЕРОВКА",["ОСНАСТКА","КАРТА ДЕТАЛИ","КОНТРОЛЬ"])
	group("grinder_spare_case")
	case_box(Vector3(-4.52,.991,-24.29),.43,.55,"slate","ОСНАСТКА")
	group("grinder_tool_wall")
	notice_plate(Vector3(-8.79,1.87,-24.1),PI/2,.55,.49,"ШЛИФОВКА",["ОСМОТР КРУГА","ЗАЩИТНЫЕ ОЧКИ"])
	group("welding_wall_card")
	notice_plate(Vector3(-8.79,2.02,-31.85),PI/2,.55,.58,"СВАРКА",["РАБОЧИЙ ПОСТ","ЗАЩИТНЫЙ ЩИТОК","ВЫТЯЖКА"])
	group("saw_identification")
	# Place this on a wall rather than the interactive feed / cut table.
	notice_plate(Vector3(-8.79,1.88,-10.65),PI/2,.36,.48,"РАСПИЛ",["РАЗМЕРЫ","ЗАГОТОВОК"])
	group("cast_batch_cards")
	for i in 2:
		notice_plate(Vector3(2.675,1.77,-1.08-6.0*i),PI/2,.64,.5,"ПАРТИЯ",["МАТЕРИАЛ","ВРЕМЯ ЗАЛИВКИ","КОНТРОЛЬ"])
	group("oven_vent_louvres")
	for row in [[7.84,1.33,-1.55,.65],[7.84,1.33,-3.4,.65],[7.84,1.8,-5.4,.82]]:
		for j in 6:
			box(Vector3(row[0],row[1]+.014,row[2]-.26+j*.088),Vector3(row[3],.019,.025),"shadow")
	group("oven_serial_plates")
	notice_plate(Vector3(8.76,1.95,-5.7),-PI/2,.38,.35,"ТЕРМОПОСТ",["03 / ПЕЧЬ"])
	group("blast_wall_card")
	notice_plate(Vector3(8.76,2.05,-12.8),-PI/2,.58,.47,"ПОДГОТОВКА",["КАМЕРА","ОБРАБОТКА","КОНТРОЛЬ"])
	group("washroom_splashback")
	# Sink back is close to the right wall; thin protective panel above existing fixtures.
	box(Vector3(8.77,1.57,-17.0),Vector3(.025,.88,1.04),"enamel")
	for z in [-17.52,-16.48]:box(Vector3(8.754,1.57,z),Vector3(.025,.88,.025),"steel")
	group("large_cast_log")
	notice_plate(Vector3(2.775,1.88,-20.25),PI/2,.64,.52,"ЗАЛИВКА",["ПАРТИЯ","ФОРМА","КОНТРОЛЬ"])
	group("assembly_drawer_labels")
	# Small identification plates on the front rail of the lower shelf, outside tool positions.
	for i in 3:
		var p:=Vector3(4.33+i*.77,.32,-28.875)
		box(p,Vector3(.32,.048,.009),"enamel")
		d.lettering(p+Vector3(0,0,.008),0.,["КРЕПЁЖ","ВТУЛКИ","ОСНАСТКА"][i],.037,true)
	group("assembly_storage_bins")
	for i in 3:
		bin(Vector3(4.3+i*.72,.346,-29.53),.53,.17,.29,["slate","wine","slate"][i],["М8","М10","М12"][i])
	group("assembly_spare_fasteners")
	for i in 3:
		for j in 4:
			tube(Vector3(4.3+i*.72-.13+j*.085,.403,-29.53),Vector3(.048,.1,.048),"bare",PI/2)
	group("press_wall_notice")
	notice_plate(Vector3(8.76,2.05,-32.45),-PI/2,.49,.5,"СЛЕСАРНЫЙ",["ОСНАСТКА","ИЗМЕРЕНИЕ","КОНТРОЛЬ"])
	group("rack_beam_locations")
	for row in [[-5.5,-1.574],[ -5.5,-3.774],[5.3,-6.86],[6.2,-33.822]]:
		for i in 3:
			var p:=Vector3(row[0],.96+i*.82,row[1]+.046)
			box(p,Vector3(.26,.061,.012),"enamel")
			d.lettering(p+Vector3(0,0,.01),0.,"ЯЧ. %02d"%(i+1),.039,true)
	group("warehouse_wall_delivery")
	notice_plate(Vector3(25.76,1.86,-22.0),-PI/2,.83,.62,"ЭКСПЕДИЦИЯ",["ПРИЁМКА","МАРКИРОВКА","ОТГРУЗКА"])
	group("repair_case")
	case_box(Vector3(24.34,.992,-24.18),.60,.37,"wine","КРЕПЁЖ")
	group("repair_timber_labels")
	for i in 3:
		var p:=Vector3(22.53+i*.27,1.052,-24.22)
		box(p,Vector3(.13,.006,.12),"enamel")
		for j in 3:box(p+Vector3(-.037,.005,-.032+j*.027),Vector3(.066,.003,.008),"shadow")
	group("lockers_numbering")
	for i in 6:
		var p:=Vector3(9.50+i*.8,1.82,-18.231)
		box(p,Vector3(.19,.105,.017),"enamel")
		d.lettering(p+Vector3(0,0,.014),0.,"%02d"%(i+1),.072,true)
	group("break_room_mugs")
	for i in 2:
		var p:=Vector3(11.18+i*.64,.867,-12.40+.13*i)
		# A hollow-looking cup with a dark rim and a simple open handle.
		d.piece(p,Vector3(.083,.088,.083),["wine","enamel"][i],0.,true,true)
		d.piece(p+Vector3(0,.045,0),Vector3(.066,.004,.066),"shadow",0.,true,true)
		box(p+Vector3(.055,.014,0),Vector3(.038,.052,.025),"steel")
	group("break_room_notebook")
	box(Vector3(11.61,.829,-12.17),Vector3(.28,.023,.20),"slate",.18)
	box(Vector3(11.61,.842,-12.17),Vector3(.255,.006,.182),"enamel",.18)
	for i in 5:box(Vector3(11.61,.846,-12.23+i*.028),Vector3(.205,.004,.008),"shadow",.18)
	group("office_archives")
	# Wall-mounted file holder. Keep existing office shelves and contents unchanged.
	for i in 5:
		binder(Vector3(-7.82+i*.09,4.59,-35.64),.25+float(i%2)*.04,["slate","wine","kraft"][i%3],i+1)
	box(Vector3(-7.64,4.56,-35.64),Vector3(.62,.06,.49),"steel")
	for x in [-7.87,-7.42]:box(Vector3(x,4.45,-35.84),Vector3(.055,.20,.14),"steel")
	group("office_documents")
	notice_plate(Vector3(-2.87,5.1,-32.9),PI/2,.65,.57,"ПРОИЗВОДСТВО",["ПЛАН","ЗАКАЗЫ","ОТГРУЗКА"])
	group("entrance_asset_plates")
	for x in [-1.97,1.97]:
		box(Vector3(x,1.06,.124),Vector3(.12,.22,.025),"steel")
		for y in [-.071,.071]:box(Vector3(x,1.06+y,.145),Vector3(.023,.026,.014),"ink")
	group("warehouse_wall_bumper")
	for z in [-10.2,-13.3,-16.4,-19.5,-22.6,-25.7]:
		box(Vector3(25.78,.24,z),Vector3(.09,.18,2.56),"rubber")
		for r in [-1.13,1.13]:box(Vector3(25.72,.24,z+r),Vector3(.034,.12,.028),"steel")
