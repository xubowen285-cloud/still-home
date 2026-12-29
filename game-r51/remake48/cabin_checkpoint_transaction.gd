extends "res://remake47/portable_save_transaction.gd"
## Route the inherited complete-save chain to a distinct R48 destination.
## Keep R47's same-directory atomic replacement and strict path checks.
const INHERITED_FILE:="r47_first_night.cfg"
const CABIN_FILE:="r48_first_night.cfg"
var cabin_story
func begin(root:String,filename:String)->bool:
 if filename!=INHERITED_FILE:return false
 return super.begin(root,CABIN_FILE)
func commit(section:String,values:Dictionary,required:Array)->bool:
 if section!="r47" or not cabin_story:return reject("invalid inherited section or missing cabin story")
 var row:Dictionary=cabin_story.snapshot()
 if not cabin_story.valid_row(row):return reject("invalid cabin story snapshot")
 var merged:=values.duplicate(true);merged["r48_cabin"]=row
 return super.commit(section,merged,required)
