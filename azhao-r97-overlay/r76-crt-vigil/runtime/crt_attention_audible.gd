extends "crt_attention.gd"
## Measured one-source gain upgrade. Exact physical source, original cap,
## distance, original audio clip and other game audio untouched.
func install(game:Node3D,visual_driver)->bool:
 if not super.install(game,visual_driver):return false
 if not is_instance_valid(source):return false
 source.volume_db=-3.
 report["actual_single_source_gain_db"]=-3.
 report["actual_source_cap_db"]=-5.
 report["scope"]="isolated actual Master far/near/wall gain calibration; no global mix or source position change"
 return true
