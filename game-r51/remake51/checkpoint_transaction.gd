extends "res://remake47/portable_save_transaction.gd"
const FILE:="r51_first_night.cfg"
const CONTACT=preload("res://remake50/contact_receipt.gd")
var target_filename:=FILE
var cabin_story
var quiet
var unquiet
var contact:Dictionary={}
func begin(root:String,filename:String)->bool:
 if filename!="r47_first_night.cfg":return false
 return super.begin(root,target_filename)
func commit(section:String,values:Dictionary,required:Array)->bool:
 if section!="r47" or not cabin_story or not quiet or not unquiet:return reject("missing actual inherited and new states")
 var cabin:Dictionary=cabin_story.snapshot()
 if not cabin_story.valid_row(cabin):return reject("invalid actual cabin")
 var saved:=ConfigFile.new()
 if saved.load(staging_path)!=OK:return reject("missing inherited checkpoint")
 var intent:Variant=values.get("intent_record",{})
 var rest:Variant=saved.get_value("r34","passed",false)
 var day:Variant=saved.get_value("r35","daylight",false)
 var closed:Variant=saved.get_value("r35","answered",false)
 if not intent is Dictionary or not rest is bool or not day is bool or not closed is bool:return reject("invalid inherited types")
 var a:Dictionary=quiet.snapshot();var b:Dictionary=unquiet.snapshot()
 if not quiet.valid(a,intent,rest,cabin,day and closed):return reject("Q ending contradicts inherited stage")
 if not CONTACT.new().valid(contact,intent) or (not contact.is_empty() and a.phase!="none"):return reject("contact contradicts actual E/Q intent")
 if not unquiet.valid(b,intent,contact,rest,cabin,closed,day) or (b.phase!="none" and a.phase!="none"):return reject("actual observed cuff/alternate exit contradicts story")
 var merged:=values.duplicate(true);merged["r48_cabin"]=cabin;merged["r49_ending"]=a;merged["r50_actual_contact"]=contact.duplicate(true);merged["r51_unquiet_ending"]=b
 return super.commit(section,merged,required)
