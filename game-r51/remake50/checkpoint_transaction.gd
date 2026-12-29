extends "res://remake47/portable_save_transaction.gd"
const FILE:="r50_first_night.cfg"
const RECEIPT=preload("res://remake50/contact_receipt.gd")
var cabin_story
var ending
var actual_contact:Dictionary={}
func begin(root:String,filename:String)->bool:
 if filename!="r47_first_night.cfg":return false
 return super.begin(root,FILE)
func commit(section:String,values:Dictionary,required:Array)->bool:
 if section!="r47" or not cabin_story or not ending:return reject("missing inherited actual ending/cabin")
 var cabin:Dictionary=cabin_story.snapshot()
 if not cabin_story.valid_row(cabin):return reject("invalid actual cabin")
 var saved:=ConfigFile.new()
 if saved.load(staging_path)!=OK:return reject("missing inherited checkpoint")
 var intent:Variant=values.get("intent_record",{})
 var rest:Variant=saved.get_value("r34","passed",false)
 var day:Variant=saved.get_value("r35","daylight",false)
 var closed:Variant=saved.get_value("r35","answered",false)
 if not intent is Dictionary or not rest is bool or not day is bool or not closed is bool:return reject("invalid inherited types")
 var r:Dictionary=ending.snapshot()
 if not ending.valid(r,intent,rest,cabin,day and closed):return reject("Q ending contradicts actual inherited state")
 if not RECEIPT.new().valid(actual_contact,intent) or (not actual_contact.is_empty() and r.phase!="none"):return reject("contact contradicts actual E/Q intent")
 var merged:=values.duplicate(true)
 merged["r48_cabin"]=cabin;merged["r49_ending"]=r;merged["r50_actual_contact"]=actual_contact.duplicate(true)
 return super.commit(section,merged,required)
