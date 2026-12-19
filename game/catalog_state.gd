extends RefCounted
## Invented balancing data for Wheel Works, not an actual manufacturer's catalogue.
const MATERIALS={
	"elastic":{"name":"Эластичный полиуретан","hardness":72,"grip":8,"wear":5,"load_coeff":0.8},
	"standard":{"name":"Универсальный полиуретан","hardness":85,"grip":6,"wear":7,"load_coeff":1.0},
	"rigid":{"name":"Жёсткий полиуретан","hardness":95,"grip":4,"wear":9,"load_coeff":1.15}
}
const BEARINGS={
	"b12":{"name":"B-12","bore":12,"outer":32,"width":10},
	"b15":{"name":"B-15","bore":15,"outer":35,"width":11},
	"b20":{"name":"B-20","bore":20,"outer":47,"width":14},
	"b25":{"name":"B-25","bore":25,"outer":52,"width":15}
}
const BUSHINGS={
	"v12":{"name":"V-12","bore":12,"outer":16,"length":28},
	"v15":{"name":"V-15","bore":15,"outer":20,"length":38},
	"v20":{"name":"V-20","bore":20,"outer":26,"length":48},
	"v25":{"name":"V-25","bore":25,"outer":32,"length":58}
}
const HUBS={
	"h80":{"name":"H-80","outer":55,"seat":32,"width":30,"bearing":"b12","bushing":"v12"},
	"h100":{"name":"H-100","outer":72,"seat":35,"width":40,"bearing":"b15","bushing":"v15"},
	"h125":{"name":"H-125","outer":90,"seat":35,"width":40,"bearing":"b15","bushing":"v15"},
	"h160":{"name":"H-160","outer":118,"seat":47,"width":50,"bearing":"b20","bushing":"v20"},
	"h200":{"name":"H-200","outer":152,"seat":52,"width":60,"bearing":"b25","bushing":"v25"}
}
const PRODUCTS={
	"w80":{"name":"Колесо W-80","diameter":80,"width":30,"hub":"h80","support":"без кронштейна","load":65,"length_index":0,"materials":["elastic","standard"]},
	"w100":{"name":"Колесо W-100","diameter":100,"width":40,"hub":"h100","support":"без кронштейна","load":95,"length_index":0,"materials":["elastic","standard","rigid"]},
	"w125":{"name":"Колесо W-125","diameter":125,"width":40,"hub":"h125","support":"без кронштейна","load":130,"length_index":1,"materials":["elastic","standard","rigid"]},
	"f125":{"name":"Неповоротная опора F-125","diameter":125,"width":40,"hub":"h125","support":"неповоротный","load":120,"length_index":1,"materials":["standard","rigid"]},
	"s125":{"name":"Поворотная опора S-125","diameter":125,"width":40,"hub":"h125","support":"поворотный","load":115,"length_index":1,"materials":["elastic","standard"]},
	"f160":{"name":"Неповоротная опора F-160","diameter":160,"width":50,"hub":"h160","support":"неповоротный","load":190,"length_index":1,"materials":["standard","rigid"]},
	"s160b":{"name":"Опора S-160 с тормозом","diameter":160,"width":50,"hub":"h160","support":"поворотный с тормозом","load":180,"length_index":1,"materials":["elastic","standard","rigid"]},
	"f200":{"name":"Грузовая опора F-200","diameter":200,"width":60,"hub":"h200","support":"неповоротный","load":300,"length_index":2,"materials":["standard","rigid"]}
}
var product_id: String="w125"
var material_id: String="standard"
func product() -> Dictionary:return PRODUCTS[product_id]
func material() -> Dictionary:return MATERIALS[material_id]
func hub() -> Dictionary:return HUBS[product().hub]
func bearing() -> Dictionary:return BEARINGS[hub().bearing]
func bushing() -> Dictionary:return BUSHINGS[hub().bushing]
func load_score() -> int:return roundi(product().load*material().load_coeff)
func select_product(id: String) -> bool:
	if not PRODUCTS.has(id):return false
	product_id=id
	if material_id not in product().materials:material_id=product().materials[0]
	return true
func select_material(id: String) -> bool:
	if id not in product().materials:return false
	material_id=id;return true
func reset() -> void:product_id="w125";material_id="standard"
func snapshot() -> Dictionary:return {"product":product_id,"material":material_id}
static func valid(d: Variant) -> bool:
	return d is Dictionary and d.has_all(["product","material"]) and typeof(d.product)==TYPE_STRING and typeof(d.material)==TYPE_STRING and PRODUCTS.has(d.product) and d.material in PRODUCTS[d.product].materials
func restore(d: Dictionary) -> void:product_id=d.product;material_id=d.material
