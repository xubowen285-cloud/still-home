extends "res://remake34/false_sleep.gd"
var threat
var interrupted:=false
func abort()->void:
 if phase=="hold" and threat and threat.phase in ["armed","warning_pending","warned"]:
  last_quiet=0.;interrupted=true;return
 super.abort()
func release_interruption()->void:
 if interrupted and phase=="hold" and threat and threat.phase=="idle":
  interrupted=false;super.abort()
func restore(passed:bool)->void:
 interrupted=false;super.restore(passed)
