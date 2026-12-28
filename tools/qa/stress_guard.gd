extends RefCounted
const FOLDER='res://../qa/极限专项/'
static func isolate()->bool:
 if DisplayServer.get_name()!='headless':return false
 var isolated='StillHomeQA/sandbox_%d_%d'%[OS.get_process_id(),Time.get_ticks_usec()]
 ProjectSettings.set_setting('application/config/custom_user_dir_name',isolated)
 var path=ProjectSettings.globalize_path('user://')
 if not OS.get_user_data_dir().ends_with(isolated) or not path.ends_with(isolated+'/') or DirAccess.dir_exists_absolute(path):return false
 print('ISOLATED empty preference root, headless, version ',ProjectSettings.get_setting('application/config/version'))
 return true
