extends RefCounted
# A complete night and a replay never share a write target.
var path := 'user://night.cfg'
static var test_path := ''
var db := ConfigFile.new()
var history:Array=[]
var entry:Dictionary={}
var extra:Dictionary={}
var prior:Dictionary={}
var standalone:=false
var replay:=false
var readonly:=false
func open(test:bool):
	history=[]
	entry={}
	extra={}
	prior={}
	db=ConfigFile.new()
	readonly=false
	if test:
		if test_path.is_empty():
			test_path='user://night-check-%d-%d.cfg'%[OS.get_process_id(),int(Time.get_unix_time_from_system()*1e6)]
		path=test_path
	if FileAccess.file_exists(path):
		if db.load(path)!=OK:
			readonly=true
			return
	var h=db.get_value('night','completed',[])
	if h is Array:
		for run in h:
			if run is Dictionary and run.get('state') is Dictionary and run.has('date'):history.append(run)
	var data=db.get_value('night','checkpoint',{})
	if data is Dictionary and data.get('state') is Dictionary and int(data.get('chapter',0)) in range(2,7):entry=data
	data=db.get_value('night','supper',{})
	if data is Dictionary and data.get('state') is Dictionary and int(data.get('chapter',0)) in range(3,7):extra=data
func flush()->bool:
	if readonly:return false
	db.set_value('night','completed',history)
	db.set_value('night','checkpoint',entry)
	db.set_value('night','supper',extra)
	if db.save(path+'.tmp')!=OK:return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+'.tmp'),ProjectSettings.globalize_path(path))==OK
func checkpoint(ch:int,state:Dictionary)->bool:
	if replay:return true
	if standalone:
		extra={'chapter':ch,'state':state.duplicate(true)}
		return flush()
	if ch==5:prior=state.duplicate(true)
	entry={'chapter':ch,'state':state.duplicate(true),'before':prior.duplicate(true)}
	return flush()
func finish(outcome:Variant=null)->bool:
	if replay:return true
	if standalone:
		extra={}
		return flush()
	if not prior.is_empty():
		var record={'date':Time.get_date_string_from_system(),'state':prior.duplicate(true)}
		if outcome is bool:record.replaced=outcome
		history.push_front(record)
	entry={}
	return flush()

