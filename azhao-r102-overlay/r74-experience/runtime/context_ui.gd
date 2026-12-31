extends "res://remake53/ui_director.gd"
## Presentation only. Input and original labels remain under the game owner.
var explicit_menu:=false
var r74_last_help:Array=[]
func observe_escape(event:InputEvent)->void:
 if not ready or failure_active() or not event is InputEventKey or not event.pressed or event.echo or event.physical_keycode!=KEY_ESCAPE:return
 explicit_menu=not explicit_menu
func tick(dt:float)->void:
 super.tick(dt)
 if not ready:return
 if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:explicit_menu=false
 labels.prior_help.hide()
 var failed:=failure_active()
 controls.visible=not failed and (explicit_menu or intro_left>0.)
 if controls.visible:
  controls.text=SEAT_HELP if seated() else (WALK_HELP if explicit_menu else FIRST_HELP)
 var signature:=[controls.visible,controls.text,explicit_menu]
 if r74_last_help!=signature:
  r74_last_help=signature
  layout(last_view,labels.phone_label.visible and not labels.phone_label.text.is_empty() or history.visible)
func proof()->Dictionary:
 var p:=super.proof()
 p["actual_explicit_escape_menu"]=explicit_menu
 p["actual_intro_help_visible"]=ready and controls.visible
 p["scope"]="Original context, subtitles, accessibility, failure and input unchanged; no permanent controls when pointer is merely visible."
 return p

