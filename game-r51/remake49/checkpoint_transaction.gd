extends "res://remake47/portable_save_transaction.gd"
const CANDIDATE_FILE:="r49_first_night.cfg"
var cabin_story
var ending
func begin(root:String,filename:String)->bool:
 if filename!="r47_first_night.cfg":return false
 return super.begin(root,CANDIDATE_FILE)
func commit(section:String,values:Dictionary,required:Array)->bool:
 if section!="r47" or not cabin_story or not ending:return reject("missing actual branch state")
 var cabin:Dictionary=cabin_story.snapshot()
 if not cabin_story.valid_row(cabin):return reject("invalid cabin story snapshot")
 var saved:=ConfigFile.new()
 if saved.load(staging_path)!=OK:return reject("missing inherited stage")
 var intent:Variant=values.get("intent_record",{})
 var rest:Variant=saved.get_value("r34","passed",false)
 var day:Variant=saved.get_value("r35","daylight",false)
 var closed:Variant=saved.get_value("r35","answered",false)
 if not intent is Dictionary or not rest is bool or not day is bool or not closed is bool:return reject("invalid inherited checkpoint types")
 var r:Dictionary=ending.snapshot()
 if not ending.valid(r,intent,rest,cabin,day and closed):return reject("quiet ending contradicts actual inherited stage")
 var merged:=values.duplicate(true);merged["r48_cabin"]=cabin;merged["r49_ending"]=r
 return super.commit(section,merged,required)
