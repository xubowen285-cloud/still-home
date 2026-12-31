extends RefCounted
# Keep all original receiver gates, pitch clamp, camera/seat and key behavior.
static func scale_event(event:InputEvent,percent:int)->InputEvent:
 if not event is InputEventMouseMotion or percent==100:return event
 var copy:=event.duplicate() as InputEventMouseMotion
 copy.relative=event.relative*(float(clampi(percent,50,200))/100.)
 return copy
