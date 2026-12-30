extends "../r76-crt-vigil/entry_budget.gd"
## Only independently staged candidate. Final derived release sets its own save namespace.
const R79_DAWN_PREFETCH=preload("late_dawn_prefetch.gd")
func _init()->void:
 super._init()
 dawn_prefetch=R79_DAWN_PREFETCH.new()
 dawn_prefetch.bind_host(self)
func _physics_process(dt:float)->void:
 var before:bool=dawn_prefetch.released
 super._physics_process(dt)
 if active and not before and dawn_prefetch.released:
  record("r79_actual_late_dawn_prefetch_released",{"actual_dawn_prefetch":dawn_prefetch.proof(),"actual_rest":rest_attempt.status(),"actual_bedside":bedside.active,"actual_dawn_installed":dawn_installed,"actual_frame":Engine.get_physics_frames(),"original_queue_length":dawn_prefetch.paths.size()})
func r79_dawn_budget_proof()->Dictionary:
 var p:Dictionary=r76b_budget_proof()
 p["actual_late_dawn_prefetch"]=dawn_prefetch.proof()
 return p
