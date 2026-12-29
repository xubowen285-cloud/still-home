extends "res://remake51/checkpoint_transaction.gd"
var bowl_returned:=false
func commit(section:String,values:Dictionary,required:Array)->bool:
 if section!="r47":return reject("unexpected R54 transaction section")
 var cfg:=ConfigFile.new()
 if cfg.load(staging_path)!=OK:return reject("missing actual R54 stage")
 var actual_stage:=str(cfg.get_value("progress","stage",""))
 if bowl_returned and actual_stage not in ["r20_recheck_incense","r20_end"]:return reject("returned bowl requires established night")
 var merged:=values.duplicate(true);merged["r54_bowl_returned"]=bowl_returned
 return super.commit(section,merged,required)
